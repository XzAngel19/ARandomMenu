local RUNTIME_COMPATIBILITY_MARKER: string =
    "Initialization error — check executor console"
-- v196: `src/Wurst.lua` IS the loader. A player pastes its raw URL into the
-- executor, so the file a re-inject downloads has to be this same branch.
-- This constant used to hardcode an older session branch, which meant the
-- Reinject button in Settings could pull a different (older) menu than the one
-- already running. It is no longer a second address: RUNTIME_SAFETY_SOURCE_URL
-- below is built from RUNTIME_BRANCH, exactly like RUNTIME_RAW_BASE.

local DEFAULT_FEATURE_CATEGORY: string = "Utilities"

-- v138.9: the window order, the aliases and the card -> window map are read from
-- Manifest.lua ("categories" and "cards") right after the catalog is fetched.
-- These are only the loader's last-resort defaults, not a second catalog.
local OFFICIAL_CATEGORIES: {string} = {
    "Exploits",
    "Utilities",
    "World",
    "Render",
    "Blocks",
    "Items",
}

local CATEGORY_ALIASES: {[string]: string} = {}

local FEATURE_CATEGORIES: {[string]: string} = {}

local UI_RADIUS: {[string]: number} = {
    shell = 8,
    panel = 5,
    card = 4,
    control = 3,
    chip = 3,
}

local UI_MOTION: {[string]: number} = {
    fast = 0.1,
    base = 0.16,
    slow = 0.22,
}

type LayoutMetrics = {
    mode: string,
    compact: boolean,
    touch: boolean,
    contentPadding: number,
    cardSpacing: number,
    cardHeight: number,
    cardCorner: number,
    controlHeight: number,
    optionRowHeight: number,
    sectionRowHeight: number,
    switchWidth: number,
    switchHeight: number,
    iconButton: number,
    keySlotWidth: number,
    touchTarget: number,
    titleFontSize: number,
    bodyFontSize: number,
    captionFontSize: number,
    scrollBar: number,
}

local function computeLayoutMetrics(
    _viewport: Vector2,
    touchEnabled: boolean
): LayoutMetrics
    local mode: string = "Desktop"
    if touchEnabled then
        mode = "Mobile"
    end
    local mobile: boolean = mode == "Mobile"
    return {
        mode = mode,
        compact = mobile,
        touch = touchEnabled,
        contentPadding = 10,
        cardSpacing = 2,
        cardHeight = 22,
        cardCorner = UI_RADIUS.card,
        controlHeight = 20,
        optionRowHeight = 22,
        sectionRowHeight = 22,
        switchWidth = 26,
        switchHeight = 14,
        iconButton = 16,
        keySlotWidth = 34,
        touchTarget = touchEnabled and 32 or 24,
        titleFontSize = 16,
        bodyFontSize = 16,
        captionFontSize = 12,
        scrollBar = 3,
    }
end

-- v195: the branch this session publishes to. It used to point at an older
-- session branch, and the loader in the README pointed at yet another one: a
-- player following the docs asked GitHub for a branch that had never been
-- pushed, got "404: Not Found" back, and `loadstring` turned that into
-- `:2: attempt to call a nil value` with no cause. One branch, one default.
local RUNTIME_BRANCH: string = "cleanup/v199-tidy"
do
    local override: any = nil
    local okGenv, genv = pcall(function()
        return (getgenv :: any)()
    end)
    if okGenv and type(genv) == "table" and type(genv.WURST_BRANCH) == "string" and genv.WURST_BRANCH ~= "" then
        override = genv.WURST_BRANCH
    elseif type(_G) == "table" and type((_G :: any).WURST_BRANCH) == "string" and (_G :: any).WURST_BRANCH ~= "" then
        override = (_G :: any).WURST_BRANCH
    else
        local fenv: any = (getfenv() :: any)
        if type(fenv) == "table" and type(fenv.WURST_BRANCH) == "string" and fenv.WURST_BRANCH ~= "" then
            override = fenv.WURST_BRANCH
        end
    end
    if type(override) == "string" and override ~= "" then
        RUNTIME_BRANCH = (override:gsub("^refs/heads/", ""))
    end
end
local RUNTIME_RAW_BASE: string =
    "https://raw.githubusercontent.com/XzAngel19/ARandomMenu/refs/heads/"
        .. RUNTIME_BRANCH
        .. "/"
local RUNTIME_SAFETY_SOURCE_URL: string = RUNTIME_RAW_BASE .. "src/Wurst.lua"

-- v192: the build number shown in the menu has ONE source, this stamp. "v193"
-- renders as "0.192" in the window titles and as "0.192 Release" next to the
-- product name, so bumping the stamp moves every label at once -- the player
-- asked for "0.191" (no "Version" word) tied to the product line that used to
-- carry a different number, and for the two to never drift apart again.
local SOURCE_STAMP: string = "v199-20261226-tidy"

local BUILD_NUMBER: string? = string.match(SOURCE_STAMP, "^v(%d+)")
local BUILD_LABEL: string = if BUILD_NUMBER then "0." .. BUILD_NUMBER else "0.0"

local BOOT_STARTED_AT: number = os.clock()

local PRODUCT = {
    name = "Wurst",
    -- Derived, never hardcoded: "0.192 Release" for the stamp above.
    version = BUILD_LABEL .. " Release",

    logPrefix = "Wurst",
    guiName = "Wurst",
    blurName = "WurstBlur",
    storageFolder = "Wurst",
}

-- The other files in loader/ are inlined here by tools/build_loader.py. They sit
-- outside bootstrap() on purpose: each has its own function frame (Luau allows
-- 200 locals per function) and sees only what it is handed in `deps`.
local include: (name: string) -> any = nil :: any --@loader-parts

local createRuntimeDestructor: any = include("destructor")

local function bootstrap(): ()
local executorGlobals: any = getfenv()

local DEBUG_LOGS: boolean = (function(): boolean
    local getGenv: any = executorGlobals.getgenv
    if type(getGenv) == "function" then
        local ok: boolean, genv: any = pcall(getGenv)
        if ok and type(genv) == "table" then
            return genv.WURST_DEBUG == true
        end
    end
    return false
end)()
local realPrint: any = executorGlobals.print
local realWarn: any = executorGlobals.warn
local print = function(...: any): ()
    if DEBUG_LOGS then
        realPrint(...)
    end
end
local warn = function(...: any): ()
    if DEBUG_LOGS then
        realWarn(...)
    end
end

local function cloneReference(instance: any): any
    if type(executorGlobals.cloneref) == "function" then
        local success: boolean, cloned: any = pcall(executorGlobals.cloneref, instance)
        if success then
            return cloned
        end
    end
    return instance
end

local Players: Players = cloneReference(game:GetService("Players"))
local UserInputService: UserInputService = cloneReference(game:GetService("UserInputService"))
local TweenService: TweenService = cloneReference(game:GetService("TweenService"))
local Lighting: Lighting = cloneReference(game:GetService("Lighting"))
local RunService: RunService = cloneReference(game:GetService("RunService"))
local HttpService: HttpService = cloneReference(game:GetService("HttpService"))
local CollectionService: CollectionService = cloneReference(game:GetService("CollectionService"))
local Stats: Stats = cloneReference(game:GetService("Stats"))
local LocalPlayer: Player = (function(): Player

    local player: any = Players.LocalPlayer
    while player == nil do
        task.wait(0.1)
        player = Players.LocalPlayer
    end
    return player :: Player
end)()
local PlayerGui: PlayerGui = LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui

local GUI_NAME = PRODUCT.guiName
local BLUR_NAME = PRODUCT.blurName
local CONFIG_FOLDER = PRODUCT.storageFolder
local CONFIG_PROFILE_FOLDER = CONFIG_FOLDER .. "/Profiles"
local CONFIG_GAME_ID: string = tostring(game.GameId > 0 and game.GameId or game.PlaceId)
local CONFIG_FILE_LUA = CONFIG_PROFILE_FOLDER .. "/Game_" .. CONFIG_GAME_ID .. ".lua"
local CONFIG_FILE_BAK = CONFIG_FILE_LUA .. ".bak"
local CONFIG_FILE = CONFIG_PROFILE_FOLDER
    .. "/Game_"
    .. CONFIG_GAME_ID
    .. ".Config"
local REPOSITORY_RAW_BASE = RUNTIME_RAW_BASE

local Games: any = include("games")({})
local GAME_MODULES = Games.modules
local GAME_CHECK = Games.check

local ThemePart: any = include("theme")({})
local Theme = ThemePart.Theme
local ThemeEngine = ThemePart.ThemeEngine

local DEFAULT_HEADER_COLOR: Color3 = Theme.text
local DEFAULT_MENU_COLOR: Color3 = Theme.background
local DEFAULT_SURFACE_COLOR: Color3 = Theme.surface
local DEFAULT_BORDER_COLOR: Color3 = Theme.outline

-- One table, not four locals: applyInterfaceFont swaps these while the menu is
-- open and every reader has to see the current value.
local Fonts: {[string]: Font} = {
    title = Font.new(
        "rbxasset://fonts/families/BuilderSans.json",
        Enum.FontWeight.Bold,
        Enum.FontStyle.Normal
    ),
    body = Font.new(
        "rbxasset://fonts/families/BuilderSans.json",
        Enum.FontWeight.Regular,
        Enum.FontStyle.Normal
    ),
    control = Font.new(
        "rbxasset://fonts/families/BuilderSans.json",
        Enum.FontWeight.SemiBold,
        Enum.FontStyle.Normal
    ),
}
Fonts.valve = Fonts.control
local TEXT_BASE_MULTIPLIER: number = 1.35
local TEXT_SCALE_MINIMUM: number = 0.8
local TEXT_SCALE_MAXIMUM: number = 1.2
local IS_MOBILE_DEVICE: boolean = UserInputService.TouchEnabled
    and not UserInputService.KeyboardEnabled

local suppressTouchControls: any = include("touch_controls")({
    PlayerGui = PlayerGui,
    UserInputService = UserInputService,
})

local Config: any = include("config")({
    CONFIG_FOLDER = CONFIG_FOLDER,
    CONFIG_PROFILE_FOLDER = CONFIG_PROFILE_FOLDER,
    CONFIG_GAME_ID = CONFIG_GAME_ID,
    CONFIG_FILE = CONFIG_FILE,
    CONFIG_FILE_LUA = CONFIG_FILE_LUA,
    CONFIG_FILE_BAK = CONFIG_FILE_BAK,
    HttpService = HttpService,
})
local configData = Config.configData
local loadConfig = Config.loadConfig
local saveConfigNow = Config.saveConfigNow
local queueConfigSave = Config.queueConfigSave
local flushConfigSave = Config.flushConfigSave
local closeConfigSave = Config.closeConfigSave
local colorFromConfig = Config.colorFromConfig
local colorToConfig = Config.colorToConfig
local sharedRuntimeGenv = Config.sharedRuntimeGenv
local setConfigWriteGuard = Config.setConfigWriteGuard

-- Tear down the previous instance synchronously, before reading its profile.
-- This also works when Roblox defers AncestryChanged delivery.
local previousGenv: any = sharedRuntimeGenv()
local previousRuntime: any = previousGenv and previousGenv.WURST_RUNTIME
if type(previousRuntime) == "table" and type(previousRuntime.Destruct) == "function" then
    pcall(previousRuntime.Destruct)
end

local function findExistingGui()
    local locations = {PlayerGui}

    local coreGuiOk, coreGui = pcall(function()
        return game:GetService("CoreGui")
    end)

    if coreGuiOk and coreGui then
        table.insert(locations, coreGui)
    end

    if type(gethui) == "function" then
        local hiddenGuiOk, hiddenGui = pcall(gethui)
        if hiddenGuiOk and hiddenGui then
            table.insert(locations, hiddenGui)
        end
    end

    for _, location in ipairs(locations) do

        local existing = location:FindFirstChild(GUI_NAME)
        while existing do
            existing:Destroy()
            existing = location:FindFirstChild(GUI_NAME)
        end
    end
end

findExistingGui()
loadConfig()

local oldBlur = Lighting:FindFirstChild(BLUR_NAME)
if oldBlur then
    oldBlur:Destroy()
end

local MenuBlur: any = nil
pcall(function(): ()
    MenuBlur = Instance.new("BlurEffect")
    MenuBlur.Name = BLUR_NAME
    MenuBlur.Size = 14
    MenuBlur.Enabled = false
    MenuBlur.Parent = Lighting
end)

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true

ScreenGui.AutoLocalize = false
ScreenGui.DisplayOrder = 999999
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui:SetAttribute("BuildId", "0001-S17")

local function parentScreenGui()

    local protector: any = (getfenv() :: any).syn
    if type(protector) == "table" and type(protector.protect_gui) == "function" then
        pcall(protector.protect_gui, ScreenGui)
    end
    if type(gethui) == "function" then
        local hiddenGuiOk, hiddenGui = pcall(gethui)
        if hiddenGuiOk and hiddenGui then
            local parented = pcall(function()
                ScreenGui.Parent = hiddenGui
            end)
            if parented then
                return
            end
        end
    end

    local coreGuiOk, coreGui = pcall(function()
        return game:GetService("CoreGui")
    end)

    if coreGuiOk and coreGui then
        local parented = pcall(function()
            ScreenGui.Parent = coreGui
        end)
        if parented then
            return
        end
    end

    ScreenGui.Parent = PlayerGui
end

parentScreenGui()

local PopupLayer: Frame = Instance.new("Frame")
PopupLayer.Name = "PopupLayer"
PopupLayer.Active = false
PopupLayer.BackgroundTransparency = 1
PopupLayer.BorderSizePixel = 0
PopupLayer.Size = UDim2.fromScale(1, 1)
PopupLayer.ZIndex = 150
PopupLayer.Parent = ScreenGui

-- One-time reset of old automatic key defaults. Future explicit assignments
-- remain persisted; movement controls such as Fly's up/down are not shortcuts.
if configData.ui.unboundKeyDefaultsVersion ~= 1 then
    for key: string, value: any in pairs(configData.values) do
        if string.sub(key, 1, 9) == "Shortcut."
            or (type(value) == "string" and string.match(string.lower(key), "%.%w*key$")) then
            configData.values[key] = "Unknown"
        end
    end
    configData.ui.unboundKeyDefaultsVersion = 1
end
-- Restore the menu-only default removed in v34; module shortcuts stay unbound.
if configData.ui.menuKeyRestoreVersion ~= 1 then
    if not configData.ui.toggleKey or configData.ui.toggleKey == "Unknown" then
        configData.ui.toggleKey = "RightShift"
    end
    configData.ui.menuKeyRestoreVersion = 1
end
local savedToggleKey = Enum.KeyCode.RightShift
if type(configData.ui.toggleKey) == "string" then
    pcall(function()
        savedToggleKey = Enum.KeyCode[configData.ui.toggleKey]
            or Enum.KeyCode.RightShift
    end)
end

local state: any = {

    -- Diagnostics use the same boot flag in release and debug builds.
    debug = DEBUG_LOGS,
    visible = false,
    isMobile = IS_MOBILE_DEVICE,
    guiStyle = "Default",
    mobileMenuButtonVisible = true,
    toggleKey = savedToggleKey,
    waitingForKey = false,
    keyCaptureCallback = nil,
    headerColor = DEFAULT_HEADER_COLOR,
    menuColor = DEFAULT_MENU_COLOR,
    hookFunction = (getfenv() :: any).hookfunction,
    hookMetamethod = (getfenv() :: any).hookmetamethod,
    getNamecallMethod = (getfenv() :: any).getnamecallmethod,
    checkCaller = (getfenv() :: any).checkcaller,
    newCClosure = (getfenv() :: any).newcclosure,
    fireTouchInterest = (getfenv() :: any).firetouchinterest,
    requireModule = require,
    uiConnections = {} :: {RBXScriptConnection},
    gameModulePaths = {} :: {[string]: {string}},
}

state.activeGameName = Games.active

state.textScale = configData.ui.textScaleCalibrationVersion == 2
    and math.clamp(
        tonumber(configData.ui.textScale) or 1,
        TEXT_SCALE_MINIMUM,
        TEXT_SCALE_MAXIMUM
    )
    or 1
state.animationsEnabled = configData.ui.animationsEnabled ~= false

state.mobileButtonSize = math.clamp(
    tonumber(configData.ui.mobileButtonSize) or 52,
    28,
    120
)
configData.ui.guiStyle = nil

if configData.ui.wurstSchema ~= 3 then
    if configData.ui.wurstSchema ~= 2 then

        configData.values["ClickGUI.Maxheight"] = nil
        configData.values["ClickGUI.Maxsettingsheight"] = nil
        configData.values["ClickGUI.Opacity"] = nil
        configData.values["ClickGUI.Tooltipopacity"] = nil
        configData.values["WurstLogo.Background"] = nil
        configData.values["WurstLogo.Text"] = nil
        configData.values["WurstLogo.Visibility"] = nil
    end

    configData.ui.wurstSchema = 3
    configData.ui.windows = {}
    queueConfigSave()
end
configData.ui.textScaleCalibrationVersion = 2

state.menuStyle = "Wurst"

-- v162: the menu's own scale is remembered. It is a plain number, applied to
-- the same ThemeEngine.shape.scale the ClickGui already uses for its UIScale,
-- so nothing else in the UI has to know about it.
do
    local savedScale: any = configData.values["UI.MenuScale"]
    if type(savedScale) == "number" and savedScale == savedScale then
        ThemeEngine.shape.scale = math.clamp(savedScale, 0.7, 1.3)
    end
end

if configData.values["UI.CodeFaceMigration"] ~= 1 then
    configData.values["UI.CodeFaceMigration"] = 1
    if configData.values.interfaceFont ~= nil
        and configData.values.interfaceFont ~= "Code" then
        configData.values.interfaceFont = "Code"
    end
    if configData.values["UI.FontPack"] ~= nil
        and configData.values["UI.FontPack"] ~= "Code" then
        configData.values["UI.FontPack"] = "Code"
    end
    queueConfigSave()
end

state.fontPack = "Code"

local persistenceGenv: any = include("teleport")({
    CONFIG_FOLDER = CONFIG_FOLDER,
    CONFIG_PROFILE_FOLDER = CONFIG_PROFILE_FOLDER,
    CONFIG_GAME_ID = CONFIG_GAME_ID,
    HttpService = HttpService,
    LocalPlayer = LocalPlayer,
    PRODUCT = PRODUCT,
    RUNTIME_BRANCH = RUNTIME_BRANCH,
    RUNTIME_RAW_BASE = RUNTIME_RAW_BASE,
    configData = configData,
    realWarn = realWarn,
    setConfigWriteGuard = setConfigWriteGuard,
    sharedRuntimeGenv = sharedRuntimeGenv,
    state = state,
    warn = warn,
})

state.menuStyleListeners = {} :: {(string) -> ()}

state.SetMenuStyle = function(style: string, openImmediately: boolean?): ()
    if style ~= "Wurst" and style ~= "Navigator" then
        return
    end
    state.menuStyle = style
    configData.values["UI.MenuStyle"] = style
    queueConfigSave()
    local navigator: any = state.navigator
    local navigatorOpen: boolean = navigator ~= nil
        and navigator.root ~= nil
        and navigator.root.Visible == true
    if style == "Wurst" then
        if navigatorOpen and type(navigator.Close) == "function" then
            navigator.Close()
        end
        if openImmediately and not state.visible then
            state.setMenuVisible(true)
        end
    else
        if state.visible then
            state.setMenuVisible(false)
        end
        if openImmediately and navigator
            and type(navigator.Open) == "function" then
            navigator.Open()
        end
    end
    for _, listener: (string) -> () in ipairs(state.menuStyleListeners) do
        pcall(listener, style)
    end
end

state.openMenuSurface = function(): ()
    if state.menuStyle == "Navigator" then
        local navigator: any = state.navigator
        if navigator and navigator.root and navigator.root.Visible then
            navigator.Close()
            return
        end

        if state.visible then
            state.setMenuVisible(false)
        end
        if navigator and type(navigator.Open) == "function" then
            navigator.Open()
            return
        end
    end

    local navigator: any = state.navigator
    if navigator and navigator.root and navigator.root.Visible
        and type(navigator.Close) == "function" then
        navigator.Close()
    end
    state.setMenuVisible(not state.visible)
end

-- Camera replacement can briefly expose a zero-sized viewport. Keep the last
-- valid size so the menu is not rescaled or moved during that transition.
local function validLayoutViewport(viewport: any): boolean
    return viewport ~= nil and type(viewport.X) == "number" and type(viewport.Y) == "number"
        and viewport.X > 1 and viewport.Y > 1
        and viewport.X < math.huge and viewport.Y < math.huge
end
local bootViewport: any = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
state.layoutViewport = if validLayoutViewport(bootViewport) then bootViewport else Vector2.new(1280, 720)
state.layout = computeLayoutMetrics(state.layoutViewport, UserInputService.TouchEnabled)
state.layoutListeners = {} :: {(LayoutMetrics) -> ()}

state.onLayout = function(listener: (LayoutMetrics) -> ()): ()
    table.insert(state.layoutListeners, listener)
end

state.refreshLayout = function(force: boolean?): boolean
    local camera: Camera? = workspace.CurrentCamera
    local viewport: any = camera and camera.ViewportSize
    if not validLayoutViewport(viewport) then
        if force then state.layoutNeedsRefresh = true end
        return false
    end
    local nextLayout: LayoutMetrics = computeLayoutMetrics(viewport, UserInputService.TouchEnabled)
    local previous: LayoutMetrics = state.layout
    local previousViewport: Vector2 = state.layoutViewport
    local forceRefresh: boolean = force == true or state.layoutNeedsRefresh == true
    state.layoutNeedsRefresh = false
    if not forceRefresh
        and previous.mode == nextLayout.mode
        and previous.cardHeight == nextLayout.cardHeight
        and previousViewport.X == viewport.X and previousViewport.Y == viewport.Y then
        return true
    end
    state.layoutViewport = viewport
    state.layout = nextLayout
    for _, listener: (LayoutMetrics) -> () in ipairs(state.layoutListeners) do
        local ok: boolean, failure: any = pcall(listener, nextLayout)
        if not ok then
            warn("[" .. PRODUCT.name .. "] layout listener: " .. tostring(failure))
        end
    end
    return true
end

local function trackUiConnection(
    connection: RBXScriptConnection
): RBXScriptConnection
    table.insert(state.uiConnections, connection)
    return connection
end

local setMenuCursorUnlocked: any = include("menu_visibility")({
    LocalPlayer = LocalPlayer,
    MenuBlur = MenuBlur,
    UserInputService = UserInputService,
    state = state,
    trackUiConnection = trackUiConnection,
})

include("assets")({
    CONFIG_FOLDER = CONFIG_FOLDER,
    Fonts = Fonts,
    PRODUCT = PRODUCT,
    REPOSITORY_RAW_BASE = REPOSITORY_RAW_BASE,
    ScreenGui = ScreenGui,
    configData = configData,
    executorGlobals = executorGlobals,
    print = print,
    queueConfigSave = queueConfigSave,
    state = state,
    warn = warn,
})

local registeredText = {}
local SectionManager: any = include("sections")({
    PRODUCT = PRODUCT,
    print = print,
    state = state,
    warn = warn,
})

local function create(className, properties)
    local object = Instance.new(className)

    for property, value in pairs(properties or {}) do
        if property ~= "Parent" then
            object[property] = value
        end
    end

    if object:IsA("TextLabel")
        or object:IsA("TextButton")
        or object:IsA("TextBox") then
        object.AutoLocalize = false
    end

    if properties and properties.Parent then
        object.Parent = properties.Parent
    end

    return object
end

local function cornerRadius(_radius: number): UDim
    return UDim.new(0, 0)
end

local function addRoundedStyle(
    object: GuiObject,
    radius: number,
    strokeTransparency: number?
): (UICorner, UIStroke)
    local corner: UICorner = Instance.new("UICorner")
    corner.Name = "StyleCorner"
    corner.CornerRadius = cornerRadius(radius)
    corner.Parent = object

    local stroke: UIStroke = Instance.new("UIStroke")
    stroke.Name = "StyleStroke"
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Color = Theme.outline
    stroke.Thickness = 1
    stroke.Transparency = strokeTransparency or 0.45
    stroke.Parent = object
    return corner, stroke
end

include("bitmap_text")({
    Fonts = Fonts,
    HttpService = HttpService,
    PRODUCT = PRODUCT,
    PopupLayer = PopupLayer,
    Theme = Theme,
    create = create,
    print = print,
    state = state,
    warn = warn,
})

state.registeredTextIndex = setmetatable({}, {__mode = "k"}) :: any

local function registerText(
    object: TextLabel | TextButton | TextBox,
    normalSize: number
): TextLabel | TextButton | TextBox
    local entry: any = {
        object = object,
        normalSize = normalSize,
    }
    table.insert(registeredText, entry)
    state.registeredTextIndex[object] = entry

    object.TextSize = math.round(
        normalSize * TEXT_BASE_MULTIPLIER * state.textScale
    )
    return object
end

local function fitTextSize(object: any, requested: number): number
    local height: number = object.AbsoluteSize.Y
    if height <= 0 then
        local vertical: UDim = object.Size.Y
        height = vertical.Scale == 0 and vertical.Offset or 0
    end
    if height <= 0 then
        return requested
    end
    return math.max(7, math.min(requested, math.floor((height - 2) / 1.2)))
end
state.fitTextSize = fitTextSize

state.setTextMetric = function(object: any, normalSize: number): ()
    local entry: any = state.registeredTextIndex[object]
    if entry then
        entry.normalSize = normalSize
    end
    object.TextSize = fitTextSize(
        object,
        math.round(normalSize * TEXT_BASE_MULTIPLIER * state.textScale)
    )
end

local function makeTextLabel(
    parent: Instance,
    text: string,
    normalSize: number?
): TextLabel

    return registerText(create("TextLabel", {
        Parent = parent,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        FontFace = Fonts.body,
        Text = text,
        TextColor3 = Theme.text,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
    }), normalSize or 14) :: TextLabel
end

local function makeButton(
    parent: Instance,
    text: string,
    normalSize: number?
): TextButton
    local isDefaultStyle: boolean = state.guiStyle == "Default"
    local button = registerText(create("TextButton", {
        Parent = parent,
        AutoButtonColor = false,
        ClipsDescendants = true,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundColor3 = isDefaultStyle
            and Theme.button
            or DEFAULT_SURFACE_COLOR,
        BorderSizePixel = 0,
        FontFace = Fonts.control,
        Text = text,
        TextColor3 = isDefaultStyle
            and Theme.text
            or Theme.text,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
    }), normalSize or 14)

    addRoundedStyle(button, 9, 0.48)
    button:SetAttribute(
        "IdleColor",
        isDefaultStyle and Theme.button or DEFAULT_SURFACE_COLOR
    )
    button:SetAttribute(
        "HoverColor",
        isDefaultStyle and Theme.buttonHover or Theme.surfaceHover
    )
    button:SetAttribute(
        "PressedColor",
        isDefaultStyle and Theme.buttonPressed or Theme.surfacePressed
    )

    trackUiConnection(button.MouseEnter:Connect(function()
        if button:GetAttribute("NoHover") or button:GetAttribute("Disabled") then
            return
        end
        local configuredHover: any = button:GetAttribute("HoverColor")
        local hoverColor: Color3 = typeof(configuredHover) == "Color3"
            and configuredHover
            or Theme.surfaceHover
        TweenService:Create(
            button,
            TweenInfo.new(UI_MOTION.base, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {BackgroundColor3 = hoverColor}
        ):Play()
    end))

    trackUiConnection(button.MouseLeave:Connect(function()
        if button:GetAttribute("NoHover") then
            return
        end
        local selectedColor: any = button:GetAttribute("SelectedColor")
        local configuredIdle: any = button:GetAttribute("IdleColor")
        local targetColor: Color3 = button:GetAttribute("Selected")
            and (typeof(selectedColor) == "Color3" and selectedColor or Theme.accentSoft)
            or (typeof(configuredIdle) == "Color3"
                and configuredIdle
                or DEFAULT_SURFACE_COLOR)

        TweenService:Create(
            button,
            TweenInfo.new(UI_MOTION.base, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {BackgroundColor3 = targetColor}
        ):Play()
    end))

    trackUiConnection(button.MouseButton1Down:Connect(function(): ()
        if button:GetAttribute("Disabled")
            or button:GetAttribute("NoPressEffect") then
            return
        end
        local configuredPressed: any = button:GetAttribute("PressedColor")
        local pressedColor: Color3 = typeof(configuredPressed) == "Color3"
            and configuredPressed
            or Theme.surfacePressed
        TweenService:Create(
            button,
            TweenInfo.new(0.08, Enum.EasingStyle.Quad),
            {BackgroundColor3 = pressedColor}
        ):Play()
    end))

    trackUiConnection(button.MouseButton1Up:Connect(function(): ()
        if button:GetAttribute("Disabled")
            or button:GetAttribute("NoPressEffect") then
            return
        end
        local selectedColor: any = button:GetAttribute("SelectedColor")
        local configuredHover: any = button:GetAttribute("HoverColor")
        local targetColor: Color3 = button:GetAttribute("Selected")
            and (typeof(selectedColor) == "Color3" and selectedColor or Theme.accentSoft)
            or (typeof(configuredHover) == "Color3"
                and configuredHover
                or Theme.surfaceHover)
        TweenService:Create(
            button,
            TweenInfo.new(UI_MOTION.fast, Enum.EasingStyle.Quad),
            {BackgroundColor3 = targetColor}
        ):Play()
    end))

    return button :: TextButton
end

local Controls: any = include("controls")({
    Fonts = Fonts,
    Theme = Theme,
    TweenService = TweenService,
    UI_MOTION = UI_MOTION,
    addRoundedStyle = addRoundedStyle,
    create = create,
    registerText = registerText,
    state = state,
    trackUiConnection = trackUiConnection,
})
local applyKeySlotStyle = Controls.applyKeySlotStyle
local beginKeyCapture = Controls.beginKeyCapture
local createToggleSwitch = Controls.createToggleSwitch
local makeTextBox = Controls.makeTextBox
local setKeySlotCapture = Controls.setKeySlotCapture
local setToggleSwitch = Controls.setToggleSwitch

local notify: any = include("toasts")({
    Fonts = Fonts,
    PRODUCT = PRODUCT,
    ScreenGui = ScreenGui,
    Theme = Theme,
    TweenService = TweenService,
    UI_RADIUS = UI_RADIUS,
    cornerRadius = cornerRadius,
    create = create,
    makeTextLabel = makeTextLabel,
    print = print,
    state = state,
    warn = warn,
})

local CardBin: Frame = (create("Frame", {
    Parent = ScreenGui,
    Name = "CardBin",
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Size = UDim2.fromScale(1, 1),
    Visible = false,
}) :: any) :: Frame

state.trsScroll = CardBin
state.vdScroll = CardBin
state.mvsdScroll = CardBin
state.bedFightScroll = CardBin

print("[" .. PRODUCT.logPrefix .. ":Bootstrap] Base GUI visible; building universal features")

local universalFeatures = {}
local movementFeatures = {}

state.movementFeatures = movementFeatures
local mm2Features = {}
state.trsFeatures = {}

state.vdFeatures = {}
state.bedFightFeatures = {}
state.bedWarsFeatures = {}
state.mvsdFeatures = {}
local allFeatures: {any} = {}
local featureConnections = {}

state.onLayout(function(): ()
    for _, feature: any in ipairs(allFeatures) do
        if type(feature.applyLayout) == "function" then
            local ok: boolean, failure: any = pcall(feature.applyLayout)
            if not ok then
                warn("[" .. PRODUCT.name .. "] card layout: " .. tostring(failure))
            end
        end
    end
end)
include("launcher")({
    Fonts = Fonts,
    ScreenGui = ScreenGui,
    Theme = Theme,
    TweenService = TweenService,
    UI_MOTION = UI_MOTION,
    UserInputService = UserInputService,
    configData = configData,
    create = create,
    queueConfigSave = queueConfigSave,
    state = state,
    trackUiConnection = trackUiConnection,
})

local TaskManager: any = include("task_manager")({
    PRODUCT = PRODUCT,
    RunService = RunService,
    state = state,
    warn = warn,
})

local function disconnectFeatureConnection(name)
    local connection = featureConnections[name]
    if connection then
        connection:Disconnect()
        featureConnections[name] = nil
    end
end

local function getCharacterParts()
    local character = LocalPlayer.Character
    if not character then
        return nil, nil, nil
    end

    return character,
        character:FindFirstChildOfClass("Humanoid"),
        character:FindFirstChild("HumanoidRootPart")
end

include("player_input")({
    LocalPlayer = LocalPlayer,
    UserInputService = UserInputService,
    getCharacterParts = getCharacterParts,
    state = state,
    trackUiConnection = trackUiConnection,
})

local function getFeatureCardParent(_container: Instance): Instance
    return CardBin
end

local function applyFeaturePresentation(feature: any, isDefault: boolean): ()

    if feature.kind == "hold" then
        feature.enabled = feature.active == true
    end
    if state.applyCardSkin then
        state.applyCardSkin(feature, false)
    end
    if feature.options then
        feature.options.BackgroundTransparency = 1
    end

    if feature.shortcutButton then
        feature.shortcutButton.BackgroundColor3 = isDefault
            and Theme.surface
            or Theme.surfaceRaised

        local inertSlot: boolean = feature.kind == "group"
        feature.shortcutButton.BackgroundTransparency = inertSlot
            and 0.86
            or (isDefault and 0.54 or 1)
        feature.shortcutButton.TextTransparency = inertSlot and 1 or 0
        feature.shortcutButton.TextColor3 = isDefault
            and Theme.text
            or Theme.text
    end
end
state.applyCardSkin = function(feature: any, hovered: boolean?): ()
    local row: Frame? = feature.row
    if not row then
        return
    end
    local resolvedRow: Frame = row :: Frame
    local isHovered: boolean = hovered == true
    local isOn: boolean = feature.enabled == true

    local surface: number
    local titleTransparency: number = 0
    local titleColor: Color3 = Theme.text

    local fill: Color3 = Theme.surface

    if feature.isCategory then

        surface = isHovered and 0.3 or 0.5
        titleColor = Theme.text
        titleTransparency = 0
    elseif feature.isAction then
        surface = isHovered and 0.3 or 0.5
    elseif feature.isHoldAction then

        fill = isOn and Theme.enabled or Theme.surface
        surface = isOn and 0 or (isHovered and 0.3 or 0.5)
        titleColor = isOn and Theme.enabledText or Theme.text
    else
        fill = isOn and Theme.enabled or Theme.surface
        surface = isOn and 0 or (isHovered and 0.3 or 0.5)
        titleColor = isOn and Theme.enabledText or Theme.text
    end

    resolvedRow.BackgroundColor3 = fill
    resolvedRow.BackgroundTransparency = surface

    if feature.drawTitle then
        -- Rainbow changes fills, not glyph topology. Reuse existing bitmap
        -- titles unless their actual colour/opacity changed.
        if feature.lastTitleColor ~= titleColor or feature.lastTitleTransparency ~= titleTransparency then
            feature.lastTitleColor = titleColor
            feature.lastTitleTransparency = titleTransparency
            feature.drawTitle(titleColor, titleTransparency)
        end
    elseif feature.title then
        local titleLabel: TextLabel = feature.title :: TextLabel
        titleLabel.TextColor3 = titleColor
        titleLabel.TextTransparency = titleTransparency
    end
end

ThemeEngine.OnChange(function(_name, changed): ()
    for _, feature: any in ipairs(allFeatures) do
        if feature.row then
            pcall(state.applyCardSkin, feature, false)
        end
    end
    -- Palette changes (Background/Accent/Text/Enabled) must also repaint the
    -- option checkboxes that were already on screen.
    if type(state.optionThemeRefresh) == "function" then
        pcall(state.optionThemeRefresh, changed)
    end
end)

local function refreshFeatureToggle(feature: any): ()
    if feature.isHoldAction then
        feature.enabled = feature.active == true
    end
    state.applyCardSkin(feature, false)
    if type(feature.syncBindSquare) == "function" then
        feature.syncBindSquare()
    end
    if state.floatingUi then
        state.floatingUi.refreshFeature(feature)
    end
    if state.navigator and state.navigator.refreshFeature then
        state.navigator.refreshFeature(feature)
    end
end

local function runActionButton(
    button: TextButton,
    idleText: string,
    callback: () -> (),
    successMessage: string,
    errorPrefix: string
): ()
    if button:GetAttribute("Running") == true then
        return
    end
    button:SetAttribute("Running", true)
    button:SetAttribute("Disabled", true)
    button.Active = false
    button.Text = "Running…"
    button.BackgroundColor3 = state.guiStyle == "Default"
        and Theme.buttonHover
        or Theme.accentSoft

    task.spawn(function(): ()
        local running: boolean = true
        task.spawn(function(): ()
            local frames: {string} = {"Running·", "Running··", "Running···"}
            local frameIndex: number = 1
            while running and button.Parent do
                button.Text = frames[frameIndex]
                frameIndex = frameIndex % #frames + 1
                task.wait(0.22)
            end
        end)

        local success: boolean, errorMessage: any = pcall(callback)
        running = false
        if button.Parent then
            button.Text = success and "Done" or "Failed"
            button.BackgroundColor3 = success and Theme.accentSoft or Theme.negative
        end
        if success then
            notify(successMessage)
        else
            warn(errorPrefix .. ": " .. tostring(errorMessage))
            notify("Error in " .. errorPrefix)
        end
        task.wait(0.45)
        if button.Parent then
            button.Text = idleText
            button.Active = true
            button:SetAttribute("Disabled", false)
            button:SetAttribute("Running", false)
            button.BackgroundColor3 = idleText == "RUN"
                and Theme.accentSoft
                or Theme.surface
        end
    end)
end

local bindActionShortcut: any = include("shortcuts")({
    UserInputService = UserInputService,
    beginKeyCapture = beginKeyCapture,
    configData = configData,
    notify = notify,
    queueConfigSave = queueConfigSave,
    state = state,
    trackUiConnection = trackUiConnection,
})

include("game_bridge")({
    LocalPlayer = LocalPlayer,
    state = state,
})

state.featureTooltip = create("TextLabel", {
    TextTruncate = Enum.TextTruncate.AtEnd,
    ClipsDescendants = true,
    Parent = PopupLayer,
    Name = "FeatureTooltip",
    Active = false,
    AutomaticSize = Enum.AutomaticSize.None,
    BackgroundColor3 = Theme.surface,
    BackgroundTransparency = 0.04,
    BorderColor3 = Color3.fromRGB(58, 58, 58),
    BorderSizePixel = 1,
    FontFace = Fonts.body,
    Size = UDim2.fromOffset(320, 30),
    Text = "",
    TextColor3 = Color3.fromRGB(205, 205, 205),
    TextSize = 11,
    TextWrapped = true,
    Visible = false,
    ZIndex = 250,
}) :: TextLabel

create("UIPadding", {
    Parent = state.featureTooltip,
    PaddingBottom = UDim.new(0, 5),
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8),
    PaddingTop = UDim.new(0, 5),
})

state.tooltipToken = 0

local findPlayerByText: (string) -> Player? = function(text: string): Player?
    local query: string = string.lower(text)
    if query == "" then
        return nil
    end
    local players: {Player} = Players:GetPlayers()
    for pass: number = 1, 3 do
        for _, player: Player in ipairs(players) do
            local name: string = string.lower(player.Name)
            local displayName: string = string.lower(player.DisplayName)
            local matched: boolean = pass == 1
                and (name == query or displayName == query)
                or pass == 2
                and (name:sub(1, #query) == query
                    or displayName:sub(1, #query) == query)
                or (name:find(query, 1, true) ~= nil
                    or displayName:find(query, 1, true) ~= nil)
            if matched then
                return player
            end
        end
    end
    return nil
end
local performFling: (Player) -> () = function(_target: Player): () end

state.isProtectedTarget = function(_targetPlayer: Player): boolean
    return false
end

local MM2Scroll: Frame = CardBin

type GameModule = {
    Name: string,
    PlaceId: number,
    Events: {[string]: any},
    Initialized: boolean,
    init: (runtime: any) -> any,
    destroy: () -> (),
}

type ModuleDiagnostics = {
    uiBindings: number,
    taskBindings: number,
}

state.logBootstrap = function(message: string): ()
    print("[" .. PRODUCT.logPrefix .. ":Bootstrap] " .. message)
end

print("[" .. PRODUCT.logPrefix .. "] build loader-v3 · " .. SOURCE_STAMP)

state.logBootstrapError = function(message: string): ()
    warn("[" .. PRODUCT.logPrefix .. ":Bootstrap] " .. message)
end

local widgetBuilders: any = nil

local function createGameModuleEnvironment(
    diagnostics: ModuleDiagnostics
): any
    local baseEnvironment: any = getfenv()
    local function recordBinding(callback: (...any) -> any): (...any) -> any
        return function(...: any): any
            diagnostics.uiBindings += 1
            return callback(...)
        end
    end
    local environment: any = {
        game = game,
        workspace = workspace,

        print = print,
        warn = warn,
        Players = Players,
        UserInputService = UserInputService,
        TweenService = TweenService,
        Lighting = Lighting,
        StarterGui = game:GetService("StarterGui"),
        RunService = RunService,
        HttpService = HttpService,
        CollectionService = CollectionService,
        Stats = Stats,
        LocalPlayer = LocalPlayer,
        PlayerGui = PlayerGui,
        ScreenGui = ScreenGui,

        PRODUCT = PRODUCT,
        Theme = Theme,

        ThemeEngine = ThemeEngine,

        GAME_CHECK = GAME_CHECK,

        CONTROL_FONT = Fonts.control,
        TITLE_FONT = Fonts.title,
        THIN_FONT = Fonts.body,
        DEFAULT_HEADER_COLOR = DEFAULT_HEADER_COLOR,
        DEFAULT_SURFACE_COLOR = DEFAULT_SURFACE_COLOR,
        DEFAULT_BORDER_COLOR = DEFAULT_BORDER_COLOR,
        state = state,

        services = nil,
        configData = configData,
        queueConfigSave = queueConfigSave,
        flushConfigSave = flushConfigSave,
        create = create,
        BUILD_LABEL = BUILD_LABEL,
        suppressTouchControls = suppressTouchControls,
        makeTextLabel = makeTextLabel,
        makeButton = makeButton,
        makeTextBox = makeTextBox,
        notify = notify,

        isMenuOwned = function(instance: Instance): boolean
            return instance:IsDescendantOf(ScreenGui)
        end,
        TaskManager = TaskManager,
        featureConnections = featureConnections,
        disconnectFeatureConnection = disconnectFeatureConnection,
        getCharacterParts = getCharacterParts,

        cloneReference = cloneReference,

        PopupLayer = PopupLayer,
        UI_RADIUS = UI_RADIUS,
        UI_MOTION = UI_MOTION,
        cornerRadius = cornerRadius,
        setKeySlotCapture = setKeySlotCapture,

        SettingsPage = CardBin,
        getFeatureCardParent = getFeatureCardParent,

        REPOSITORY_RAW_BASE = REPOSITORY_RAW_BASE,
        RUNTIME_SAFETY_SOURCE_URL = RUNTIME_SAFETY_SOURCE_URL,
        RUNTIME_COMPATIBILITY_MARKER = RUNTIME_COMPATIBILITY_MARKER,
        SOURCE_STAMP = SOURCE_STAMP,

        TEXT_BASE_MULTIPLIER = TEXT_BASE_MULTIPLIER,
        TEXT_SCALE_MINIMUM = TEXT_SCALE_MINIMUM,
        TEXT_SCALE_MAXIMUM = TEXT_SCALE_MAXIMUM,
        registeredText = registeredText,


        FEATURE_CATEGORIES = FEATURE_CATEGORIES,
        categories = {
            order = OFFICIAL_CATEGORIES,
            aliases = CATEGORY_ALIASES,
            default = DEFAULT_FEATURE_CATEGORY,
        },
        DEFAULT_FEATURE_CATEGORY = DEFAULT_FEATURE_CATEGORY,

        OFFICIAL_CATEGORIES = OFFICIAL_CATEGORIES,
        universalFeatures = universalFeatures,
        movementFeatures = movementFeatures,
        applyFeaturePresentation = applyFeaturePresentation,
        refreshFeatureToggle = refreshFeatureToggle,
        VALVE_FONT = Fonts.valve,
        trackUiConnection = trackUiConnection,
        createToggleSwitch = createToggleSwitch,
        setToggleSwitch = setToggleSwitch,
        applyKeySlotStyle = applyKeySlotStyle,
        beginKeyCapture = beginKeyCapture,
        bindActionShortcut = bindActionShortcut,
        runActionButton = runActionButton,
        colorFromConfig = colorFromConfig,
        colorToConfig = colorToConfig,

        registerRoleProvider = state.registerRoleProvider,
        registerTeamProvider = state.registerTeamProvider,
        registerEspExtra = state.registerEspExtra,
        onGameBridge = state.onGameBridge,
        playerRole = state.playerRole,
        teamCheck = state.teamCheck,
        findPlayerByText = findPlayerByText,
        performFling = performFling,
        MM2Scroll = MM2Scroll,
        mm2Features = mm2Features,
        vdFeatures = state.vdFeatures,
        bedFightFeatures = state.bedFightFeatures,
        bedWarsFeatures = state.bedWarsFeatures,
        mvsdFeatures = state.mvsdFeatures,
        allFeatures = allFeatures,
    }

    for builderName: string, builder: any in pairs(widgetBuilders or {}) do
        environment[builderName] = recordBinding(builder)
    end
    return setmetatable(environment, {
        __index = baseEnvironment,
    })
end

local function loadGameModule(
    placeId: number
): (GameModule?, any, ModuleDiagnostics, string?)
    local executorEnvironment: any = getfenv()
    local diagnostics: ModuleDiagnostics = {
        uiBindings = 0,
        taskBindings = 0,
    }
    if type(executorEnvironment.loadstring) ~= "function"
        or type(executorEnvironment.setfenv) ~= "function" then
        return nil, nil, diagnostics, "The executor does not support loadstring/setfenv"
    end

    local moduleName: string = GAME_MODULES[placeId]
        or Games.active
        or tostring(placeId)
    local paths: {string} = state.gameModulePaths[moduleName]
        or {"src/games/" .. moduleName .. "/base.lua"}
    local moduleEnvironment: any = createGameModuleEnvironment(diagnostics)
    -- Game modules get the same services facade the framework environment
    -- uses, so game modules can access services.gameBridge consistently.
    moduleEnvironment.services = state.moduleServices
    local loadedModules: {GameModule} = {}
    local skipped: {string} = {}
    for _, path: string in paths do
        local source: any = nil
        local failure: any = nil
        if type(state.fetchRepositorySource) == "function" then
            source, failure = state.fetchRepositorySource(path)
        else
            local ok: boolean
            ok, source = pcall(function(): string
                return (game :: any):HttpGet(REPOSITORY_RAW_BASE .. path .. "?v=" .. SOURCE_STAMP, true)
            end)
            if not ok then failure = source source = nil end
        end
        if type(source) ~= "string" or #source < 64 then
            local readFile: any = executorEnvironment.readfile
            local localPath: string = "Wurst/" .. path
            local ok: boolean = false
            if type(readFile) == "function" then ok, source = pcall(readFile, localPath) end
            if not ok or type(source) ~= "string" then
                table.insert(skipped, path .. " -> " .. tostring(failure))
                continue
            end
        end
        local chunk: any, compileError: any = executorEnvironment.loadstring(source, "@" .. path)
        if type(chunk) ~= "function" then
            table.insert(skipped, path .. " -> " .. tostring(compileError))
            continue
        end
        executorEnvironment.setfenv(chunk, moduleEnvironment)
        local ok: boolean, loaded: any = pcall(chunk)
        if not ok or type(loaded) ~= "table" or type(loaded.init) ~= "function" or type(loaded.destroy) ~= "function" then
            table.insert(skipped, path .. " -> " .. tostring(loaded))
            continue
        end
        table.insert(loadedModules, loaded)
    end

    if #loadedModules == 0 then
        return nil, nil, diagnostics,
            "No " .. moduleName .. " file loaded (" .. table.concat(skipped, " | ") .. ")"
    end
    for _, reason: string in ipairs(skipped) do
        state.logBootstrapError("Skipped " .. moduleName .. " file " .. reason)
    end
    local composite: any = {Name = moduleName, Initialized = false}
    function composite.init(runtime: any): any
        local initializedCount: number = 0
        local failures: {string} = {}
        for _, loaded: GameModule in loadedModules do
            local ok: boolean, failure: any = pcall(loaded.init, runtime)
            if ok then
                initializedCount += 1
            else

                pcall(loaded.destroy)
                table.insert(failures, tostring(loaded.Name) .. ": " .. tostring(failure))
                state.logBootstrapError(
                    moduleName .. " module " .. tostring(loaded.Name)
                        .. " failed: " .. tostring(failure)
                )
            end
        end
        if initializedCount == 0 then
            error(table.concat(failures, " | "))
        end
        composite.Initialized = true
        return composite
    end
    function composite.destroy(): ()
        for index: number = #loadedModules, 1, -1 do pcall(loadedModules[index].destroy) end
        composite.Initialized = false
    end
    return composite :: GameModule, moduleEnvironment, diagnostics, nil
end

local function registerPlaceModule(
    tabName: string,
    placeId: number
): ()

    if game.PlaceId ~= placeId
        and Games.active ~= GAME_MODULES[placeId] then
        return
    end

    state.logBootstrap(
        "Detected PlaceId: "
            .. tostring(game.PlaceId)
            .. " · module "
            .. tostring(Games.active)
            .. " (" .. Games.source .. ")"
    )
    SectionManager.register(tabName, function(): ()
        local loadedModule: GameModule?, _moduleEnvironment: any,
            diagnostics: ModuleDiagnostics, loadError: string? =
            loadGameModule(GAME_MODULES[game.PlaceId] and game.PlaceId or placeId)
        if not loadedModule then
            state.logBootstrapError(
                "Could not load " .. tabName .. ": " .. tostring(loadError)
            )
            error(loadError or "Could not load the module")
        end
        local taskCountBefore: number = TaskManager.nextId
        local featureCountBefore: number = #allFeatures
        local connectionsBefore: {[string]: boolean} = {}
        for connectionName: string in pairs(featureConnections) do
            connectionsBefore[connectionName] = true
        end
        local runtime: any = {
            Menu = {
                Root = CardBin,
                ScreenGui = ScreenGui,
                Pages = {},
                Components = state.components,
                Notify = notify,
            },
            State = state,
            Services = state.frameworkEnvironment.services,
            TaskManager = TaskManager,
            Diagnostics = diagnostics,
        }
        local initialized: boolean, initError: any = pcall(
            loadedModule.init,
            runtime
        )
        if not initialized then
            loadedModule.Initialized = true
            local rolledBack: boolean, rollbackError: any = pcall(
                loadedModule.destroy
            )
            if not rolledBack then
                state.logBootstrapError(
                    tabName .. " rollback failed: " .. tostring(rollbackError)
                )
            end
            for connectionName: string in pairs(featureConnections) do
                if not connectionsBefore[connectionName] then
                    disconnectFeatureConnection(connectionName)
                end
            end
            for taskId: number, scheduled: any in pairs(TaskManager.tasks) do
                if taskId > taskCountBefore then
                    scheduled.handle:Disconnect()
                end
            end
            for index: number = #allFeatures, featureCountBefore + 1, -1 do
                local feature: any = allFeatures[index]
                if feature.enabled then
                    pcall(feature.onToggle, false)
                end
                if feature.registry then
                    feature.registry[feature.name] = nil
                end
                if feature.row and feature.row.Parent then
                    feature.row:Destroy()
                end

                if feature.settingsWindow then
                    pcall(function(): ()
                        feature.settingsWindow:Destroy()
                    end)
                    feature.settingsWindow = nil
                end
                table.remove(allFeatures, index)

                if state.moduleSearch
                    and type(state.moduleSearch.Unregister) == "function" then
                    state.moduleSearch.Unregister(feature)
                end

                if feature.configKey and state.shortcutBindings then
                    state.shortcutBindings[feature.configKey] = nil
                end
                if state.floatingUi and state.floatingUi.unregisterFeature then
                    state.floatingUi.unregisterFeature(feature)
                end
            end
            state.logBootstrapError(tabName .. " init failed: " .. tostring(initError))
            error(initError)
        end
        diagnostics.taskBindings = TaskManager.nextId - taskCountBefore
        state.activeGameModule = loadedModule
        state.logBootstrap(
            tabName
                .. " active · UI callbacks="
                .. tostring(diagnostics.uiBindings)
                .. " · Task callbacks="
                .. tostring(diagnostics.taskBindings)
        )
        local function destroyModule(): ()
            local destroyed: boolean, destroyError: any = pcall(
                loadedModule.destroy
            )
            if not destroyed then
                state.logBootstrapError(
                    tabName .. " destroy failed: " .. tostring(destroyError)
                )
            end
        end
        state["cleanup" .. tabName .. "Runtime"] = destroyModule
    end)
end

state.logBootstrap(
    "Initializing PlaceId="
        .. tostring(game.PlaceId)
        .. " · module="
        .. tostring(Games.active or "Universal")
)

for _, moduleName: string in ipairs(Games.names) do
    registerPlaceModule(moduleName, GAME_CHECK[moduleName])
end

if Games.pending then
    task.spawn(function(): ()
        local attempts: number = 0
        while attempts < 6 do
            attempts += 1
            task.wait(0.5)
            local detected: string?, score: number = Games.detect()
            if detected then
                Games.setActive(detected, "fingerprint " .. tostring(score) .. " markers")
                state.activeGameName = detected
                registerPlaceModule(detected, GAME_CHECK[detected] or 0)
                SectionManager.initialize(detected)
                break
            end
        end
    end)
end

include("sources")({
    BOOT_STARTED_AT = BOOT_STARTED_AT,
    Games = Games,
    PRODUCT = PRODUCT,
    REPOSITORY_RAW_BASE = REPOSITORY_RAW_BASE,
    RUNTIME_BRANCH = RUNTIME_BRANCH,
    SOURCE_STAMP = SOURCE_STAMP,
    print = print,
    state = state,
})

do
(function(): ()
local diagnostics: ModuleDiagnostics = {uiBindings = 0, taskBindings = 0}
state.frameworkEnvironment = createGameModuleEnvironment(diagnostics)

local moduleServices: any = include("module_services")({
    LocalPlayer = LocalPlayer,
    state = state,
})

local bundleAt: number = os.clock()
local packed: any, packedError: string? = state.fetchRepositoryChunk("src/libraries/bundle.lua")
if type(packed) == "table"
    and packed.stamp == SOURCE_STAMP
    and type(packed.files) == "table" then
    state.boot.bundle = packed.files
    state.logBootstrap("Bundle accepted · stamp=" .. SOURCE_STAMP)

    -- Off the boot path: drop the legacy per-source cache folder, and sweep
    -- stale assets. Neither blocks the menu.
    task.spawn(function(): ()
        local purgedSources: number = state.purgeLegacySourceCache()
        local staleAssets: number = state.sweepStaleAssets()
        if purgedSources + staleAssets > 0 then
            print("[" .. PRODUCT.logPrefix .. ":Cache] purged "
                .. tostring(purgedSources) .. " legacy source file(s), "
                .. tostring(staleAssets) .. " stale asset(s)")
        end
    end)
else
    if packedError then
        state.logBootstrapError("Bundle: " .. packedError)
    elseif type(packed) == "table" then
        state.logBootstrapError(
            "Bundle stamp mismatch: got "
                .. tostring(packed.stamp)
                .. " expected "
                .. SOURCE_STAMP
        )
    end
    state.boot.bundle = nil
end
state.markBoot("bundle", bundleAt)

local manifestAt: number = os.clock()
local manifest: any, manifestError: string? =
    state.fetchRepositoryChunk("src/libraries/Manifest.lua")
if type(manifest) ~= "table" or type(manifest.modules) ~= "table" then
    -- v138.9: there is no second catalog any more. The old duplicated copy in
    -- this file silently booted a DIFFERENT menu whenever the fetch hiccuped; a
    -- missing catalog is now a loud, single failure.
    if manifestError then
        state.logBootstrapError("Manifest: " .. manifestError)
    end
    state.logBootstrapError(
        "Manifest: src/libraries/Manifest.lua did not load; the menu cannot boot"
    )
    if type(state.notify) == "function" then
        pcall(state.notify, "Wurst: the module catalog could not be loaded")
    end
    return
end
local catalogCategories: any = manifest.categories
if type(catalogCategories) == "table" then
    if type(catalogCategories.order) == "table" and #catalogCategories.order > 0 then
        OFFICIAL_CATEGORIES = catalogCategories.order
    end
    if type(catalogCategories.aliases) == "table" then
        CATEGORY_ALIASES = catalogCategories.aliases
    end
end
if type(manifest.cards) == "table" then
    FEATURE_CATEGORIES = manifest.cards
end
state.categories = {
    order = OFFICIAL_CATEGORIES,
    aliases = CATEGORY_ALIASES,
    default = DEFAULT_FEATURE_CATEGORY,
}
state.markBoot("manifest", manifestAt)

-- Derive game module paths and place IDs from the manifest so nothing is
-- hardcoded in loadGameModule or GAME_MODULES.
state.gameModulePaths = manifest.gameModules or {}
for _, entry: any in ipairs(manifest.gamePlaces or {}) do
    if type(entry) == "table" and type(entry.placeId) == "number"
        and type(entry.module) == "string" then
        GAME_MODULES[entry.placeId] = entry.module
    end
end

local loadList: {string} = {}
table.insert(loadList, manifest.widgets or "src/guis/Wurst/Code/Widgets.lua")
for _, path: string in ipairs(manifest.core or {}) do
    table.insert(loadList, path)
end
for _, path: string in ipairs(manifest.libraries or {}) do
    table.insert(loadList, path)
end
for _, entry: any in ipairs(manifest.modules or {}) do
    table.insert(loadList, type(entry) == "table" and entry.path or tostring(entry))
end
if not state.boot.bundle then
    state.downloadSourcesParallel(loadList)
end

local loaded: {any} = {}
local function loadPiece(path: string): any?
    local piece: any, failure: string? = state.fetchRepositoryChunk(path)
    if type(piece) ~= "table" or type(piece.init) ~= "function" then
        state.logBootstrapError(
            "Invalid module: " .. path .. " · " .. tostring(failure)
        )
        return nil
    end
    return piece
end

local widgetsAt: number = os.clock()
local widgetPath: string = manifest.widgets or "src/guis/Wurst/Code/Widgets.lua"
local widgetPiece: any? = loadPiece(widgetPath)
if widgetPiece then
    local widgetOk: boolean, builders: any = pcall(
        widgetPiece.init,
        state.frameworkEnvironment
    )
    if widgetOk and type(builders) == "table" then
        table.insert(loaded, widgetPiece)
        widgetBuilders = builders
        for builderName: string, builder: any in pairs(builders) do
            state.frameworkEnvironment[builderName] = function(...: any): any
                diagnostics.uiBindings += 1
                return builder(...)
            end
        end
    else
        state.logBootstrapError("Widgets init failed: " .. tostring(builders))
    end
end
state.markBoot("widgets", widgetsAt)
if not widgetBuilders then
    state.logBootstrapError(
        "Widget library unavailable; modules cannot build their settings"
    )
    notify("Could not load the widget library")
    state.summarizeBoot()
    return
end

local frameworkAt: number = os.clock()
local frameworkPiece: any? = loadPiece(manifest.core[1] or "src/libraries/Framework.lua")
if not frameworkPiece then
    state.logBootstrapError("Framework unavailable; external modules skipped")
    state.summarizeBoot()
    return
end
local frameworkOk: boolean, framework: any = pcall(
    frameworkPiece.init,
    state.frameworkEnvironment
)
if not frameworkOk or type(framework) ~= "table" then
    state.logBootstrapError("Framework init failed: " .. tostring(framework))
    state.summarizeBoot()
    return
end
table.insert(loaded, frameworkPiece)
state.framework = framework
state.markBoot("framework", frameworkAt)

local librariesAt: number = os.clock()
local libraries: any = {}
for _, path: string in ipairs(manifest.libraries or {}) do
    local piece: any? = loadPiece(path)
    if not piece then
        continue
    end
    local startedOk: boolean, library: any = pcall(
        piece.init,
        state.frameworkEnvironment
    )
    if not startedOk or type(library) ~= "table" then
        state.logBootstrapError(
            "Library failed (" .. path .. "): " .. tostring(library)
        )
        continue
    end
    table.insert(loaded, piece)
    local key: string = string.lower(
        string.match(path, "([^/]+)%.lua$") or path
    )
    libraries[key] = library
end

local cardLibrary: any = libraries.cards
if cardLibrary and type(cardLibrary.createUniversalFeature) == "function" then
    widgetBuilders.createUniversalFeature = cardLibrary.createUniversalFeature
    state.frameworkEnvironment.createUniversalFeature = function(...: any): any
        diagnostics.uiBindings += 1
        return cardLibrary.createUniversalFeature(...)
    end
else
    state.logBootstrapError("Card factory unavailable; modules cannot create cards")
    notify("Could not load the card factory")
    return
end

local entityLibrary: any = libraries.entity
state.weaponLibrary = libraries.weapons
state.renderLibrary = libraries.render
state.markBoot("libraries", librariesAt)

local context: any = {
    framework = framework,
    entity = entityLibrary,
    weapons = libraries.weapons,
    render = libraries.render,
    libraries = libraries,
    host = state.frameworkEnvironment,
    services = moduleServices,
}
local modulesAt: number = os.clock()
local moduleCount: number = 0
for _, entry: any in ipairs(manifest.modules) do
    local path: string = type(entry) == "table" and entry.path or tostring(entry)
    local piece: any? = loadPiece(path)
    if piece then
        local started: boolean, failure: any = pcall(piece.init, context)
        if started then
            table.insert(loaded, piece)
            moduleCount += 1
            state.logBootstrap("Module loaded: " .. path)
        else
            state.logBootstrapError(
                "Module failed (" .. path .. "): " .. tostring(failure)
            )
        end
    end
end
state.boot.timing.moduleCount = moduleCount
state.boot.timing.moduleTotal = #manifest.modules
state.markBoot("modules", modulesAt)

if moduleCount < #manifest.modules then
    local missing: number = #manifest.modules - moduleCount
    state.logBootstrapError(
        tostring(missing)
            .. " de "
            .. tostring(#manifest.modules)
            .. " modules did not start; look for \"Module failed\" above"
    )
    notify(tostring(missing) .. " modules did not load — check the console")
end

state.cleanupFrameworkRuntime = function(): ()
    for index: number = #loaded, 1, -1 do
        local piece: any = loaded[index]
        if type(piece.destroy) == "function" then
            pcall(piece.destroy)
        end
    end
    table.clear(loaded)
    state.framework = nil
    state.renderLibrary = nil
end
state.summarizeBoot()
end)()
end

do
    local savedFont: string = tostring(configData.values.interfaceFont or "")
    if savedFont == "" or savedFont == "Menu default"

        or savedFont == "Minecraft (Monocraft)"
        or savedFont == "Candy Fruits" then
        savedFont = "Code"
    end
    task.spawn(function(): ()
        state.applyInterfaceFont(savedFont, false)
    end)
end

include("window_input")({
    ScreenGui = ScreenGui,
    UserInputService = UserInputService,
    configData = configData,
    notify = notify,
    queueConfigSave = queueConfigSave,
    setKeySlotCapture = setKeySlotCapture,
    state = state,
    trackUiConnection = trackUiConnection,
})

local runtime: any = createRuntimeDestructor({
    PRODUCT = PRODUCT,
    state = state,
    MenuBlur = MenuBlur,
    ScreenGui = ScreenGui,
    allFeatures = allFeatures,
    featureConnections = featureConnections,
    TaskManager = TaskManager,
    closeConfigSave = closeConfigSave,
    setMenuCursorUnlocked = setMenuCursorUnlocked,
    disconnectFeatureConnection = disconnectFeatureConnection,
    persistenceGenv = persistenceGenv,
    logPrint = print,
    warn = warn,
})
state.destruct = runtime.destructRuntime
state.cleanupRuntime = runtime.cleanupRuntime
runtime.bindHandoff()

SectionManager.initializeAllAsync()
task.defer(saveConfigNow)

print(
    PRODUCT.name
        .. " v"
        .. PRODUCT.version
        .. " | Toggle key: "
        .. state.toggleKey.Name
        .. " | build "
        .. SOURCE_STAMP
        .. " | branch "
        .. RUNTIME_BRANCH
)

end

local initialized: boolean, bootstrapError: any = xpcall(bootstrap, function(message: any): string
    local text: string = tostring(message)
    if debug and type(debug.traceback) == "function" then
        return debug.traceback("[" .. PRODUCT.logPrefix .. ":Bootstrap] " .. text, 2)
    end
    return "[" .. PRODUCT.logPrefix .. ":Bootstrap] " .. text
end)

if not initialized then

    local reportFatal: any = (getfenv() :: any).warn
    if type(reportFatal) == "function" then
        reportFatal("[" .. PRODUCT.logPrefix .. ":Bootstrap] Initialization stopped:\n" .. tostring(bootstrapError))
    end

    pcall(function(): ()
        local players: any = game:GetService("Players")
        local playerGui: any = players.LocalPlayer:WaitForChild("PlayerGui")
        local gui: any = Instance.new("ScreenGui")
        gui.Name = "WurstBootError"
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.DisplayOrder = 9999
        gui.Parent = playerGui
        local box: any = Instance.new("Frame")
        box.BackgroundColor3 = Color3.fromRGB(26, 24, 30)
        box.BorderSizePixel = 0
        box.Size = UDim2.fromOffset(440, 150)
        box.Position = UDim2.new(0.5, -220, 0.06, 0)
        box.Parent = gui
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)
        local label: any = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(1, -28, 1, -16)
        label.Position = UDim2.fromOffset(14, 8)
        label.Font = Enum.Font.Gotham
        label.TextSize = 13
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.TextYAlignment = Enum.TextYAlignment.Top
        label.TextWrapped = true
        label.TextColor3 = Color3.fromRGB(255, 122, 122)
        label.Text = "[Wurst] no arranco:\n" .. tostring(bootstrapError):sub(1, 400)
        label.Parent = box
    end)
end
