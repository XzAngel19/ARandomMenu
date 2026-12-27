--[[
    WurstSaveLogger — standalone remote + instance save-logger
    Version 1.0.0

    What it does
        * Remote side ("remote spy"): every outgoing FireServer / InvokeServer
          (including UnreliableRemoteEvent) and every incoming OnClientEvent is
          written to disk with its arguments, the remote's full path and the
          call site that fired it.
        * Dex side (what a remote spy cannot show): the instance tree is watched
          as it streams in — new descendants with their class, attributes and
          ValueBase values — plus on-demand full snapshots of the client-visible
          tree, written as human-readable text and as JSON Lines.
        * Everything lands in the executor workspace under
            WurstSaveLogs/<placeId>-<game>/...
          so the log survives leaving the server.

    Files
        session-<ts>.log        every recorded event, chronological
        remotes-<ts>.log        remote traffic only (grep-friendly subset)
        tree-<ts>.txt           snapshot: indented tree + attributes/values
        tree-<ts>.jsonl         snapshot: one JSON object per instance
        remotes-<ts>.txt        snapshot: every remote path + class

    Why plain Lua syntax
        No type annotations, no `+=`, no `continue`. Luau accepts all of it, and
        it keeps the module loadable (and testable) outside Roblox — see
        tools/test_save_logger.py.

    Scope notes
        * Client-visible only. Server-side objects do not exist for the client,
          so they cannot be logged.
        * No network calls at all: no webhooks, no HttpGet, nothing leaves the box.
        * RemoteFunction OnClientInvoke is NOT hooked by default. Attaching a
          handler can change the return value the game receives, so it is opt-in
          (`config.remoteFunctions = true`).
        * Rate limited. A game that streams 20k parts or fires 5k remotes per
          second must not hang the client or fill the disk; the excess is
          counted and summarised instead of dropped silently.
]]

local API_VERSION = "1.0.0"

local ENV = (getgenv and getgenv()) or _G

-- Executor functions are C closures on most clients; a few wrappers expose
-- them as callable userdata, so accept both instead of silently losing writefile.
local function callable(value)
    local kind = type(value)
    return kind == "function" or kind == "userdata"
end

local function globalFunction(name)
    local candidate = ENV[name]
    if callable(candidate) then
        return candidate
    end
    candidate = _G[name]
    if callable(candidate) then
        return candidate
    end
    local ok, fn = pcall(function()
        if getfenv then
            return getfenv(0)[name]
        end
        return nil
    end)
    if ok and callable(fn) then
        return fn
    end
    return nil
end

local typeof = typeof or type
local pack = table.pack or function(...)
    return {n = select("#", ...), ...}
end

local writefile = globalFunction("writefile")
local appendfile = globalFunction("appendfile")
local makefolder = globalFunction("makefolder")
local isfolder = globalFunction("isfolder")
local isfile = globalFunction("isfile")
local getrawmetatableFn = globalFunction("getrawmetatable")
local setreadonly = globalFunction("setreadonly")
local hookmetamethodFn = globalFunction("hookmetamethod")
local getnamecallmethod = globalFunction("getnamecallmethod")
local getcallingscript = globalFunction("getcallingscript")
local newcclosure = globalFunction("newcclosure") or function(fn)
    return fn
end

-- ---------------------------------------------------------------- configuration

local DEFAULTS = {
    remotes = true,          -- outgoing + incoming remote traffic
    instances = true,        -- watch game.DescendantAdded
    values = true,           -- attributes, ValueBase values, watched property reads
    removals = false,        -- also log DescendantRemoving (noisy in streaming games)
    remoteFunctions = false, -- opt-in OnClientInvoke capture (can alter return values)
    console = false,         -- mirror each line to the executor console
    ui = true,               -- build the window
    autoStart = true,
    autoFlush = true,
    flushSeconds = 2,
    maxFileBytes = 2 * 1024 * 1024, -- rotate past this, never one unbounded file
    maxSessionBytes = 64 * 1024 * 1024, -- hard stop, so a marathon session cannot eat the disk
    eventsPerSecond = 400,          -- global capture budget across all sources
    maxUiLines = 240,
    snapshotDepth = 10,
    snapshotNodes = 25000,
    callSites = true,        -- append the firing script:line for outgoing calls
    filter = "",             -- UI-only substring filter
    rootFolder = "WurstSaveLogs",
}

local config = {}
for key, value in pairs(DEFAULTS) do
    config[key] = value
end
do
    local overrides = ENV.WURST_SAVE_LOGGER_CONFIG
    if type(overrides) == "table" then
        for key, value in pairs(overrides) do
            if DEFAULTS[key] ~= nil then
                config[key] = value
            end
        end
    end
end

-- ---------------------------------------------------------------- state

local api = {
    version = API_VERSION,
    running = false,
    paused = false,
    stopped = false,
    events = 0,
    remotes = 0,
    snapshotCount = 0,
    startedAt = os.time and os.time() or 0,
}

-- ---------------------------------------------------------------- formatting

local MAX_STRING = 400
local MAX_ITEMS = 24
local MAX_DESCRIBE_DEPTH = 4
local MAX_DESCRIBE_NODES = 400
local MAX_ARGUMENTS = 16

local function formatNumber(value)
    if value ~= value then
        return "nan"
    end
    if value == math.huge then
        return "inf"
    end
    if value == -math.huge then
        return "-inf"
    end
    if value % 1 == 0 and math.abs(value) < 1e15 then
        -- Lua 5.3+ prints 1.0 where Luau prints 1; keep the logs comparable.
        return string.format("%d", value)
    end
    return string.format("%.6g", value)
end

local ESCAPES = {
    ['"'] = '\\"',
    ["\\"] = "\\\\",
    ["\n"] = "\\n",
    ["\r"] = "\\r",
    ["\t"] = "\\t",
}

local function quote(text)
    local body = tostring(text)
    if #body > MAX_STRING then
        body = string.sub(body, 1, MAX_STRING) .. "…(" .. #body .. " bytes)"
    end
    body = string.gsub(body, '[%c"\\]', function(character)
        return ESCAPES[character] or string.format("\\%03d", string.byte(character))
    end)
    return '"' .. body .. '"'
end

local instancePathCache = setmetatable({}, {__mode = "k"})

local function instancePath(instance)
    local cached = instancePathCache[instance]
    if cached then
        return cached
    end
    local ok, name = pcall(function()
        return instance:GetFullName()
    end)
    local path = (ok and name) and tostring(name) or tostring(instance.Name)
    instancePathCache[instance] = path
    return path
end

local function describe(value, depth, state)
    state = state or {nodes = 0}
    state.nodes = state.nodes + 1
    if state.nodes > MAX_DESCRIBE_NODES then
        return "…"
    end
    depth = depth or 0

    if value == nil then
        return "nil"
    end
    local kind = typeof(value)
    if kind == "string" then
        return quote(value)
    end
    if kind == "number" then
        return formatNumber(value)
    end
    if kind == "boolean" then
        return tostring(value)
    end
    if kind == "Instance" then
        return "«" .. tostring(value.ClassName) .. " " .. instancePath(value) .. "»"
    end
    if kind == "table" then
        if depth >= MAX_DESCRIBE_DEPTH then
            return "{…}"
        end
        state.seen = state.seen or {}
        if state.seen[value] then
            return "{cycle}"
        end
        state.seen[value] = true
        local keys = {}
        for key in pairs(value) do
            keys[#keys + 1] = key
        end
        table.sort(keys, function(left, right)
            return tostring(left) < tostring(right)
        end)
        local parts = {}
        local limit = math.min(#keys, MAX_ITEMS)
        for index = 1, limit do
            local key = keys[index]
            local label
            if type(key) == "string" and string.match(key, "^[%a_][%w_]*$") then
                label = key
            else
                label = "[" .. describe(key, depth + 1, state) .. "]"
            end
            parts[#parts + 1] = label .. " = " .. describe(value[key], depth + 1, state)
        end
        if #keys > limit then
            parts[#parts + 1] = "…"
        end
        state.seen[value] = nil
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    if kind == "function" then
        local ok, info = pcall(function()
            return debug.info(function() end, "s")
        end)
        return "«function" .. (ok and info and (" " .. tostring(info)) or "") .. "»"
    end
    if kind == "nil" then
        return "nil"
    end
    local ok, text = pcall(tostring, value)
    if ok and text then
        return kind .. "(" .. tostring(text) .. ")"
    end
    return kind
end

local function describeArguments(arguments)
    local parts = {}
    local count = math.min(arguments.n or #arguments, MAX_ARGUMENTS)
    for index = 1, count do
        parts[#parts + 1] = describe(arguments[index])
    end
    if (arguments.n or #arguments) > count then
        parts[#parts + 1] = "…"
    end
    return table.concat(parts, ", ")
end

local function timestamp()
    local seconds = os.time and os.time() or 0
    local clockPart = os.clock and os.clock() or 0
    local milliseconds = math.floor((clockPart % 1) * 1000)
    local ok, date = pcall(os.date, "%H:%M:%S", seconds)
    return (ok and date or "??:??:??") .. string.format(".%03d", milliseconds)
end

local function safeName(text)
    local cleaned = tostring(text or "unknown"):gsub("[^%w%-_%. ]", "_")
    return string.sub(cleaned, 1, 48)
end

-- ---------------------------------------------------------------- storage

local storage = {
    available = (writefile ~= nil and appendfile ~= nil),
    folder = nil,
    sessionFiles = {},
    bytes = 0,
    warned = false,
    capped = false,
}

local function ensureFolder(path)
    if not storage.available then
        return false
    end
    if isfolder and isfolder(path) then
        return true
    end
    local ok = pcall(makefolder, path)
    if not ok then
        return false
    end
    if isfolder then
        local check = pcall(isfolder, path)
        return check
    end
    return true
end

local function gameLabel()
    local placeId = "0"
    local gameName = "Game"
    pcall(function()
        placeId = tostring(game.PlaceId)
    end)
    pcall(function()
        if game.Name and tostring(game.Name) ~= "" then
            gameName = tostring(game.Name)
        end
    end)
    -- GetProductInfo would need a network round-trip; the DataModel name is
    -- enough to tell two dumps apart and keeps this script fully offline.
    return safeName(placeId .. "-" .. gameName)
end

local streams = {}

local function streamCurrentPath(stream)
    local suffix = stream.index > 1 and ("-" .. stream.index) or ""
    return stream.folder .. "/" .. stream.base .. suffix .. ".log"
end

local function streamWrite(stream, line)
    if stream == nil then
        return
    end
    stream.buffer[#stream.buffer + 1] = line
    stream.buffered = stream.buffered + #line + 1
end

local function streamFlush(stream)
    if stream == nil or #stream.buffer == 0 then
        return true
    end
    local lines = stream.buffer
    stream.buffer = {}
    stream.buffered = 0
    if not storage.available or storage.capped then
        return false
    end
    -- One flush can carry thousands of lines after a burst; write it in bounded
    -- chunks so maxFileBytes still means something instead of "whatever the
    -- buffer happened to hold".
    local chunkLimit = math.min(4096, math.max(256, math.floor(config.maxFileBytes / 2)))
    local index = 1
    while index <= #lines do
        local parts = {}
        local size = 0
        while index <= #lines and size < chunkLimit do
            parts[#parts + 1] = lines[index]
            size = size + #lines[index] + 1
            index = index + 1
        end
        local payload = table.concat(parts, "\n") .. "\n"
        if storage.bytes + #payload > config.maxSessionBytes then
            storage.capped = true
            local note = "-- session cap of " .. math.floor(config.maxSessionBytes / (1024 * 1024))
                .. " MB reached at " .. timestamp() .. "; logging stopped. Take a snapshot.\n"
            local path = streamCurrentPath(stream)
            if stream.opened then
                pcall(appendfile, path, note)
            else
                pcall(writefile, path, note)
            end
            pcall(print, "[WurstSaveLogger] session byte cap reached; further lines are dropped")
            return false
        end
        if stream.bytes > 0 and stream.bytes + #payload > config.maxFileBytes then
            stream.index = stream.index + 1
            stream.bytes = 0
            stream.opened = false
            payload = "-- rotated " .. timestamp() .. "\n" .. payload
        end
        local path = streamCurrentPath(stream)
        local ok, err
        if stream.opened then
            ok, err = pcall(appendfile, path, payload)
        else
            ok, err = pcall(writefile, path, payload)
        end
        if not ok then
            if not storage.warned then
                storage.warned = true
                pcall(print, "[WurstSaveLogger] file write failed: " .. tostring(err))
            end
            return false
        end
        stream.opened = true
        stream.bytes = stream.bytes + #payload
        storage.bytes = storage.bytes + #payload
        storage.sessionFiles[path] = true
    end
    return true
end

local function flushAll()
    streamFlush(streams.session)
    streamFlush(streams.remotes)
end

-- ---------------------------------------------------------------- rate limiting

local pushUi -- assigned by the ui section; the limiter reports through it

local limiter = {
    window = -1,
    count = 0,
    dropped = 0,
    droppedKinds = {},
}

local function allowEvent(kind)
    local window = math.floor(os.clock and os.clock() or 0)
    if window ~= limiter.window then
        if limiter.dropped > 0 then
            local summary = {}
            for label, count in pairs(limiter.droppedKinds) do
                summary[#summary + 1] = label .. " x" .. count
            end
            table.sort(summary)
            local text = limiter.dropped .. " events suppressed ("
                .. table.concat(summary, ", ") .. ") — raise eventsPerSecond to keep them"
            streamWrite(streams.session, timestamp() .. " | .. | " .. text)
            pcall(pushUi, "SY", text)
        end
        limiter.window = window
        limiter.count = 0
        limiter.dropped = 0
        limiter.droppedKinds = {}
    end
    if limiter.count >= config.eventsPerSecond then
        limiter.dropped = limiter.dropped + 1
        limiter.droppedKinds[kind] = (limiter.droppedKinds[kind] or 0) + 1
        return false
    end
    limiter.count = limiter.count + 1
    return true
end

-- ---------------------------------------------------------------- ui

local ui = {
    gui = nil,
    frame = nil,
    header = nil,
    status = nil,
    filter = nil,
    scroll = nil,
    lines = 0,
    pausedLabel = nil,
}

local function uiParent()
    local gethuiFn = globalFunction("gethui")
    local parent
    if gethuiFn then
        local ok, candidate = pcall(gethuiFn)
        if ok then
            parent = candidate
        end
    end
    if not parent then
        local ok, candidate = pcall(function()
            return game:GetService("CoreGui")
        end)
        if ok then
            parent = candidate
        end
    end
    return parent
end

-- The logger's own window is an instance tree too. Without this it logs every
-- label it creates (and floods itself), and shows up in snapshots.
local function isOwnGui(instance)
    if not ui.gui then
        return false
    end
    if instance == ui.gui then
        return true
    end
    local ok, descendant = pcall(function()
        return instance:IsDescendantOf(ui.gui)
    end)
    return ok and descendant == true
end

local KIND_COLORS = {
    RE = Color3.fromRGB(120, 200, 255),
    RX = Color3.fromRGB(150, 240, 170),
    IN = Color3.fromRGB(230, 220, 150),
    RM = Color3.fromRGB(230, 150, 150),
    SY = Color3.fromRGB(170, 170, 180),
}

function pushUi(kind, text)
    if not config.ui or not ui.scroll or ui.lines >= config.maxUiLines + 40 then
        return
    end
    if config.filter ~= "" then
        local needle = string.lower(config.filter)
        if not string.find(string.lower(text), needle, 1, true) then
            return
        end
    end
    local label = Instance.new("TextLabel")
    label.Name = "line"
    label.BackgroundTransparency = 1
    label.Size = UDim2.new(1, -6, 0, 14)
    label.Font = Enum.Font.Code
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextColor3 = KIND_COLORS[kind] or Color3.fromRGB(220, 220, 225)
    label.Text = text
    label.Parent = ui.scroll
    ui.lines = ui.lines + 1
    local children = ui.scroll:GetChildren()
    local overflow = #children - config.maxUiLines
    if overflow > 0 then
        for index = 1, #children do
            local child = children[index]
            if child ~= ui.scroll:FindFirstChildOfClass("UIListLayout") and child.ClassName == "TextLabel" then
                child:Destroy()
                overflow = overflow - 1
                if overflow <= 0 then
                    break
                end
            end
        end
    end
    pcall(function()
        ui.scroll.CanvasPosition = Vector2.new(0, math.max(0, ui.scroll.AbsoluteCanvasSize.Y))
    end)
end

local function makeButton(parent, text, width, handler)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0, width, 1, 0)
    button.BackgroundColor3 = Color3.fromRGB(38, 40, 48)
    button.BorderSizePixel = 0
    button.Font = Enum.Font.Code
    button.TextSize = 12
    button.TextColor3 = Color3.fromRGB(220, 220, 225)
    button.Text = text
    button.Parent = parent
    button.MouseButton1Click:Connect(function()
        local ok, err = pcall(handler)
        if not ok then
            pushUi("SY", "error: " .. tostring(err))
        end
    end)
    return button
end

local function updateStatus()
    if not ui.status then
        return
    end
    ui.status.Text = string.format(
        "%s · remotes %d · events %d · %s",
        api.running and "REC" or "STOPPED",
        api.remotes or 0,
        api.events or 0,
        storage.available and (string.format("%.1f KB", storage.bytes / 1024)) or "disk unavailable"
    )
end

local function buildUi()
    if not config.ui or ui.gui then
        return
    end
    local ok, err = pcall(function()
        local parent = uiParent()
        if not parent then
            return
        end
        local screen = Instance.new("ScreenGui")
        screen.Name = "WurstSaveLogger"
        screen.ResetOnSpawn = false
        screen.IgnoreGuiInset = true
        screen.DisplayOrder = 20
        ui.gui = screen
        local protect = globalFunction("protect_gui")
        if protect then
            pcall(protect, screen)
        end
        screen.Parent = parent

        local frame = Instance.new("Frame")
        frame.Size = UDim2.fromOffset(470, 300)
        frame.Position = UDim2.new(0, 40, 0, 110)
        frame.BackgroundColor3 = Color3.fromRGB(20, 21, 26)
        frame.BorderSizePixel = 0
        frame.Active = true
        frame.Draggable = true
        frame.Parent = screen
        ui.frame = frame

        local header = Instance.new("TextLabel")
        header.Size = UDim2.new(1, 0, 0, 22)
        header.BackgroundColor3 = Color3.fromRGB(30, 32, 40)
        header.BorderSizePixel = 0
        header.Font = Enum.Font.Code
        header.TextSize = 13
        header.TextXAlignment = Enum.TextXAlignment.Left
        header.TextColor3 = Color3.fromRGB(230, 230, 235)
        header.Text = "  Wurst Save Logger v" .. API_VERSION
        header.Parent = frame
        ui.header = header

        local status = Instance.new("TextLabel")
        status.Size = UDim2.new(1, 0, 0, 16)
        status.Position = UDim2.new(0, 0, 0, 22)
        status.BackgroundTransparency = 1
        status.Font = Enum.Font.Code
        status.TextSize = 11
        status.TextXAlignment = Enum.TextXAlignment.Left
        status.TextColor3 = Color3.fromRGB(150, 200, 160)
        status.Text = "  starting…"
        status.Parent = frame
        ui.status = status

        local filterBox = Instance.new("TextBox")
        filterBox.Size = UDim2.new(1, -8, 0, 18)
        filterBox.Position = UDim2.new(0, 4, 0, 38)
        filterBox.BackgroundColor3 = Color3.fromRGB(28, 29, 36)
        filterBox.BorderSizePixel = 0
        filterBox.Font = Enum.Font.Code
        filterBox.TextSize = 12
        filterBox.TextXAlignment = Enum.TextXAlignment.Left
        filterBox.PlaceholderText = "filter…"
        filterBox.TextColor3 = Color3.fromRGB(220, 220, 225)
        filterBox.PlaceholderColor3 = Color3.fromRGB(120, 120, 130)
        filterBox.Text = ""
        filterBox.Parent = frame
        ui.filter = filterBox
        filterBox:GetPropertyChangedSignal("Text"):Connect(function()
            config.filter = filterBox.Text or ""
        end)

        local scroll = Instance.new("ScrollingFrame")
        scroll.Size = UDim2.new(1, -8, 1, -96)
        scroll.Position = UDim2.new(0, 4, 0, 58)
        scroll.BackgroundColor3 = Color3.fromRGB(15, 16, 20)
        scroll.BorderSizePixel = 0
        scroll.ScrollBarThickness = 4
        scroll.CanvasSize = UDim2.new()
        scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scroll.Parent = frame
        ui.scroll = scroll
        local layout = Instance.new("UIListLayout")
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = scroll

        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -8, 0, 22)
        row.Position = UDim2.new(0, 4, 1, -26)
        row.BackgroundTransparency = 1
        row.Parent = frame
        local rowLayout = Instance.new("UIListLayout")
        rowLayout.FillDirection = Enum.FillDirection.Horizontal
        rowLayout.Padding = UDim.new(0, 4)
        rowLayout.Parent = row

        makeButton(row, "pause", 56, function()
            api.set("paused", not api.paused)
            pushUi("SY", api.paused and "paused" or "resumed")
        end)
        makeButton(row, "snapshot", 72, function()
            api.snapshot()
        end)
        makeButton(row, "flush", 52, function()
            flushAll()
            pushUi("SY", "flushed")
        end)
        makeButton(row, "clear", 52, function()
            for _, child in ipairs(scroll:GetChildren()) do
                if child.ClassName == "TextLabel" then
                    child:Destroy()
                end
            end
            ui.lines = 0
        end)
        makeButton(row, "stop", 46, function()
            api.stop()
        end)

        -- Manual drag; Frame.Draggable is deprecated on several clients.
        local dragging, dragStart, startPos = false, nil, nil
        header.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = frame.Position
            end
        end)
        header.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
        header.InputChanged:Connect(function(input)
            if not dragging or not input.Position then
                return
            end
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end)
    end)
    if not ok then
        ui.gui = nil
        pcall(print, "[WurstSaveLogger] UI disabled: " .. tostring(err))
    end
end

-- ---------------------------------------------------------------- recording

local inHook = false
local running = false
local watchedRemotes = setmetatable({}, {__mode = "k"})
local connections = {}

local function record(kind, text)
    api.events = (api.events or 0) + 1
    local line = timestamp() .. " | " .. kind .. " | " .. text
    streamWrite(streams.session, line)
    if kind == "RE" or kind == "RX" then
        streamWrite(streams.remotes, line)
    end
    pushUi(kind, text)
    if config.console then
        pcall(print, "[WSL] " .. text)
    end
    if streams.session and streams.session.buffered >= 8192 then
        flushAll()
    end
end

local function callSite()
    -- Called straight through pcall so no extra Lua frame is pushed: level 1 is
    -- this function, 2 captureOutgoing, 3 the __namecall replacement, 4 whoever
    -- actually fired the remote. Wrapping it in a closure reported our own file.
    local ok, source, line = pcall(debug.info, 4, "sl")
    if not ok or not source then
        ok, source, line = pcall(debug.info, 3, "sl")
    end
    if ok and source then
        return tostring(source) .. (line and (":" .. tostring(line)) or "")
    end
    if getcallingscript then
        local okScript, scriptInstance = pcall(getcallingscript)
        if okScript and scriptInstance then
            return instancePath(scriptInstance)
        end
    end
    return "?"
end

local function captureOutgoing(remote, method, ...)
    if not config.remotes then
        return
    end
    if not allowEvent("remote") then
        return
    end
    local arguments = pack(...)
    local line = instancePath(remote) .. " : " .. method .. "(" .. describeArguments(arguments) .. ")"
    if config.callSites then
        line = line .. "  <- " .. callSite()
    end
    record("RE", line)
end

local function captureIncoming(remote, ...)
    if not config.remotes then
        return
    end
    if not allowEvent("remote") then
        return
    end
    local arguments = pack(...)
    record("RX", instancePath(remote) .. " .OnClientEvent(" .. describeArguments(arguments) .. ")")
end

-- ---------------------------------------------------------------- remote discovery

local function isRemote(instance)
    local className = tostring(instance.ClassName)
    return className == "RemoteEvent" or className == "UnreliableRemoteEvent" or className == "RemoteFunction"
end

local function watchRemote(instance)
    if watchedRemotes[instance] or not isRemote(instance) then
        return
    end
    watchedRemotes[instance] = true
    api.remotes = (api.remotes or 0) + 1
    local className = tostring(instance.ClassName)
    if className == "RemoteFunction" then
        if config.remoteFunctions then
            local ok = pcall(function()
                instance.OnClientInvoke = function(...)
                    -- `...` cannot cross into the nested pcall closure, so pack first.
                    local arguments = pack(...)
                    if running and not inHook then
                        inHook = true
                        pcall(function()
                            if allowEvent("remote") then
                                record("RX", instancePath(instance) .. " .OnClientInvoke("
                                    .. describeArguments(arguments) .. ")")
                            end
                        end)
                        inHook = false
                    end
                    return nil
                end
            end)
            if not ok then
                watchedRemotes[instance] = nil
            end
        end
        return
    end
    local ok, connection = pcall(function()
        return instance.OnClientEvent:Connect(function(...)
            if not running or inHook then
                return
            end
            inHook = true
            pcall(captureIncoming, instance, ...)
            inHook = false
        end)
    end)
    if ok and connection then
        connections[#connections + 1] = connection
    else
        watchedRemotes[instance] = nil
    end
end

-- ---------------------------------------------------------------- instance watch

local INSTANCE_PROPERTIES = {
    Part = {"Shape"},
    MeshPart = {"MeshId"},
    UnionOperation = {"AssetId"},
    Sound = {"SoundId", "Looped", "Playing", "Volume"},
    Decal = {"Texture"},
    Texture = {"Texture"},
    SurfaceAppearance = {"ColorMap"},
    Animation = {"AnimationId"},
    ImageLabel = {"Image"},
    ImageButton = {"Image"},
    BillboardGui = {"Enabled"},
    Beam = {"Enabled"},
    ParticleEmitter = {"Enabled", "Texture"},
    TextLabel = {"Text"},
    TextButton = {"Text"},
    Tool = {"CanBeDropped", "RequiresHandle"},
    Humanoid = {"Health", "MaxHealth", "WalkSpeed", "JumpPower"},
    Player = {"UserId", "DisplayName", "Team"},
    Camera = {"FieldOfView"},
    Script = {"Enabled", "RunContext"},
    ModuleScript = {"Enabled"},
    LocalScript = {"Enabled"},
    ProximityPrompt = {"ActionText", "ObjectText", "Enabled"},
}

-- ClassName alone misses inherited properties: a game usually creates `Part`,
-- never `BasePart`, so Anchored would never be read. These profiles are merged
-- through IsA, in a fixed order so the log stays diffable.
local BASE_PROFILES = {"ValueBase", "BasePart", "GuiObject"}
local BASE_PROPERTIES = {
    ValueBase = {"Value"},
    BasePart = {"Anchored", "CanCollide", "Transparency", "Material"},
    GuiObject = {"Visible"},
}

local function orderedPropertyNames(instance)
    local names = {}
    local seen = {}
    local function addAll(list)
        if not list then
            return
        end
        for _, name in ipairs(list) do
            if not seen[name] then
                seen[name] = true
                names[#names + 1] = name
            end
        end
    end
    for _, base in ipairs(BASE_PROFILES) do
        local ok, matches = pcall(function()
            return instance:IsA(base)
        end)
        if ok and matches then
            addAll(BASE_PROPERTIES[base])
        end
    end
    addAll(INSTANCE_PROPERTIES[tostring(instance.ClassName)])
    return names
end

local function readProperty(instance, name)
    local ok, value = pcall(function()
        return instance[name]
    end)
    if ok then
        return value
    end
    return nil
end

local function attributeText(instance)
    local ok, attributes = pcall(function()
        return instance:GetAttributes()
    end)
    if not ok or type(attributes) ~= "table" then
        return nil
    end
    local keys = {}
    for key in pairs(attributes) do
        keys[#keys + 1] = key
    end
    if #keys == 0 then
        return nil
    end
    table.sort(keys)
    local parts = {}
    for _, key in ipairs(keys) do
        parts[#parts + 1] = tostring(key) .. "=" .. describe(attributes[key], 2)
    end
    return "attr{" .. table.concat(parts, ", ") .. "}"
end

local function valueText(instance)
    local ok, isValue = pcall(function()
        return instance:IsA("ValueBase")
    end)
    if ok and isValue then
        return "value=" .. describe(readProperty(instance, "Value"), 2)
    end
    return nil
end

local function propertyText(instance)
    local parts = {}
    for _, name in ipairs(orderedPropertyNames(instance)) do
        local ok, value = pcall(function()
            return instance[name]
        end)
        if ok and value ~= nil then
            parts[#parts + 1] = name .. "=" .. describe(value, 1)
        end
    end
    if #parts == 0 then
        return nil
    end
    return table.concat(parts, " ")
end

local function instanceDetail(instance)
    local parts = {}
    if config.values then
        local attributes = attributeText(instance)
        if attributes then
            parts[#parts + 1] = attributes
        end
        local value = valueText(instance)
        if value then
            parts[#parts + 1] = value
        end
    end
    local properties = propertyText(instance)
    if properties then
        parts[#parts + 1] = properties
    end
    if #parts == 0 then
        return ""
    end
    return "  " .. table.concat(parts, " ")
end

local watchedChanges = setmetatable({}, {__mode = "k"})
local changeWatcherCount = 0
local MAX_CHANGE_WATCHERS = 4000

-- Streaming games can create tens of thousands of parts; one Changed/Attribute
-- connection per brick would cost more than the whole log is worth. Only classes
-- that carry meaningful state are watched unconditionally, everything else only
-- when it already has attributes. The cap bounds the worst case.
local ATTRIBUTE_WATCH_CLASSES = {
    Folder = true,
    Model = true,
    Configuration = true,
    ReplicatedStorage = true,
    ReplicatedFirst = true,
    Workspace = true,
    Player = true,
    Tool = true,
}

local function watchValueChanges(instance)
    if not config.values or watchedChanges[instance] then
        return
    end
    if changeWatcherCount >= MAX_CHANGE_WATCHERS then
        return
    end
    local className = tostring(instance.ClassName)
    local isValueClass = string.sub(className, -5) == "Value"
    local worthWatching = isValueClass or ATTRIBUTE_WATCH_CLASSES[className] == true
    if not worthWatching then
        local okAttributes, attributes = pcall(function()
            return instance:GetAttributes()
        end)
        if not okAttributes or type(attributes) ~= "table" or next(attributes) == nil then
            return
        end
    end
    watchedChanges[instance] = true
    changeWatcherCount = changeWatcherCount + 1
    local okValue, isValue = pcall(function()
        return instance:IsA("ValueBase")
    end)
    if okValue and isValue then
        local ok, connection = pcall(function()
            return instance.Changed:Connect(function(property)
                if not running or inHook or property ~= "Value" then
                    return
                end
                if not allowEvent("value") then
                    return
                end
                record("IN", "~ " .. instancePath(instance) .. "  ("
                    .. tostring(instance.ClassName) .. ")  value="
                    .. describe(readProperty(instance, "Value"), 2))
            end)
        end)
        if ok and connection then
            connections[#connections + 1] = connection
        end
    end
    local okAttr, attributeConnection = pcall(function()
        return instance.AttributeChanged:Connect(function(name)
            if not running or inHook then
                return
            end
            if not allowEvent("value") then
                return
            end
            local okAttribute, value = pcall(function()
                return instance:GetAttribute(name)
            end)
            record("IN", "~ " .. instancePath(instance) .. "  attr " .. tostring(name)
                .. "=" .. describe(okAttribute and value or nil, 2))
        end)
    end)
    if okAttr and attributeConnection then
        connections[#connections + 1] = attributeConnection
    end
end

local function logDescendantAdded(instance)
    if not config.instances then
        return
    end
    if not allowEvent("instance") then
        return
    end
    local path = instancePath(instance)
    local className = tostring(instance.ClassName)
    record("IN", "+ " .. path .. "  (" .. className .. ")" .. instanceDetail(instance))
end

local function logDescendantRemoving(instance)
    if not config.removals then
        return
    end
    if not allowEvent("removal") then
        return
    end
    record("RM", "- " .. instancePath(instance) .. "  (" .. tostring(instance.ClassName) .. ")")
end

local function attachWatchers()
    local okAdded, addedConnection = pcall(function()
        return game.DescendantAdded:Connect(function(instance)
            if not running then
                return
            end
            if inHook or isOwnGui(instance) then
                return
            end
            inHook = true
            pcall(watchRemote, instance)
            pcall(logDescendantAdded, instance)
            pcall(watchValueChanges, instance)
            inHook = false
        end)
    end)
    if okAdded then
        connections[#connections + 1] = addedConnection
    end
    local okRemoved, removedConnection = pcall(function()
        return game.DescendantRemoving:Connect(function(instance)
            if not running or not config.removals then
                return
            end
            pcall(logDescendantRemoving, instance)
        end)
    end)
    if okRemoved then
        connections[#connections + 1] = removedConnection
    end
end

local function scanForRemotes()
    local ok, descendants = pcall(function()
        return game:GetDescendants()
    end)
    if not ok or type(descendants) ~= "table" then
        return 0
    end
    local found = 0
    for _, instance in ipairs(descendants) do
        if isRemote(instance) then
            found = found + 1
            pcall(watchRemote, instance)
        end
    end
    return found
end

-- ---------------------------------------------------------------- namecall hook

local hookState = {
    installed = false,
    original = nil,
    metatable = nil,
}

local function installHook()
    if hookState.installed then
        return true
    end
    local metatable
    if getrawmetatableFn then
        local ok, result = pcall(getrawmetatableFn, game)
        if ok then
            metatable = result
        end
    end
    local original
    if metatable then
        local ok, result = pcall(function()
            return rawget(metatable, "__namecall")
        end)
        if ok then
            original = result
        end
    elseif hookmetamethodFn then
        -- Some executors expose hookmetamethod without a raw metatable; the
        -- pre-hook function is still reachable through the returned value.
        original = nil
    end
    if type(original) ~= "function" then
        return false
    end
    hookState.original = original
    hookState.metatable = metatable

    local function replacement(self, ...)
        -- getnamecallmethod must be read before anything else touches the stack.
        local method = nil
        if getnamecallmethod then
            local ok, name = pcall(getnamecallmethod)
            if ok then
                method = name
            end
        end
        local isOutgoing = method == "FireServer" or method == "InvokeServer"
        if running and not inHook and isOutgoing then
            inHook = true
            local ok, err = pcall(captureOutgoing, self, method, ...)
            inHook = false
            if not ok then
                pcall(print, "[WurstSaveLogger] capture failed: " .. tostring(err))
            end
        end
        return original(self, ...)
    end

    local closed = newcclosure(replacement)
    local hooksApplied = false
    if hookmetamethodFn then
        local ok = pcall(hookmetamethodFn, game, "__namecall", closed)
        hooksApplied = ok
    end
    if not hooksApplied then
        if setreadonly then
            pcall(setreadonly, metatable, false)
        end
        local ok = pcall(function()
            rawset(metatable, "__namecall", closed)
        end)
        if setreadonly then
            pcall(setreadonly, metatable, true)
        end
        hooksApplied = ok
    end
    hookState.installed = hooksApplied
    return hooksApplied
end

local function removeHook()
    if not hookState.installed then
        return
    end
    if hookState.metatable and hookState.original then
        if setreadonly then
            pcall(setreadonly, hookState.metatable, false)
        end
        pcall(function()
            rawset(hookState.metatable, "__namecall", hookState.original)
        end)
        if setreadonly then
            pcall(setreadonly, hookState.metatable, true)
        end
    end
    hookState.installed = false
end

-- ---------------------------------------------------------------- snapshot

local function jsonEscape(text)
    return '"' .. tostring(text):gsub('[%c"\\]', function(character)
        return ESCAPES[character] or string.format("\\u%04x", string.byte(character))
    end) .. '"'
end

local function writeChunks(path, chunks, total)
    if not storage.available or total == 0 then
        return false
    end
    local index = 1
    local firstBatch = true
    while index <= total do
        local buffer = {}
        local size = 0
        while index <= total and size < 16384 do
            size = size + #chunks[index] + 1
            buffer[#buffer + 1] = chunks[index]
            index = index + 1
        end
        local payload = table.concat(buffer, "\n") .. "\n"
        local ok
        if firstBatch then
            ok = pcall(writefile, path, payload)
            firstBatch = false
        else
            ok = pcall(appendfile, path, payload)
        end
        if not ok then
            return false
        end
        storage.bytes = storage.bytes + #payload
    end
    return true
end

local function snapshot()
    local stamp = os.date and os.date("!%Y%m%d-%H%M%S") or "snapshot"
    local folder = storage.folder
    if not folder then
        folder = config.rootFolder .. "/" .. gameLabel()
        ensureFolder(folder)
    end
    local treePath = folder .. "/tree-" .. stamp .. ".txt"
    local jsonPath = folder .. "/tree-" .. stamp .. ".jsonl"
    local remotePath = folder .. "/remotes-" .. stamp .. ".txt"

    local treeChunks = {}
    local jsonChunks = {}
    local remoteChunks = {}

    treeChunks[#treeChunks + 1] = "# WurstSaveLogger snapshot " .. timestamp()
    local okGame, gameName = pcall(function()
        return tostring(game.Name)
    end)
    local okPlace, placeId = pcall(function()
        return tostring(game.PlaceId)
    end)
    local okJob, jobId = pcall(function()
        return tostring(game.JobId)
    end)
    treeChunks[#treeChunks + 1] = "# game=" .. (okGame and gameName or "?")
        .. " placeId=" .. (okPlace and placeId or "?")
        .. " jobId=" .. (okJob and jobId or "?")
    local okPlayer, playerName = pcall(function()
        return tostring(game:GetService("Players").LocalPlayer.Name)
    end)
    treeChunks[#treeChunks + 1] = "# viewer=" .. (okPlayer and playerName or "?")

    local visited = 0
    local truncated = false
    local remotes = 0
    local stack = {{instance = game, depth = 0}}
    while #stack > 0 do
        local node = table.remove(stack)
        local instance = node.instance
        local depth = node.depth
        local okChildren, children = pcall(function()
            return instance:GetChildren()
        end)
        if not okChildren or type(children) ~= "table" then
            children = {}
        end

        if isOwnGui(instance) then
            -- Skip the logger's own window but keep walking past it.
            if depth < config.snapshotDepth then
                for index = #children, 1, -1 do
                    stack[#stack + 1] = {instance = children[index], depth = depth + 1}
                end
            end
        else
            visited = visited + 1
            if visited > config.snapshotNodes then
                truncated = true
                break
            end

            local className = tostring(instance.ClassName)
            local name = tostring(instance.Name)
            local indent = string.rep("  ", depth)
            local detail = instanceDetail(instance)
            treeChunks[#treeChunks + 1] = indent .. name .. " : " .. className
                .. (detail ~= "" and ("  " .. string.gsub(detail, "^%s+", "")) or "")

            local okAttributes, attributes = pcall(function()
                return instance:GetAttributes()
            end)
            if not okAttributes or type(attributes) ~= "table" then
                attributes = {}
            end

            if isRemote(instance) then
                remotes = remotes + 1
                remoteChunks[#remoteChunks + 1] = className .. "  " .. instancePath(instance)
            end

            local attributesJson = {}
            for key, value in pairs(attributes) do
                attributesJson[#attributesJson + 1] =
                    jsonEscape(key) .. ": " .. jsonEscape(describe(value, 2))
            end
            table.sort(attributesJson)
            local valueField = ""
            if valueText(instance) then
                valueField = ',"value":' .. jsonEscape(describe(readProperty(instance, "Value"), 2))
            end
            jsonChunks[#jsonChunks + 1] = '{"path":' .. jsonEscape(instancePath(instance))
                .. ',"name":' .. jsonEscape(name)
                .. ',"class":' .. jsonEscape(className)
                .. ',"depth":' .. depth
                .. ',"attributes":{' .. table.concat(attributesJson, ",") .. "}"
                .. valueField
                .. "}"

            if depth < config.snapshotDepth then
                for index = #children, 1, -1 do
                    stack[#stack + 1] = {instance = children[index], depth = depth + 1}
                end
            elseif #children > 0 then
                treeChunks[#treeChunks + 1] = indent .. "  … " .. #children
                    .. " children beyond depth " .. config.snapshotDepth
            end
        end
    end

    if truncated then
        treeChunks[#treeChunks + 1] = "# truncated at " .. config.snapshotNodes .. " instances"
    end
    treeChunks[#treeChunks + 1] = "# " .. visited .. " instances, " .. remotes
        .. " remotes, depth limit " .. config.snapshotDepth

    local wroteTree = writeChunks(treePath, treeChunks, #treeChunks)
    local wroteJson = writeChunks(jsonPath, jsonChunks, #jsonChunks)
    local wroteRemotes = writeChunks(remotePath, remoteChunks, #remoteChunks)

    local message = string.format(
        "snapshot: %d instances, %d remotes%s",
        visited,
        remotes,
        wroteTree and (" -> " .. treePath) or " (disk unavailable)"
    )
    api.snapshotCount = (api.snapshotCount or 0) + 1
    record("SY", message)
    if wroteTree then
        storage.sessionFiles[treePath] = true
    end
    if wroteJson then
        storage.sessionFiles[jsonPath] = true
    end
    if wroteRemotes then
        storage.sessionFiles[remotePath] = true
    end
    flushAll()
    updateStatus()
    return {
        instances = visited,
        remotes = remotes,
        tree = wroteTree and treePath or nil,
        json = wroteJson and jsonPath or nil,
        remoteList = wroteRemotes and remotePath or nil,
        truncated = truncated,
    }
end

-- ---------------------------------------------------------------- lifecycle

local ticker = {started = false}

local function startTicker()
    if ticker.started then
        return
    end
    ticker.started = true
    local spawnFn = (task and task.spawn) or function(fn)
        coroutine.wrap(fn)()
    end
    local waitFn = (task and task.wait) or function(seconds)
        if coroutine.isyieldable and coroutine.isyieldable() then
            coroutine.yield(seconds)
            return
        end
        local started = os.clock()
        while os.clock() - started < seconds do
        end
    end
    spawnFn(function()
        -- One loop for the session: it idles after stop() instead of exiting, so
        -- a later start() cannot end up with no ticker at all.
        while true do
            waitFn(math.max(config.flushSeconds, 0.5))
            if running and config.autoFlush then
                flushAll()
                updateStatus()
            end
        end
    end)
end

-- A stop/start inside the same second would otherwise reuse the same filename
-- and writefile would clobber the previous session.
local function uniqueBase(folder, prefix, stamp)
    if not isfile then
        return prefix .. "-" .. stamp
    end
    local base = prefix .. "-" .. stamp
    local attempt = 1
    while isfile(folder .. "/" .. base .. ".log") do
        attempt = attempt + 1
        base = prefix .. "-" .. stamp .. "_r" .. attempt
    end
    return base
end

local function prepareStorage()
    if not storage.available then
        return false
    end
    local root = config.rootFolder
    local gameFolder = root .. "/" .. gameLabel()
    if not ensureFolder(root) then
        storage.available = false
        return false
    end
    if not ensureFolder(gameFolder) then
        storage.available = false
        return false
    end
    storage.folder = gameFolder
    local stamp = os.date and os.date("!%Y%m%d-%H%M%S") or "session"
    streams.session = {
        folder = gameFolder,
        base = uniqueBase(gameFolder, "session", stamp),
        index = 1,
        buffer = {},
        buffered = 0,
        bytes = 0,
        opened = false,
    }
    streams.remotes = {
        folder = gameFolder,
        base = uniqueBase(gameFolder, "remotes", stamp),
        index = 1,
        buffer = {},
        buffered = 0,
        bytes = 0,
        opened = false,
    }
    return true
end

function api.start()
    if running then
        return
    end
    config.paused = false
    api.stopped = false
    prepareStorage()
    running = true
    api.running = true

    local executorName = "unknown"
    local identify = globalFunction("identifyexecutor")
    if identify then
        local ok, name = pcall(identify)
        if ok and name then
            executorName = tostring(name)
        end
    end
    local placeId = "?"
    pcall(function()
        placeId = tostring(game.PlaceId)
    end)
    record("SY", string.format(
        "session start · place %s · executor %s · v%s · folder %s",
        placeId,
        executorName,
        API_VERSION,
        storage.folder or "(disk unavailable)"
    ))

    local remoteCount = scanForRemotes()
    attachWatchers()
    local hooked = installHook()

    record("SY", string.format(
        "watching %d remotes · namecall hook %s · events/s budget %d",
        remoteCount,
        hooked and "installed" or "UNAVAILABLE",
        config.eventsPerSecond
    ))
    if not hooked then
        record("SY", "outgoing FireServer/InvokeServer cannot be captured on this executor; "
            .. "incoming + instances still work")
    end
    flushAll()
    if config.autoFlush then
        startTicker()
    end
    updateStatus()
end

function api.stop()
    if not running then
        return
    end
    running = false
    api.running = false
    api.stopped = true
    for _, connection in ipairs(connections) do
        pcall(function()
            connection:Disconnect()
        end)
    end
    connections = {}
    -- Weak-keyed registries: clear them or a restart would think every remote and
    -- every value watcher is still attached and silently capture nothing.
    watchedRemotes = setmetatable({}, {__mode = "k"})
    watchedChanges = setmetatable({}, {__mode = "k"})
    changeWatcherCount = 0
    api.remotes = 0
    removeHook()
    flushAll()
    record("SY", "session stop · " .. api.events .. " events · "
        .. string.format("%.1f KB", storage.bytes / 1024))
    flushAll()
    updateStatus()
end

function api.flush()
    flushAll()
    updateStatus()
    return storage.bytes
end

function api.snapshot()
    return snapshot()
end

function api.set(key, value)
    if key == "paused" then
        api.paused = value and true or false
        running = (not api.paused) and (not api.stopped)
        api.running = running
        updateStatus()
        return api.paused
    end
    if DEFAULTS[key] == nil then
        return nil
    end
    config[key] = value
    return value
end

function api.get(key)
    if key == "paused" then
        return api.paused
    end
    return config[key]
end

function api.paths()
    local paths = {}
    for path in pairs(storage.sessionFiles) do
        paths[#paths + 1] = path
    end
    table.sort(paths)
    return paths
end

function api.folder()
    return storage.folder
end

-- ---------------------------------------------------------------- boot

if config.autoStart then
    buildUi()
    api.start()
    pcall(print, string.format(
        "[WurstSaveLogger] logging to %s (getgenv().WurstSaveLogger for flush/snapshot/stop)",
        tostring(storage.folder or "console only")
    ))
end

ENV.WurstSaveLogger = api
return api
