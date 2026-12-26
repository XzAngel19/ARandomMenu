-- MM2 entry point. Builds the parts in Core/, publishes them as state.mm2Core
-- for the cards, and takes them down again. The manifest loads Core/ first.
local Module = {
    Name = "MM2",
    Events = {} :: {[string]: any},
    Initialized = false,
    Menu = nil :: any,
    Runtime = nil :: any,
}

local moduleCleanup: () -> () = function(): () end

local function buildMM2Features()
local parts: any = state.mm2Parts or {}
local stops: {() -> ()} = {}
local function build(name: string, deps: any?): any
    assert(type(parts[name]) == "function", "MM2 core part missing: " .. name)
    local part: any = parts[name](deps)
    if part.stop then
        table.insert(stops, part.stop)
    end
    return part
end
-- Set before the first part exists, so a build that fails halfway still takes
-- down the parts that did start. Last built stops first.
moduleCleanup = function(): ()
    for index: number = #stops, 1, -1 do
        local ok: boolean, failure: any = pcall(stops[index])
        if not ok then
            warn("MM2 cleanup: " .. tostring(failure))
        end
    end
    table.clear(stops)
    state.mm2Core = nil
end

local gameplayRemotes: Instance? = nil
local roleRemote: RemoteFunction? = nil
-- What the round looks like right now. Roles and RoundState both write here.
local round: any = {
    data = {},
    active = nil,
    generation = 0,
    refreshedAt = -math.huge,
}

pcall(function()
    local replicatedStorage: ReplicatedStorage =
        game:GetService("ReplicatedStorage")
    local remotes: Instance? = replicatedStorage:WaitForChild("Remotes", 5)
    local gameplay: Instance? = remotes and remotes:WaitForChild("Gameplay", 5)
    if not gameplay then
        return
    end
    gameplayRemotes = gameplay
    local getCurrentPlayerData: Instance? = gameplay:FindFirstChild(
        "GetCurrentPlayerData"
    )
    if getCurrentPlayerData and getCurrentPlayerData:IsA("RemoteFunction") then

        roleRemote = getCurrentPlayerData
    end
end)

local mm2Settings = {
    shootMode = "Manual",
    shootWallCheck = true,
    shootRaw = false,
    -- v139.2: two of ten confirmed shots in the last saved session ended on
    -- another player's HumanoidRootPart because the server ray kept going past
    -- the murderer. Shooting an innocent costs the sheriff the gun, so the
    -- shot is moved to a body part whose line is clear -- or skipped.
    silentAim = false,
    shootKey = Enum.KeyCode.Unknown,
    shootTarget = "",
    showMissCooldown = false,
    predictionRtt = 0.08,
    silentSweep = 0.5,

    -- Through (trajectory-piercing segment from behind captured position
    -- through predicted endpoint) is the single unified Silent AIM model.
    silentSpawn = "Through",
    getGunKey = Enum.KeyCode.Unknown,
    instantRoleNotify = false,

    innocentColor = Color3.fromRGB(0, 255, 8),
    deadColor = Color3.fromRGB(170, 170, 180),
    murdererColor = Color3.fromRGB(255, 0, 4),
    sheriffColor = Color3.fromRGB(0, 153, 255),
    heroColor = Color3.fromRGB(255, 196, 0),
    blurtDelay = 1.5,
    blurtRepeat = false,
    blurtFake = false,
    coinColor = Color3.fromRGB(230, 220, 65),
    coinTransparency = 0.35,
    trapColor = Color3.fromRGB(145, 25, 25),
    trapTransparency = 0.7,

    gunColor = Color3.fromRGB(255, 215, 0),
    gunTransparency = 0.55,
}

local function isProtectedTarget(player: Player?): boolean
    local runtime: any = Module.Runtime
    local targets: any = runtime and runtime.Services and runtime.Services.protectedTargets
    return targets ~= nil and targets.isProtected(player) == true
end

local markers: any = build("Markers")
local weapons: any = build("WeaponInfo")
local isWeaponPathClear: any = weapons.isWeaponPathClear
local describeRayHit: any = weapons.describeRayHit
local getPlayerWeapon: any = weapons.getPlayerWeapon
local isPlayerAlive: any = weapons.isPlayerAlive

local roles: any = build("Roles", {
    round = round,
    roleRemote = roleRemote,
    getPlayerWeapon = getPlayerWeapon,
    isPlayerAlive = isPlayerAlive,
})
local getRoundRole: any = roles.getRoundRole
local getPlayerRole: any = roles.getPlayerRole
local getPlayerPerk: any = roles.getPlayerPerk
local hasActiveRoundRoles: any = roles.hasActiveRoundRoles
local hasMurdererCollisionGroup: any = roles.hasMurdererCollisionGroup
local findMurderer: any = roles.findMurderer
local findSheriff: any = roles.findSheriff

local mapFinder: any = build("MapFinder")

local mm2BridgeProvider: any = nil
local function unregisterMM2Roles(): ()
    if mm2BridgeProvider and type(state.unregisterRoleProvider) == "function" then
        state.unregisterRoleProvider(mm2BridgeProvider)
    end
    mm2BridgeProvider = nil
end

local function registerMM2Roles(): ()
    mm2BridgeProvider = {
        Name = "MM2",
        ReplacesTeams = true,
        DeadRoles = {"Dead"},
        Roles = {"Murderer", "Sheriff", "Hero", "Innocent", "Dead"},
        Colors = {
            Murderer = mm2Settings.murdererColor,
            Sheriff = mm2Settings.sheriffColor,
            Hero = mm2Settings.heroColor,
            Innocent = mm2Settings.innocentColor,
            Dead = mm2Settings.deadColor,
        },
        Get = function(player: Player): string?
            return getPlayerRole(player)
        end,
        GetPerk = function(player: Player): string?
            return getPlayerPerk(player)
        end,
        GetColor = function(roleName: string): Color3?
            if roleName == "Murderer" then return mm2Settings.murdererColor end
            if roleName == "Sheriff" then return mm2Settings.sheriffColor end
            if roleName == "Hero" then return mm2Settings.heroColor end
            if roleName == "Innocent" then return mm2Settings.innocentColor end
            if roleName == "Dead" then return mm2Settings.deadColor end
            return nil
        end,
        SetColor = function(roleName: string, colour: Color3): ()
            if roleName == "Murderer" then
                mm2Settings.murdererColor = colour
            elseif roleName == "Sheriff" then
                mm2Settings.sheriffColor = colour
            elseif roleName == "Hero" then
                mm2Settings.heroColor = colour
            elseif roleName == "Innocent" then
                mm2Settings.innocentColor = colour
            elseif roleName == "Dead" then
                mm2Settings.deadColor = colour
            end
        end,
    }
    registerRoleProvider(mm2BridgeProvider)
end

local roundState: any = build("RoundState", {
    round = round,
    gameplayRemotes = gameplayRemotes,
    mapCache = mapFinder.mapCache,
    findMM2Map = mapFinder.findMM2Map,
    isLobbyName = mapFinder.isLobbyName,
    isLobbyModel = mapFinder.isLobbyModel,
    invalidateRoleCaches = roles.invalidateRoleCaches,
    rebuildRoleIndex = roles.rebuildRoleIndex,
    hasValidRoundRoleData = roles.hasValidRoundRoleData,
    requestRoleRefresh = roles.requestRoleRefresh,
    roundRolesKnown = roles.roundRolesKnown,
})

local aimMath: any = build("AimMath", {mm2Settings = mm2Settings})
local predictionMath: any = aimMath.predictionMath

local calibration: any = build("Calibration", {
    mm2Settings = mm2Settings,
    isProtectedTarget = isProtectedTarget,
    getPlayerWeapon = getPlayerWeapon,
    isPlayerAlive = isPlayerAlive,
    getPlayerRole = getPlayerRole,
    findMurderer = findMurderer,
    predictionMath = predictionMath,
    readLatencyReadings = aimMath.readLatencyReadings,
})

local shotFeedback: any = build("ShotFeedback", {
    mm2Settings = mm2Settings,
    getPlayerRole = getPlayerRole,
})

local function mm2RoleProvider(player: Player): string?
    if round.active == false then
        return nil
    end
    return getPlayerRole(player)
end

local function mm2TargetProvider(): any
    if not hasActiveRoundRoles() then
        return nil
    end
    local localRole: string? = getPlayerRole(LocalPlayer)
    local target: Player? = nil
    local source: string = "MM2 role priority"
    if localRole == "Sheriff" or localRole == "Hero" then
        target = findMurderer()
        source = "Sheriff priority · Murderer"
    elseif localRole == "Murderer" then
        target = findSheriff()
        source = target and "Murderer priority · Sheriff/Hero" or "Murderer priority"
        if not target then
            for _, player: Player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer
                    and isPlayerAlive(player)
                    and not isProtectedTarget(player) then
                    target = player
                    break
                end
            end
        end
    else
        target = findMurderer()
        source = "Threat priority · Murderer"
    end
    if state.mm2ShotFeedback then
        local pending: any = state.mm2ShotFeedback.pending
            or state.mm2ShotFeedback.lastAccepted
        local pendingRole: string? = pending and pending.target
            and getPlayerRole(pending.target)
            or nil
        local preservesRolePriority: boolean = localRole ~= "Sheriff"
            and localRole ~= "Hero"
            or pendingRole == "Murderer"
        local selectedRole: string? = target and getPlayerRole(target) or nil
        if localRole == "Murderer"
            and (selectedRole == "Sheriff" or selectedRole == "Hero") then
            preservesRolePriority = pendingRole == "Sheriff" or pendingRole == "Hero"
        end
        if pending
            and pending.target
            and isPlayerAlive(pending.target)
            and preservesRolePriority then
            target = pending.target
            source = "Recent shot target"
        end
    end
    if not target then
        return nil
    end
    local role: string? = getPlayerRole(target)
    return {
        player = target,
        role = role,
        source = source,
        accent = role == "Murderer"
            and Theme.negative
            or ((role == "Sheriff" or role == "Hero")
                and Theme.accent
                or Theme.positive),
    }
end

state.gameRoleProvider = mm2RoleProvider
state.gameTargetProvider = mm2TargetProvider
table.insert(stops, function(): ()
    unregisterMM2Roles()
    if state.gameRoleProvider == mm2RoleProvider then
        state.gameRoleProvider = nil
    end
    if state.gameTargetProvider == mm2TargetProvider then
        state.gameTargetProvider = nil
    end
    state.isProtectedTarget = function(player: Player?): boolean
        return player == nil or player == LocalPlayer
    end
end)

-- WallCheck for the gun uses the SAME filter as the game's own WeaponService
-- (ClientServices.WeaponService): own character and every
-- "WeaponPassthrough"-tagged instance are excluded, and hits whose part is
-- fully transparent are skipped so the ray continues through them. The first
-- solid surface or other player blocks the shot. The target is excluded while
-- following the segment because the aim point is a future pose; seeing the
-- wall behind it is the point of the check.
local function validateGunShot(target: Player, character: Model, targetCharacter: Model,
    muzzle: Vector3, origin: Vector3, endpoint: Vector3, walls: boolean): (boolean, string?, any?, any?)
    if LocalPlayer.Character ~= character or not target or target == LocalPlayer
        or target.Character ~= targetCharacter or not isPlayerAlive(target)
        or isProtectedTarget(target) or getPlayerRole(target) ~= "Murderer" then
        return false,"Target changed or is not the murderer."
    end
    if round.active == false then return false,"The round is not active." end
    local roundRole = getRoundRole(target)
    if roundRole and roundRole ~= "Murderer" then return false,"Conflicting target role." end
    if not roundRole and not getPlayerWeapon(target,"Knife") and not hasMurdererCollisionGroup(targetCharacter) then
        return false,"No current murderer evidence."
    end
    local ownHumanoid = character:FindFirstChildOfClass("Humanoid")
    if not ownHumanoid or not predictionMath.finite(ownHumanoid.Health) or ownHumanoid.Health <= 0 then return false,"Your character is not alive." end
    if not predictionMath.finite(muzzle.Magnitude) or not predictionMath.finite(origin.Magnitude)
        or not predictionMath.finite(endpoint.Magnitude) or (endpoint-origin).Magnitude < 0.05
        or (endpoint-muzzle).Magnitude < 0.05 then return false,"Invalid shot geometry." end
    if walls then
        local options = {ignoreTarget = true}
        local clear, blocker = isWeaponPathClear(muzzle,endpoint,targetCharacter,nil,options)
        if not clear then
            return false,"A wall or another body blocks the shot.",blocker
        end
        -- Second pass with the conservative rule: a fully transparent part
        -- that still collides is an invisible barrier. The 2026-10-18 session
        -- confirmed nine shots and five of them stopped 24-56 studs short of
        -- the aim while this first pass was clear, so the skipped geometry is
        -- real to the server even though the client's visual filter ignores it.
        local solidClear, solidBlocker = isWeaponPathClear(muzzle,endpoint,targetCharacter,true,options)
        if not solidClear then
            return false,"An invisible wall blocks the shot.",solidBlocker
        end
        if (origin-muzzle).Magnitude > 0.05 then
            local originClear, originBlocker = isWeaponPathClear(origin,endpoint,targetCharacter,nil,options)
            if not originClear then
                return false,"A wall or another body blocks the shot.",originBlocker
            end
            local originSolid, originSolidBlocker = isWeaponPathClear(origin,endpoint,targetCharacter,true,options)
            if not originSolid then
                return false,"An invisible wall blocks the shot.",originSolidBlocker
            end
        end
    end
    -- Even a clear shot records the first thing the untouched ray meets: if it
    -- is a transparent solid short of the aim, the server may stop the bullet
    -- there while every client check passes.
    local occluder: any = nil
    if walls then
        -- Never let the diagnostic decide a shot: it is wrapped, so a failure
        -- here leaves the shot allowed and only loses the extra field.
        pcall(function(): ()
            local first: any = describeRayHit(muzzle, endpoint, targetCharacter)
            local reach: number = (endpoint - muzzle).Magnitude
            if first and not first.onTarget
                and predictionMath.finite(first.distance)
                and first.distance < reach - 0.5 then
                occluder = first
            end
        end)
    end
    return true,nil,nil,occluder
end

registerMM2Roles()

state.mm2Core = {
    mm2Settings = mm2Settings,

    GunEffects = markers.GunEffects,
    TrapEffects = markers.TrapEffects,
    CoinEffects = markers.CoinEffects,
    clearEffects = markers.clearEffects,
    createMM2Marker = markers.createMM2Marker,
    createMM2Cham = markers.createMM2Cham,

    mm2GameplayRemotes = gameplayRemotes,
    isRoundLifecycleActive = function(): boolean?
        return round.active
    end,
    onRoundRoles = roles.onRoundRoles,
    requestRoleRefresh = roles.requestRoleRefresh,
    onRoundPhase = roundState.onRoundPhase,
    getRoundPhase = roundState.getRoundPhase,

    getPlayerWeapon = getPlayerWeapon,
    isPlayerAlive = isPlayerAlive,
    watchOwnTools = weapons.watchOwnTools,
    getRoundRole = getRoundRole,
    getPlayerRole = getPlayerRole,
    hasActiveRoundRoles = hasActiveRoundRoles,
    findMurderer = findMurderer,
    findSheriff = findSheriff,
    isProtectedTarget = isProtectedTarget,

    findMM2Map = mapFinder.findMM2Map,
    findDroppedGun = mapFinder.findDroppedGun,
    findLobbyReferencePart = mapFinder.findLobbyReferencePart,
    mapReferencePart = mapFinder.mapReferencePart,

    isWeaponPathClear = isWeaponPathClear,
    -- v161: the untouched first hit of the muzzle line, so the aim can notice
    -- a ghost (transparent, non-colliding) body part on its own line.
    describeRayHit = describeRayHit,
    validateGunShot = validateGunShot,
    predictionMath = predictionMath,
    getEstimatedLatency = aimMath.getEstimatedLatency,
    getLatencyReadings = aimMath.readLatencyReadings,
    getGunOriginCFrame = aimMath.getGunOriginCFrame,
    trajectoryCalibration = calibration.trajectoryCalibration,

    getWeaponServiceModule = shotFeedback.getWeaponServiceModule,
    connectGunFiredSignal = shotFeedback.connectGunFiredSignal,
    disconnectGunFiredObserver = shotFeedback.disconnectGunFiredObserver,
}
end

function Module.init(runtime: any): any
    assert(type(runtime) == "table", "MM2 requires a Runtime table")
    assert(type(runtime.Menu) == "table", "MM2 requires Runtime.Menu")
    assert(runtime.TaskManager ~= nil, "MM2 requires Runtime.TaskManager")
    if Module.Initialized then
        return Module
    end

    Module.Menu = runtime.Menu
    Module.Runtime = runtime
    local success: boolean, buildError: any = pcall(buildMM2Features)
    if not success then
        moduleCleanup()
        error(buildError, 0)
    end
    Module.Events = featureConnections
    Module.Initialized = true
    return Module
end

function Module.destroy(): ()
    if not Module.Initialized then
        return
    end
    Module.Initialized = false
    moduleCleanup()
    Module.Events = {}
    Module.Menu = nil
    Module.Runtime = nil
end

return Module
