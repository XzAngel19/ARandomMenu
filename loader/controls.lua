-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Toggle switches, key slots, key capture and text boxes.

return function(deps: any): any
local Fonts: any = deps.Fonts
local Theme: any = deps.Theme
local TweenService: any = deps.TweenService
local UI_MOTION: any = deps.UI_MOTION
local addRoundedStyle: any = deps.addRoundedStyle
local create: any = deps.create
local registerText: any = deps.registerText
local state: any = deps.state
local trackUiConnection: any = deps.trackUiConnection

local function setToggleSwitch(button: TextButton, enabled: boolean, animate: boolean?): ()
    button:SetAttribute("Checked", enabled)
    local frame: Frame? = button:FindFirstChild("SwitchTrack") :: Frame?
    local core: Frame? = frame and frame:FindFirstChild("Knob") :: Frame?
    if not frame or not core then
        return
    end
    local stroke: UIStroke? = frame:FindFirstChild("MarkStroke") :: UIStroke?
    local targetSize: UDim2 = enabled
        and UDim2.fromScale(0.62, 0.62)
        or UDim2.fromScale(0, 0)
    local targetTransparency: number = enabled and 0.05 or 1
    if animate and state.animationsEnabled then
        TweenService:Create(core, TweenInfo.new(UI_MOTION.base, Enum.EasingStyle.Quart), {
            Size = targetSize,
            BackgroundTransparency = targetTransparency,
        }):Play()
    else
        core.Size = targetSize
        core.BackgroundTransparency = targetTransparency
    end
    if stroke then
        stroke.Transparency = enabled and 0.15 or 0.45
    end
end

local function createToggleSwitch(
    parent: Instance,
    enabled: boolean,
    width: number?
): TextButton
    local markSize: number = math.clamp(width or 15, 12, 18)
    local button: TextButton = create("TextButton", {
        TextTruncate = Enum.TextTruncate.AtEnd,
        ClipsDescendants = true,
        Parent = parent,
        Active = true,
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,

        Size = UDim2.fromOffset(math.max(markSize + 14, 28), 30),
        Text = "",
    }) :: TextButton
    local frame: Frame = create("Frame", {
        Parent = button,
        Name = "SwitchTrack",
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Theme.text,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(markSize, markSize),
        ZIndex = button.ZIndex + 1,
    }) :: Frame
    create("UIStroke", {
        Parent = frame,
        Name = "MarkStroke",
        Color = Theme.outline,
        Transparency = 0.45,
        Thickness = 1,
    })

    local _core: Frame = create("Frame", {
        Parent = frame,
        Name = "Knob",
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Theme.text,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(0, 0),
        ZIndex = frame.ZIndex + 1,
    }) :: Frame
    setToggleSwitch(button, enabled, false)
    return button
end

local function applyKeySlotStyle(button: TextButton): ()
    button.ZIndex = math.max(2, button.ZIndex)
    button.BackgroundColor3 = Theme.surface
    button.BackgroundTransparency = 0.54
    button.TextColor3 = Theme.textMuted
    button:SetAttribute("ThemeRole", "KeySlot")
    button:SetAttribute("IdleColor", Theme.surface)
    button:SetAttribute("HoverColor", Theme.surfaceHover)
    button:SetAttribute("PressedColor", Theme.buttonPressed)
    local buttonStroke: UIStroke? = button:FindFirstChildOfClass("UIStroke")
    if buttonStroke then
        buttonStroke.Color = Theme.outline
        buttonStroke.Transparency = 0.78
    end
end

state.applyLinesGlyph = function(
    button: TextButton,
    dimmed: boolean,
    active: boolean?
): ()
    button.Text = ""
    local existing: Instance? = button:FindFirstChild("LinesGlyph")
    local glyph: Frame
    if existing and existing:IsA("Frame") then
        glyph = existing :: Frame
    else
        glyph = create("Frame", {
            Parent = button,
            Name = "LinesGlyph",
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(12, 8),
            ZIndex = button.ZIndex + 1,
        }) :: Frame
        for index: number = 1, 3 do
            local _bar: Frame = create("Frame", {
                Parent = glyph,
                Name = "Line" .. tostring(index),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Theme.text,
                BorderSizePixel = 0,
                Position = UDim2.new(0.5, 0, 0, (index - 1) * 3.5 + 0.5),

                Size = UDim2.fromOffset(index == 2 and 9 or 12, 1),
                ZIndex = button.ZIndex + 2,
            }) :: Frame
        end
    end
    local barTransparency: number = dimmed and 0.74 or (active and 0.02 or 0.3)
    for _, bar: Instance in ipairs(glyph:GetChildren()) do
        if bar:IsA("Frame") then
            bar.BackgroundTransparency = barTransparency
        end
    end
end

local KEY_DISPLAY_NAMES: {[string]: string} = {
    RightShift = "RShift", LeftShift = "LShift",
    RightControl = "RCtrl", LeftControl = "LCtrl",
    RightAlt = "RAlt", LeftAlt = "LAlt",
    Backspace = "Back", CapsLock = "Caps",
    Return = "Enter", Escape = "Esc",
    PageUp = "PgUp", PageDown = "PgDn",
    Insert = "Ins", Delete = "Del",
    RightMeta = "RMeta", LeftMeta = "LMeta",
}
state.keyDisplayName = function(name: any): string
    local resolved: string = tostring(name or "")
    return KEY_DISPLAY_NAMES[resolved] or resolved
end

local function setKeySlotCapture(button: TextButton, active: boolean): ()
    local stroke: UIStroke? = button:FindFirstChild("StyleStroke") :: UIStroke?
    TweenService:Create(
        button,
        TweenInfo.new(UI_MOTION.fast, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {
            BackgroundColor3 = active
                and Theme.buttonPressed
                or Theme.surface,
            TextColor3 = active
                and Theme.text
                or Theme.textMuted,
        }
    ):Play()
    if stroke then
        TweenService:Create(
            stroke,
            TweenInfo.new(UI_MOTION.fast, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {Transparency = active and 0.38 or 0.78}
        ):Play()
    end
end

local function beginKeyCapture(
    button: TextButton,
    callback: (Enum.KeyCode) -> ()
): ()
    if state.waitingForKey then
        state.waitingForKey = false
        if state.keybindButton then
            state.keybindButton.Text = state.keyDisplayName(state.toggleKey.Name)
            setKeySlotCapture(state.keybindButton, false)
        end
    end
    if state.keyCaptureCancel then
        state.keyCaptureCancel()
    end
    button.Text = "..."
    setKeySlotCapture(button, true)
    local cancelled: boolean = false
    state.keyCaptureCancel = function(): ()
        if cancelled then
            return
        end
        cancelled = true
        state.keyCaptureCallback = nil
        state.keyCaptureCancel = nil
        setKeySlotCapture(button, false)
        if button.Parent and button:GetAttribute("CaptureIdleText") then
            button.Text = tostring(button:GetAttribute("CaptureIdleText"))
        end
    end
    state.keyCaptureCallback = function(keyCode: Enum.KeyCode): ()
        if cancelled then
            return
        end
        cancelled = true
        state.keyCaptureCancel = nil
        setKeySlotCapture(button, false)
        callback(keyCode)
    end
end

local function makeTextBox(parent: Instance, defaultText: any): TextBox
    local isDefaultStyle: boolean = state.guiStyle == "Default"
    local textBox: TextBox = (registerText(create("TextBox", {
        Parent = parent,
        BackgroundColor3 = isDefaultStyle
            and Theme.buttonPressed
            or Theme.surface,
        BorderSizePixel = 0,
        ClearTextOnFocus = false,

        ClipsDescendants = true,
        TextTruncate = Enum.TextTruncate.AtEnd,
        FontFace = Fonts.body,
        PlaceholderColor3 = isDefaultStyle
            and Theme.textMuted
            or Theme.textMuted,
        Text = tostring(defaultText),
        TextColor3 = isDefaultStyle
            and Theme.text
            or Theme.text,
        TextXAlignment = Enum.TextXAlignment.Center,
    }), 13) :: any) :: TextBox
    addRoundedStyle(textBox, 9, 0.5)
    trackUiConnection(textBox.Focused:Connect(function(): ()
        TweenService:Create(
            textBox,
            TweenInfo.new(UI_MOTION.base, Enum.EasingStyle.Quad),
            {BackgroundColor3 = state.guiStyle == "Default"
                and Theme.buttonHover
                or Theme.surfaceRaised}
        ):Play()
    end))
    trackUiConnection(textBox.FocusLost:Connect(function(): ()
        TweenService:Create(
            textBox,
            TweenInfo.new(UI_MOTION.base, Enum.EasingStyle.Quad),
            {BackgroundColor3 = state.guiStyle == "Default"
                and Theme.buttonPressed
                or Theme.surface}
        ):Play()
    end))
    return textBox
end

return {
    applyKeySlotStyle = applyKeySlotStyle,
    beginKeyCapture = beginKeyCapture,
    createToggleSwitch = createToggleSwitch,
    makeTextBox = makeTextBox,
    setKeySlotCapture = setKeySlotCapture,
    setToggleSwitch = setToggleSwitch,
}
end
