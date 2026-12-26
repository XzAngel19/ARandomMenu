export type Runtime = {
    framework: any,
    host: any,
}

local Module = {
    Name = "AnimationPlayer",
    PlaceId = 0,
    Events = {} :: {[string]: any},
    Initialized = false,
}

local activeCard: any = nil
local activeCleanup: (() -> ())? = nil

function Module.init(context: Runtime): any
    local host: any = context.host
    local framework: any = context.framework
    local Players: Players = host.Players or (game :: any):GetService("Players")
    local LocalPlayer: Player = host.LocalPlayer or Players.LocalPlayer
    local TaskManager: any = host.TaskManager
    local featureConnections: any = host.featureConnections
    local disconnectFeatureConnection: any = host.disconnectFeatureConnection
    local configData: any = host.configData

    local savedKey: string = "Universal.Animations.Saved"
    local savedAnims: {string} = {}
    if configData and configData.values and type(configData.values[savedKey]) == "table" then
        local stored: any = configData.values[savedKey]
        for _, v: any in ipairs(stored) do
            if type(v) == "string" and string.match(v, "^%d+$") then
                table.insert(savedAnims, v)
            elseif type(v) == "number" then
                table.insert(savedAnims, tostring(v))
            end
        end
    end

    local currentTrack: AnimationTrack? = nil
    local currentAnim: Animation? = nil
    local currentId: string = ""
    local currentSpeed: number = 1
    local isPlaying: boolean = false

    local function getAnimator(): Animator?
        local character: Model? = LocalPlayer and LocalPlayer.Character
        if not character then return nil end
        local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid") :: Humanoid?
        if not humanoid then return nil end
        local animator: Animator? = humanoid:FindFirstChildOfClass("Animator") :: Animator?
        if animator then return animator end
        -- Fallback: create animator if missing (some rigs)
        local ok: boolean, created: any = pcall(function()
            local a = Instance.new("Animator")
            a.Parent = humanoid
            return a
        end)
        if ok and created then return created :: Animator end
        return nil
    end

    local function stopCurrent(): ()
        if currentTrack then
            pcall(function() currentTrack:Stop(0.1) end)
            pcall(function() currentTrack:Destroy() end)
            currentTrack = nil
        end
        if currentAnim then
            pcall(function() currentAnim:Destroy() end)
            currentAnim = nil
        end
        isPlaying = false
    end

    local function playAnimation(id: string, speed: number): ()
        local animator: Animator? = getAnimator()
        if not animator then
            if activeCard then activeCard:Notify("No animator found (respawn?)") end
            return
        end
        local numericId: string? = string.match(tostring(id or ""), "%d+")
        if not numericId then
            if activeCard then activeCard:Notify("Enter a valid animation ID") end
            return
        end
        stopCurrent()
        local anim: Animation = Instance.new("Animation")
        anim.Name = "Wurst_Animation_" .. numericId
        anim.AnimationId = "rbxassetid://" .. numericId
        local success: boolean, result: any = pcall(function()
            return animator:LoadAnimation(anim)
        end)
        if not success or not result then
            pcall(function() anim:Destroy() end)
            if activeCard then activeCard:Notify("Failed to load anim: " .. tostring(result or "invalid id")) end
            return
        end
        local track: AnimationTrack = result :: AnimationTrack
        -- Make it visible to others: high priority, looped
        pcall(function()
            track.Priority = Enum.AnimationPriority.Action
            track.Looped = true
        end)
        local cleanSpeed: number = tonumber(speed) or 1
        if cleanSpeed ~= cleanSpeed or cleanSpeed <= 0 then cleanSpeed = 1 end
        -- Clamp to Roblox sensible, but allow up to 999 as requested
        if cleanSpeed > 999 then cleanSpeed = 999 end
        if cleanSpeed < 0.1 then cleanSpeed = 0.1 end
        track:Play()
        track:AdjustSpeed(cleanSpeed)
        -- Loop forever: when stopped, replay if still enabled
        local myTrack: AnimationTrack = track
        local conn: RBXScriptConnection? = nil
        conn = track.Stopped:Connect(function()
            -- Stays connected: another animation can stop this one many times.
            if isPlaying and myTrack == currentTrack and activeCard and activeCard.Enabled then
                -- replay
                pcall(function()
                    myTrack:Play()
                    myTrack:AdjustSpeed(cleanSpeed)
                end)
            end
        end)
        if activeCard then
            activeCard:Clean(function()
                if conn then pcall(function() conn:Disconnect() end) end
            end)
        end
        currentTrack = track
        currentAnim = anim
        currentId = numericId
        currentSpeed = cleanSpeed
        isPlaying = true
        if activeCard then
            activeCard:SetStatus("Playing " .. numericId .. " · " .. tostring(cleanSpeed) .. "x")
        end
    end

    local function saveCurrent(): ()
        -- What is typed wins over what is playing.
        local typed: any = activeCard and activeCard.Options["Animation ID"].Value
        local id: string? = string.match(tostring(typed or ""), "%d+") or string.match(currentId, "%d+")
        if not id then
            if activeCard then activeCard:Notify("Enter an animation ID first") end
            return
        end
        for _, existing: string in ipairs(savedAnims) do
            if existing == id then
                if activeCard then activeCard:Notify("Already saved: " .. id) end
                return
            end
        end
        table.insert(savedAnims, 1, id)
        -- Keep max 20
        while #savedAnims > 20 do table.remove(savedAnims) end
        if configData and configData.values then
            configData.values[savedKey] = savedAnims
            if host.queueConfigSave then pcall(host.queueConfigSave) end
        end
        if activeCard and activeCard.Options["Saved Animations"] then
            pcall(function() activeCard.Options["Saved Animations"]:Refresh() end)
        end
        if activeCard then activeCard:Notify("Saved " .. id) end
    end

    local function refreshSavedList(card: any): ()
        -- The list is a CreateList; its Items function reads savedAnims
        if card and card.Options["Saved Animations"] then
            pcall(function() card.Options["Saved Animations"]:Refresh() end)
        end
    end

    -- Declared first: the callback below reads `card`, and inside its own
    -- `local card = ...` that name is still an empty global.
    local card: any
    card = framework.Categories.World:CreateModule({
        Name = "AnimationPlayer",
        Category = "World",
        ConfigKey = "Universal.Animations",
        Tooltip = "Plays any animation ID on your character with Animator, visible to others. Save IDs and click to replay.",
        Function = function(enabled: boolean): ()
            if not enabled then
                stopCurrent()
                if activeCard then activeCard:SetStatus(nil) end
                return
            end
            card:Clean(stopCurrent)
            card:Event(LocalPlayer.CharacterAdded, function(character: any): ()
                if currentId == "" then return end
                character:WaitForChild("Humanoid", 10)
                if card.Enabled then
                    playAnimation(currentId, currentSpeed)
                end
            end)
            local id: string = tostring(card.Options["Animation ID"].Value or "")
            local speed: number = tonumber(card.Options["Speed"].Value) or 1
            if string.match(id, "%d+") then
                playAnimation(id, speed)
            else
                if activeCard then activeCard:SetStatus("Enter an ID and press Save or Play") end
            end
        end,
    })

    activeCard = card

    card:CreateTextBox({
        Name = "Animation ID",
        Placeholder = "rbxassetid or numbers only, e.g. 507777826",
        Default = "",
        Tooltip = "Animation asset ID (numbers only). Works with any Roblox animation. Example: 507777826 (walk).",
    })

    card:CreateSlider({
        Name = "Speed",
        Min = 0.1,
        Max = 5,
        Step = 0.1,
        Decimal = 1,
        Default = 1,
        Function = function(value: number): ()
            currentSpeed = math.clamp(tonumber(value) or 1, 0.1, 999)
            if currentTrack then
                pcall(function() currentTrack:AdjustSpeed(currentSpeed) end)
                card:SetStatus("Playing " .. currentId .. " · " .. tostring(currentSpeed) .. "x")
            end
        end,
        Tooltip = "Playback speed: 1 = normal, 0.5 = half, 5 = 5x, up to 999 if typed manually. Roblox allows high values.",
    })

    card:CreateButton({
        Name = "Play Animation",
        Tooltip = "Play the ID above at the selected speed (visible to others via Animator).",
        Function = function()
            local id: string = tostring(card.Options["Animation ID"].Value or "")
            local speed: number = tonumber(card.Options["Speed"].Value) or 1
            if not string.match(id, "%d+") then
                card:Notify("Enter an animation ID first")
                return
            end
            -- Ensure card is ON, then play
            if not card.Enabled then
                card:Toggle(true)
                -- play will be called via the toggle, but also call now to ensure speed is current
                task.defer(function()
                    if card.Enabled then playAnimation(id, speed) end
                end)
            else
                playAnimation(id, speed)
            end
        end,
    })

    card:CreateButton({
        Name = "Save Animation",
        Tooltip = "Save the current ID to the list below. Max 20, persists via config.",
        Function = saveCurrent,
    })

    -- Saved list: clicking an entry replays it (via selection callback)
    local savedList: any
    savedList = card:CreateList({
        Name = "Saved Animations",
        Single = true,
        Items = function(): {string}
            local out: {string} = {}
            for _, id: string in ipairs(savedAnims) do
                table.insert(out, id)
            end
            return out
        end,
        Default = {},
        EmptyText = "No saved yet. Enter an ID and press Save Animation.",
        Function = function(_selected: any, names: {string})
            local id: string? = names[1]
            if not id then return end
            local speed: number = tonumber(card.Options["Speed"].Value) or 1
            -- Fill textbox for visibility
            if card.Options["Animation ID"] then
                -- Try to set the TextBox text and the Value
                pcall(function() card.Options["Animation ID"]:Set(id) end)
            end
            currentId = id
            if not card.Enabled then
                -- Turning it on plays the ID just written to the text box.
                card:Toggle(true)
            else
                playAnimation(id, speed)
            end
            -- Deselect so next click on same ID still fires
            task.defer(function()
                pcall(function() savedList:Set(id, false) end)
            end)
        end,
        OnRemove = function(id: string)
            for i: number, v: string in ipairs(savedAnims) do
                if v == id then
                    table.remove(savedAnims, i)
                    break
                end
            end
            if configData and configData.values then
                configData.values[savedKey] = savedAnims
                if host.queueConfigSave then pcall(host.queueConfigSave) end
            end
            refreshSavedList(card)
        end,
        Tooltip = "Click an ID to play it. Saved IDs persist across sessions.",
    })

    activeCleanup = function()
        stopCurrent()
        if card and card.Enabled then pcall(function() card:Toggle(false) end) end
    end

    Module.Initialized = true
    return card
end

function Module.destroy(): ()
    if activeCleanup then
        pcall(activeCleanup)
        activeCleanup = nil
    end
    if activeCard and activeCard.Enabled then
        pcall(function() activeCard:Toggle(false) end)
    end
    activeCard = nil
    Module.Initialized = false
end

return Module
