-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- The floating button that opens the menu on phones.

return function(deps: any): any
local Fonts: any = deps.Fonts
local ScreenGui: any = deps.ScreenGui
local Theme: any = deps.Theme
local TweenService: any = deps.TweenService
local UI_MOTION: any = deps.UI_MOTION
local UserInputService: any = deps.UserInputService
local configData: any = deps.configData
local create: any = deps.create
local queueConfigSave: any = deps.queueConfigSave
local state: any = deps.state
local trackUiConnection: any = deps.trackUiConnection

local MobileMenuButton = create("TextButton", {
    TextTruncate = Enum.TextTruncate.AtEnd,
    ClipsDescendants = true,
    Parent = ScreenGui,
    Name = "MobileMenuButton",
    AutoButtonColor = false,
    BackgroundColor3 = Theme.surface,
    BackgroundTransparency = 0.12,
    BorderSizePixel = 0,
    FontFace = Fonts.control,
    Position = UDim2.new(1, -18, 0, 18),
    AnchorPoint = Vector2.new(1, 0),
    Size = UDim2.fromOffset(52, 52),
    Text = "≡",
    TextColor3 = Theme.text,
    TextSize = 20,
    -- Hidden until the whole menu has finished loading: showing it at injection
    -- flashed the old circular launcher for a few seconds before the GUI existed.
    Visible = false,
    ZIndex = 190,
}) :: TextButton
create("UICorner", {
    Parent = MobileMenuButton,
    CornerRadius = UDim.new(1, 0),
})
create("UIStroke", {
    Parent = MobileMenuButton,
    Color = Theme.outline,
    Transparency = 0.55,
    Thickness = 1,
})

do
    local dragInput: InputObject? = nil
    local dragStart: Vector2 = Vector2.zero
    local startPosition: UDim2 = MobileMenuButton.Position
    local travelled: number = 0

    local storedX: number? = tonumber(configData.ui.launcherX)
    local storedY: number? = tonumber(configData.ui.launcherY)
    if storedX and storedY then
        MobileMenuButton.Position = UDim2.fromOffset(storedX, storedY)
        MobileMenuButton.AnchorPoint = Vector2.new(0, 0)
    end

    local launcherScale: UIScale = create("UIScale", {
        Parent = MobileMenuButton,
        Name = "LauncherScale",
        Scale = 1,
    }) :: UIScale

    local function pressLauncher(pressed: boolean): ()
        if not state.animationsEnabled then
            launcherScale.Scale = 1
            return
        end
        TweenService:Create(
            launcherScale,
            TweenInfo.new(
                pressed and UI_MOTION.fast or 0.34,
                pressed and Enum.EasingStyle.Quart or Enum.EasingStyle.Back,
                Enum.EasingDirection.Out
            ),
            {Scale = pressed and 0.9 or 1}
        ):Play()
    end

    trackUiConnection(MobileMenuButton.InputBegan:Connect(function(
        input: InputObject
    ): ()
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        dragInput = input
        dragStart = Vector2.new(input.Position.X, input.Position.Y)
        startPosition = MobileMenuButton.Position
        travelled = 0
        pressLauncher(true)
    end))

    trackUiConnection(UserInputService.InputChanged:Connect(function(
        input: InputObject
    ): ()
        if not dragInput then
            return
        end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        local pointer: Vector2 = Vector2.new(input.Position.X, input.Position.Y)
        local delta: Vector2 = pointer - dragStart
        travelled = math.max(travelled, delta.Magnitude)
        if travelled < 6 then

            return
        end

        MobileMenuButton.AnchorPoint = Vector2.new(0, 0)
        local viewport: Vector2 = ScreenGui.AbsoluteSize
        local size: Vector2 = MobileMenuButton.AbsoluteSize
        local baseX: number = startPosition.X.Scale * viewport.X + startPosition.X.Offset
        local baseY: number = startPosition.Y.Scale * viewport.Y + startPosition.Y.Offset
        MobileMenuButton.Position = UDim2.fromOffset(
            math.clamp(math.round(baseX + delta.X), 0, math.max(viewport.X - size.X, 0)),
            math.clamp(math.round(baseY + delta.Y), 0, math.max(viewport.Y - size.Y, 0))
        )
    end))

    trackUiConnection(UserInputService.InputEnded:Connect(function(
        input: InputObject
    ): ()
        if input ~= dragInput then
            return
        end
        dragInput = nil
        pressLauncher(false)
        if travelled >= 6 then

            local viewport: Vector2 = ScreenGui.AbsoluteSize
            local size: Vector2 = MobileMenuButton.AbsoluteSize
            local currentX: number = MobileMenuButton.Position.X.Offset
            local currentY: number = MobileMenuButton.Position.Y.Offset
            local margin: number = 14
            local nearestX: number = currentX + size.X * 0.5 < viewport.X * 0.5
                and margin
                or math.max(margin, viewport.X - size.X - margin)
            local restingY: number = math.clamp(
                currentY,
                margin,
                math.max(margin, viewport.Y - size.Y - margin)
            )
            local resting: UDim2 = UDim2.fromOffset(
                math.round(nearestX),
                math.round(restingY)
            )
            if state.animationsEnabled then
                TweenService:Create(
                    MobileMenuButton,
                    TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                    {Position = resting}
                ):Play()
            else
                MobileMenuButton.Position = resting
            end
            configData.ui.launcherX = resting.X.Offset
            configData.ui.launcherY = resting.Y.Offset
            queueConfigSave()
        end
    end))

    trackUiConnection(MobileMenuButton.MouseButton1Click:Connect(function(): ()

        if travelled >= 6 then
            return
        end
        state.openMenuSurface()
    end))
end

local function refreshLauncherVisibility(): ()
    -- Only once every section has initialized (state.menuReady) and one frame has
    -- passed, so the launcher can never appear before the menu it opens.
    MobileMenuButton.Visible = state.menuReady == true
        and (state.isMobile or state.toggleKey == Enum.KeyCode.Unknown)
        and state.pill == nil
        and not state.visible
end

state.refreshLauncher = refreshLauncherVisibility
refreshLauncherVisibility()
state.addMenuVisibilityListener(function(): ()
    refreshLauncherVisibility()
end)

return nil
end
