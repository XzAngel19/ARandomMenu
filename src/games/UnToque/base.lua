-- [FPS] Un Toque - modulo de apoyo (UnToque Companion)
-- PlaceId 90568084448279. Red ByteNet sobre ReplicatedStorage.ByteNetReliable.
-- Nombres de features a proposito discretos. El codigo del servidor NO esta
-- en el dump: la validacion/dano real los decide el server.
-- Seed para vibe-coding: completar stubs, añadir sliders, pulir ESP.
local Module = {
    Name = "UnToque Companion",
    PlaceId = 90568084448279,
    Events = {},
    Initialized = false,
    Runtime = nil,
}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local LocalPlayer = Players.LocalPlayer

local Packets = ReplicatedStorage:WaitForChild("Common"):WaitForChild("Packets")
local WeaponPackets = require(Packets:WaitForChild("WeaponPackets"))
local MainGamePackets = require(Packets:WaitForChild("MainGamePackets"))
local InventoryPackets = require(Packets:WaitForChild("InventoryPackets"))
local BulletPackets = require(Packets:WaitForChild("Replication"):WaitForChild("BulletPackets"))

local core = {}
core.settings = {
    smartCursor = false,      -- "Smart Cursor" (apuntado asistido)
    autoPull = false,         -- "Auto Pull"
    bladeSweep = false,       -- "Blade Sweep" (aura de cuchillo)
    quickMelee = false,       -- "Quick Melee"
    flair = false,            -- "Flair" (flags de estilo)
    priority = "Crosshair",   -- Priority Picker: Crosshair / Closest / LowestHP
    targetBots = true,
    targetPlayers = true,
    knifeRange = 8,
    rosterView = false,       -- "Roster View"
    gearTags = false,         -- "Gear Tags"
    statusTags = false,       -- "Status Tags"
    boundsView = false,       -- "Bounds View"
    combatantTags = false,    -- "Combatant Tags"
    autoDeploy = false,
    autoRespawn = false,
}
core.lastShotAt = -math.huge
core.originalSend = WeaponPackets.useWeapon.send
core.connections = {}
core.markers = {}            -- model -> {gui, label}

-- ============================ HELPERS ============================
function core.getCharacters()
    local out = {}
    for _, m in ipairs(CollectionService:GetTagged("Character")) do
        if m ~= LocalPlayer.Character and m.Parent then
            table.insert(out, m)
        end
    end
    return out
end

function core.isBot(model)
    if not model or model == LocalPlayer.Character then return false end
    if Players:FindFirstChild(model.Name) then return false end
    return model:FindFirstChild("Hitbox_Bots") ~= nil
        or model:GetAttribute("BotsNearby") ~= nil
        or model:GetAttribute("botChased") ~= nil
end

function core.getHitPart(model)
    local hb = model:FindFirstChild("Hitbox_Bots")
    if hb then
        local head = hb:FindFirstChild("Hitbox_Head")
        if head then return head end
    end
    return model:FindFirstChild("Head")
end

function core.getLoadout(model)
    return {
        primary = model:GetAttribute("primaryWeapon"),
        secondary = model:GetAttribute("secondaryWeapon"),
        knife = model:GetAttribute("knifeName"),
        holding = model:GetAttribute("currentWeaponServer")
            or model:GetAttribute("currentWeapon"),
    }
end

function core.isHoldingKnife()
    local char = LocalPlayer.Character
    if not char then return false end
    return char:GetAttribute("currentWeapon") == "Knife"
        or char:GetAttribute("usingKnife") == true
end

-- ====================== TARGET SELECTION =======================
function core.pickTarget()
    local cam = Workspace.CurrentCamera
    if not cam then return nil end
    local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
    local best, bestScore = nil, -math.huge
    for _, m in ipairs(core.getCharacters()) do
        local hum = m:FindFirstChildOfClass("Humanoid")
        if not (hum and hum.Health > 0) then continue end
        if m:FindFirstChildOfClass("ForceField") then continue end
        local isBot = core.isBot(m)
        if not core.settings.targetBots and isBot then continue end
        if not core.settings.targetPlayers and not isBot then continue end
        local part = core.getHitPart(m)
        if not part then continue end

        local score
        if core.settings.priority == "Closest" then
            local hrp = m:FindFirstChild("HumanoidRootPart")
            score = hrp and -(hrp.Position - cam.CFrame.Position).Magnitude or -1e9
        elseif core.settings.priority == "LowestHP" then
            score = -hum.Health
        else -- Crosshair
            local sp = cam:WorldToViewportPoint(part.Position)
            local screen = Vector2.new(sp.X, sp.Y)
            score = -((screen - center).Magnitude)
        end
        if score > bestScore then best, bestScore = m, score end
    end
    return best
end

-- ====================== FIRE HOOK (Smart Cursor) ======================
local function hijackedSend(payload)
    if core.settings.smartCursor and payload.weaponType ~= "Knife" then
        local t = core.pickTarget()
        if t then
            local part = core.getHitPart(t)
            if part and payload.origin then
                payload.hitResult = t
                payload.hitPart = part
                payload.position = part.Position
                payload.direction = (part.Position - payload.origin).Unit
                -- NO tocar: key, timestamp, weaponType, origin, scoped, was360, quickscope
            end
        end
    end
    if core.settings.flair then
        payload.was360 = true
        payload.quickscope = payload.quickscope == true
    end
    return core.originalSend(payload)
end

-- ====================== CLICK SIMULATION ======================
local function simulateClick()
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 1)
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 1)
    end)
end

-- ====================== MAIN LOOP ======================
local function onStep()
    local now = tick()
    local char = LocalPlayer.Character

    -- Auto Pull: dispara cuando hay objetivo bajo crosshair
    if core.settings.autoPull and char then
        local t = core.pickTarget()
        if t and now - core.lastShotAt >= 0.35 then
            core.lastShotAt = now
            simulateClick()
        end
    end

    -- Blade Sweep / Quick Melee (cuchillo)
    if core.settings.bladeSweep or core.settings.quickMelee then
        if core.isHoldingKnife() then
            local myHrp = char and char:FindFirstChild("HumanoidRootPart")
            if myHrp then
                for _, m in ipairs(core.getCharacters()) do
                    local hum = m:FindFirstChildOfClass("Humanoid")
                    if not (hum and hum.Health > 0) then continue end
                    if core.isBot(m) == false and core.settings.targetBots
                        and not core.settings.targetPlayers then continue end
                    local hrp = m:FindFirstChild("HumanoidRootPart")
                    if not hrp then continue end
                    local dist = (hrp.Position - myHrp.Position).Magnitude
                    if core.settings.bladeSweep and dist <= core.settings.knifeRange then
                        if now - core.lastShotAt >= 1 then
                            core.lastShotAt = now
                            simulateClick()
                        end
                        break
                    end
                    if core.settings.quickMelee and dist <= 8 then
                        -- caja frontal 5x3x4 frente a la camara
                        local cam = Workspace.CurrentCamera
                        local box = cam:GetPartBoundsInBox(
                            cam.CFrame * CFrame.new(0, 0, -2.5),
                            Vector3.new(5, 3, 4))
                        for _, p in ipairs(box) do
                            if p:IsDescendantOf(m) then
                                if now - core.lastShotAt >= 1 then
                                    core.lastShotAt = now
                                    simulateClick()
                                end
                                break
                            end
                        end
                    end
                end
            end
        end
    end

    core.updateEsp()
end

-- ====================== ESP / MARKERS ======================
function core.makeMarker(model)
    local pg = LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui")
    local bb = Instance.new("BillboardGui")
    bb.Name = "UnToqueTag"
    bb.Size = UDim2.new(0, 220, 0, 90)
    bb.StudsOffset = Vector3.new(0, 3.2, 0)
    bb.AlwaysOnTop = true
    bb.Adornee = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model
    bb.Parent = pg
    local tl = Instance.new("TextLabel")
    tl.Size = UDim2.new(1, 0, 1, 0)
    tl.BackgroundTransparency = 1
    tl.TextScaled = true
    tl.TextWrapped = true
    tl.Font = Enum.Font.Code
    tl.Parent = bb
    return { gui = bb, label = tl }
end

local hitboxOriginals = {}

function core.updateEsp()
    local seen = {}
    for _, m in ipairs(core.getCharacters()) do
        local isBot = core.isBot(m)
        if isBot and not core.settings.rosterView then
            -- aun asi puede mostrar status/gear si estan on
        end
        if (not isBot) and (not core.settings.combatantTags)
            and (not core.settings.gearTags) and (not core.settings.statusTags) then
            continue
        end

        seen[m] = true
        local mk = core.markers[m]
        if not mk then mk = core.makeMarker(m); core.markers[m] = mk end

        local lines = { m.Name }
        if core.settings.gearTags then
            local lo = core.getLoadout(m)
            lines[#lines + 1] = string.format("%s | %s | %s",
                tostring(lo.primary), tostring(lo.secondary), tostring(lo.knife))
        end
        if core.settings.statusTags then
            local hum = m:FindFirstChildOfClass("Humanoid")
            local lo = core.getLoadout(m)
            lines[#lines + 1] = string.format("HP %d/%d  [%s]",
                hum and math.floor(hum.Health) or 0,
                hum and math.floor(hum.MaxHealth) or 0,
                tostring(lo.holding))
            if m:GetAttribute("BotsNearby") ~= nil then
                lines[#lines + 1] = "botsNearby: " .. m:GetAttribute("BotsNearby")
            end
            if m:GetAttribute("botChased") then lines[#lines + 1] = "chased" end
            local last = m:GetAttribute("lastShotPrimary")
            if last then
                lines[#lines + 1] = "shot " .. math.floor(Workspace:GetServerTimeNow() - last) .. "s ago"
            end
        end
        mk.label.Text = table.concat(lines, "\n")
        mk.label.TextColor3 = isBot and Color3.fromRGB(255, 150, 40) or Color3.fromRGB(70, 200, 255)
    end

    -- limpieza de markers de models que desaparecieron
    for m, mk in pairs(core.markers) do
        if not seen[m] or not m.Parent then
            mk.gui:Destroy()
            core.markers[m] = nil
        end
    end

    -- Bounds View: hacer visibles las Hitbox_Bots
    for m, mk in pairs(core.markers) do
        local hb = m:FindFirstChild("Hitbox_Bots")
        if hb then
            for _, part in ipairs(hb:GetChildren()) do
                if part:IsA("BasePart") then
                    if core.settings.boundsView then
                        if hitboxOriginals[part] == nil then
                            hitboxOriginals[part] = part.Transparency
                        end
                        part.Transparency = 0.4
                        part.Color = Color3.fromRGB(255, 60, 60)
                        part.CanCollide = false
                    elseif hitboxOriginals[part] ~= nil then
                        part.Transparency = hitboxOriginals[part]
                        hitboxOriginals[part] = nil
                    end
                end
            end
        end
    end
end

function core.clearEsp()
    for _, mk in pairs(core.markers) do mk.gui:Destroy() end
    table.clear(core.markers)
    for part, t in pairs(hitboxOriginals) do
        if part and part.Parent then part.Transparency = t end
    end
    table.clear(hitboxOriginals)
end

-- ====================== UTILITIES ======================
local function tryDeploy()
    pcall(function() MainGamePackets.deploy.send() end)
end
local function tryRespawn()
    pcall(function() MainGamePackets.respawn.send(true) end)
end

-- ====================== INIT ======================
function Module.init(runtime)
    if Module.Initialized then return Module end
    Module.Runtime = runtime
    local framework = (runtime and runtime.framework) or (getfenv().state and getfenv().state.framework)
    assert(framework, "UnToque requires the framework")
    local TaskManager = (runtime and runtime.TaskManager)
        or (getfenv().state and getfenv().state.TaskManager)
    assert(TaskManager, "UnToque requires TaskManager")

    getfenv().state = getfenv().state or {}
    getfenv().state.unToqueCore = core

    -- enganchar el send del disparo (Smart Cursor / Flair)
    WeaponPackets.useWeapon.send = hijackedSend

    -- loop principal
    core.connections.step = RunService.RenderStepped:Connect(onStep)

    -- auto deploy / respawn
    core.connections.util = TaskManager:Connect(function()
        if core.settings.autoDeploy then tryDeploy() end
        if core.settings.autoRespawn then tryRespawn() end
        task.wait(1)
    end)

    -- ============ CARDS ============
    local C = framework.Categories

    local combat = C.Combat:CreateModule({
        Name = "UnToque Combat",
        Category = "Combat",
        ConfigKey = "UnToque.Combat",
        Order = 1,
        Tooltip = "Asistencia de apuntado y melee discreta.",
        Function = function() end,
    })
    combat:CreateToggle({ Name = "Smart Cursor", Default = false,
        Tooltip = "Corrige el disparo al objetivo elegido.",
        Function = function(v) core.settings.smartCursor = v end })
    combat:CreateToggle({ Name = "Auto Pull", Default = false,
        Tooltip = "Dispara solo cuando hay objetivo bajo el crosshair.",
        Function = function(v) core.settings.autoPull = v end })
    combat:CreateToggle({ Name = "Blade Sweep", Default = false,
        Tooltip = "Cuchillo automatico a rango.",
        Function = function(v) core.settings.bladeSweep = v end })
    combat:CreateToggle({ Name = "Quick Melee", Default = false,
        Tooltip = "Cuchillo automatico en la caja frontal.",
        Function = function(v) core.settings.quickMelee = v end })
    combat:CreateToggle({ Name = "Flair", Default = false,
        Tooltip = "Fuerza flags de estilo (el server puede recalcularlos).",
        Function = function(v) core.settings.flair = v end })
    combat:CreateDropdown({ Name = "Priority", List = { "Crosshair", "Closest", "LowestHP" },
        Index = 1, Function = function(v) core.settings.priority = v end })
    combat:CreateSlider({ Name = "Knife Range", Min = 3, Max = 12, Default = 8,
        Function = function(v) core.settings.knifeRange = v end })
    combat:CreateToggle({ Name = "Target Bots", Default = true,
        Function = function(v) core.settings.targetBots = v end })
    combat:CreateToggle({ Name = "Target Players", Default = true,
        Function = function(v) core.settings.targetPlayers = v end })

    local render = C.Render:CreateModule({
        Name = "UnToque Overlay",
        Category = "Render",
        ConfigKey = "UnToque.Overlay",
        Order = 2,
        Tooltip = "Marcadores de roster, equipamiento y estado.",
        Function = function() end,
    })
    render:CreateToggle({ Name = "Roster View", Default = false,
        Tooltip = "Tags sobre bots.", Function = function(v) core.settings.rosterView = v end })
    render:CreateToggle({ Name = "Combatant Tags", Default = false,
        Tooltip = "Tags sobre jugadores.", Function = function(v) core.settings.combatantTags = v end })
    render:CreateToggle({ Name = "Gear Tags", Default = false,
        Tooltip = "Muestra primary/secondary/knife.", Function = function(v) core.settings.gearTags = v end })
    render:CreateToggle({ Name = "Status Tags", Default = false,
        Tooltip = "HP, arma en mano, BotsNearby, chased, ultimo disparo.",
        Function = function(v) core.settings.statusTags = v end })
    render:CreateToggle({ Name = "Bounds View", Default = false,
        Tooltip = "Hace visibles las Hitbox_Bots.", Function = function(v)
            core.settings.boundsView = v
            if not v then core.clearEsp() end
        end })

    local util = C.Utilities:CreateModule({
        Name = "UnToque Utilities",
        Category = "Utilities",
        ConfigKey = "UnToque.Utilities",
        Order = 3,
        Tooltip = "Despliegue y respawn automaticos.",
        Function = function() end,
    })
    util:CreateToggle({ Name = "Auto Deploy", Default = false,
        Function = function(v) core.settings.autoDeploy = v end })
    util:CreateToggle({ Name = "Auto Respawn", Default = false,
        Function = function(v) core.settings.autoRespawn = v end })

    Module.Initialized = true
    return Module
end

function Module.destroy()
    if not Module.Initialized then return end
    WeaponPackets.useWeapon.send = core.originalSend
    for _, c in pairs(core.connections) do pcall(function() c:Disconnect() end) end
    table.clear(core.connections)
    core.clearEsp()
    Module.Initialized = false
    Module.Runtime = nil
end

return Module
