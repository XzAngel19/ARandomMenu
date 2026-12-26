local Module = {Name = "Fullbright", PlaceId = 0, Initialized = false}
local card

function Module.init(context)
    local lighting = context.host.Lighting
    local original, applied = {}, {}
    local originalTime, appliedTime, elapsed
    local atmospheres = {} -- [Atmosphere] = {Density=, Haze=} as the game had them
    local function write(key, value)
        local current = lighting[key]
        if applied[key] ~= nil and current ~= applied[key] then original[key] = current end
        if original[key] == nil then original[key] = current end
        if current ~= value then lighting[key] = value end
        applied[key] = value
    end
    local function restoreTime()
        if appliedTime ~= nil and lighting.ClockTime == appliedTime then lighting.ClockTime = originalTime end
        originalTime, appliedTime = nil, nil
    end
    local function release(key)
        if applied[key] == nil then return end
        if lighting[key] == applied[key] then lighting[key] = original[key] end
        original[key], applied[key] = nil, nil
    end
    -- Most current maps fog with an Atmosphere object, which FogEnd ignores.
    local function clearAtmosphere(object)
        local saved = atmospheres[object]
        if not saved then saved = {}; atmospheres[object] = saved end
        for _, key in ipairs({"Density", "Haze"}) do
            if object[key] ~= 0 then saved[key] = object[key]; object[key] = 0 end
        end
    end
    local function restoreAtmospheres()
        for object, saved in pairs(atmospheres) do
            for key, value in pairs(saved) do
                if object[key] == 0 then pcall(function() object[key] = value end) end
            end
        end
        table.clear(atmospheres)
    end
    local function watchAtmosphere(object)
        if object:IsA("Atmosphere") then atmospheres[object] = atmospheres[object] or {} end
    end
    local function restore()
        restoreTime()
        restoreAtmospheres()
        for key, value in pairs(original) do if lighting[key] == applied[key] then lighting[key] = value end end
        table.clear(original); table.clear(applied)
    end
    local lightLevel, lightColour
    local function findAtmospheres()
        for _, object in ipairs(lighting:GetChildren()) do watchAtmosphere(object) end
    end
    local function tick(dt)
        -- Roblox does not accept math.huge for Lighting.Brightness; clamp
        -- the display value to a large finite number so infinity on the
        -- slider still produces a fully white screen.
        local brightness = card.Options.Brightness.Value
        if brightness == math.huge then brightness = 1000 end
        write("Brightness",brightness)
        write("GlobalShadows",false)
        if card.Options["Remove fog"].Value then
            write("FogEnd",100000)
            for object in pairs(atmospheres) do clearAtmosphere(object) end
        else
            release("FogEnd")
        end
        local level = math.round(card.Options["Light level"].Value)
        if level ~= lightLevel then lightLevel, lightColour = level, Color3.fromRGB(level,level,level) end
        write("Ambient",lightColour)
        write("OutdoorAmbient",lightColour)
        if card.Options["Time Changer"].Value then
            if appliedTime ~= nil and lighting.ClockTime ~= appliedTime then originalTime = lighting.ClockTime end
            if originalTime == nil then originalTime = lighting.ClockTime end
            local day = math.max(1, card.Options["Day length"].Value)
            elapsed = (elapsed + math.max(0,dt or 0) / day) % 1
            appliedTime = (card.Options["Fast time"].Value and elapsed * 24 or card.Options.Time.Value) % 24
            if lighting.ClockTime ~= appliedTime then lighting.ClockTime = appliedTime end
        else restoreTime() end
    end
    card = context.framework.Categories.Render:CreateModule({Name="Fullbright",Category="Render",ConfigKey="Universal.Fullbright",
        Tooltip="Bright lighting; optionally control the time of day.",Function=function(enabled)
            if not enabled then restore(); return end
            elapsed = 0
            card:Clean(restore)
            findAtmospheres()
            local added = lighting.ChildAdded:Connect(watchAtmosphere)
            card:Clean(function() added:Disconnect() end)
            tick(0);card:Loop(tick)
        end})
    card:CreateSlider({Name="Brightness",Min=-10,Max=math.huge,Default=3})
    card:CreateSlider({Name="Light level",Min=0,Max=255,Default=178,Tooltip="How bright shaded places are. Lower it to keep some contrast."})
    card:CreateToggle({Name="Remove fog",Default=true,Tooltip="Clears classic fog and Atmosphere haze.",
        Function=function(value) if value then findAtmospheres() else restoreAtmospheres() end end})
    card:CreateToggle({Name="Time Changer",Default=false,Function=function(value) if not value then restoreTime() end end})
    card:CreateSlider({Name="Time",Min=0,Max=24,Default=14,Show={Option="Time Changer",Values={true}}})
    card:CreateToggle({Name="Fast time",Default=false,Show={Option="Time Changer",Values={true}},Tooltip="Loop a full day over and over."})
    card:CreateSlider({Name="Day length",Min=2,Max=120,Default=4,Tooltip="Seconds per day with Fast time.",
        Show={{Option="Time Changer",Values={true}},{Option="Fast time",Values={true}}}})
    Module.Initialized=true
    return card
end
function Module.destroy()
    if card and card.Enabled then card:Toggle(false) end
    card=nil;Module.Initialized=false
end
return Module
