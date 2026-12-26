-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Keyboard and touch shortcuts for cards and actions.

return function(deps: any): any
local UserInputService: any = deps.UserInputService
local beginKeyCapture: any = deps.beginKeyCapture
local configData: any = deps.configData
local notify: any = deps.notify
local queueConfigSave: any = deps.queueConfigSave
local state: any = deps.state
local trackUiConnection: any = deps.trackUiConnection

local function compactShortcutLabel(label: string): string
    local trimmed: string = string.upper(
        (string.gsub(string.gsub(label, "%s+", " "), "^%s*(.-)%s*$", "%1"))
    )
    if trimmed == "" then
        return "ACTION"
    end
    if #trimmed <= 18 then
        return trimmed
    end
    local cut: string = string.sub(trimmed, 1, 18)
    local lastSpace: number? = string.find(string.reverse(cut), " ")
    if lastSpace and lastSpace < 8 then
        cut = string.sub(cut, 1, 18 - lastSpace)
    end
    return cut
end

state.shortcutBindings = {} :: {[string]: any}

local function shortcutSlotText(binding: any): string

    if binding.key == Enum.KeyCode.Unknown then
        return ""
    end
    return binding.key.Name
end

local function setShortcutPressed(binding: any, pressed: boolean): ()
    if binding.pressed == pressed then
        return
    end
    binding.pressed = pressed
    if pressed then
        if binding.onPress then
            task.spawn(binding.onPress)
        end
    elseif binding.onRelease then
        task.spawn(binding.onRelease)
    end
end

local function bindActionShortcut(
    button: TextButton?,
    shortcutId: string,
    label: string,
    callback: () -> (),
    options: any?
): ()
    local configuration: any = options or {}
    local optionKey: string = "Shortcut." .. shortcutId:gsub("%W", "")
    local binding: any = {
        id = shortcutId,
        button = button,
        label = label,
        hold = configuration.hold == true,
        key = Enum.KeyCode.Unknown,
        pressed = false,
        onPress = configuration.onPress or callback,
        onRelease = configuration.onRelease,
        -- v176: a shortcut fired with the menu closed used to change state with
        -- no visible proof. The toast is how the user (and MM2, where several
        -- keys belong to the game) can tell the bind actually ran.
        feedback = configuration.feedback,
    }
    local savedName: any = configData.values[optionKey]
    if type(savedName) == "string" and savedName ~= "" then

        local resolved: boolean, savedKey: any = pcall(function(): any
            return (Enum.KeyCode :: any)[savedName]
        end)
        if resolved and savedKey then
            binding.key = savedKey
        end
    end
    state.shortcutBindings[shortcutId] = binding

    local function refreshButtonText(): ()
        if not button then
            return
        end
        (button :: TextButton).Text = shortcutSlotText(binding);
        (button :: TextButton):SetAttribute("CaptureIdleText", (button :: TextButton).Text)
    end
    binding.refresh = refreshButtonText
    refreshButtonText()

    binding.assign = function(keyCode: Enum.KeyCode): boolean
        local oldKey: Enum.KeyCode = binding.key
        local cleared: boolean = keyCode == oldKey
        binding.key = cleared and Enum.KeyCode.Unknown or keyCode
        setShortcutPressed(binding, false)
        configData.values[optionKey] = binding.key.Name
        queueConfigSave()
        -- Refresh both ends of any conflict, as well as this key's square.
        for _, other: any in pairs(state.shortcutBindings) do
            if other == binding
                or (oldKey ~= Enum.KeyCode.Unknown and other.key == oldKey)
                or (binding.key ~= Enum.KeyCode.Unknown and other.key == binding.key) then
                if type(other.refresh) == "function" then other.refresh() end
            end
        end
        return not cleared
    end

    if state.isMobile then

        if button and state.bindMobileActionPlacement then
            state.bindMobileActionPlacement(
                button,
                "Shortcut" .. shortcutId:gsub("%W", ""),
                compactShortcutLabel(label),
                function(): ()
                    if not binding.hold and binding.onPress then
                        binding.onPress()
                    end
                end,
                {
                    isActive = function(): boolean
                        return binding.hold == true
                    end,
                    onPress = function(): ()
                        if binding.hold and binding.onPress then
                            binding.onPress()
                        end
                    end,
                    onRelease = function(): ()
                        if binding.hold and binding.onRelease then
                            binding.onRelease()
                        end
                    end,
                }
            )
        end
        return
    end

    if button then
        trackUiConnection((button :: TextButton).MouseButton1Click:Connect(function(): ()
            beginKeyCapture(button, function(keyCode: Enum.KeyCode): ()
                binding.assign(keyCode)
            end)
        end))
    end
end

state.bindFeatureActivationKey = function(
    feature: any,
    defaultKey: Enum.KeyCode?,
    onPress: () -> (),
    onRelease: (() -> ())?
): ()
    local binding: any = state.shortcutBindings[feature.configKey]
    if not binding then
        return
    end
    binding.onPress = onPress
    binding.onRelease = onRelease
    binding.hold = onRelease ~= nil
    -- Activation registration never assigns a key. Only user key capture does.
    if binding.refresh then
        binding.refresh()
    end
end

-- v176: gameProcessed only says that the place (or the core GUI) already used
-- the input. Games such as MM2 bind their own actions to common keys, and one
-- of them was enough to make a menu keybind look dead while a card click
-- worked. The menu now honours its own shortcut even then; typing is still
-- blocked, because a focused TextBox keeps the key for itself.
do
local function shortcutInputAllowed(_gameProcessed: boolean): boolean
    return not state.keyCaptureCallback
        and not state.waitingForKey
        and UserInputService:GetFocusedTextBox() == nil
end

state.globalShortcutBeganConnection = UserInputService.InputBegan:Connect(
    function(input: InputObject, gameProcessed: boolean): ()
        if input.UserInputType ~= Enum.UserInputType.Keyboard
            or not shortcutInputAllowed(gameProcessed) then
            return
        end

        if input.KeyCode == Enum.KeyCode.Unknown then
            return
        end
        for _, binding: any in pairs(state.shortcutBindings) do
            if binding.key == input.KeyCode then
                if binding.hold then
                    setShortcutPressed(binding, true)
                elseif binding.onPress then
                    task.spawn(function(): ()
                        binding.onPress()
                        if type(binding.feedback) == "function" then
                            local ok: boolean, text: any = pcall(binding.feedback)
                            if ok and type(text) == "string" and text ~= "" then
                                notify(text)
                            end
                        end
                    end)
                end
            end
        end
    end
)

state.globalShortcutEndedConnection = UserInputService.InputEnded:Connect(
    function(input: InputObject): ()
        if input.UserInputType ~= Enum.UserInputType.Keyboard
            or input.KeyCode == Enum.KeyCode.Unknown then
            return
        end
        for _, binding: any in pairs(state.shortcutBindings) do
            if binding.hold and binding.key == input.KeyCode then
                setShortcutPressed(binding, false)
            end
        end
    end
)

trackUiConnection(UserInputService.WindowFocusReleased:Connect(function(): ()
    for _, binding: any in pairs(state.shortcutBindings) do
        if binding.hold then
            setShortcutPressed(binding, false)
        end
    end
end))
end

return bindActionShortcut
end
