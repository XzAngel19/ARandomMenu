-- Finds the loaded map, the lobby model and the dropped gun, with short caches.
-- Built by base.lua.
local Module = {
    Name = "MapFinder",
    Initialized = false,
}

local function buildPart(): any
local MM2_MAP_COIN_CONTAINERS: {string} = {
    "CoinContainer",
    "CoinAreas",
    "Coins",
}

local LOBBY_MODEL_NAMES: {string} = {
    "Lobby",
    "MainLobby",
    "RegularLobby",
}

local function isLobbyName(name: string): boolean
    for _, candidate: string in ipairs(LOBBY_MODEL_NAMES) do
        if name == candidate then
            return true
        end
    end
    return string.find(string.lower(tostring(name)), "lobby", 1, true) ~= nil
end

local function isLobbyModel(object: Instance): boolean
    if isLobbyName(object.Name) then
        return true
    end
    if object:FindFirstChild("VotePad1")
        or object:FindFirstChild("VotePads")
        or object:FindFirstChild("VoteIcons") then
        return true
    end
    return false
end

local function isMM2MapModel(object: Instance): boolean
    if not object:IsA("Model") or isLobbyModel(object) then
        return false
    end
    for _, containerName: string in ipairs(MM2_MAP_COIN_CONTAINERS) do
        if object:FindFirstChild(containerName) then
            return true
        end
    end
    if object:FindFirstChild("GunDrop") then
        return true
    end
    return false
end

local mm2MapCache: {map: Instance?, at: number} = {map = nil, at = -math.huge}

local function findMM2MapUncached(): Instance?
    for _, object: Instance in ipairs(workspace:GetChildren()) do
        if isMM2MapModel(object) then
            return object
        end
    end

    for _, object: Instance in ipairs(workspace:GetChildren()) do
        if object:IsA("Model")
            and not isLobbyModel(object)
            and object:FindFirstChild("Spawns") then
            return object
        end
    end
    return nil
end

local function findMM2Map(): Instance?
    local cached: Instance? = mm2MapCache.map
    if cached and cached.Parent == workspace and isMM2MapModel(cached) then
        return cached
    end
    if os.clock() - mm2MapCache.at < 0.25 then
        return (cached and cached.Parent == workspace) and cached or nil
    end
    mm2MapCache.at = os.clock()
    mm2MapCache.map = findMM2MapUncached()
    return mm2MapCache.map
end

local droppedGunCache: {gun: (Model | BasePart)?, at: number} =
    {gun = nil, at = -math.huge}
local lastGunSweepAt: number = -math.huge

local function isLooseGun(object: Instance): boolean
    if not object:IsA("Tool") then
        return false
    end
    if object.Name ~= "Gun" and not CollectionService:HasTag(object, "Weapon_Gun") then
        return false
    end

    return object:IsDescendantOf(workspace)
        and not object:FindFirstAncestorOfClass("Backpack")
        and (object.Parent == workspace or object.Parent == findMM2Map()
            or object.Parent ~= nil and not object.Parent:FindFirstChildOfClass("Humanoid"))
end

local function resolveGunPart(object: Instance): (Model | BasePart)?
    if object:IsA("Model") or object:IsA("BasePart") then
        return object :: any
    end
    local handle: Instance? = object:FindFirstChild("Handle")
        or object:FindFirstChildWhichIsA("BasePart")
    return (handle and handle:IsA("BasePart")) and handle or nil
end

local function findDroppedGunUncached(): (Model | BasePart)?
    local map: Instance? = findMM2Map()
    local candidate: Instance? = map and map:FindFirstChild("GunDrop")
    if not candidate then
        candidate = workspace:FindFirstChild("GunDrop")
    end
    if candidate and (candidate:IsA("Model") or candidate:IsA("BasePart")) then
        return candidate :: any
    end

    for _, taggedDrop: Instance in ipairs(CollectionService:GetTagged("GunDrop")) do
        if taggedDrop:IsDescendantOf(workspace)
            and (taggedDrop:IsA("Model") or taggedDrop:IsA("BasePart")) then
            return taggedDrop :: any
        end
    end

    for _, object: Instance in ipairs(workspace:GetChildren()) do
        if object:IsA("Model") or object:IsA("Folder") then
            local childDrop: Instance? = object:FindFirstChild("GunDrop")
            if childDrop and (childDrop:IsA("Model") or childDrop:IsA("BasePart")) then
                return childDrop :: any
            end
        end
    end

    for _, object: Instance in ipairs(CollectionService:GetTagged("Weapon_Gun")) do
        if isLooseGun(object) then
            local part: (Model | BasePart)? = resolveGunPart(object)
            if part then
                return part
            end
        end
    end

    for _, object: Instance in ipairs(workspace:GetChildren()) do
        if isLooseGun(object) then
            local part: (Model | BasePart)? = resolveGunPart(object)
            if part then
                return part
            end
        end
    end

    if os.clock() - lastGunSweepAt < 1.5 then
        return nil
    end
    lastGunSweepAt = os.clock()
    local deepCandidate: Instance? = (map and map:FindFirstChild("GunDrop", true))
        or workspace:FindFirstChild("GunDrop", true)
    if deepCandidate
        and (deepCandidate:IsA("Model") or deepCandidate:IsA("BasePart")) then
        return deepCandidate :: any
    end
    return nil
end

local function findDroppedGun(): (Model | BasePart)?
    local cached: (Model | BasePart)? = droppedGunCache.gun
    if cached and cached.Parent and cached:IsDescendantOf(workspace) then
        return cached
    end
    -- Negative results are only held for ~3 frames. The old 0.4 s
    -- cache meant a gun dropped just after a scan stayed invisible
    -- to Auto Get Gun for almost half a second; the cheap checks
    -- (direct GunDrop child, Weapon_Gun tags, workspace children)
    -- run first every call and the expensive descendant sweep keeps
    -- its own 3 s gate below.
    if os.clock() - droppedGunCache.at < 0.05 then
        return nil
    end
    droppedGunCache.at = os.clock()
    droppedGunCache.gun = findDroppedGunUncached()
    return droppedGunCache.gun
end

-- A part inside the lobby and one inside a map, to measure how far away the
-- player is. Shared by AutoFarm and AutoWin.
local function findLobbyReferencePart(): BasePart?
    local okChildren: boolean, children: any = pcall(function(): any
        return workspace:GetChildren()
    end)
    if not okChildren or type(children) ~= "table" then
        return nil
    end
    for _, child: Instance in ipairs(children) do
        local lowerName: string = string.lower(tostring(child.Name))
        local isLobby: boolean = string.find(lowerName, "lobby", 1, true) ~= nil
            or child:FindFirstChild("VotePads", true) ~= nil
            or child:FindFirstChild("VotePad1", true) ~= nil
            or child:FindFirstChild("VoteIcons", true) ~= nil
        if isLobby then
            local votePads: Instance? = child:FindFirstChild("VotePads", true)
            if votePads then
                local padPart: BasePart? = votePads:FindFirstChildWhichIsA("BasePart", true)
                if padPart then
                    return padPart
                end
            end
            local spawns: Instance? = child:FindFirstChild("Spawns", true)
            if spawns then
                local spawnPart: BasePart? = spawns:FindFirstChildWhichIsA("BasePart", true)
                if spawnPart then
                    return spawnPart
                end
            end
            local anyPart: BasePart? = child:FindFirstChildWhichIsA("BasePart", true)
            if anyPart then
                return anyPart
            end
        end
    end
    return nil
end

local function mapReferencePart(map: Instance): BasePart?
    for _, name: string in ipairs({"Spawns", "CoinContainer"}) do
        local container: Instance? = map:FindFirstChild(name)
        local part: BasePart? = container and container:FindFirstChildWhichIsA("BasePart", true) or nil
        if part then
            return part
        end
    end
    return map:FindFirstChildWhichIsA("BasePart", true)
end

return {
    isLobbyName = isLobbyName,
    isLobbyModel = isLobbyModel,
    mapCache = mm2MapCache,
    findMM2Map = findMM2Map,
    findDroppedGun = findDroppedGun,
    findLobbyReferencePart = findLobbyReferencePart,
    mapReferencePart = mapReferencePart,
}
end

function Module.init(_runtime: any): any
    state.mm2Parts = state.mm2Parts or {}
    state.mm2Parts.MapFinder = buildPart
    Module.Initialized = true
    return Module
end

function Module.destroy(): ()
    if state.mm2Parts then
        state.mm2Parts.MapFinder = nil
    end
    Module.Initialized = false
end

return Module
