-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- What a game module tells the rest of the menu: roles, teams, extras.

return function(deps: any): any
local LocalPlayer: any = deps.LocalPlayer
local state: any = deps.state

state.itemEspProviders = {}
state.itemEspListeners = {}

state.gameBridge = {
    roleProvider = nil :: any,

    teamProvider = nil :: any,
    extras = {} :: {any},
    listeners = {} :: {(string, any) -> ()},
}

state.onGameBridge = function(listener: (string, any) -> ()): () -> ()
    table.insert(state.gameBridge.listeners, listener)

    if state.gameBridge.roleProvider then
        pcall(listener, "roles", state.gameBridge.roleProvider)
    end
    if state.gameBridge.teamProvider then
        pcall(listener, "team", state.gameBridge.teamProvider)
    end
    for _, extra: any in ipairs(state.gameBridge.extras) do
        pcall(listener, "extra", extra)
    end

    return function(): ()
        local index: number? = table.find(state.gameBridge.listeners, listener)
        if index then
            table.remove(state.gameBridge.listeners, index)
        end
    end
end

state.registerTeamProvider = function(provider: any): ()
    if type(provider) ~= "table"
        or (type(provider.IsFriendly) ~= "function"
            and type(provider.Get) ~= "function"
            and type(provider.GetRelation) ~= "function") then
        return
    end
    state.gameBridge.teamProvider = provider
    state.teamProvider = provider
    for _, listener: (string, any) -> () in ipairs(state.gameBridge.listeners) do
        pcall(listener, "team", provider)
    end
end

state.registerRoleProvider = function(provider: any): ()
    if type(provider) ~= "table" or type(provider.Get) ~= "function" then
        return
    end
    state.gameBridge.roleProvider = provider
    if type(state.clearRoleMemo) == "function" then
        state.clearRoleMemo()
    end
    for _, listener: (string, any) -> () in ipairs(state.gameBridge.listeners) do
        pcall(listener, "roles", provider)
    end
end

-- Ownership-aware removal: an old game's cleanup cannot erase a newer provider.
state.unregisterRoleProvider = function(provider: any): ()
    if state.gameBridge.roleProvider ~= provider then return end
    state.gameBridge.roleProvider = nil
    if state.clearRoleMemo then state.clearRoleMemo() end
    for _, listener in ipairs(state.gameBridge.listeners) do pcall(listener, "roles", nil) end
end

state.registerEspExtra = function(extra: any): ()
    if type(extra) ~= "table" or type(extra.Name) ~= "string" then
        return
    end
    table.insert(state.gameBridge.extras, extra)
    for _, listener: (string, any) -> () in ipairs(state.gameBridge.listeners) do
        pcall(listener, "extra", extra)
    end
end

local roleMemo: {[Player]: {role: string?, at: number}} =
    setmetatable({}, {__mode = "k"}) :: any
local roleColorMemo: {[Player]: {colour: Color3?, at: number}} =
    setmetatable({}, {__mode = "k"}) :: any
local ROLE_MEMO_SECONDS: number = 1 / 30

-- Advanced team analysis. Always enabled: it is not a module and currently
-- cannot be turned off. Every query tries several independent methods and
-- returns the first that can decide:
--   1. the game's own team provider (registered via registerTeamProvider)
--   2. role sides, when the game registers roles (MM2: Innocent/Hero/Sheriff
--      side together, the Murderer alone)
--   3. the Roblox Teams service (player.Team)
--   4. team colours, but only when the game actually uses teams
--   5. neutral players are never teammates
-- Anything the methods cannot decide is reported as unknown, never guessed.
local TEAM_SIDE_BY_ROLE: {[string]: string} = {
    ["murderer"] = "hostile",
    ["killer"] = "hostile",
    ["traitor"] = "hostile",
    ["zombie"] = "hostile",
    ["infected"] = "hostile",
    ["sheriff"] = "guard",
    ["hero"] = "guard",
    ["detective"] = "guard",
    ["innocent"] = "guard",
    ["survivor"] = "guard",
    ["crewmate"] = "guard",
    ["dead"] = "none",
}

state.teamCheck = {}

-- Team/faction attributes are explicit game data, not Roblox's shared
-- lobby Team. Check the same common names used by the entity library.
local TEAM_ATTRIBUTE_NAMES: {string} = {"Team", "TeamId", "TeamID", "Faction", "FactionId", "FactionID"}
local function normalizeTeamToken(value: any): string?
    if typeof(value) == "Instance" then value = value.Name end
    if type(value) ~= "string" and type(value) ~= "number" then return nil end
    local token: string = string.lower(string.gsub(tostring(value), "^%s*(.-)%s*$", "%1"))
    if token == "" or token == "none" or token == "unknown" or token == "outside" then return nil end
    return token
end

local function teamAttribute(player: Player): string?
    for _, name: string in ipairs(TEAM_ATTRIBUTE_NAMES) do
        local ok: boolean, value: any = pcall(player.GetAttribute, player, name)
        local token: string? = ok and normalizeTeamToken(value) or nil
        if token then return token end
    end
    -- Some games expose a StringValue/ObjectValue named Team instead of a
    -- Roblox Team property; retain Entity's existing support for that form.
    local ok: boolean, value: any = pcall(function(): any
        local child: Instance? = player:FindFirstChild("Team")
        return child and (child :: any).Value or nil
    end)
    return ok and normalizeTeamToken(value) or nil
end

local function providerToken(provider: any, player: Player): string?
    local ok: boolean, value: any = pcall(provider.Get, player)
    return ok and normalizeTeamToken(value) or nil
end

local function isFfaToken(token: string?): boolean
    return token == "ffa" or token == "freeforall"
end

function state.teamCheck.analyze(player: Player?): {[string]: any}
    if not player or player == LocalPlayer then
        return {sameTeam = false, method = "self", hostile = false}
    end

    local provider: any = state.gameBridge.teamProvider
    if provider and type(provider.GetRelation) == "function" then
        local ok: boolean, relation: any = pcall(provider.GetRelation, player)
        if ok and relation == "Teammate" then
            return {sameTeam = true, method = "provider", hostile = false}
        end
        if ok and relation == "Enemy" then
            return {sameTeam = false, method = "provider", hostile = true}
        end
        -- Unknown/Outside are not hostile confirmations. Never reinterpret
        -- them using a shared Roblox lobby Team.
        return {sameTeam = nil, method = "provider-unknown", hostile = nil}
    end
    if provider and type(provider.IsFriendly) == "function" then
        local ok: boolean, friendly: any = pcall(provider.IsFriendly, player)
        if ok and type(friendly) == "boolean" then
            return {sameTeam = friendly, method = "provider", hostile = not friendly}
        end
    end
    if provider and type(provider.Get) == "function" then
        local mine: string? = providerToken(provider, LocalPlayer)
        local theirs: string? = providerToken(provider, player :: Player)
        if mine and theirs then
            if isFfaToken(mine) and isFfaToken(theirs) then
                return {sameTeam = false, method = "provider-ffa", hostile = true}
            end
            if not isFfaToken(mine) and not isFfaToken(theirs) then
                return {sameTeam = mine == theirs, method = "provider", hostile = mine ~= theirs}
            end
        end
        -- A provider owns this decision even while its data is incomplete.
        return {sameTeam = nil, method = "provider-unknown", hostile = nil}
    end
    if provider then
        return {sameTeam = nil, method = "provider-unknown", hostile = nil}
    end

    local roleProvider: any = state.gameBridge.roleProvider
    if roleProvider and type(state.playerRole) == "function" then
        local myRole: any = state.playerRole(LocalPlayer)
        local theirRole: any = state.playerRole(player :: Player)
        if type(myRole) == "string" and type(theirRole) == "string" then
            local mySide: string? = TEAM_SIDE_BY_ROLE[string.lower(myRole)]
            local theirSide: string? = TEAM_SIDE_BY_ROLE[string.lower(theirRole)]
            if mySide and theirSide and mySide ~= "none" and theirSide ~= "none" then
                return {sameTeam = mySide == theirSide, method = "roles", hostile = mySide ~= theirSide}
            end
            if not mySide and not theirSide and myRole == theirRole
                and myRole ~= "Unknown" and myRole ~= "None" then
                return {sameTeam = true, method = "roles", hostile = false}
            end
        end
        if roleProvider.ReplacesTeams == true then
            return {sameTeam = nil, method = "roles-unknown", hostile = nil}
        end
    end

    local myAttribute: string? = teamAttribute(LocalPlayer)
    local theirAttribute: string? = teamAttribute(player :: Player)
    if myAttribute or theirAttribute then
        if not myAttribute or not theirAttribute then
            return {sameTeam = nil, method = "attributes-unknown", hostile = nil}
        end
        if isFfaToken(myAttribute) and isFfaToken(theirAttribute) then
            return {sameTeam = false, method = "attributes-ffa", hostile = true}
        end
        if isFfaToken(myAttribute) or isFfaToken(theirAttribute) then
            return {sameTeam = nil, method = "attributes-unknown", hostile = nil}
        end
        return {sameTeam = myAttribute == theirAttribute, method = "attributes", hostile = myAttribute ~= theirAttribute}
    end

    -- Neutral is checked before Team/TeamColor. An assigned but inactive Team
    -- must not make two neutral players allies.
    if LocalPlayer.Neutral == true or (player :: Player).Neutral == true then
        return {sameTeam = false, method = "neutral", hostile = true}
    end
    local myTeam: Team? = LocalPlayer.Team
    local theirTeam: Team? = (player :: Player).Team
    if myTeam ~= nil or theirTeam ~= nil then
        if myTeam == nil or theirTeam == nil then
            return {sameTeam = false, method = "teams", hostile = true}
        end
        return {
            sameTeam = (myTeam :: Team) == (theirTeam :: Team),
            method = "teams",
            hostile = (myTeam :: Team) ~= (theirTeam :: Team),
        }
    end

    local teamsService: any = game:FindService("Teams")
    if teamsService and #teamsService:GetTeams() > 0 then
        local sameColour: boolean = LocalPlayer.TeamColor == (player :: Player).TeamColor
        return {sameTeam = sameColour, method = "teamcolor", hostile = not sameColour}
    end
    return {sameTeam = nil, method = "unknown", hostile = nil}
end

function state.teamCheck.isSameTeam(player: Player?): boolean
    local verdict: any = state.teamCheck.analyze(player)
    return verdict.sameTeam == true
end

function state.teamCheck.isEnemy(player: Player?): boolean
    local verdict: any = state.teamCheck.analyze(player)
    if verdict.hostile ~= nil then
        return verdict.hostile
    end
    if verdict.sameTeam == false then
        return true
    end
    return false
end

state.playerRole = function(player: Player): string?
    local provider: any = state.gameBridge.roleProvider
    if not provider then
        return nil
    end
    local now: number = os.clock()
    local cached: any = roleMemo[player]
    if cached and now - cached.at < ROLE_MEMO_SECONDS then
        return cached.role
    end
    local resolved: string? = nil
    local ok: boolean, role: any = pcall(provider.Get, player)
    if ok and type(role) == "string" and role ~= "" then
        resolved = role
    end
    roleMemo[player] = {role = resolved, at = now}
    return resolved
end

state.playerRoleColor = function(player: Player): Color3?
    local provider: any = state.gameBridge.roleProvider
    if not provider then
        return nil
    end
    local now: number = os.clock()
    local cached: any = roleColorMemo[player]
    if cached and now - cached.at < ROLE_MEMO_SECONDS then
        return cached.colour
    end
    local role: string? = state.playerRole(player)
    local resolved: Color3? = nil
    if role then
        if type(provider.GetColor) == "function" then
            local ok: boolean, colour: any = pcall(provider.GetColor, role)
            if ok and typeof(colour) == "Color3" then
                resolved = colour
            end
        end
        if not resolved then
            local colour: any = provider.Colors and provider.Colors[role]
            if typeof(colour) == "Color3" then
                resolved = colour
            end
        end
    end
    roleColorMemo[player] = {colour = resolved, at = now}
    return resolved
end

state.playerPerk = function(player: Player): string?
    local provider: any = state.gameBridge.roleProvider
    if not provider or type(provider.GetPerk) ~= "function" then
        return nil
    end
    local ok: boolean, perk: any = pcall(provider.GetPerk, player)
    if ok and type(perk) == "string" and perk ~= "" then
        return perk
    end
    return nil
end

local function clearRoleMemo(): ()
    table.clear(roleMemo :: any)
    table.clear(roleColorMemo :: any)
end
state.clearRoleMemo = clearRoleMemo

state.invalidateGameRoles = function(): ()
    clearRoleMemo()
    for _, listener: (string, any) -> () in ipairs(state.gameBridge.listeners) do
        pcall(listener, "roleUpdate", state.gameBridge.roleProvider)
    end
end

state.emitGameBridgeEvent = function(eventType: string, payload: any): ()
    for _, listener: (string, any) -> () in ipairs(state.gameBridge.listeners) do
        pcall(listener, eventType, payload)
    end
end

return nil
end
