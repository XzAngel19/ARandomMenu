-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Keeps the menu across teleports and lets Destruct revoke that.

return function(deps: any): any
local CONFIG_FOLDER: any = deps.CONFIG_FOLDER
local CONFIG_PROFILE_FOLDER: any = deps.CONFIG_PROFILE_FOLDER
local CONFIG_GAME_ID: any = deps.CONFIG_GAME_ID
local HttpService: any = deps.HttpService
local LocalPlayer: any = deps.LocalPlayer
local PRODUCT: any = deps.PRODUCT
local RUNTIME_BRANCH: any = deps.RUNTIME_BRANCH
local RUNTIME_RAW_BASE: any = deps.RUNTIME_RAW_BASE
local configData: any = deps.configData
local realWarn: any = deps.realWarn
local setConfigWriteGuard: any = deps.setConfigWriteGuard
local sharedRuntimeGenv: any = deps.sharedRuntimeGenv
local state: any = deps.state
local warn: any = deps.warn

local persistenceEnvironment: any = getfenv()
local persistenceGenv = sharedRuntimeGenv

-- These failures affect Destruct/Keep even in a release build, whose normal
-- debug warnings are muted. Keep them visible in the executor console.
local function teleportWarn(message: string): ()
    local logger: any = type(realWarn) == "function" and realWarn or warn
    logger("[" .. PRODUCT.logPrefix .. "] " .. message)
end

local function resolveTeleportQueue(): any
    for _, name: string in ipairs({"queue_on_teleport", "queueonteleport"}) do
        local queue: any = persistenceEnvironment[name]
        if type(queue) == "function" then
            return queue
        end
    end
    for _, providerName: string in ipairs({"syn", "fluxus"}) do
        local provider: any = persistenceEnvironment[providerName]
        if type(provider) == "table"
            and type(provider.queue_on_teleport) == "function" then
            return provider.queue_on_teleport
        end
    end
    return nil
end

-- The authorization lives beside the per-universe profile, not in getgenv:
-- executor environments may be recreated during a teleport. When storage
-- works, each boot/toggle gets a new token for its guarded queued snippet.
local teleportTokenPath: string = CONFIG_PROFILE_FOLDER
    .. "/Teleport_" .. CONFIG_GAME_ID .. ".txt"
local function newTeleportOwner(): string
    local ok: boolean, guid: any = pcall(function(): string
        return HttpService:GenerateGUID(false)
    end)
    if ok and type(guid) == "string" and #guid > 0 then
        return guid
    end
    return tostring(os.time()) .. ":" .. tostring(os.clock()) .. ":"
        .. tostring(math.random(1, 1073741824)) .. ":" .. tostring({})
end

local teleportOwner: string = newTeleportOwner()
local teleportSerial: number = 0
local teleportToken: string = ""
local teleportGuarded: boolean = false
local function writeTeleportToken(value: string): boolean
    if type(readfile) ~= "function" or type(writefile) ~= "function" then
        return false
    end
    local ok: boolean = pcall(function(): ()
        if type(isfolder) == "function" and type(makefolder) == "function" then
            if not isfolder(CONFIG_FOLDER) then
                makefolder(CONFIG_FOLDER)
            end
            if not isfolder(CONFIG_PROFILE_FOLDER) then
                makefolder(CONFIG_PROFILE_FOLDER)
            end
        end
        writefile(teleportTokenPath, value)
    end)
    if not ok then
        return false
    end
    local readOk: boolean, stored: any = pcall(readfile, teleportTokenPath)
    return readOk and stored == value
end

local function claimTeleportToken(): ()
    teleportSerial += 1
    teleportToken = teleportOwner .. ":" .. tostring(teleportSerial)
    teleportGuarded = writeTeleportToken(teleportToken)
end

local function revokeTeleportToken(): ()
    if not teleportGuarded then
        return
    end
    if type(readfile) ~= "function" then
        teleportWarn("could not read the teleport token; revocation is unverified")
        return
    end
    local ok: boolean, stored: any = pcall(readfile, teleportTokenPath)
    if not ok then
        teleportWarn("could not read the teleport token; revocation is unverified")
        return
    end
    if stored ~= teleportToken then
        return -- A newer runtime already owns this universe's authorization.
    end
    if not writeTeleportToken("stopped:" .. teleportToken) then
        -- If overwriting stopped working, try deleting only our own token.
        local checked: boolean, current: any = pcall(readfile, teleportTokenPath)
        local removed: boolean = false
        if checked and current == teleportToken and type(delfile) == "function" then
            local deleted: boolean, result: any = pcall(delfile, teleportTokenPath)
            removed = deleted and result ~= false
        end
        local stillOk: boolean, remaining: any = pcall(readfile, teleportTokenPath)
        if (stillOk and remaining == teleportToken) or (not stillOk and not removed) then
            teleportWarn("could not revoke the teleport token")
        end
    end
end

local function buildTeleportSnippet(token: string, guarded: boolean): string
    -- Arm on GameId, not PlaceId: instanced places in one game share a universe.
    local armedGameId: number = game.GameId
    local guardLines: {string} = guarded and {
        "    if type(readfile) ~= \"function\" then return false end",
        "    local ok, value = pcall(readfile, " .. string.format("%q", teleportTokenPath) .. ")",
        "    return ok and value == " .. string.format("%q", token),
    } or {"    return true"}
    return table.concat({
        "local genv = (type(getgenv) == \"function\" and getgenv()) or {}",
        "local function authorized()",
        table.concat(guardLines, "\n"),
        "end",
        "local function allowed()",
        "    return genv.WURST_STOPPED ~= true and game.GameId == "
            .. tostring(armedGameId) .. " and authorized()",
        "end",
        "if genv.WURST_STOPPED == true or not authorized() then return end",
        "if not game:IsLoaded() then game.Loaded:Wait() end",
        "if not allowed() then return end",
        "task.wait(1)",
        "if not allowed() then return end",
        "local ok, err = pcall(function()",
        "    local source = game:HttpGet("
            .. string.format("%q", RUNTIME_RAW_BASE .. "src/Wurst.lua?t=")
            .. " .. tostring(os.time()))",
        "    if not allowed() then return end",
        "    genv.WURST_BRANCH = " .. string.format("%q", RUNTIME_BRANCH),
        "    loadstring(source)()",
        "end)",
        "if not ok then warn(\"[Wurst] teleport reinject failed: \" .. tostring(err)) end",
    }, "\n")
end

local queueTeleport: any = resolveTeleportQueue()
local contract: any = {
    supported = type(queueTeleport) == "function",
    enabled = false,
    closed = false,
    queued = false,
}
state.teleportPersist = contract
local teleportConnection: any = nil
local appliedTeleportSetting: boolean? = nil
local initialGenv: any = persistenceGenv()
if initialGenv then
    initialGenv.WURST_TP_OWNER = teleportOwner
end
claimTeleportToken()

local function ownsTeleportSession(): boolean
    local genv: any = persistenceGenv()
    return not genv or genv.WURST_TP_OWNER == teleportOwner
end

-- A previous VM can still have delayed profile/telemetry writers even when
-- getgenv was replaced. Do not let them overwrite the new universe owner.
local function ownsRuntimeData(): boolean
    local genv: any = persistenceGenv()
    if genv and genv.WURST_TP_OWNER ~= nil
        and genv.WURST_TP_OWNER ~= teleportOwner then
        return false
    end
    if teleportGuarded and type(readfile) == "function" then
        local ok: boolean, value: any = pcall(readfile, teleportTokenPath)
        if ok then
            return value == teleportToken or value == "stopped:" .. teleportToken
        end
    end
    -- If the storage API becomes unreadable, ownership cannot be verified
    -- across VMs; retain the existing best-effort getgenv behaviour.
    return true
end
setConfigWriteGuard(ownsRuntimeData)
state.ownsRuntimeData = ownsRuntimeData

local function disconnectTeleport(): ()
    if teleportConnection then
        pcall(function(): ()
            teleportConnection:Disconnect()
        end)
        teleportConnection = nil
    end
end
local function markTeleportStopped(): ()
    local genv: any = persistenceGenv()
    if genv and genv.WURST_TP_OWNER == teleportOwner then
        genv.WURST_STOPPED = true
        genv.WURST_TP_OWNER = nil
    end
end

local function warnUnguardedTeleport(): ()
    if not teleportGuarded and not contract._unguardedSaid then
        contract._unguardedSaid = true
        teleportWarn("teleport token storage unavailable; "
            .. "a queue already submitted during teleport may not be revocable")
    end
end

local function onTeleport(status: any): ()
    if contract.closed or not contract.enabled or not ownsTeleportSession() then
        return
    end
    if status == Enum.TeleportState.Failed then
        if contract.queued then
            -- A failed teleport may leave its old source in an executor queue.
            contract.queued = false
            revokeTeleportToken()
            claimTeleportToken()
        end
        return
    end
    if status ~= Enum.TeleportState.Started
        and status ~= Enum.TeleportState.WaitingForServer
        and status ~= Enum.TeleportState.InProgress then
        return
    end
    if contract.queued then
        return
    end
    warnUnguardedTeleport()
    local ok: boolean, result: any = pcall(
        queueTeleport,
        buildTeleportSnippet(teleportToken, teleportGuarded)
    )
    if ok and result ~= false then
        contract.queued = true
    else
        teleportWarn("teleport queue failed: " .. tostring(result))
    end
end

contract.SetEnabled = function(enabled: boolean): ()
    if contract.closed or not ownsTeleportSession() then
        return
    end
    local wanted: boolean = enabled == true
    contract.enabled = wanted
    if appliedTeleportSetting == wanted then
        return
    end
    if appliedTeleportSetting ~= nil then
        revokeTeleportToken()
        claimTeleportToken()
    end
    appliedTeleportSetting = wanted
    contract.queued = false
    disconnectTeleport()
    local genv: any = persistenceGenv()
    if genv and genv.WURST_TP_OWNER == teleportOwner then
        genv.WURST_STOPPED = not wanted
    end
    if not wanted then
        return
    end
    if not contract.supported then
        if not contract._unsupportedSaid then
            contract._unsupportedSaid = true
            teleportWarn("queue_on_teleport is not available; "
                .. "the menu cannot follow teleports here")
        end
        return
    end
    warnUnguardedTeleport()
    local connected: boolean, result: any = pcall(function(): any
        return LocalPlayer.OnTeleport:Connect(onTeleport)
    end)
    if connected then
        teleportConnection = result
    else
        contract.supported = false
        teleportWarn("could not observe teleport: " .. tostring(result))
    end
end
contract.Sync = function(): ()
    contract.SetEnabled(contract.enabled)
end

-- Ordinary GUI teardown during a teleport must leave the submitted token
-- intact. Explicit Destruct always revokes it, including after teardown.
contract.Close = function(): ()
    if contract.closed then
        return
    end
    local preserve: boolean = contract.queued and contract.enabled and ownsTeleportSession()
    contract.closed = true
    disconnectTeleport()
    if not preserve then
        revokeTeleportToken()
        markTeleportStopped()
    end
    contract.enabled = false
end
contract.Stop = function(): ()
    contract.closed = true
    contract.enabled = false
    disconnectTeleport()
    revokeTeleportToken()
    markTeleportStopped()
end
contract.SetEnabled(configData.states["ClickGUI.Keepafterteleport"] ~= false)

return persistenceGenv
end
