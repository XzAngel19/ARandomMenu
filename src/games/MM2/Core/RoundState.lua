-- Follows the round: lobby or map, the game's round events and its clock.
-- `round` is shared with Roles; both files write to it.
-- Built by base.lua.
local Module = {
    Name = "RoundState",
    Initialized = false,
}

local function buildPart(deps: any): any
local round: any = deps.round
local gameplayRemotes: any = deps.gameplayRemotes
local mapCache: any = deps.mapCache
local findMM2Map: any = deps.findMM2Map
local isLobbyName: any = deps.isLobbyName
local isLobbyModel: any = deps.isLobbyModel
local invalidateRoleCaches: any = deps.invalidateRoleCaches
local rebuildRoleIndex: any = deps.rebuildRoleIndex
local hasValidRoundRoleData: any = deps.hasValidRoundRoleData
local requestRoleRefresh: any = deps.requestRoleRefresh
local roundRolesKnown: any = deps.roundRolesKnown

local primeRoundState: () -> ()
local setRoundPhase: (string, string) -> ()
local lastPhase: string = "unknown"

if gameplayRemotes then
    local playerDataChanged = gameplayRemotes:FindFirstChild("PlayerDataChanged")
    if playerDataChanged and playerDataChanged:IsA("RemoteEvent") then
        featureConnections.MM2PlayerDataChanged = playerDataChanged.OnClientEvent:Connect(function(newData)
            if type(newData) == "table" and hasValidRoundRoleData(newData) then
                round.active = true
                mapCache.at = -math.huge
                round.data = newData
                round.refreshedAt = os.clock()
                invalidateRoleCaches()
                if rebuildRoleIndex then
                    rebuildRoleIndex()
                end
                if setRoundPhase and findMM2Map() then
                    lastPhase = "map"
                    setRoundPhase("map", "PlayerDataChanged")
                end
            elseif type(newData) ~= "table"
                or next(newData) == nil
                or round.active == false then
                round.data = {}
                invalidateRoleCaches()
                if rebuildRoleIndex then
                    rebuildRoleIndex()
                end
            else
                for key: any, value: any in pairs(newData) do
                    round.data[key] = value
                end
                round.refreshedAt = os.clock()
                invalidateRoleCaches()
                if rebuildRoleIndex then
                    rebuildRoleIndex()
                end
            end
        end)
    end

    local roleSelect = gameplayRemotes:FindFirstChild("RoleSelect")
    if roleSelect and roleSelect:IsA("RemoteEvent") then
        featureConnections.MM2RoleSelect = roleSelect.OnClientEvent:Connect(function(localRole: any)
            round.active = true
            mapCache.at = -math.huge
            round.data = {}
            if type(localRole) == "string"
                and (localRole == "Murderer"
                    or localRole == "Sheriff"
                    or localRole == "Hero"
                    or localRole == "Innocent") then
                round.data[LocalPlayer.Name] = {
                    Name = LocalPlayer.Name,
                    UserId = LocalPlayer.UserId,
                    Role = localRole,
                }
            end
            invalidateRoleCaches()
            if rebuildRoleIndex then
                rebuildRoleIndex()
            end
            if primeRoundState then
                primeRoundState()
            end
            if setRoundPhase then
                lastPhase = "map"
                setRoundPhase("map", "RoleSelect")
            end
        end)
    end

    for _, remoteName: string in ipairs({"ShowRoleSelect", "ShowRoleSelectNew"}) do
        local showRole = gameplayRemotes:FindFirstChild(remoteName)
        if showRole and showRole:IsA("RemoteEvent") then
            featureConnections["MM2" .. remoteName] = showRole.OnClientEvent:Connect(function()
                round.active = true
                mapCache.at = -math.huge
                invalidateRoleCaches()
                if primeRoundState then
                    primeRoundState()
                end
                if setRoundPhase then
                    lastPhase = "map"
                    setRoundPhase("map", remoteName)
                end
            end)
        end
    end
end

local timerRemotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
local timerGameplay = timerRemotes and timerRemotes:FindFirstChild("Gameplay")
local timerRoundStart = timerGameplay and timerGameplay:FindFirstChild("RoundStart")
local timerRoundEnd = timerGameplay and timerGameplay:FindFirstChild("RoundEndFade")
local sessionRoundActive = false

if timerRoundStart and timerRoundStart:IsA("RemoteEvent") then
    featureConnections.MM2TimerTrackerStart = timerRoundStart.OnClientEvent:Connect(
        function(duration, startPlayerData)
            duration = tonumber(duration)
            if not duration or duration <= 0 then
                round.data = {}
                sessionRoundActive = false
            elseif type(startPlayerData) == "table"
                and hasValidRoundRoleData(startPlayerData) then
                round.data = startPlayerData
            end
            invalidateRoleCaches()
            round.active = duration ~= nil and duration > 0
            round.generation += 1
            if duration and duration > 0 then
                mapCache.at = -math.huge
                primeRoundState()
                lastPhase = "map"
                setRoundPhase("map", "RoundStart")
            end
            if duration and duration > 0
                and not sessionRoundActive
                and state.sessionInfo
                and state.sessionInfo.addRound then
                sessionRoundActive = true
                state.sessionInfo.addRound()
            end
        end
    )
end
if timerRoundEnd and timerRoundEnd:IsA("RemoteEvent") then
    featureConnections.MM2TimerTrackerEnd = timerRoundEnd.OnClientEvent:Connect(function()
        sessionRoundActive = false
        round.active = false
        invalidateRoleCaches()
        round.generation += 1
        round.data = {}
        setRoundPhase("lobby", "RoundEndFade")
    end)
end

local roundPhase: string = "unknown"
local roundPhaseListeners: {(string, string) -> ()} = {}

local function emitRoundPhase(phase: string, reason: string): ()
    for _, listener: (string, string) -> () in ipairs(roundPhaseListeners) do
        pcall(listener, phase, reason)
    end
end

setRoundPhase = function(phase: string, reason: string): ()
    if roundPhase == phase then
        return
    end
    roundPhase = phase
    emitRoundPhase(phase, reason)
end

local function onRoundPhase(listener: (string, string) -> ()): () -> ()
    table.insert(roundPhaseListeners, listener)
    task.defer(function(): ()
        if table.find(roundPhaseListeners, listener) then
            pcall(listener, roundPhase, "subscribe")
        end
    end)
    return function(): ()
        local index: number? = table.find(roundPhaseListeners, listener)
        if index then
            table.remove(roundPhaseListeners, index)
        end
    end
end

-- v139: the round-phase check runs 10 times a second for the whole session, so
-- the lobby model and its reference part are cached. Before this, every tick
-- walked workspace:GetChildren() (hundreds of objects) and did a recursive
-- FindFirstChild("VotePads", true) inside the lobby model.
local lobbyCache: {model: Instance?, at: number} = {model = nil, at = -math.huge}
local LOBBY_CACHE_SECONDS: number = 0.75

local function findLobbyModelUncached(): Instance?
    for _, object: Instance in ipairs(workspace:GetChildren()) do
        if isLobbyName(object.Name) or isLobbyModel(object) then
            return object
        end
    end
    return nil
end

local function findLobbyModel(): Instance?
    local cached: Instance? = lobbyCache.model
    if cached and cached.Parent then
        return cached
    end
    local now: number = os.clock()
    if now - lobbyCache.at < LOBBY_CACHE_SECONDS then
        return nil
    end
    lobbyCache.at = now
    lobbyCache.model = findLobbyModelUncached()
    return lobbyCache.model
end

local lobbyRefCache: {model: Instance?, part: BasePart?, at: number} =
    {model = nil, part = nil, at = -math.huge}

local function lobbyReferencePart(lobby: Instance): BasePart?
    local now: number = os.clock()
    if lobbyRefCache.model == lobby and lobbyRefCache.part
        and lobbyRefCache.part.Parent then
        return lobbyRefCache.part
    end
    if lobbyRefCache.model == lobby and now - lobbyRefCache.at < 1 then
        return lobbyRefCache.part
    end
    lobbyRefCache.at = now
    lobbyRefCache.model = lobby
    local votePads: Instance? = lobby:FindFirstChild("VotePads", true)
    local refPart: BasePart? = nil
    if votePads then
        refPart = votePads:FindFirstChildWhichIsA("BasePart", true)
    end
    if not refPart then
        local spawns: Instance? = lobby:FindFirstChild("Spawns", true)
        if spawns then
            refPart = spawns:FindFirstChildWhichIsA("BasePart", true)
        end
    end
    if not refPart then
        refPart = lobby:FindFirstChildWhichIsA("BasePart", true)
    end
    lobbyRefCache.part = refPart
    return refPart
end

local function isRootNearLobby(root: BasePart, lobby: Instance): boolean
    local refPart: BasePart? = lobbyReferencePart(lobby)
    return refPart ~= nil and (root.Position - refPart.Position).Magnitude <= 350
end

local function detectRoundPhase(): string
    local character: Model? = LocalPlayer.Character
    if not character then
        return "lobby"
    end
    local root: BasePart? = character:FindFirstChild("HumanoidRootPart") :: BasePart?
    if not root then
        return "lobby"
    end

    local lobby: Instance? = findLobbyModel()
    if lobby and (root:IsDescendantOf(lobby) or isRootNearLobby(root, lobby)) then
        return "lobby"
    end
    if findMM2Map() then
        return "map"
    end

    return roundPhase == "map" and "map" or "lobby"
end

primeRoundState = function(): ()
    round.generation += 1
    local generation: number = round.generation
    requestRoleRefresh(true)
    task.spawn(function(): ()
        for _, delay: number in ipairs({0.05, 0.15, 0.3, 0.5, 0.8, 1.2, 2.0, 3.0}) do
            task.wait(delay)
            if generation ~= round.generation or roundRolesKnown() then
                break
            end
            requestRoleRefresh(true)
        end
    end)
end

local phaseElapsed: number = 0
lastPhase = detectRoundPhase()
if lastPhase == "map" then
    round.active = true
    primeRoundState()
end
featureConnections.MM2RoundPhase = TaskManager:Connect(function(deltaTime: number): ()
    phaseElapsed += deltaTime
    -- v139: 10 Hz instead of 20. The phase only changes between lobby and map,
    -- and 100 ms of extra latency on a round transition is invisible.
    if phaseElapsed < 0.1 then
        return
    end
    phaseElapsed = 0
    local phase: string = detectRoundPhase()
    if phase == lastPhase then
        return
    end
    lastPhase = phase
    if phase == "map" then
        if not hasValidRoundRoleData(round.data) then
            round.data = {}
        end
        round.active = true
        invalidateRoleCaches()
        primeRoundState("map")
        setRoundPhase("map", "teleport")
    else
        round.data = {}
        round.active = false
        invalidateRoleCaches()
        round.generation += 1
        setRoundPhase("lobby", "teleport")
    end
end, nil, "MM2 round phase")
setRoundPhase(lastPhase, "boot")

local roundTimerPartCache: {part: Instance?, at: number} =
    {part = nil, at = -math.huge}

local function findRoundTimerPart(): Instance?
    local cached: Instance? = roundTimerPartCache.part
    if cached and cached.Parent then
        return cached
    end
    if os.clock() - roundTimerPartCache.at < 1 then
        return cached
    end
    roundTimerPartCache.at = os.clock()
    local found: Instance? = workspace:FindFirstChild("RoundTimerPart")
    roundTimerPartCache.part = found
    return found
end

local function readRoundTimerPartSeconds(): number?
    local part: Instance? = findRoundTimerPart()
    if not part then
        return nil
    end
    local remaining: number? = tonumber(part:GetAttribute("Time") :: any)
    if not remaining or remaining <= 0 or remaining > 600 then
        return nil
    end
    return remaining
end

local hudTimerCache: {frame: Instance?, label: Instance?, at: number} =
    {frame = nil, label = nil, at = -math.huge}

local function findHudTimerLabel(): Instance?
    local cached: Instance? = hudTimerCache.label
    if cached and cached.Parent then
        return cached
    end
    if os.clock() - hudTimerCache.at < 1 then
        return cached
    end
    hudTimerCache.at = os.clock()
    local playerGui: PlayerGui? = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local mainGui: Instance? = playerGui and playerGui:FindFirstChild("MainGUI")
    local gameFrame: Instance? = mainGui and mainGui:FindFirstChild("Game")
    local frame: Instance? = gameFrame and gameFrame:FindFirstChild("Timer")

    if not frame then
        frame = mainGui and mainGui:FindFirstChild("Timer", true)
    end
    hudTimerCache.frame = (frame and frame:IsA("GuiObject")) and frame or nil

    local label: Instance? = frame
        and (frame:FindFirstChild("XPText")
            or frame:FindFirstChild("Timer")
            or frame:FindFirstChildWhichIsA("TextLabel", true))
    hudTimerCache.label = (label and label:IsA("TextLabel")) and label or nil
    return hudTimerCache.label
end

local function parseHudTimerSeconds(text: string?): number?
    if type(text) ~= "string" or text == "" then
        return nil
    end
    local minutes: string?, seconds: string? = text:match("^%s*(%d+):(%d%d)s?%s*$")
    if minutes and seconds then
        return tonumber(minutes) * 60 + tonumber(seconds)
    end
    local whole: string? = text:match("^%s*(%d%d?)s?%s*$")
    if whole then
        return tonumber(whole)
    end
    return nil
end

local function isHudTimerVisible(label: Instance): boolean

    local ancestor: Instance? = label
    while ancestor do
        if ancestor:IsA("GuiObject") and ancestor.Visible == false then
            return false
        end
        ancestor = ancestor.Parent
    end
    return true
end

local function readHudTimerSeconds(): number?
    local label: Instance? = findHudTimerLabel()
    if not label then
        return nil
    end
    if not isHudTimerVisible(label) then
        return nil
    end
    local remaining: number? = parseHudTimerSeconds((label :: any).Text)
    if not remaining or remaining <= 0 or remaining > 600 then
        return nil
    end
    return remaining
end

local lastAttributeRemaining: number? = nil
local lastAttributeChangeAt: number = -math.huge
local clockElapsed: number = 0
featureConnections.MM2RoundClock = TaskManager:Connect(function(deltaTime: number): ()
    clockElapsed += deltaTime
    if clockElapsed < 0.25 then
        return
    end
    clockElapsed = 0
    local remaining: number? = readRoundTimerPartSeconds()
        or readHudTimerSeconds()
    if not remaining or roundPhase == "lobby" then

        lastAttributeRemaining = nil
        return
    end

    if lastAttributeRemaining == nil
        or math.abs(remaining - lastAttributeRemaining) > 0.01 then
        lastAttributeChangeAt = os.clock()
    end
    lastAttributeRemaining = remaining
    if os.clock() - lastAttributeChangeAt > 3 then
        return
    end
    if round.active == nil then
        round.active = true
    end
end, nil, "MM2 round clock")

requestRoleRefresh(true)

local function stop(): ()
    for _, connectionName: string in ipairs({
        "MM2PlayerDataChanged",
        "MM2RoleSelect",
        "MM2ShowRoleSelect",
        "MM2ShowRoleSelectNew",
        "MM2TimerTrackerStart",
        "MM2TimerTrackerEnd",
        "MM2RoundPhase",
        "MM2RoundClock",
    }) do
        disconnectFeatureConnection(connectionName)
    end
    table.clear(roundPhaseListeners)
end

return {
    onRoundPhase = onRoundPhase,
    getRoundPhase = function(): string
        return roundPhase
    end,
    stop = stop,
}
end

function Module.init(_runtime: any): any
    state.mm2Parts = state.mm2Parts or {}
    state.mm2Parts.RoundState = buildPart
    Module.Initialized = true
    return Module
end

function Module.destroy(): ()
    if state.mm2Parts then
        state.mm2Parts.RoundState = nil
    end
    Module.Initialized = false
end

return Module
