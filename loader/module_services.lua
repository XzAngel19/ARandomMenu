-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- The service table every module receives as `services`.

return function(deps: any): any
local LocalPlayer: any = deps.LocalPlayer
local state: any = deps.state

type OwnershipService = {
    set: (string, any?) -> (),
    apply: (Instance?) -> (),
}
type ModuleServices = {
    movementInput: any,
    aim: any,
    menu: any,
    mobileActions: any,
    protectedTargets: any,
    fovOwnership: OwnershipService,
    platformStandOwnership: OwnershipService,
    activity: any,
    spoofAvatar: any,
    projectileCalibration: any,
    gameBridge: any,
    shortcuts: any,
    registries: any,
}

local function makePropertyOwnership(propertyName: string): OwnershipService
    local owners: {[string]: any} = {}
    local baselines: any = setmetatable({}, {__mode = "k"})
    local sequence: number = 0
    local service: any = {}
    function service.set(ownerId: string, value: any?): ()
        if value == nil then
            owners[ownerId] = nil
            if next(owners) == nil then
                for instance: any, baseline: any in pairs(baselines) do
                    if instance.Parent then
                        instance[propertyName] = baseline
                    end
                end
                baselines = setmetatable({}, {__mode = "k"})
            end
            return
        end
        local owner: any = owners[ownerId]
        if not owner then
            sequence += 1
            owner = {sequence = sequence, value = value}
            owners[ownerId] = owner
        else
            owner.value = value
        end
    end
    function service.apply(instance: Instance?): ()
        if not instance then
            return
        end
        local target: any = instance
        if baselines[target] == nil then
            baselines[target] = target[propertyName]
        end
        local selected: any = nil
        for _, owner: any in pairs(owners) do
            if not selected or owner.sequence > selected.sequence then
                selected = owner
            end
        end
        if selected then
            target[propertyName] = selected.value
        end
    end
    return service :: OwnershipService
end

local protectedTargetProvider: (Player?) -> boolean = function(player: Player?): boolean
    return player == nil or player == LocalPlayer
end
local activityFlags: {[string]: boolean} = {}
local spoofEmotes: {any} = {}
local spoofDescription: HumanoidDescription? = nil
local spoofRig: Model? = nil
local projectileCalibrationOwner: any = nil

local SCREEN_CAPTURE_NAMES: {string} = {
    "screenshot",
    "captureScreenshot",
    "capture_screenshot",
    "getScreenshot",
}
local function findScreenCapture(): any
    local environment: any = getfenv()
    for _, name: string in ipairs(SCREEN_CAPTURE_NAMES) do
        local candidate: any = environment[name]
        if type(candidate) == "function" then
            return candidate
        end
    end
    return nil
end
local screenCaptureService: any = {
    isAvailable = function(): boolean
        return findScreenCapture() ~= nil
    end,
    capture = function(path: string): (boolean, string?)
        local environment: any = getfenv()
        local capture: any = findScreenCapture()
        if type(capture) ~= "function" then
            return false, "executor has no screen capture API"
        end
        local folder: string? = string.match(path, "^(.*)/[^/]+$")
        local isFolder: any = environment.isfolder
        local makeFolder: any = environment.makefolder
        if folder and type(isFolder) == "function" and type(makeFolder) == "function" then
            local parent: string? = string.match(folder :: string, "^(.*)/[^/]+$")
            if parent and not isFolder(parent) then
                pcall(makeFolder, parent)
            end
            if not isFolder(folder :: string) then
                pcall(makeFolder, folder)
            end
        end

        local ok: boolean, result: any = pcall(capture, path)
        if not ok then
            ok, result = pcall(capture)
        end
        if not ok then
            return false, tostring(result)
        end
        if result == false then
            return false, "screen capture API declined the request"
        end

        if type(result) == "string"
            and result ~= ""
            and type(environment.writefile) == "function" then
            pcall(environment.writefile, path, result)
        end
        return true, nil
    end,
    writeText = function(path: string, contents: string): boolean
        local environment: any = getfenv()
        if type(environment.writefile) ~= "function" then
            return false
        end
        return pcall(environment.writefile, path, contents) == true
    end,
}

local moduleServices: ModuleServices = {
    movementInput = {
        getVector = state.getMoveInput,
        isJumpHeld = state.isJumpHeld,
        onJumpRequest = state.onJumpRequest,
    },
    aim = {getRay = state.getAimRay},
    screenCapture = screenCaptureService,
    menu = {
        isVisible = function(): boolean return state.visible == true end,
        isCapturingInput = function(): boolean
            return state.keyCaptureCallback ~= nil or state.waitingForKey == true
        end,
        setVisible = function(visible: boolean): () state.setMenuVisible(visible) end,
    },
    mobileActions = {

        bindPlacement = function(...: any): any
            local bindPlacement: any = state.bindMobileActionPlacement
            if type(bindPlacement) == "function" then
                return bindPlacement(...)
            end
            return nil
        end,
    },
    protectedTargets = {
        isProtected = function(player: Player?): boolean
            return protectedTargetProvider(player)
        end,
        setProvider = function(provider: ((Player?) -> boolean)?): ()
            protectedTargetProvider = provider or function(player: Player?): boolean
                return player == nil or player == LocalPlayer
            end
        end,
    },
    fovOwnership = makePropertyOwnership("FieldOfView"),
    platformStandOwnership = makePropertyOwnership("PlatformStand"),
    activity = {
        set = function(name: string, active: boolean): () activityFlags[name] = active end,
        isActive = function(name: string): boolean return activityFlags[name] == true end,
    },
    spoofAvatar = {
        getEmotes = function(): {any} return spoofEmotes end,
        setEmotes = function(emotes: {any}): () spoofEmotes = emotes end,
        getDescription = function(): HumanoidDescription? return spoofDescription end,
        setDescription = function(value: HumanoidDescription?): () spoofDescription = value end,
        getRig = function(): Model? return spoofRig end,
        setRig = function(value: Model?): () spoofRig = value end,
    },
    projectileCalibration = {
        set = function(owner: any): () projectileCalibrationOwner = owner end,
        get = function(): any return projectileCalibrationOwner end,
    },
    itemEsp = {
        register = function(provider: any): (() -> ())?
            if type(provider) ~= "table"
                or type(provider.name) ~= "string"
                or #provider.name == 0
                or type(provider.setEnabled) ~= "function" then
                return nil
            end
            for _, existing: any in ipairs(state.itemEspProviders) do
                if existing.name == provider.name then
                    return nil
                end
            end
            table.insert(state.itemEspProviders, provider)
            for _, listener: () -> () in ipairs(state.itemEspListeners) do
                pcall(listener)
            end
            return function(): ()
                local index: number? =
                    table.find(state.itemEspProviders, provider)
                if index then
                    table.remove(state.itemEspProviders, index :: number)
                    for _, listener: () -> () in ipairs(state.itemEspListeners) do
                        pcall(listener)
                    end
                end
            end
        end,
        providers = function(): {any}
            return state.itemEspProviders
        end,
        onChanged = function(listener: () -> ()): (() -> ())?
            table.insert(state.itemEspListeners, listener)
            return function(): ()
                local index: number? =
                    table.find(state.itemEspListeners, listener)
                if index then
                    table.remove(state.itemEspListeners, index :: number)
                end
            end
        end,
    },
    gameBridge = {
        onEvent = state.onGameBridge,
        teamCheck = state.teamCheck,
        playerRole = state.playerRole,
        playerRoleColor = state.playerRoleColor,
        playerPerk = state.playerPerk,
        registerRoles = state.registerRoleProvider,
        unregisterRoles = state.unregisterRoleProvider,

        silentShot = function(): any
            return state.lastSilentShotInfo
        end,
    },
    shortcuts = {bindActivation = state.bindFeatureActivationKey},
    registries = {
        wurstOptions = function(): any return state.wurstOptions end,
        moduleSearch = function(): any return state.moduleSearch end,
    },
}
state.frameworkEnvironment.services = moduleServices
state.moduleServices = moduleServices

return moduleServices
end
