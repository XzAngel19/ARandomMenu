local Module = {Name = "CameraZoom", Initialized = false}
local cleanup

function Module.init(context)
    local host, player = context.host, context.host.LocalPlayer
    local access = context.services.cameraAccess
    local settings = {minimum=0.5, maximum=400, firstPerson=true, walls=false}
    local original, written, feature
    local status
    local function bounds(minimum,maximum)
        if player.CameraMinZoomDistance > maximum then player.CameraMinZoomDistance = minimum end
        if player.CameraMaxZoomDistance ~= maximum then player.CameraMaxZoomDistance = maximum end
        if player.CameraMinZoomDistance ~= minimum then player.CameraMinZoomDistance = minimum end
    end
    local PROPERTIES = {minimum="CameraMinZoomDistance", maximum="CameraMaxZoomDistance", mode="CameraMode"}
    local function apply()
        -- A round or a cutscene can set its own limits while this is on. Those
        -- are what the player should get back later, not the ones from before.
        for key, property in pairs(PROPERTIES) do
            if written[key] ~= nil and player[property] ~= written[key] then original[key] = player[property] end
        end
        bounds(math.min(settings.minimum,settings.maximum),math.max(settings.minimum,settings.maximum))
        local mode = settings.firstPerson and Enum.CameraMode.Classic or original.mode
        if player.CameraMode ~= mode then player.CameraMode = mode end
        local walls = access:ThroughWalls(settings.walls)
        for key, property in pairs(PROPERTIES) do written[key] = player[property] end
        local nextStatus = settings.walls and (walls and tostring(math.round(settings.maximum)) .. " / walls" or "walls unavailable")
            or tostring(math.round(settings.maximum)) .. " studs"
        if nextStatus ~= status then status = nextStatus; feature:SetStatus(status) end
    end
    cleanup = function()
        host.disconnectFeatureConnection("ZoomUnlocker")
        access:ThroughWalls(false)
        if original then
            bounds(original.minimum,original.maximum)
            player.CameraMode = original.mode
            original = nil
        end
    end
    feature = host.createUniversalFeature("CameraZoom", "Extend zoom; optionally let the camera pass through walls.", 23, function(enabled)
        cleanup()
        written, status = {}, nil
        if not enabled then feature:SetStatus(nil); return end
        original = {minimum=player.CameraMinZoomDistance, maximum=player.CameraMaxZoomDistance, mode=player.CameraMode}
        apply()
        host.featureConnections.ZoomUnlocker = host.TaskManager:Connect(apply, nil, "CameraZoom")
    end, {configKey="Universal.ZoomUnlocker", categoryName="Render"})
    local function update(key,value)
        settings[key] = value
        if feature.enabled then apply() end
    end
    host.addNumberOption(feature,"Maximum distance",settings.maximum,25,2000,function(value) update("maximum",value) end)
    host.addNumberOption(feature,"Minimum distance",settings.minimum,0.5,50,function(value) update("minimum",value) end)
    host.addToggleOption(feature,"Unlock forced first person",settings.firstPerson,function(value) update("firstPerson",value) end)
    host.addToggleOption(feature,"Through walls",settings.walls,function(value) update("walls",value) end)
    Module.Initialized = true
    return feature
end
function Module.destroy()
    if cleanup then cleanup(); cleanup = nil end
    Module.Initialized = false
end
return Module
