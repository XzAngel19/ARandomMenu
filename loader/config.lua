-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- The saved profile: load, queued save, backup, colour encoding.

return function(deps: any): any
local CONFIG_FOLDER: any = deps.CONFIG_FOLDER
local CONFIG_PROFILE_FOLDER: any = deps.CONFIG_PROFILE_FOLDER
local CONFIG_GAME_ID: any = deps.CONFIG_GAME_ID
local CONFIG_FILE: any = deps.CONFIG_FILE
local CONFIG_FILE_LUA: any = deps.CONFIG_FILE_LUA
local CONFIG_FILE_BAK: any = deps.CONFIG_FILE_BAK
local HttpService: any = deps.HttpService

local configData: any = {
    version = 1,
    states = {},
    values = {},
    ui = {},
}
local configSaveQueued = false
local configSaveClosed = false
local configWriteAllowed: any = nil

local function serializeLuaValue(value: any, depth: number): string
    local kind: string = typeof(value)
    if kind == "string" then
        return string.format("%q", value)
    elseif kind == "number" then
        if value ~= value or value == math.huge or value == -math.huge then
            return "0"
        end
        return string.format("%.14g", value)
    elseif kind == "boolean" then
        return value and "true" or "false"
    elseif kind == "table" and depth < 6 then
        local parts: {string} = {}
        local length: number = #value
        for index: number = 1, length do
            table.insert(parts, serializeLuaValue(value[index], depth + 1))
        end
        for key: any, entry: any in pairs(value) do
            local keyType: string = typeof(key)
            local keyText: string? = nil
            if keyType == "string" then
                keyText = "[" .. string.format("%q", key) .. "]"
            elseif keyType == "number" then
                if key % 1 ~= 0 or key < 1 or key > length then
                    keyText = "[" .. string.format("%.14g", key) .. "]"
                end
            elseif keyType == "boolean" then
                keyText = "[" .. tostring(key) .. "]"
            end
            if keyText then
                table.insert(
                    parts,
                    keyText .. " = " .. serializeLuaValue(entry, depth + 1)
                )
            end
        end
        if #parts == 0 then
            return "{}"
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    return "nil"
end

local function decodeLuaConfig(source: string): any
    local compiler: any = (getfenv() :: any).loadstring
    if type(compiler) ~= "function" or type(source) ~= "string" then
        return nil
    end
    local built: boolean, chunk: any = pcall(compiler, source, "@WurstConfig")
    if not built or type(chunk) ~= "function" then
        return nil
    end
    local ran: boolean, result: any = pcall(chunk)
    if not ran or type(result) ~= "table" then
        return nil
    end
    return result
end

local function applyLoadedConfig(loaded: any): boolean
    if type(loaded) ~= "table" then
        return false
    end
    configData.version = type(loaded.version) == "number" and loaded.version or 1
    configData.states = type(loaded.states) == "table" and loaded.states or {}
    configData.values = type(loaded.values) == "table" and loaded.values or {}
    configData.ui = type(loaded.ui) == "table" and loaded.ui or {}
    return true
end

local function loadConfig()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then
        return
    end

    local function readLuaConfig(path: string): any
        local existsOk: boolean, exists: any = pcall(isfile, path)
        if not existsOk or exists ~= true then
            return nil
        end
        local readOk: boolean, source: any = pcall(readfile, path)
        if not readOk or type(source) ~= "string" then
            return nil
        end
        return decodeLuaConfig(source)
    end

    local loaded: any = readLuaConfig(CONFIG_FILE_LUA)
    if not applyLoadedConfig(loaded) then
        loaded = readLuaConfig(CONFIG_FILE_BAK)
    end
    if not applyLoadedConfig(loaded) then
        pcall(function()
            if isfile(CONFIG_FILE) then
                local decoded: any = HttpService:JSONDecode(readfile(CONFIG_FILE))
                if applyLoadedConfig(decoded) then
                    loaded = decoded
                end
            end
        end)
    end

    configData.ui.windowPosition = nil
    configData.ui.windowSize = nil
end

local function saveConfigNow()
    if configSaveClosed or type(writefile) ~= "function"
        or (type(configWriteAllowed) == "function" and not configWriteAllowed()) then
        return
    end

    pcall(function()
        if type(isfolder) == "function"
            and type(makefolder) == "function"
            and not isfolder(CONFIG_FOLDER) then
            makefolder(CONFIG_FOLDER)
        end
        if type(isfolder) == "function"
            and type(makefolder) == "function"
            and not isfolder(CONFIG_PROFILE_FOLDER) then
            makefolder(CONFIG_PROFILE_FOLDER)
        end
        local payload: string = "-- Wurst config for game "
            .. CONFIG_GAME_ID
            .. " · modules, options, keybinds and UI.\n"
            .. "return {\n"
            .. "    version = "
            .. serializeLuaValue(configData.version, 0)
            .. ",\n"
            .. "    states = "
            .. serializeLuaValue(configData.states, 0)
            .. ",\n"
            .. "    values = "
            .. serializeLuaValue(configData.values, 0)
            .. ",\n"
            .. "    ui = "
            .. serializeLuaValue(configData.ui, 0)
            .. ",\n"
            .. "}\n"

        if type(isfile) == "function" and type(readfile) == "function" then
            local existsOk: boolean, exists: any = pcall(isfile, CONFIG_FILE_LUA)
            if existsOk and exists == true then
                local readOk: boolean, previous: any =
                    pcall(readfile, CONFIG_FILE_LUA)
                if readOk and type(previous) == "string" and #previous > 0 then
                    writefile(CONFIG_FILE_BAK, previous)
                end
            end
        end
        if type(configWriteAllowed) == "function" and not configWriteAllowed() then
            return
        end
        writefile(CONFIG_FILE_LUA, payload)
    end)
end

local configSaveGeneration: number = 0
local function queueConfigSave()
    if configSaveClosed or configSaveQueued then
        return
    end
    configSaveQueued = true
    local generation: number = configSaveGeneration + 1
    configSaveGeneration = generation
    task.delay(0.35, function()
        if configSaveGeneration ~= generation then
            return
        end
        configSaveQueued = false
        saveConfigNow()
    end)
end

local function flushConfigSave()
    configSaveGeneration += 1
    configSaveQueued = false
    saveConfigNow()
end

-- Retired runtimes must not write an old profile from a delayed task or their
-- still-registered BindToClose callback after a manual reinjection.
local function closeConfigSave()
    if configSaveClosed then
        return
    end
    flushConfigSave()
    configSaveClosed = true
end

pcall(function(): ()
    (game :: any):BindToClose(function(): ()
        saveConfigNow()
    end)
end)

local function colorFromConfig(value, fallback)
    if type(value) == "table" then
        return Color3.fromRGB(
            math.clamp(tonumber(value[1]) or 0, 0, 255),
            math.clamp(tonumber(value[2]) or 0, 0, 255),
            math.clamp(tonumber(value[3]) or 0, 0, 255)
        )
    end
    return fallback
end

local function colorToConfig(color)
    return {
        math.round(color.R * 255),
        math.round(color.G * 255),
        math.round(color.B * 255),
    }
end

local function sharedRuntimeGenv(): any
    local getGenv: any = (getfenv() :: any).getgenv
    if type(getGenv) == "function" then
        local ok: boolean, genv: any = pcall(getGenv)
        if ok and type(genv) == "table" then
            return genv
        end
    end
    return nil
end

-- The teleport part decides who owns the profile once a session token exists.
local function setConfigWriteGuard(guard: () -> boolean): ()
    configWriteAllowed = guard
end

return {
    configData = configData,
    loadConfig = loadConfig,
    saveConfigNow = saveConfigNow,
    queueConfigSave = queueConfigSave,
    flushConfigSave = flushConfigSave,
    closeConfigSave = closeConfigSave,
    colorFromConfig = colorFromConfig,
    colorToConfig = colorToConfig,
    sharedRuntimeGenv = sharedRuntimeGenv,
    setConfigWriteGuard = setConfigWriteGuard,
}
end
