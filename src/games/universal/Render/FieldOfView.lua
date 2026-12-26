export type Runtime = {
    framework: any,
    entity: any,
    host: any,
    services: any,
}

local Module = {
    Name = "FieldOfView",
    PlaceId = 0,
    Events = {} :: {[string]: any},
    Initialized = false,
}

local activeCleanup: (() -> ())? = nil

function Module.init(context: Runtime): any
    local host: any = context.host
    local TaskManager: any = host.TaskManager
    local featureConnections: any = host.featureConnections
    local disconnectFeatureConnection: any = host.disconnectFeatureConnection
    local fovOwnership: any = context.services.fovOwnership
    local createUniversalFeature: any = host.createUniversalFeature
    local addNumberOption: any = host.addNumberOption
    local workspace: any = host.workspace
    local fovSettings = {value = 90, smooth = true}
    local shown: number? = nil
    local FovFeature: any = nil

    local function toggleFov(enabled)
        disconnectFeatureConnection("FOV")
        shown = nil
        if not enabled then
            fovOwnership.set("Universal", nil)
            if FovFeature then FovFeature:SetStatus(nil) end
            return
        end

        FovFeature:SetStatus(tostring(math.round(fovSettings.value)))
        featureConnections.FOV = TaskManager:Connect(function(deltaTime: number): ()
            local camera: any = workspace.CurrentCamera
            local target: number = fovSettings.value
            local current: number = shown or (camera and camera.FieldOfView) or target
            if fovSettings.smooth then
                -- Same speed at any frame rate; the last twentieth of a degree snaps.
                current += (target - current) * (1 - math.exp(-12 * (deltaTime or 0)))
            end
            if not fovSettings.smooth or math.abs(target - current) < 0.05 then
                current = target
            end
            shown = current
            fovOwnership.set("Universal", current)
            fovOwnership.apply(camera)
        end, nil, "FieldOfView")
    end

    FovFeature = createUniversalFeature(
        "FieldOfView",
        "Keep the camera field of view fixed",
        10,
        toggleFov,
        {categoryName = "Render", configKey = "Universal.FOV"}
    )
    addNumberOption(FovFeature, "Field of view", fovSettings.value, 20, 120, function(value)
        fovSettings.value = value
        if FovFeature.enabled then
            FovFeature:SetStatus(tostring(math.round(value)))
        end
    end)

    host.addToggleOption(FovFeature, "Smooth change", fovSettings.smooth, function(value: boolean): ()
        fovSettings.smooth = value
    end, "Glide to a new field of view instead of jumping to it.")

    activeCleanup = function(): ()
        disconnectFeatureConnection("FOV")
        fovOwnership.set("Universal", nil)
    end
    Module.Initialized = true
    return FovFeature
end

function Module.destroy(): ()
    if activeCleanup then
        activeCleanup()
    end
    activeCleanup = nil
    Module.Initialized = false
end

return Module
