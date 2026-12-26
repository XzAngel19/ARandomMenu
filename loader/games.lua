-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Which supported game this is: by PlaceId first, then by the structure of
-- ReplicatedStorage. `Games.setActive` is the only writer of the active game.

return function(deps: any): any

local GAME_MODULES: {[number]: string} = {
    [71480482338212] = "BedFight",
    [142823291] = "MM2",
    [14315258385] = "TRS",
    [93978595733734] = "VD",
    [92876937625630] = "X2Duels",
    [135856908115931] = "X2Duels",
}

type GameFingerprint = {
    module: string,
    required: number,
    markers: {(ReplicatedStorage) -> boolean},
}

local GAME_FINGERPRINTS: {GameFingerprint} = {
    {
        module = "MM2",
        required = 4,
        markers = {

            function(replicated: ReplicatedStorage): boolean
                local remotes: Instance? = replicated:FindFirstChild("Remotes")
                local gameplay: Instance? = remotes
                    and remotes:FindFirstChild("Gameplay")
                if not gameplay then
                    return false
                end
                local found: number = 0
                for _, name: string in ipairs({
                    "RoundStart",
                    "RoundEndFade",
                    "GetCurrentPlayerData",
                    "PlayerDataChanged",
                }) do
                    if gameplay:FindFirstChild(name) then
                        found += 1
                    end
                end
                return found >= 3
            end,

            function(replicated: ReplicatedStorage): boolean
                local services: Instance? =
                    replicated:FindFirstChild("ClientServices")
                local weaponService: Instance? = services
                    and services:FindFirstChild("WeaponService")
                return weaponService ~= nil
                    and weaponService:FindFirstChild("GunFired") ~= nil
            end,

            function(replicated: ReplicatedStorage): boolean
                local mainGui: Instance? = replicated:FindFirstChild("MainGUI")
                local gameFrame: Instance? = mainGui
                    and mainGui:FindFirstChild("Game")
                return gameFrame ~= nil
                    and gameFrame:FindFirstChild("Timer") ~= nil
            end,

            function(_replicated: ReplicatedStorage): boolean
                local ok: boolean, groups: any = pcall(function(): any
                    return game:GetService("PhysicsService")
                        :GetRegisteredCollisionGroups()
                end)
                if not ok or type(groups) ~= "table" then
                    return false
                end
                for _, group: any in ipairs(groups) do
                    if type(group) == "table" and group.name == "Murderer" then
                        return true
                    end
                end
                return false
            end,

            function(_replicated: ReplicatedStorage): boolean
                for _, object: Instance in ipairs(workspace:GetChildren()) do
                    if object:IsA("Model")
                        and object.Name ~= "Lobby"
                        and (object:FindFirstChild("CoinContainer")
                            or object:FindFirstChild("CoinAreas")) then
                        return true
                    end
                end
                return false
            end,
        },
    },
    {
        module = "X2Duels",
        required = 3,
        markers = {
            function(replicated: ReplicatedStorage): boolean
                local packages: Instance? = replicated:FindFirstChild("Packages")
                local networking: Instance? = packages
                    and packages:FindFirstChild("Networking")
                local re: Instance? = networking and networking:FindFirstChild("RE")
                local match: Instance? = re and re:FindFirstChild("Match")
                if not match then
                    return false
                end
                local found: number = 0
                for _, name: string in ipairs({
                    "MatchResults", "WinNotification", "PlayerRespawned", "SetDead",
                }) do
                    if match:FindFirstChild(name) then
                        found += 1
                    end
                end
                return found >= 2
            end,
            function(replicated: ReplicatedStorage): boolean
                local packages: Instance? = replicated:FindFirstChild("Packages")
                local networking: Instance? = packages
                    and packages:FindFirstChild("Networking")
                local re: Instance? = networking and networking:FindFirstChild("RE")
                local rematch: Instance? = re and re:FindFirstChild("Rematch")
                return rematch ~= nil
                    and rematch:FindFirstChild("RematchVote") ~= nil
                    and rematch:FindFirstChild("RematchTeleport") ~= nil
            end,
            function(replicated: ReplicatedStorage): boolean
                local packages: Instance? = replicated:FindFirstChild("Packages")
                local net: Instance? = packages and packages:FindFirstChild("Net")
                local re: Instance? = net and net:FindFirstChild("RE")
                if not re then
                    return false
                end
                local found: number = 0
                for _, name: string in ipairs({
                    "ThrowEvent", "SlashEvent", "GunKill", "KnifeKill",
                }) do
                    if re:FindFirstChild(name) then
                        found += 1
                    end
                end
                return found >= 3
            end,
            function(replicated: ReplicatedStorage): boolean
                local client: Instance? = replicated:FindFirstChild("Client")
                local controllers: Instance? = client
                    and client:FindFirstChild("Controllers")
                return controllers ~= nil
                    and controllers:FindFirstChild("MatchController") ~= nil
                    and controllers:FindFirstChild("GunCrosshairController") ~= nil
            end,
            -- Current MVS capture: Packages.Networking RE/Combat plus the
            -- legacy client controllers. These markers do not depend on the
            -- hashed knife remote names or on the older X2 rematch schema.
            function(replicated: ReplicatedStorage): boolean
                local packages: Instance? = replicated:FindFirstChild("Packages")
                local networking: Instance? = packages
                    and packages:FindFirstChild("Networking")
                local re: Instance? = networking and networking:FindFirstChild("RE")
                local combat: Instance? = re and re:FindFirstChild("Combat")
                return combat ~= nil
                    and combat:FindFirstChild("Beam") ~= nil
                    and combat:FindFirstChild("PlaySound") ~= nil
            end,
            function(replicated: ReplicatedStorage): boolean
                local client: Instance? = replicated:FindFirstChild("Client")
                local legacy: Instance? = client
                    and client:FindFirstChild("LegacyClientScripts")
                return legacy ~= nil
                    and legacy:FindFirstChild("BeamHandle") ~= nil
                    and client:FindFirstChild("ClientRuntime") ~= nil
            end,
        },
    },

}

local function detectGameModuleByStructure(): (string?, number)
    local replicated: ReplicatedStorage = game:GetService("ReplicatedStorage")
    for _, fingerprint: GameFingerprint in ipairs(GAME_FINGERPRINTS) do
        local score: number = 0
        for _, marker: (ReplicatedStorage) -> boolean in ipairs(fingerprint.markers) do
            local ok: boolean, matched: any = pcall(marker, replicated)
            if ok and matched == true then
                score += 1
            end
        end
        if score >= fingerprint.required then
            return fingerprint.module, score
        end
    end
    return nil, 0
end

-- The place each module is registered under. The manifest adds the rest of the
-- place ids to GAME_MODULES once it is loaded.
local GAME_NAMES: {string} = {"MM2", "TRS", "VD", "BedFight", "X2Duels"}
local GAME_CHECK: any = {
    MM2 = 142823291,
    BedFight = 71480482338212,
    TRS = 14315258385,
    VD = 93978595733734,
    X2Duels = 92876937625630,
}

local Games: any = {
    names = GAME_NAMES,
    modules = GAME_MODULES,
    check = GAME_CHECK,
    detect = detectGameModuleByStructure,
    active = nil :: string?,
    source = "none",
    pending = true,
    fingerprintSeconds = 0,
}

function Games.setActive(moduleName: string?, source: string): ()
    Games.active = moduleName
    Games.source = source
    Games.pending = moduleName == nil
    for _, name: string in ipairs(GAME_NAMES) do
        GAME_CHECK[name .. "Active"] = moduleName == name
    end
    GAME_CHECK.source = source
end

function GAME_CHECK.matches(identifier: number): boolean
    if game.PlaceId == identifier then
        return true
    end

    for placeId: number, moduleName: string in pairs(GAME_MODULES) do
        if placeId == identifier then
            return Games.active == moduleName
        end
    end
    return false
end

local byPlaceId: string? = GAME_MODULES[game.PlaceId]
Games.setActive(byPlaceId, byPlaceId and "PlaceId" or "none")
if not byPlaceId then
    local fingerprintAt: number = os.clock()
    local detected: string?, score: number = detectGameModuleByStructure()
    Games.fingerprintSeconds = os.clock() - fingerprintAt
    if detected then
        Games.setActive(detected, "fingerprint " .. tostring(score) .. " markers")
    end
end

return Games
end
