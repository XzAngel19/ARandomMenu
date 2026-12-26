-- Reads the role of each player: round data, held weapon, collision group.
-- `round` is shared with RoundState; both files write to it.
-- Built by base.lua.
local Module = {
    Name = "Roles",
    Initialized = false,
}

local function buildPart(deps: any): any
local round: any = deps.round
local roleRemote: any = deps.roleRemote
local getPlayerWeapon: any = deps.getPlayerWeapon
local isPlayerAlive: any = deps.isPlayerAlive

local roleRefreshRunning: boolean = false

local function playerFromRoundKey(key: any, data: any): Player?
    if typeof(key) == "Instance" and key:IsA("Player") then
        return key
    end

    -- v192: the payload is normally keyed by name, but a numeric key is a
    -- UserId. Without this branch a UserId-keyed table produced no role for
    -- anybody, which is how the Fling roster ended up label-less.
    if type(key) == "number" then
        local resolved = Players:GetPlayerByUserId(key)
        if resolved then
            return resolved
        end
    end

    local player: Player? = nil
    local namedPlayer: Instance? = Players:FindFirstChild(tostring(key))
    if namedPlayer and namedPlayer:IsA("Player") then
        player = namedPlayer
    end

    if type(data) == "table" then
        if data.Name then
            local namedFromData: Instance? =
                Players:FindFirstChild(tostring(data.Name))

            if namedFromData and namedFromData:IsA("Player") then
                player = namedFromData :: Player
            end
        end
        if not player and data.UserId then
            local userId = tonumber(data.UserId)
            if userId then
                local success, resolvedPlayer = pcall(
                    Players.GetPlayerByUserId,
                    Players,
                    userId
                )
                player = success and resolvedPlayer or nil
            end
        end
    end

    return player
end

local function isRoundEntryDead(data: any): boolean
    if type(data) ~= "table" then
        return false
    end
    return data.Dead == true or data.Killed == true
end

local function getRoundRole(player: Player): string?
    for key: any, data: any in pairs(round.data) do
        if playerFromRoundKey(key, data) == player and type(data) == "table" then
            if isRoundEntryDead(data) then
                return "Dead"
            end
            local role: any = data.Role
            if role == "Murderer"
                or role == "Sheriff"
                or role == "Hero"
                or role == "Innocent" then
                return role
            end
        end
    end
    return nil
end

local roundRolesListeners: {(boolean) -> ()} = {}
local publishedRoundRolesActive: boolean = false
local function emitRoundRoles(active: boolean): ()
    publishedRoundRolesActive = active
    for _, listener: (boolean) -> () in ipairs(roundRolesListeners) do
        pcall(listener, active)
    end
end
local function onRoundRoles(listener: (boolean) -> ()): () -> ()
    table.insert(roundRolesListeners, listener)

    task.defer(function(): ()
        if table.find(roundRolesListeners, listener) then
            pcall(listener, publishedRoundRolesActive)
        end
    end)
    return function(): ()
        local index: number? = table.find(roundRolesListeners, listener)
        if index then
            table.remove(roundRolesListeners, index)
        end
    end
end

local invalidateRoleCaches: () -> ()
local rebuildRoleIndex: () -> ()

local function hasValidRoundRoleData(dataTable: any): boolean
    if type(dataTable) ~= "table" then
        return false
    end
    for _, entry: any in pairs(dataTable) do
        if type(entry) == "table" and entry.Dead ~= true then
            local role: any = entry.Role
            if role == "Murderer"
                or role == "Sheriff"
                or role == "Hero"
                or role == "Innocent" then
                return true
            end
        end
    end
    return false
end

local function requestRoleRefresh(force: boolean?): ()
    if not roleRemote
        or (not force and roleRefreshRunning)
        or (not force and os.clock() - round.refreshedAt < 0.8) then
        return
    end

    roleRefreshRunning = true
    local generation: number = round.generation
    task.spawn(function(): ()
        local success: boolean, result: any = pcall(
            roleRemote.InvokeServer,
            roleRemote
        )
        roleRefreshRunning = false
        round.refreshedAt = os.clock()
        if success
            and generation == round.generation
            and type(result) == "table"
            and (round.active ~= false or hasValidRoundRoleData(result)) then
            if hasValidRoundRoleData(result) and round.active == nil then
                round.active = true
            end
            round.data = result
            invalidateRoleCaches()
            if rebuildRoleIndex then
                rebuildRoleIndex()
            end
        end
    end)
end

local roleIndex: {
    roles: {[Player]: string?},
    murderer: Player?,
    sheriff: Player?,
    rolesKnown: boolean,
    gunHolders: {[Player]: boolean}?,
} = {roles = {}, murderer = nil, sheriff = nil, rolesKnown = false, gunHolders = {}}
local roleIndexDirty: boolean = true
local roleIndexAt: number = -math.huge
local roleIndexRefreshQueued: boolean = false
local roleWatchers: {[Player]: {RBXScriptConnection}} = {}

function invalidateRoleCaches(): ()
    roleIndexDirty = true

    if type(state.clearRoleMemo) == "function" then
        state.clearRoleMemo()
    end

    if roleIndexRefreshQueued then
        return
    end
    roleIndexRefreshQueued = true
    task.defer(function(): ()
        roleIndexRefreshQueued = false
        if roleIndexDirty and rebuildRoleIndex then
            rebuildRoleIndex()
        end
    end)
end

local function hasMurdererCollisionGroup(character: Model?): boolean
    if not character then
        return false
    end
    for _, child: Instance in ipairs(character:GetChildren()) do
        if child:IsA("BasePart") and child.CollisionGroup == "Murderer" then
            return true
        end
    end
    return false
end

local function buildRoundRoleMap(): {[Player]: string}
    local map: {[Player]: string} = {}
    for key: any, data: any in pairs(round.data) do
        if type(data) == "table" then
            local player: Player? = playerFromRoundKey(key, data)
            if player then
                if isRoundEntryDead(data) then
                    map[player] = "Dead"
                else
                    local role: any = data.Role
                    if role == "Murderer"
                        or role == "Sheriff"
                        or role == "Hero"
                        or role == "Innocent" then
                        map[player] = role
                    end
                end
            end
        end
    end
    return map
end

rebuildRoleIndex = function(): ()
    roleIndexDirty = false
    roleIndexAt = os.clock()

    local roles: {[Player]: string?} = {}
    local roundRoleByPlayer: {[Player]: string} = buildRoundRoleMap()
    local murderer: Player? = nil
    local murdererHasKnife: boolean = false
    local sheriff: Player? = nil
    local sheriffHasGun: boolean = false
    local alive: {[Player]: boolean} = {}
    local special: {[Player]: string} = {}
    local gunHolders: {[Player]: boolean} = {}

    for _, player: Player in ipairs(Players:GetPlayers()) do
        local character: Model? = player.Character
        local humanoid: Humanoid? = character
            and character:FindFirstChildOfClass("Humanoid")
        local roundRole: string? = roundRoleByPlayer[player]
        local isAlive: boolean = humanoid ~= nil
            and humanoid.Health > 0
            and roundRole ~= "Dead"
        alive[player] = isAlive

        local hasGun: boolean = getPlayerWeapon(player, "Gun") ~= nil
        local hasKnife: boolean = not hasGun
            and getPlayerWeapon(player, "Knife") ~= nil
        local resolved: string? = nil

        -- Weapon possession is ground truth in MM2:
        -- 1) Anyone carrying the Gun is Sheriff or Hero (never Murderer).
        -- 2) Anyone carrying the Knife is Murderer.
        -- 3) Otherwise use server round data (ignoring dead entries), and
        --    only fall back to Murderer collision group when roundRole is
        --    absent so a Hero/Sheriff is never misidentified as Murderer.
        if hasGun then
            gunHolders[player] = true
            if roundRole == "Innocent"
                or roundRole == "Hero"
                or roundRole == "Dead" then
                resolved = "Hero"
            else
                resolved = "Sheriff"
            end
        elseif hasKnife then
            resolved = "Murderer"
        elseif roundRole == "Dead" then
            resolved = "Dead"
        elseif roundRole and roundRole ~= "Innocent" then
            resolved = roundRole
        elseif roundRole == nil and hasMurdererCollisionGroup(character) then
            resolved = "Murderer"
        end

        if resolved and resolved ~= "Dead" then
            special[player] = resolved

            if resolved == "Murderer" then
                local better: boolean = not murderer
                    or (isAlive and not alive[murderer])
                    or (isAlive == alive[murderer] and hasKnife and not murdererHasKnife)
                if better then
                    murderer = player
                    murdererHasKnife = hasKnife
                end
            elseif resolved == "Sheriff" or resolved == "Hero" then
                local better: boolean = not sheriff
                    or (isAlive and not alive[sheriff])
                    or (isAlive == alive[sheriff] and hasGun and not sheriffHasGun)
                if better then
                    sheriff = player
                    sheriffHasGun = hasGun
                end
            end
        end
    end

    local rolesKnown: boolean = next(special) ~= nil
    if round.active == false then
        rolesKnown = false
    end

    for _, player: Player in ipairs(Players:GetPlayers()) do
        local resolved: string? = special[player]
        if not resolved and rolesKnown then
            resolved = alive[player] and "Innocent" or "Dead"
        end
        roles[player] = resolved
    end

    local rolesChanged: boolean = roleIndex.rolesKnown ~= rolesKnown
        or roleIndex.murderer ~= murderer
        or roleIndex.sheriff ~= sheriff
    if not rolesChanged then
        for player: Player, role: string? in pairs(roles) do
            if roleIndex.roles[player] ~= role then
                rolesChanged = true
                break
            end
        end
    end
    if not rolesChanged then
        for player: Player in pairs(roleIndex.roles) do
            if roles[player] == nil and roleIndex.roles[player] ~= nil then
                rolesChanged = true
                break
            end
        end
    end

    roleIndex.roles = roles
    roleIndex.murderer = murderer
    roleIndex.sheriff = sheriff
    roleIndex.rolesKnown = rolesKnown

    -- A gun changing hands (sheriff died, someone picked it up) must
    -- re-sync the round data: the server knows the new Hero long before
    -- our cached copy does, and only a fresh remote read promotes the
    -- picker from "Innocent" and demotes the dead sheriff.
    local gunHoldersChanged: boolean = false
    do
        local previous: {[Player]: boolean} = roleIndex.gunHolders or {}
        for player in pairs(gunHolders) do
            if not previous[player] then
                gunHoldersChanged = true
            end
        end
        for player in pairs(previous) do
            if not gunHolders[player] then
                gunHoldersChanged = true
            end
        end
    end
    roleIndex.gunHolders = gunHolders
    if gunHoldersChanged and round.active ~= false then
        requestRoleRefresh()
    end

    if rolesChanged then

        if type(state.invalidateGameRoles) == "function" then
            state.invalidateGameRoles()
        elseif type(state.clearRoleMemo) == "function" then
            state.clearRoleMemo()
        end
        emitRoundRoles(rolesKnown)
    end

    if not rolesKnown and round.active ~= false then
        requestRoleRefresh()
    end
end

local function ensureRoleIndex(): ()

    if roleIndexDirty or os.clock() - roleIndexAt > 1 then
        rebuildRoleIndex()
    end
end

local function unwatchPlayer(player: Player): ()
    local connections: {RBXScriptConnection}? = roleWatchers[player]
    if not connections then
        return
    end
    roleWatchers[player] = nil
    for _, connection: RBXScriptConnection in ipairs(connections) do
        pcall(function(): ()
            connection:Disconnect()
        end)
    end
end

local function watchPlayer(player: Player): ()
    unwatchPlayer(player)
    local connections: {RBXScriptConnection} = {}
    local watchedTools: {[Tool]: boolean} = setmetatable({}, {__mode = "k"}) :: any

    local function watchTool(tool: Tool): ()
        if watchedTools[tool] then
            return
        end
        watchedTools[tool] = true

        table.insert(
            connections,
            tool.DescendantAdded:Connect(invalidateRoleCaches)
        )
        table.insert(
            connections,
            tool.DescendantRemoving:Connect(invalidateRoleCaches)
        )
    end

    local function watchContainer(container: Instance?): ()
        if not container then
            return
        end
        for _, child: Instance in ipairs(container:GetChildren()) do
            if child:IsA("Tool") then
                watchTool(child)
            end
        end
        table.insert(
            connections,
            container.ChildAdded:Connect(function(child: Instance): ()
                if child:IsA("Tool") then
                    watchTool(child)
                end
                invalidateRoleCaches()
            end)
        )
        table.insert(connections, container.ChildRemoved:Connect(invalidateRoleCaches))
    end

    local function watchCharacter(character: Model): ()
        invalidateRoleCaches()
        watchContainer(character)

        local function watchCollisionPart(part: BasePart): ()
            table.insert(
                connections,
                part:GetPropertyChangedSignal("CollisionGroup")
                    :Connect(invalidateRoleCaches)
            )
        end
        for _, child: Instance in ipairs(character:GetChildren()) do
            if child:IsA("BasePart") then
                watchCollisionPart(child)
            end
        end
        table.insert(
            connections,
            character.ChildAdded:Connect(function(child: Instance): ()
                if child:IsA("BasePart") then
                    watchCollisionPart(child)
                end
            end)
        )

        local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            table.insert(
                connections,
                humanoid.Died:Connect(invalidateRoleCaches)
            )
        end
    end

    table.insert(connections, player.CharacterAdded:Connect(watchCharacter))
    table.insert(connections, player.CharacterRemoving:Connect(invalidateRoleCaches))
    table.insert(
        connections,
        player.ChildAdded:Connect(function(child: Instance): ()
            if child:IsA("Backpack") then
                watchContainer(child)
                invalidateRoleCaches()
            end
        end)
    )
    watchContainer(player:FindFirstChildOfClass("Backpack"))
    if player.Character then
        watchCharacter(player.Character)
    end
    roleWatchers[player] = connections
end

for _, player: Player in ipairs(Players:GetPlayers()) do
    watchPlayer(player)
end
featureConnections.MM2RoleWatchAdded = Players.PlayerAdded:Connect(function(player: Player): ()
    watchPlayer(player)
    invalidateRoleCaches()
end)
featureConnections.MM2RoleWatchRemoving = Players.PlayerRemoving:Connect(function(player: Player): ()
    unwatchPlayer(player)
    invalidateRoleCaches()
end)
for _, weaponTag: string in ipairs({"Weapon_Knife", "Weapon_Gun"}) do
    featureConnections["MM2RoleTagAdded" .. weaponTag] = CollectionService
        :GetInstanceAddedSignal(weaponTag)
        :Connect(invalidateRoleCaches)
    featureConnections["MM2RoleTagRemoved" .. weaponTag] = CollectionService
        :GetInstanceRemovedSignal(weaponTag)
        :Connect(invalidateRoleCaches)
end

local function roundRolesKnown(): boolean
    ensureRoleIndex()
    return roleIndex.rolesKnown
end

local function getPlayerRole(player: Player): string?
    ensureRoleIndex()
    return roleIndex.roles[player]
end

local function findPlayerByRoundRole(role: string): Player?
    for key, data in pairs(round.data) do
        if type(data) == "table"
            and not isRoundEntryDead(data)
            and data.Role == role then
            local player: Player? = playerFromRoundKey(key, data)
            if player and isPlayerAlive(player) then
                if role == "Murderer" and getPlayerWeapon(player, "Gun") ~= nil then
                    continue
                end
                if (role == "Sheriff" or role == "Hero")
                    and getPlayerWeapon(player, "Knife") ~= nil then
                    continue
                end
                return player
            end
        end
    end
    return nil
end

local function hasActiveRoundRoles(): boolean
    return roundRolesKnown()
end

local function findMurderer(): Player?
    ensureRoleIndex()
    for _, player: Player in ipairs(Players:GetPlayers()) do
        if isPlayerAlive(player)
            and getPlayerWeapon(player, "Gun") == nil
            and getPlayerWeapon(player, "Knife") ~= nil then
            return player
        end
    end
    local candidate: Player? = roleIndex.murderer or findPlayerByRoundRole("Murderer")
    if candidate and getPlayerWeapon(candidate, "Gun") ~= nil then
        return nil
    end
    return candidate
end

local function findSheriff(): Player?
    ensureRoleIndex()
    for _, player: Player in ipairs(Players:GetPlayers()) do
        if isPlayerAlive(player)
            and getPlayerWeapon(player, "Knife") == nil
            and getPlayerWeapon(player, "Gun") ~= nil then
            return player
        end
    end
    local candidate: Player? = roleIndex.sheriff
        or findPlayerByRoundRole("Sheriff")
        or findPlayerByRoundRole("Hero")
    if candidate and getPlayerWeapon(candidate, "Knife") ~= nil then
        return nil
    end
    return candidate
end

local function getPlayerPerk(player: Player): string?
    local char: Model? = player.Character
    if char then
        local perkAttr: any = char:GetAttribute("Perk") or player:GetAttribute("Perk")
        if type(perkAttr) == "string" and perkAttr ~= "" then
            return perkAttr
        end
    end
    for key: any, data: any in pairs(round.data) do
        if playerFromRoundKey(key, data) == player and type(data) == "table" then
            local perk: any = data.Perk or data.EquippedPerk or data.perk
            if type(perk) == "string" and perk ~= "" then
                return perk
            end
        end
    end
    if char then
        if char:FindFirstChild("Trap") or (player:FindFirstChild("Backpack") and player.Backpack:FindFirstChild("Trap")) then
            return "Trap"
        end
        if char:FindFirstChild("FakeGun") or (player:FindFirstChild("Backpack") and player.Backpack:FindFirstChild("FakeGun")) then
            return "FakeGun"
        end
    end
    return nil
end

local function stop(): ()
    for player: Player, _ in pairs(roleWatchers) do
        unwatchPlayer(player)
    end
    table.clear(roleIndex.roles)
    for _, connectionName: string in ipairs({
        "MM2RoleWatchAdded",
        "MM2RoleWatchRemoving",
        "MM2RoleTagAddedWeapon_Knife",
        "MM2RoleTagRemovedWeapon_Knife",
        "MM2RoleTagAddedWeapon_Gun",
        "MM2RoleTagRemovedWeapon_Gun",
    }) do
        disconnectFeatureConnection(connectionName)
    end
    table.clear(roundRolesListeners)
end

return {
    getRoundRole = getRoundRole,
    onRoundRoles = onRoundRoles,
    invalidateRoleCaches = invalidateRoleCaches,
    rebuildRoleIndex = rebuildRoleIndex,
    hasValidRoundRoleData = hasValidRoundRoleData,
    requestRoleRefresh = requestRoleRefresh,
    hasMurdererCollisionGroup = hasMurdererCollisionGroup,
    roundRolesKnown = roundRolesKnown,
    getPlayerRole = getPlayerRole,
    getPlayerPerk = getPlayerPerk,
    hasActiveRoundRoles = hasActiveRoundRoles,
    findMurderer = findMurderer,
    findSheriff = findSheriff,
    stop = stop,
}
end

function Module.init(_runtime: any): any
    state.mm2Parts = state.mm2Parts or {}
    state.mm2Parts.Roles = buildPart
    Module.Initialized = true
    return Module
end

function Module.destroy(): ()
    if state.mm2Parts then
        state.mm2Parts.Roles = nil
    end
    Module.Initialized = false
end

return Module
