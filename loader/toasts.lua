-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Notifications and the yes/no dialog.

return function(deps: any): any
local Fonts: any = deps.Fonts
local PRODUCT: any = deps.PRODUCT
local ScreenGui: any = deps.ScreenGui
local Theme: any = deps.Theme
local TweenService: any = deps.TweenService
local UI_RADIUS: any = deps.UI_RADIUS
local cornerRadius: any = deps.cornerRadius
local create: any = deps.create
local makeTextLabel: any = deps.makeTextLabel
local print: any = deps.print
local state: any = deps.state
local warn: any = deps.warn

local ToastContainer: Frame = (create("Frame", {

    Parent = ScreenGui,
    Name = "ToastContainer",
    AnchorPoint = Vector2.new(1, 1),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Position = UDim2.new(1, -12, 1, -12),
    Size = UDim2.fromOffset(state.layout.compact and 220 or 300, 300),
    ZIndex = 300,
}) :: any) :: Frame

state.onLayout(function(metrics: any): ()
    ToastContainer.Size = UDim2.fromOffset(metrics.compact and 220 or 300, 300)
end)

create("UIListLayout", {
    Parent = ToastContainer,
    FillDirection = Enum.FillDirection.Vertical,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
})

local toastSequence: number = 0
local lastToastText: string = ""
local lastToastAt: number = -math.huge

-- v191 notification pass: the toast is the only channel the player reads
-- during a round, so it now
--   * stays on screen long enough to read a long message (length-based
--     lifetime instead of a flat 3.1 s),
--   * never stacks into a wall that covers the play area (oldest toast is
--     retired once the stack is full), and
--   * paints its accent bar by kind ("danger" red, "good" green, otherwise
--     the theme accent), so a warning does not look like the fifth "Loaded"
--     line of the session.
local TOAST_STACK_LIMIT: number = 5
local activeToasts: {any} = {}

local function toastAccent(kind: string?): Color3
    if kind == "danger" then
        return Theme.negative
    end
    if kind == "good" then
        return Theme.enabled
    end
    return Theme.accent
end

local function toastLifetime(text: string): number
    -- ~55 characters per second of comfortable reading, floor 2.6 s and a
    -- ceiling so a stack cannot pile up behind one long message.
    return math.clamp(2.6 + #text * 0.022, 2.6, 7)
end

local function retireToast(toast: any): ()
    for index: number = #activeToasts, 1, -1 do
        if activeToasts[index] == toast then
            table.remove(activeToasts, index)
        end
    end
end

local function notify(message: any, kind: string?): ()
    local text: string = tostring(message)
    local now = os.clock()
    if text == lastToastText and now - lastToastAt < 3 then return end
    lastToastText, lastToastAt = text, now
    print("[" .. PRODUCT.name .. "] " .. text)
    toastSequence += 1

    local toast: CanvasGroup = Instance.new("CanvasGroup")
    toast.Name = "Toast"
    toast.AutomaticSize = Enum.AutomaticSize.Y
    toast.BackgroundColor3 = state.guiStyle == "Default"
        and Theme.surface
        or Theme.surfaceRaised
    toast.BackgroundTransparency = state.guiStyle == "Default" and 0.12 or 0.04
    toast.BorderSizePixel = 0
    toast.GroupTransparency = 1
    toast.LayoutOrder = toastSequence
    toast.Size = UDim2.new(1, 0, 0, state.layout.compact and 46 or 50)
    toast.ZIndex = 301
    toast.Parent = ToastContainer

    create("UICorner", {
        Parent = toast,
        CornerRadius = cornerRadius(UI_RADIUS.panel),
    })
    create("UIStroke", {
        Parent = toast,
        Color = state.guiStyle == "Default"
            and Theme.outline
            or Theme.outline,
        Transparency = state.guiStyle == "Default" and 0.42 or 0.22,
        Thickness = 1,
    })
    local _accent: Frame = (create("Frame", {
        Parent = toast,
        BackgroundColor3 = toastAccent(kind),
        BorderSizePixel = 0,
        Size = UDim2.new(0, 4, 1, 0),
        ZIndex = 302,
    }) :: any) :: Frame

    local label: TextLabel = (makeTextLabel(toast, text, 14) :: any)
        :: TextLabel
    label.AutomaticSize = Enum.AutomaticSize.Y
    label.Position = UDim2.fromOffset(16, 10)
    label.Size = UDim2.new(1, -28, 0, 36)
    label.TextColor3 = state.guiStyle == "Default"
        and Theme.text
        or Theme.text
    label.TextWrapped = true
    label.ZIndex = 303

    TweenService:Create(
        toast,
        TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
        {GroupTransparency = 0}
    ):Play()
    table.insert(activeToasts, toast)
    while #activeToasts > TOAST_STACK_LIMIT do
        local oldest: any = table.remove(activeToasts, 1)
        if oldest and oldest ~= toast and oldest.Parent then
            pcall(function(): ()
                oldest:Destroy()
            end)
        end
    end
    task.delay(toastLifetime(text), function(): ()
        retireToast(toast)
        if not toast.Parent then
            return
        end
        local tween: Tween = TweenService:Create(
            toast,
            TweenInfo.new(
                0.2,
                Enum.EasingStyle.Quad,
                Enum.EasingDirection.In
            ),
            {GroupTransparency = 1}
        )
        tween:Play()
        tween.Completed:Once(function(): ()
            toast:Destroy()
        end)
    end)
end

-- A small centred modal with two answers. The MM2 calibration prompt uses it so
-- nothing is written to the executor workspace before the player says Yes.
-- Deliberately tiny: one question, two buttons, no scrolling and no state.
local function confirmDialog(options: any): Frame?
    if type(options) ~= "table" then
        return nil
    end
    local title: string = tostring(options.title or "Question")
    local message: string = tostring(options.message or "")
    local yesText: string = tostring(options.yes or "Yes")
    local noText: string = tostring(options.no or "No")
    local onYes: any = options.onYes
    local onNo: any = options.onNo
    local rememberLabel: any = options.rememberLabel
    local remember: boolean = options.rememberDefault == true

    -- PopupLayer has the menu's UIScale and is anchored at the top left.
    -- A 50% position inside it therefore is not the viewport centre when the
    -- menu is scaled. Put the modal directly in the unscaled ScreenGui.
    local previous: Instance? = ScreenGui:FindFirstChild("ConfirmDialog")
    while previous do
        previous:Destroy()
        previous = ScreenGui:FindFirstChild("ConfirmDialog")
    end

    local backdrop: TextButton = (create("TextButton", {
        Parent = ScreenGui,
        Name = "ConfirmDialog",
        Text = "",
        AutoButtonColor = false,
        Active = true,
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.4,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 400,
    }) :: any) :: TextButton

    local panel: Frame = (create("Frame", {
        Parent = backdrop,
        Name = "Panel",
        Active = true,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, -32, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.surface,
        BorderSizePixel = 0,
        ZIndex = 401,
    }) :: any) :: Frame
    create("UISizeConstraint", {
        Parent = panel,
        MaxSize = Vector2.new(340, 10000),
    })
    create("UICorner", {
        Parent = panel,
        CornerRadius = cornerRadius(UI_RADIUS.panel),
    })
    create("UIStroke", {
        Parent = panel,
        Color = Theme.outline,
        Thickness = 1,
    })
    create("UIListLayout", {
        Parent = panel,
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 6),
    })
    create("UIPadding", {
        Parent = panel,
        PaddingTop = UDim.new(0, 14),
        PaddingBottom = UDim.new(0, 14),
        PaddingLeft = UDim.new(0, 16),
        PaddingRight = UDim.new(0, 16),
    })

    create("TextLabel", {
        Parent = panel,
        Name = "Title",
        LayoutOrder = 1,
        BackgroundTransparency = 1,
        FontFace = Fonts.control,
        Text = title,
        TextColor3 = Theme.text,
        TextSize = 15,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Size = UDim2.new(1, 0, 0, 20),
        ZIndex = 402,
    })

    create("TextLabel", {
        Parent = panel,
        Name = "Message",
        LayoutOrder = 2,
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        FontFace = Fonts.control,
        Text = message,
        TextColor3 = Theme.textMuted,
        TextSize = 13,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        Size = UDim2.new(1, 0, 0, 0),
        ZIndex = 402,
    })

    if type(rememberLabel) == "string" and rememberLabel ~= "" then
        local row: TextButton = (create("TextButton", {
            Parent = panel,
            Name = "RememberChoice",
            LayoutOrder = 3,
            Size = UDim2.new(1, 0, 0, 26),
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            Text = "",
            ZIndex = 402,
        }) :: any) :: TextButton
        local box: Frame = (create("Frame", {
            Parent = row,
            Name = "Box",
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(16, 16),
            BackgroundColor3 = Theme.button,
            BorderSizePixel = 0,
            ZIndex = 403,
        }) :: any) :: Frame
        create("UICorner", {Parent = box, CornerRadius = cornerRadius(UI_RADIUS.control)})
        create("UIStroke", {Parent = box, Color = Theme.outline, Thickness = 1})
        local mark: TextLabel = (create("TextLabel", {
            Parent = box,
            Name = "Check",
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            FontFace = Fonts.control,
            Text = "✓",
            TextColor3 = Theme.accentText,
            TextSize = 14,
            Visible = remember,
            ZIndex = 404,
        }) :: any) :: TextLabel
        create("TextLabel", {
            Parent = row,
            Name = "Label",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(24, 0),
            Size = UDim2.new(1, -24, 1, 0),
            FontFace = Fonts.control,
            Text = rememberLabel,
            TextColor3 = Theme.text,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 403,
        })
        local function refreshRemember(): ()
            mark.Visible = remember
            box.BackgroundColor3 = remember and Theme.accent or Theme.button
        end
        refreshRemember()
        row.MouseButton1Click:Connect(function(): ()
            remember = not remember
            refreshRemember()
        end)
    end

    local actions: Frame = (create("Frame", {
        Parent = panel,
        Name = "Actions",
        LayoutOrder = 4,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 30),
        ZIndex = 402,
    }) :: any) :: Frame
    create("UIListLayout", {
        Parent = actions,
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
    })

    local answered: boolean = false
    local function close(answer: boolean?): ()
        if answered then
            return
        end
        answered = true
        if backdrop.Parent then
            backdrop:Destroy()
        end
        local callback: any = answer == true and onYes or onNo
        if type(callback) == "function" then
            local ok: boolean, failure: any = pcall(callback, remember)
            if not ok then
                warn("[" .. PRODUCT.name .. "] confirm dialog: " .. tostring(failure))
            end
        end
    end

    local function answerButton(text: string, order: number, primary: boolean): TextButton
        local button: TextButton = (create("TextButton", {
            Parent = actions,
            Name = text,
            LayoutOrder = order,
            AutoButtonColor = false,
            BackgroundColor3 = primary and Theme.accent or Theme.button,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(primary and 92 or 78, 28),
            Text = text,
            FontFace = Fonts.control,
            TextColor3 = primary and Theme.accentText or Theme.text,
            TextSize = 13,
            ZIndex = 403,
        }) :: any) :: TextButton
        create("UICorner", {
            Parent = button,
            CornerRadius = cornerRadius(UI_RADIUS.control),
        })
        button.MouseButton1Click:Connect(function(): ()
            close(primary)
        end)
        return button
    end

    -- No sits on the left, the answer that writes files on the right.
    answerButton(noText, 1, false)
    answerButton(yesText, 2, true)
    return panel
end

state.confirmDialog = confirmDialog

return notify
end
