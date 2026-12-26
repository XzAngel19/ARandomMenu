-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Colour presets and the theme engine that repaints bound instances.

return function(deps: any): any

type ThemeShape = {
    opacity: number,
    tooltipOpacity: number,
    radius: number,
    rowHeight: number,
    borderThickness: number,
    maxHeight: number,
    scale: number,
}

local THEME_PRESETS: {[string]: {[string]: Color3}} = {

    Wurst = {
        background = Color3.fromRGB(64, 64, 64),
        sidebar = Color3.fromRGB(48, 48, 48),
        surface = Color3.fromRGB(64, 64, 64),
        surfaceRaised = Color3.fromRGB(74, 74, 74),
        surfaceHover = Color3.fromRGB(86, 86, 86),
        surfacePressed = Color3.fromRGB(96, 96, 96),
        button = Color3.fromRGB(56, 56, 56),
        buttonHover = Color3.fromRGB(72, 72, 72),
        buttonPressed = Color3.fromRGB(84, 84, 84),
        outline = Color3.fromRGB(16, 16, 16),
        accent = Color3.fromRGB(16, 16, 16),
        accentDim = Color3.fromRGB(36, 36, 36),
        accentFaint = Color3.fromRGB(56, 56, 56),
        accentSoft = Color3.fromRGB(40, 40, 40),
        accentText = Color3.fromRGB(240, 240, 240),

        enabled = Color3.fromRGB(32, 175, 32),
        enabledText = Color3.fromRGB(240, 240, 240),
        arrows = Color3.fromRGB(0, 204, 0),
        text = Color3.fromRGB(240, 240, 240),
        textMuted = Color3.fromRGB(168, 168, 168),
        tooltip = Color3.fromRGB(24, 24, 24),
    },

    Monochrome = {
        background = Color3.fromRGB(8, 8, 9),
        sidebar = Color3.fromRGB(13, 13, 14),
        surface = Color3.fromRGB(26, 26, 28),
        surfaceRaised = Color3.fromRGB(32, 32, 35),
        surfaceHover = Color3.fromRGB(40, 40, 44),
        surfacePressed = Color3.fromRGB(48, 48, 52),
        button = Color3.fromRGB(32, 32, 35),
        buttonHover = Color3.fromRGB(46, 46, 50),
        buttonPressed = Color3.fromRGB(56, 56, 61),
        outline = Color3.fromRGB(92, 92, 98),
        accent = Color3.fromRGB(236, 236, 238),
        accentDim = Color3.fromRGB(196, 196, 202),
        accentFaint = Color3.fromRGB(160, 160, 168),
        accentSoft = Color3.fromRGB(52, 52, 56),
        accentText = Color3.fromRGB(8, 8, 9),
        enabled = Color3.fromRGB(236, 236, 238),
        enabledText = Color3.fromRGB(8, 8, 9),
        arrows = Color3.fromRGB(0, 204, 0),
        text = Color3.fromRGB(245, 245, 247),
        textMuted = Color3.fromRGB(158, 158, 166),
        tooltip = Color3.fromRGB(16, 16, 18),
    },
}

local Theme: {[string]: Color3} = {}
for token: string, value: Color3 in pairs(THEME_PRESETS.Wurst) do
    Theme[token] = value
end

Theme.positive = Color3.fromRGB(126, 196, 138)
Theme.negative = Color3.fromRGB(214, 106, 106)

local ThemeEngine = {
    name = "Wurst",
    presets = THEME_PRESETS,
    tokens = Theme,
    shape = {
        opacity = 0.86,
        tooltipOpacity = 0.95,
        radius = 0,
        rowHeight = 22,
        borderThickness = 1,
        maxHeight = 340,
        scale = 1,
    } :: ThemeShape,
}

-- Strong, token-indexed bindings. Destroying releases entries immediately;
-- changing Accent never walks every text/arrow/pixel binding in the menu.
local themeBindings: any = {}
local themeBuckets: any = {}
local themeWatches: any = {}
local themeListeners: {any} = {}
local function unbindTheme(instance: any)
    local record = themeBindings[instance]
    if record then
        for _, token in pairs(record) do
            if themeBuckets[token] then themeBuckets[token][instance] = nil end
        end
    end
    themeBindings[instance] = nil
    local watch = themeWatches[instance]
    themeWatches[instance] = nil
    if watch then watch:Disconnect() end
end
local function repaintThemeBindings(values: {[string]: Color3}): ()
    for token, value in pairs(values) do
        for instance in pairs(themeBuckets[token] or {}) do
            local ok = pcall(function()
                if instance.Parent == nil then unbindTheme(instance); return end
                for property, boundToken in pairs(themeBindings[instance] or {}) do
                    if boundToken == token then instance[property] = value end
                end
            end)
            if not ok then unbindTheme(instance) end
        end
    end
end
function ThemeEngine.Bind(instance: Instance, property: string, token: string): Instance
    local record = themeBindings[instance]
    if not record then
        record = {}; themeBindings[instance] = record
        local ok, watch = pcall(function()
            return instance.Destroying:Connect(function() unbindTheme(instance) end)
        end)
        if ok then themeWatches[instance] = watch end
    end
    local old = record[property]
    record[property] = token
    if old and old ~= token and themeBuckets[old] then
        local stillUsed = false
        for _, bound in pairs(record) do if bound == old then stillUsed = true; break end end
        if not stillUsed then themeBuckets[old][instance] = nil end
    end
    themeBuckets[token] = themeBuckets[token] or {}
    themeBuckets[token][instance] = true
    if Theme[token] then (instance :: any)[property] = Theme[token] end
    return instance
end
function ThemeEngine.OnChange(callback: any, tokens: {string}?): ()
    table.insert(themeListeners, function(name, changed)
        if tokens and changed then
            local relevant = false
            for _, token in ipairs(tokens) do if changed[token] then relevant = true; break end end
            if not relevant then return end
        end
        callback(name, changed)
    end)
end
function ThemeEngine.SetMany(input: {[string]: Color3}): ()
    local values = table.clone(input)
    if values.accent ~= nil or values.background ~= nil then
        local accent = values.accent or Theme.accent
        local background = values.background or Theme.background
        for token, amount in pairs({accentDim = 0.72, accentSoft = 0.58, accentFaint = 0.42}) do
            values[token] = values[token] or Color3.new(background.R + (accent.R - background.R) * amount,
                background.G + (accent.G - background.G) * amount, background.B + (accent.B - background.B) * amount)
        end
    end
    local changed = {}
    for token, value in pairs(values) do
        if Theme[token] ~= value then changed[token] = value; Theme[token] = value end
    end
    if next(changed) == nil then return end
    repaintThemeBindings(changed)
    for _, listener in ipairs(themeListeners) do pcall(listener, ThemeEngine.name, changed) end
end

function ThemeEngine.Set(token: string, value: Color3): ()
    ThemeEngine.SetMany({[token] = value})
end

function ThemeEngine.Apply(name: string): boolean
    local preset: {[string]: Color3}? = THEME_PRESETS[name]
    if not preset then
        return false
    end
    for token: string, value: Color3 in pairs(preset :: {[string]: Color3}) do
        Theme[token] = value
    end
    ThemeEngine.name = name
    repaintThemeBindings(Theme)
    for _, listener: (string) -> () in ipairs(themeListeners) do
        pcall(listener, name)
    end
    return true
end

return {
    Theme = Theme,
    ThemeEngine = ThemeEngine,
}
end
