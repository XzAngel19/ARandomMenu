export type Runtime = {
    framework: any,
    entity: any,
    host: any,
    services: any,
}

local Module = {
    Name = "RejoinServer",
    PlaceId = 0,
    Events = {} :: {[string]: any},
    Initialized = false,
}

local activeCleanup: (() -> ())? = nil

function Module.init(context: Runtime): any
    local host: any = context.host
    local LocalPlayer: any = host.LocalPlayer
    local createUniversalFeature: any = host.createUniversalFeature
    local cloneReference: any = host.cloneReference
    local notify: (string) -> () = host.notify
    local teleportService: any = cloneReference(game:GetService("TeleportService"))
    local failedConnection: any = nil
    local function stopWatching(): ()
        if failedConnection then
            failedConnection:Disconnect()
            failedConnection = nil
        end
    end
    local function joinAnyServer(): ()
        local ok: boolean, teleportError: any = pcall(function(): ()
            teleportService:Teleport(game.PlaceId, LocalPlayer)
        end)
        if not ok then
            notify("Rejoin failed: " .. tostring(teleportError))
        end
    end
    local function rejoinCurrentServer(): ()
        local jobId: string = tostring(game.JobId or "")
        stopWatching()
        if jobId == "" then
            joinAnyServer()
            return
        end
        -- Roblox reports a full or closed server later, through this event; the
        -- call itself succeeds, so checking only the call left you in place.
        failedConnection = teleportService.TeleportInitFailed:Connect(function(player: any): ()
            if player ~= LocalPlayer then
                return
            end
            stopWatching()
            notify("This server is full or closed; joining another one")
            joinAnyServer()
        end)
        local ok: boolean = pcall(function(): ()
            teleportService:TeleportToPlaceInstance(game.PlaceId, jobId, LocalPlayer)
        end)
        if not ok then
            stopWatching()
            joinAnyServer()
        end
    end
    local actionId: string = "RejoinServer"
    local registries: any = context.services.registries
    local wurstOptions: any = registries.wurstOptions()
    if wurstOptions and type(wurstOptions.RegisterAction) == "function" then
        local registered: boolean, registration: any = pcall(
            wurstOptions.RegisterAction,
            actionId,
            "RejoinServer",
            rejoinCurrentServer,
            {
                description = "Reconnect to the current server instance",
                configKey = "Universal.RejoinServer",
            }
        )
        if not registered then
            error("Wurst Options refused RejoinServer: " .. tostring(registration))
        end
        local search: any = registries.moduleSearch()
        local searchFeature: any = {
            name = "RejoinServer",
            configKey = "Universal.RejoinServer",
            kind = "action",
            searchable = false,
            enabled = false,
            activate = rejoinCurrentServer,
        }
        if search and type(search.Register) == "function" then
            search.Register(searchFeature)
        end
        activeCleanup = function(): ()
            stopWatching()
            if search and type(search.Unregister) == "function" then
                search.Unregister(searchFeature)
            end
            if type(registration) == "table"
                and type(registration.Unregister) == "function" then
                registration.Unregister()
            elseif type(wurstOptions.UnregisterAction) == "function" then
                pcall(wurstOptions.UnregisterAction, actionId)
            end
        end
        Module.Initialized = true
        return registration
    end

    local feature: any = createUniversalFeature(
        "RejoinServer",
        "Reconnect to the current server instance",
        22,
        rejoinCurrentServer,
        {
            action = true,
            noOptions = true,
            categoryName = "Other",
            searchable = false,
        }
    )

    activeCleanup = stopWatching
    Module.Initialized = true
    return feature
end

function Module.destroy(): ()
    if activeCleanup then
        pcall(activeCleanup)
    end
    activeCleanup = nil
    Module.Initialized = false
end

return Module
