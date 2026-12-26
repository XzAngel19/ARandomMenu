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
local LOADER_PARTS: {[string]: any} = {}
LOADER_PARTS["assets"] = (function()
-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Downloads, verifies and caches fonts and images; applies the interface font.

return function(deps: any): any
local CONFIG_FOLDER: any = deps.CONFIG_FOLDER
local Fonts: any = deps.Fonts
local PRODUCT: any = deps.PRODUCT
local REPOSITORY_RAW_BASE: any = deps.REPOSITORY_RAW_BASE
local ScreenGui: any = deps.ScreenGui
local configData: any = deps.configData
local executorGlobals: any = deps.executorGlobals
local print: any = deps.print
local queueConfigSave: any = deps.queueConfigSave
local state: any = deps.state
local warn: any = deps.warn

type AssetDefinition = {
    url: string,
    fileName: string,
    fallback: string,
    version: number?,
    assetType: string?,
}

do
local generatedEnvironment: any = nil
if type(executorGlobals.getgenv) == "function" then
    local environmentOk: boolean, resolvedEnvironment: any = pcall(
        executorGlobals.getgenv
    )
    if environmentOk and type(resolvedEnvironment) == "table" then
        generatedEnvironment = resolvedEnvironment
    end
end

local function getEnvironmentValue(name: string): any
    if generatedEnvironment and generatedEnvironment[name] ~= nil then
        return generatedEnvironment[name]
    end
    return executorGlobals[name]
end

local AssetManager: any = {
    cacheRoot = CONFIG_FOLDER,
    cacheFolder = CONFIG_FOLDER .. "/Assets",
    resolved = {} :: {[string]: string},
    resolving = {} :: {[string]: boolean},

    manifest = {

        valveFont = {
            url = REPOSITORY_RAW_BASE
                .. "src/guis/Wurst/Assets/Typography/ValveBD.otf",
            fileName = "valve-bd-v1.otf",
            fallback = "",
            version = 1,
            assetType = "font/otf",
        },

        wurstLogo = {
            url = REPOSITORY_RAW_BASE .. "src/guis/Wurst/Assets/Wurst/wurst_128.png",
            fileName = "wurst-logo-v1.png",
            fallback = "",
            version = 1,
            assetType = "image/png",
        },

        bitmapFontAtlas = {
            url = REPOSITORY_RAW_BASE .. "src/guis/Wurst/Assets/Font/monocraft-16.png",
            fileName = "monocraft-16-v1.png",
            fallback = "",
            version = 1,
            assetType = "image/png",
        },

        bitmapFontAtlas8 = {
            url = REPOSITORY_RAW_BASE .. "src/guis/Wurst/Assets/Font/monocraft-8.png",
            fileName = "monocraft-8-v1.png",
            fallback = "",
            version = 1,
            assetType = "image/png",
        },
        bitmapFontAtlas24 = {
            url = REPOSITORY_RAW_BASE .. "src/guis/Wurst/Assets/Font/monocraft-24.png",
            fileName = "monocraft-24-v1.png",
            fallback = "",
            version = 1,
            assetType = "image/png",
        },
        bitmapFontAtlas32 = {
            url = REPOSITORY_RAW_BASE .. "src/guis/Wurst/Assets/Font/monocraft-32.png",
            fileName = "monocraft-32-v1.png",
            fallback = "",
            version = 1,
            assetType = "image/png",
        },

    } :: {[string]: AssetDefinition},
}

local function selectHttpRequest(): (any, string)
    local synEnvironment: any = getEnvironmentValue("syn")
    local candidates: {{any}} = {
        {getEnvironmentValue("request"), "request"},
        {getEnvironmentValue("http_request"), "http_request"},
        {getEnvironmentValue("httprequest"), "httprequest"},
        {synEnvironment and synEnvironment.request, "syn.request"},
    }
    for _, candidate: {any} in ipairs(candidates) do
        if type(candidate[1]) == "function" then
            return candidate[1], tostring(candidate[2])
        end
    end
    return nil, "game:HttpGet"
end

local function validateAssetBytes(
    bytes: any,
    definition: AssetDefinition
): (boolean, string?)
    if type(bytes) ~= "string" then
        return false, "non-binary response: " .. type(bytes)
    end
    if #bytes < 64 then
        return false, "response too short: " .. tostring(#bytes) .. " bytes"
    end
    local prefix: string = string.lower(string.sub(bytes, 1, 128))
    if string.find(prefix, "<!doctype html", 1, true)
        or string.find(prefix, "<html", 1, true)
        or string.find(prefix, "404: not found", 1, true) then
        return false, "the response contains HTML/404"
    end
    if definition.assetType == "font/otf" then
        local fontSignature: string = string.sub(bytes, 1, 4)
        if fontSignature ~= "OTTO" and fontSignature ~= string.char(0, 1, 0, 0) then
            return false, "invalid OpenType/TrueType signature"
        end
        return true, nil
    end
    local isPng: boolean = string.sub(bytes, 1, 8) == "\137PNG\r\n\26\n"
    local isJpeg: boolean = string.byte(bytes, 1) == 0xFF
        and string.byte(bytes, 2) == 0xD8
        and string.byte(bytes, 3) == 0xFF
    if not isPng and not isJpeg then
        return false, "invalid PNG signature"
    end
    return true, nil
end

function AssetManager.ensureCacheFolder(): (boolean, string?)
    local isFolder: any = getEnvironmentValue("isfolder")
    local makeFolder: any = getEnvironmentValue("makefolder")
    local function ensureOne(path: string): (boolean, string?)
        if type(isFolder) == "function" then
            local checked: boolean, exists: any = pcall(isFolder, path)
            if checked and exists then
                return true, nil
            end
        end
        if type(makeFolder) ~= "function" then
            return false, "makefolder is unavailable"
        end
        local created: boolean, createError: any = pcall(makeFolder, path)
        if not created then
            return false, tostring(createError)
        end
        return true, nil
    end

    local rootOk: boolean, rootError: string? = ensureOne(AssetManager.cacheRoot)
    if not rootOk then
        return false, "carpeta principal: " .. tostring(rootError)
    end
    local cacheOk: boolean, cacheError: string? = ensureOne(AssetManager.cacheFolder)
    if not cacheOk then
        return false, "carpeta Assets: " .. tostring(cacheError)
    end
    return true, nil
end

function AssetManager.sweepStaleCache(): number
    local listFiles: any = getEnvironmentValue("listfiles")
    local deleteFile: any = getEnvironmentValue("delfile")
    if type(listFiles) ~= "function" or type(deleteFile) ~= "function" then
        return 0
    end
    local expected: {[string]: boolean} = {}
    for _, definition: any in pairs(AssetManager.manifest) do
        expected[tostring(definition.fileName)] = true
    end
    local listed: boolean, entries: any = pcall(listFiles, AssetManager.cacheFolder)
    if not listed or type(entries) ~= "table" then
        return 0
    end
    local removed: number = 0
    for _, path: any in ipairs(entries) do
        local entry: string = tostring(path)
        local fileName: string = entry:gsub("\\", "/"):match("([^/]+)$") or entry
        if not expected[fileName] then
            if pcall(deleteFile, entry) then
                removed += 1
            end
        end
    end
    return removed
end

function AssetManager.readVerifiedCache(
    path: string,
    definition: AssetDefinition
): (string?, string?)
    local isFile: any = getEnvironmentValue("isfile")
    local readFile: any = getEnvironmentValue("readfile")
    if type(isFile) ~= "function" or type(readFile) ~= "function" then
        return nil, "isfile/readfile are unavailable"
    end
    local checked: boolean, exists: any = pcall(isFile, path)
    if not checked or not exists then
        return nil, "file not found"
    end
    local readOk: boolean, bytes: any = pcall(readFile, path)
    if not readOk then
        return nil, "readfile: " .. tostring(bytes)
    end
    local valid: boolean, validationError: string? = validateAssetBytes(
        bytes,
        definition
    )
    if not valid then
        return nil, validationError
    end
    return bytes, nil
end

function AssetManager.download(definition: AssetDefinition): (string?, string?)
    local requestFunction: any, _requestName: string = selectHttpRequest()

    local lastError: string = "no response"
    for attempt: number = 1, 3 do
        local requestOk: boolean, response: any
        if requestFunction then
            requestOk, response = pcall(requestFunction, {
                Url = definition.url,
                Method = "GET",
                Headers = {Accept = definition.assetType or "*/*"},
            })
        else
            requestOk, response = pcall(function(): any
                return {
                    StatusCode = 200,
                    Body = (game :: any):HttpGet(definition.url, true),
                }
            end)
        end

        if requestOk then
            local statusCode: number = 0
            local bytes: any = nil
            if type(response) == "string" then
                statusCode = 200
                bytes = response
            elseif type(response) == "table" then
                statusCode = tonumber(
                    response.StatusCode or response.Status or response.status_code
                ) or 0
                bytes = response.Body or response.body or response.ResponseBody
            end
            local valid: boolean, validationError: string? = validateAssetBytes(
                bytes,
                definition
            )
            if statusCode >= 200 and statusCode < 300 and valid then
                return bytes, nil
            end
            response = "HTTP "
                .. tostring(statusCode)
                .. ": "
                .. tostring(validationError)
        end

        lastError = "attempt "
            .. tostring(attempt)
            .. ": "
            .. tostring(response)
        if attempt < 3 then
            task.wait(0.35 * attempt)
        end
    end
    return nil, "download failed after three attempts; " .. lastError
end

function AssetManager.resolve(logicalName: string): (string?, string?)
    local alreadyResolved: string? = AssetManager.resolved[logicalName]
    if alreadyResolved then
        return alreadyResolved, nil
    end
    local definition: AssetDefinition? = AssetManager.manifest[logicalName]
    if not definition then
        return nil, "asset desconocido: " .. logicalName
    end
    local assetFunction: any = getEnvironmentValue("getcustomasset")
        or getEnvironmentValue("getsynasset")
    local writeFile: any = getEnvironmentValue("writefile")
    if type(assetFunction) ~= "function" then
        return nil, "getcustomasset/getsynasset is unavailable"
    end
    if type(writeFile) ~= "function" then
        return nil, "writefile is unavailable"
    end

    local folderOk: boolean, folderError: string? =
        AssetManager.ensureCacheFolder()
    if not folderOk then
        return nil, folderError
    end
    local path: string = AssetManager.cacheFolder .. "/" .. definition.fileName
    local waitTime: number = 0
    while AssetManager.resolving[logicalName] and waitTime < 12 do
        task.wait(0.05)
        waitTime += 0.05
    end
    alreadyResolved = AssetManager.resolved[logicalName]
    if alreadyResolved then
        return alreadyResolved, nil
    end
    if AssetManager.resolving[logicalName] then
        return nil, "timed out waiting for " .. logicalName
    end
    AssetManager.resolving[logicalName] = true
    local cachedBytes: string?, cacheError: string? =
        AssetManager.readVerifiedCache(path, definition)
    if not cachedBytes then
        print("[" .. PRODUCT.logPrefix .. ":Assets] cache cannot be reused: " .. tostring(cacheError))
        local downloaded: string?, downloadError: string? =
            AssetManager.download(definition)
        if not downloaded then
            AssetManager.resolving[logicalName] = false
            return nil, downloadError
        end
        local written: boolean, writeError: any = pcall(writeFile, path, downloaded)
        if not written then
            AssetManager.resolving[logicalName] = false
            return nil, "writefile: " .. tostring(writeError)
        end
        local verified: string?, verifyError: string? =
            AssetManager.readVerifiedCache(path, definition)
        if not verified then
            AssetManager.resolving[logicalName] = false
            return nil, "post-write verification: " .. tostring(verifyError)
        end
    end

    local assetOk: boolean, assetId: any = pcall(assetFunction, path)
    if not assetOk or type(assetId) ~= "string" or assetId == "" then
        AssetManager.resolving[logicalName] = false
        return nil, "getcustomasset: " .. tostring(assetId)
    end
    AssetManager.resolved[logicalName] = assetId
    AssetManager.resolving[logicalName] = false
    return assetId, nil
end

function AssetManager.resolveFont(
    logicalName: string,
    fallbackFont: Font,
    weight: Enum.FontWeight,
    style: Enum.FontStyle
): Font
    local assetId: string?, loadError: string? = AssetManager.resolve(logicalName)
    if not assetId then
        warn(
            "[" .. PRODUCT.logPrefix .. ":Assets] fallback font for "
                .. logicalName
                .. ": "
                .. tostring(loadError)
        )
        return fallbackFont
    end
    local fontOk: boolean, fontFace: any = pcall(
        Font.new,
        assetId,
        weight,
        style
    )
    if not fontOk or typeof(fontFace) ~= "Font" then
        warn(
            "[" .. PRODUCT.logPrefix .. ":Assets] Font.new fallback para "
                .. logicalName
                .. ": "
                .. tostring(fontFace)
        )
        return fallbackFont
    end
    print("[" .. PRODUCT.logPrefix .. ":Assets] font loaded: " .. logicalName)
    return fontFace
end

    Fonts.valve = AssetManager.resolveFont(
        "valveFont",
        Fonts.control,
        Enum.FontWeight.Bold,
        Enum.FontStyle.Normal
    )

state.customFontAssets = {

    ["Valve"] = "valveFont",
}

state.resolveInterfaceFont = function(name: string): Font?
    if name == "Menu default" then
        return Font.new(
            "rbxasset://fonts/families/BuilderSans.json",
            Enum.FontWeight.Regular,
            Enum.FontStyle.Normal
        )
    end
    local customAsset: string? = state.customFontAssets[name]
    if customAsset then

        return AssetManager.resolveFont(
            customAsset,
            Fonts.control,
            Enum.FontWeight.Regular,
            Enum.FontStyle.Normal
        )
    end
    local enumOk: boolean, enumItem: any = pcall(function(): any
        return (Enum.Font :: any)[name]
    end)
    if not enumOk or typeof(enumItem) ~= "EnumItem" then
        return nil
    end
    local fontOk: boolean, face: any = pcall(Font.fromEnum, enumItem)
    if not fontOk then
        return nil
    end
    return face :: Font
end

state.applyInterfaceFont = function(name: string, persist: boolean?): ()
    local base: Font? = state.resolveInterfaceFont(name)
    if not base then
        return
    end
    local resolvedBase: Font = base :: Font
    local family: string = resolvedBase.Family
    local style: Enum.FontStyle = resolvedBase.Style

    local hasWeights: boolean =
        string.find(family, "fonts/families/", 1, true) ~= nil
    local titleWeight: Enum.FontWeight = hasWeights
        and Enum.FontWeight.Bold
        or resolvedBase.Weight
    local controlWeight: Enum.FontWeight = hasWeights
        and Enum.FontWeight.SemiBold
        or resolvedBase.Weight
    local bodyWeight: Enum.FontWeight = hasWeights
        and Enum.FontWeight.Regular
        or resolvedBase.Weight
    Fonts.title = Font.new(family, titleWeight, style)
    Fonts.control = Font.new(family, controlWeight, style)
    Fonts.body = Font.new(family, bodyWeight, style)
    Fonts.valve = Fonts.control

    for _, descendant: Instance in ipairs(ScreenGui:GetDescendants()) do
        if descendant:IsA("TextLabel")
            or descendant:IsA("TextButton")
            or descendant:IsA("TextBox") then

            local current: Font? = (descendant :: any).FontFace
            if current then
                local weight: Enum.FontWeight = hasWeights
                    and (current :: Font).Weight
                    or resolvedBase.Weight
                local ok: boolean = pcall(function(): ()
                    (descendant :: any).FontFace =
                        Font.new(family, weight, (current :: Font).Style)
                end)
                if not ok then
                    (descendant :: any).FontFace = resolvedBase
                end
            else
                (descendant :: any).FontFace = resolvedBase
            end
        end
    end

    if persist ~= false then
        configData.values.interfaceFont = name
        queueConfigSave()
    end
end

state.resolveAsset = function(logicalName: string): (string?, string?)
    return AssetManager.resolve(logicalName)
end

state.sweepStaleAssets = function(): number
    return AssetManager.sweepStaleCache()
end

state.applyAssetImage = function(
    logicalName: string,
    image: ImageLabel,
    onApplied: (() -> ())?
): ()
    task.spawn(function(): ()
        local assetId: string?, failure: string? = AssetManager.resolve(logicalName)
        if not assetId then
            warn("[" .. PRODUCT.logPrefix .. ":Assets] " .. logicalName .. ": " .. tostring(failure))
            return
        end
        if not image.Parent then
            return
        end
        image.Image = assetId :: string
        if onApplied then
            onApplied()
        end
    end)
end
end

return nil
end
end)()

LOADER_PARTS["bitmap_text"] = (function()
-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- The pixel-font text renderer (state.bitmapText).

return function(deps: any): any
local Fonts: any = deps.Fonts
local HttpService: any = deps.HttpService
local PRODUCT: any = deps.PRODUCT
local PopupLayer: any = deps.PopupLayer
local Theme: any = deps.Theme
local create: any = deps.create
local print: any = deps.print
local state: any = deps.state
local warn: any = deps.warn

state.bitmapText = {
    size = 16,
    lineHeight = 18,

    advance = 12,

    ascent = 14,

    source = "monocraft-fallback",

    atlas = {
        ready = false,
        image = nil :: string?,
        size = 16,
        first = 32,
        last = 126,
        columns = 16,
        cellWidth = 11,
        cellHeight = 17,
        advance = 11,
        ascent = 15,
        descent = 2,

        generation = 0,

        fallbackGlyph = 63,
    },
    onReady = {} :: {() -> ()},

    stats = {
        draws = 0,
        skipped = 0,
        glyphsCreated = 0,
        glyphsReused = 0,
        lastDrawMs = 0,
    },

    _live = setmetatable({}, {__mode = "k"}) :: any,

    _adopted = setmetatable({}, {__mode = "k"}) :: any,

    _pendingAdopt = setmetatable({}, {__mode = "k"}) :: any,

    width = function(text: any): number
        return state.bitmapText.measure({{text = tostring(text)}}, 16)
    end,
    make = function(properties: any): TextLabel
        local resolved: any = {}
        for key: string, value: any in pairs(properties or {}) do
            resolved[key] = value
        end
        resolved.FontFace = Fonts.control
        resolved.TextSize = resolved.TextSize or 16
        if resolved.TextTruncate == nil then
            resolved.TextTruncate = Enum.TextTruncate.AtEnd
        end
        return (create("TextLabel", resolved) :: any) :: TextLabel
    end,
}

local fontEnvironment: any = getfenv()
state.bitmapText.capabilities = {
    canHttp = type((game :: any).HttpGet) == "function",
    canRead = type(fontEnvironment.readfile) == "function",
    canWrite = type(fontEnvironment.writefile) == "function",
    canCustomAsset = type(fontEnvironment.getcustomasset) == "function",
    canSynAsset = type(fontEnvironment.getsynasset) == "function",
    mobile = state.isMobile == true,
    desktop = state.isMobile ~= true,
}

state.bitmapText.family = {
    [8] = {
        ready = false, image = nil :: string?, size = 8, columns = 16,
        cellWidth = 5, cellHeight = 9, advance = 5, ascent = 8, descent = 1,
        asset = "bitmapFontAtlas8",
    },
    [16] = state.bitmapText.atlas,
    [24] = {
        ready = false, image = nil :: string?, size = 24, columns = 16,
        cellWidth = 16, cellHeight = 25, advance = 16, ascent = 22, descent = 3,
        asset = "bitmapFontAtlas24",
    },
    [32] = {
        ready = false, image = nil :: string?, size = 32, columns = 16,
        cellWidth = 21, cellHeight = 33, advance = 21, ascent = 29, descent = 4,
        asset = "bitmapFontAtlas32",
    },
}

state.bitmapText.layerScale = function(): number
    local instance: any = PopupLayer:FindFirstChild("ClickGuiScale")
    local value: number = instance and tonumber(instance.Scale) or 1
    if value ~= value or value <= 0 then
        value = 1
    end
    return value
end

state.bitmapText.pickAtlas = function(physicalSize: number): any
    local contract: any = state.bitmapText

    if contract.rasterFamilyEnabled == false then
        return contract.atlas
    end
    local smallestCovering: any = nil
    local largest: any = nil
    for _, member: any in pairs(contract.family) do
        if member.ready and member.image then
            if member.size >= physicalSize
                and (smallestCovering == nil
                    or member.size < smallestCovering.size) then
                smallestCovering = member
            end
            if largest == nil or member.size > largest.size then
                largest = member
            end
        end
    end
    return smallestCovering or largest or contract.atlas
end

state.bitmapText.baselineFor = function(textSize: number?): number
    local contract: any = state.bitmapText
    return contract.atlas.ascent * ((tonumber(textSize) or 16) / contract.atlas.size)
end

state.bitmapText.eachCode = function(text: string, visit: (number) -> ()): ()
    if utf8.len(text) ~= nil then
        for _, code: number in utf8.codes(text) do
            visit(code)
        end
    else
        for position: number = 1, #text do
            visit(string.byte(text, position) or 63)
        end
    end
end

local function contractAdvanceFor(atlas: any, code: number, scale: number): number
    local advances: any = atlas.advances
    local specific: any = advances and (advances[code] or advances[tostring(code)])
    return (tonumber(specific) or atlas.advance) * scale
end

state.bitmapText.measure = function(segments: {any}, textSize: number?): number
    local contract: any = state.bitmapText
    local atlas: any = contract.atlas
    local scale: number = (tonumber(textSize) or 16) / contract.size
    local widest: number = 0
    local x: number = 0
    for _, segment: any in ipairs(segments) do
        contract.eachCode(tostring(segment.text or ""), function(code: number): ()
            if code == 10 then
                x = 0
            else
                if atlas.ready then
                    x += contractAdvanceFor(atlas, code, scale)
                else
                    x += contract.advance * scale
                end
                widest = math.max(widest, x)
            end
        end)
    end
    return widest
end

state.bitmapText.wrap = function(
    text: any,
    wrapWidth: number,
    textSize: number?
): (string, number)
    local contract: any = state.bitmapText
    local lines: {string} = {}
    local current: string = ""
    for word: string in string.gmatch(tostring(text or ""), "%S+") do
        local candidate: string = current == "" and word
            or (current .. " " .. word)
        if contract.measure({{text = candidate}}, textSize) <= wrapWidth
            or current == "" then
            current = candidate
        else
            table.insert(lines, current)
            current = word
        end
    end
    if current ~= "" then
        table.insert(lines, current)
    end
    if #lines == 0 then
        lines = {""}
    end
    return table.concat(lines, "\n"), #lines
end

state.bitmapText.draw = function(
    parent: Instance,
    segments: {any},
    options: any
): Frame
    local startedAt: number = os.clock()
    local contract: any = state.bitmapText
    local resolvedOptions: any = options or {}
    local name: string = tostring(resolvedOptions.Name or "BitmapText")
    local textSize: number = tonumber(resolvedOptions.TextSize) or 16
    local zIndex: number = tonumber(resolvedOptions.ZIndex) or 20
    local align: string = tostring(resolvedOptions.align or "Left")
    local shadow: boolean = resolvedOptions.shadow == true
    local maxWidth: number? = tonumber(resolvedOptions.maxWidth)
    local wantsEllipsis: boolean = resolvedOptions.ellipsis == true
    local transparency: number = tonumber(resolvedOptions.transparency) or 0
    local atlas: any = contract.atlas

    local deviceScale: number = contract.layerScale()
    local raster: any = contract.pickAtlas(textSize * deviceScale)
    local parts: {string} = {
        tostring(textSize), align, tostring(shadow),
        tostring(maxWidth), tostring(atlas.ready),
        tostring(transparency), tostring(wantsEllipsis),
        string.format("%.4f", deviceScale),
        tostring(raster and raster.size),
        tostring(atlas.generation),
    }
    for _, segment: any in ipairs(segments) do
        local color: Color3 = segment.color or Theme.text
        table.insert(parts, tostring(segment.text or ""))
        table.insert(parts, string.format(
            "%02X%02X%02X",
            math.floor(color.R * 255 + 0.5),
            math.floor(color.G * 255 + 0.5),
            math.floor(color.B * 255 + 0.5)
        ))
    end
    local signature: string = table.concat(parts, "\1")

    local holder: any = (parent :: any):FindFirstChild(name)
    local record: any = holder and contract._live[holder]
    if holder and not record then

        holder:Destroy()
        holder = nil
    end
    if not holder then
        holder = create("Frame", {
            Parent = parent,
            Name = name,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        })
        record = {glyphs = {} :: {ImageLabel}, fallback = nil :: TextLabel?}
        contract._live[holder] = record
    end
    record.request = {parent = parent, segments = segments, options = resolvedOptions}

    holder.ZIndex = zIndex
    if resolvedOptions.AnchorPoint or resolvedOptions.Position then
        holder.AnchorPoint = resolvedOptions.AnchorPoint or Vector2.new(0, 0.5)
        holder.Position = resolvedOptions.Position or UDim2.new(0, 0, 0.5, 0)
    elseif align == "Right" then
        holder.AnchorPoint = Vector2.new(1, 0.5)
        holder.Position = UDim2.new(1, 0, 0.5, 0)
    elseif align == "Center" then
        holder.AnchorPoint = Vector2.new(0.5, 0.5)
        holder.Position = UDim2.new(0.5, 0, 0.5, 0)
    else
        holder.AnchorPoint = Vector2.new(0, 0.5)
        holder.Position = UDim2.new(0, 0, 0.5, 0)
    end

    if record.signature == signature then
        contract.stats.skipped += 1
        return holder :: Frame
    end
    record.signature = signature
    record.paintMap = {}

    local used: number = 0
    local function nextGlyph(): ImageLabel
        used += 1
        local glyph: ImageLabel? = record.glyphs[used]
        if glyph then
            contract.stats.glyphsReused += 1
        else
            glyph = (create("ImageLabel", {
                Parent = holder,
                Name = "G",
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
            }) :: any) :: ImageLabel

            pcall(function(): ()
                (glyph :: any).ResampleMode = Enum.ResamplerMode.Pixelated
            end)
            record.glyphs[used] = glyph
            contract.stats.glyphsCreated += 1
        end
        (glyph :: ImageLabel).Visible = true
        return glyph :: ImageLabel
    end

    local width: number = 0
    local height: number = 0
    if atlas.ready and atlas.image then
        if next(contract._pendingAdopt) ~= nil then
            contract.flushPendingAdopt()
        end
        if record.fallback then
            (record.fallback :: TextLabel).Visible = false
        end

        local scale: number = textSize / atlas.size
        local function snapPx(value: number): number
            return math.round(value * deviceScale) / deviceScale
        end
        local rasterScale: number = textSize / raster.size
        local pixelStep: number = 1 / deviceScale
        local glyphWidth: number = math.max(
            pixelStep,
            snapPx(raster.cellWidth * rasterScale)
        )
        local glyphHeight: number = math.max(
            pixelStep,
            snapPx(raster.cellHeight * rasterScale)
        )
        local lineAdvance: number = contract.lineHeight * scale
        local shadowOffset: number = math.max(pixelStep, snapPx(2 * scale))
        local x: number = 0
        local y: number = 0
        local lineCount: number = 1
        local truncated: boolean = false
        -- Reserve ellipsis space BEFORE painting; drawing dots on top of
        -- already-painted trailing glyphs makes long option values look corrupt.
        local contentWidth: number? = maxWidth
        if maxWidth ~= nil and wantsEllipsis
            and contract.measure(segments, textSize) > maxWidth then
            contentWidth = math.max(0, maxWidth - 2 * contractAdvanceFor(atlas, 46, scale))
        end
        local lastColor: Color3 = Theme.text
        local currentSegment = 1
        local function blit(code: number, paint: Color3, dx: number, dy: number, z: number): ()
            local index: number = code - atlas.first
            local glyph: ImageLabel = nextGlyph()
            record.paintMap[used] = {segment = currentSegment, factor = z == zIndex + 1 and 0.25 or 1}
            glyph.Image = raster.image
            glyph.ImageColor3 = paint
            glyph.ImageTransparency = transparency
            glyph.ImageRectOffset = Vector2.new(
                (index % raster.columns) * raster.cellWidth,
                (index // raster.columns) * raster.cellHeight
            )
            glyph.ImageRectSize = Vector2.new(raster.cellWidth, raster.cellHeight)
            glyph.Position = UDim2.fromOffset(snapPx(dx), snapPx(dy))
            glyph.Size = UDim2.fromOffset(glyphWidth, glyphHeight)
            glyph.ZIndex = z
        end
        for segmentIndex, segment: any in ipairs(segments) do
            currentSegment = segmentIndex
            local color: Color3 = segment.color or Theme.text

            local shade: Color3 = Color3.new(
                color.R * 0.25, color.G * 0.25, color.B * 0.25
            )
            lastColor = color
            contract.eachCode(tostring(segment.text or ""), function(code: number): ()
                if truncated then return end
                if code == 10 then
                    x = 0
                    y += lineAdvance
                    lineCount += 1
                    return
                end
                local advance: number = contractAdvanceFor(atlas, code, scale)
                if contentWidth ~= nil and x + advance > contentWidth then
                    truncated = true
                    return
                end
                if code ~= 32 then
                    local mapped: number = code
                    if code < atlas.first or code > atlas.last then
                        mapped = atlas.fallbackGlyph
                    end
                    if shadow then
                        blit(mapped, shade, x + shadowOffset, y + shadowOffset, zIndex + 1)
                    end
                    blit(mapped, color, x, y, zIndex + 2)
                end
                x += advance
                width = math.max(width, x)
            end)
        end

        if truncated and wantsEllipsis then
            local dot: number = 46
            local dotAdvance: number = contractAdvanceFor(atlas, dot, scale)
            local budget: number = (maxWidth :: number)
            local dotX: number = math.min(x, budget - dotAdvance * 2)
            if dotX >= 0 then
                if shadow then
                    blit(dot, Color3.new(lastColor.R * 0.25, lastColor.G * 0.25, lastColor.B * 0.25), dotX + shadowOffset, y + shadowOffset, zIndex + 1)
                    blit(dot, Color3.new(lastColor.R * 0.25, lastColor.G * 0.25, lastColor.B * 0.25), dotX + dotAdvance + shadowOffset, y + shadowOffset, zIndex + 1)
                end
                blit(dot, lastColor, dotX, y, zIndex + 2)
                blit(dot, lastColor, dotX + dotAdvance, y, zIndex + 2)
                width = math.max(width, dotX + dotAdvance * 2)
            end
        end
        height = glyphHeight + (lineCount - 1) * lineAdvance
    else
        local composed: {string} = {}
        local estimated: number = 0
        for _, segment: any in ipairs(segments) do
            local text: string = tostring(segment.text or "")
                :gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
            local color: Color3 = segment.color or Theme.text
            table.insert(composed, string.format(
                '<font color="#%02X%02X%02X">%s</font>',
                math.floor(color.R * 255 + 0.5),
                math.floor(color.G * 255 + 0.5),
                math.floor(color.B * 255 + 0.5),
                text
            ))
            estimated += #tostring(segment.text or "")
        end
        local fallback: TextLabel? = record.fallback
        if not fallback then
            fallback = contract.make({
                Parent = holder,
                Name = "Fallback",
                BackgroundTransparency = 1,
                RichText = true,
                Size = UDim2.new(1, 0, 1, 0),
                TextColor3 = Theme.text,
            })
            record.fallback = fallback

            contract._adopted[fallback] = true
        end
        local label: TextLabel = fallback :: TextLabel
        label.Visible = true
        label.Text = table.concat(composed)
        label.TextSize = textSize
        label.TextTransparency = transparency
        label.TextXAlignment = align == "Right" and Enum.TextXAlignment.Right
            or align == "Center" and Enum.TextXAlignment.Center
            or Enum.TextXAlignment.Left
        label.ZIndex = zIndex + 1
        width = estimated * math.floor(textSize * 0.75)
        height = math.floor(textSize * 1.125)
    end

    for index: number = used + 1, #record.glyphs do
        (record.glyphs[index] :: ImageLabel).Visible = false
    end

    if maxWidth ~= nil then
        width = math.min(width, maxWidth)
    end
    holder.ClipsDescendants = maxWidth ~= nil
    holder.Size = UDim2.fromOffset(width, height)
    holder:SetAttribute("MeasuredWidth", width)
    contract.stats.draws += 1
    contract.stats.lastDrawMs = (os.clock() - startedAt) * 1000
    return holder :: Frame
end

-- Colour-only animation: no measuring, glyph layout, atlas selection or
-- holder position resets (which would interrupt entry slide tweens).
state.bitmapText.recolor = function(holder: any, colors: {Color3}): boolean
    local contract = state.bitmapText
    local record = holder and contract._live[holder]
    if not record or not record.request then return false end
    local segments = record.request.segments
    local dirty = false
    for index, segment in ipairs(segments) do
        if colors[index] and segment.color ~= colors[index] then
            segment.color = colors[index]
            dirty = true
        end
    end
    if not dirty then return true end
    record.signature = nil
    if record.fallback and record.fallback.Visible then
        local composed = {}
        for _, segment in ipairs(segments) do
            local text = tostring(segment.text or ""):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
            local color = segment.color or Theme.text
            table.insert(composed, string.format('<font color="#%02X%02X%02X">%s</font>',
                math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5), text))
        end
        record.fallback.Text = table.concat(composed)
    else
        for index, binding in ipairs(record.paintMap or {}) do
            local glyph = record.glyphs[index]
            local color = segments[binding.segment].color or Theme.text
            local factor = binding.factor
            local paint = factor == 1 and color or Color3.new(color.R * factor, color.G * factor, color.B * factor)
            if glyph and glyph.Parent and glyph.ImageColor3 ~= paint then glyph.ImageColor3 = paint end
        end
    end
    contract.stats.recolors = (contract.stats.recolors or 0) + 1
    return true
end

state.bitmapText.release = function(holder: Instance?): ()
    if holder then
        state.bitmapText._live[holder] = nil
        holder:Destroy()
    end
end

state.bitmapText.adopt = function(label: any, options: any?): ()
    local contract: any = state.bitmapText
    if label == nil
        or type(label.IsA) ~= "function"
        or label:IsA("TextBox")
        or not (label:IsA("TextLabel") or label:IsA("TextButton")) then
        return
    end
    if label:GetAttribute("NoBitmap") == true then
        return
    end
    if contract._adopted[label] then
        return
    end

    if label.Parent ~= nil and contract._live[label.Parent] ~= nil then
        return
    end

    if not (contract.atlas.ready and contract.atlas.image) then
        contract._pendingAdopt[label] = options or true
        return
    end
    contract._pendingAdopt[label] = nil
    local resolvedOptions: any = options or {}
    contract._adopted[label] = true
    label.TextTransparency = 1
    label.ClipsDescendants = true
    local function paint(): ()
        if label.Parent == nil then
            return
        end
        local alignment: any = label.TextXAlignment
        contract.draw(label, {
            {text = label.Text, color = label.TextColor3},
        }, {
            Name = "Glyphs",
            TextSize = label.TextSize,
            ZIndex = (tonumber(label.ZIndex) or 1) + 1,
            align = alignment == Enum.TextXAlignment.Right and "Right"
                or alignment == Enum.TextXAlignment.Center and "Center"
                or "Left",
            shadow = resolvedOptions.shadow == true,
            maxWidth = math.max(0, label.AbsoluteSize.X),
            ellipsis = label.TextTruncate == Enum.TextTruncate.AtEnd,
        })
    end
    paint()

    pcall(function(): ()
        label:GetPropertyChangedSignal("Text"):Connect(paint)
        label:GetPropertyChangedSignal("TextColor3"):Connect(paint)
        label:GetPropertyChangedSignal("TextSize"):Connect(paint)
        label:GetPropertyChangedSignal("AbsoluteSize"):Connect(paint)
        label:GetPropertyChangedSignal("TextXAlignment"):Connect(paint)
    end)
end

state.bitmapText.flushPendingAdopt = function(): ()
    local contract: any = state.bitmapText
    if not (contract.atlas.ready and contract.atlas.image) then
        return
    end
    local parked: {Instance} = {}
    for label: any in pairs(contract._pendingAdopt) do
        table.insert(parked, label)
    end
    for _, label: any in ipairs(parked) do
        local options: any = contract._pendingAdopt[label]
        contract._pendingAdopt[label] = nil
        if label.Parent ~= nil then
            contract.adopt(label, type(options) == "table" and options or nil)
        end
    end
end

state.bitmapText.adoptTree = function(root: Instance, options: any?): any
    local contract: any = state.bitmapText
    pcall(function(): ()
        for _, descendant: Instance in ipairs(root:GetDescendants()) do
            contract.adopt(descendant, options)
        end
    end)
    local connected: boolean, connection: any = pcall(function(): any
        return root.DescendantAdded:Connect(function(descendant: Instance): ()
            contract.adopt(descendant, options)
        end)
    end)
    if connected and connection then
        return connection
    end
    return {
        Connected = false,
        Disconnect = function(): () end,
    }
end

state.bitmapText.loadExactAtlas = function(image: string, metrics: any): ()
    local atlas: any = state.bitmapText.atlas
    if type(image) ~= "string" or type(metrics) ~= "table" then
        return
    end
    for _, key: string in ipairs({
        "size", "first", "last", "columns", "cellWidth", "cellHeight", "advance",
    }) do
        if tonumber(metrics[key]) then
            atlas[key] = tonumber(metrics[key])
        end
    end

    if type(metrics.advances) == "table" then
        atlas.advances = metrics.advances
    else
        atlas.advances = nil
    end
    atlas.image = image
    atlas.ready = true
    atlas.generation += 1
    state.bitmapText.rasterFamilyEnabled = false
    state.bitmapText.source = "minecraft-exact"
    for holder: any, record: any in pairs(state.bitmapText._live) do
        if holder.Parent ~= nil and record.request ~= nil then
            pcall(function(): ()
                state.bitmapText.draw(
                    record.request.parent,
                    record.request.segments,
                    record.request.options
                )
            end)
        end
    end
    for _, listener: () -> () in ipairs(state.bitmapText.onReady) do
        pcall(listener)
    end
end

state.bitmapText._fallback = {
    size = 16, first = 32, last = 126, columns = 16,
    cellWidth = 11, cellHeight = 17, advance = 11, ascent = 15, descent = 2,
}
state.bitmapText.rasterFamilyEnabled = true

state.bitmapText.restoreFallbackAtlas = function(): ()
    local contract: any = state.bitmapText
    local atlas: any = contract.atlas
    for key: string, value: number in pairs(contract._fallback) do
        atlas[key] = value
    end
    atlas.advances = nil
    atlas.image = contract._fallbackImage
    atlas.ready = contract._fallbackImage ~= nil
    atlas.generation += 1
    contract.rasterFamilyEnabled = true
    contract.source = atlas.ready and "monocraft-fallback" or "unavailable"
end

state.bitmapText.packs = {
    ["Minecraft 1.18.1"] = {
        folder = "MinecraftFont",
        version = "1.18.1",
        source = "minecraft-exact",
    },
    ["Minecraft 26.2"] = {
        folder = "MinecraftFont-26.2",
        version = "26.2",
        source = "minecraft-26.2-local",
    },
}

state.bitmapText.probePack = function(selection: string): boolean
    local contract: any = state.bitmapText
    local pack: any = contract.packs[selection]
    if not pack then
        return false
    end
    local loaded: boolean = false
    pcall(function(): ()
        if type(isfile) ~= "function" or type(readfile) ~= "function" then
            return
        end
        local manifestPath: string = pack.folder .. "/manifest.json"
        if not isfile(manifestPath) then
            return
        end
        local manifest: any = HttpService:JSONDecode(readfile(manifestPath))
        if type(manifest) ~= "table"
            or manifest.format ~= "wurst-minecraft-font-v1"
            or manifest.version ~= pack.version
            or type(manifest.runtime) ~= "table" then
            warn("[" .. PRODUCT.logPrefix .. ":Assets] " .. pack.folder
                .. "/ is present but not a Minecraft " .. pack.version
                .. " pack; ignoring")
            return
        end
        local imagePath: string = pack.folder .. "/"
            .. tostring(manifest.runtime.image or "runtime-ascii.png")
        if not isfile(imagePath) then
            return
        end
        local registerAsset: any = fontEnvironment.getcustomasset
            or fontEnvironment.getsynasset
        if type(registerAsset) ~= "function" then
            return
        end
        local assetOk: boolean, assetId: any = pcall(registerAsset, imagePath)
        if assetOk and type(assetId) == "string" and assetId ~= "" then
            contract.loadExactAtlas(assetId, manifest.runtime)
            contract.source = pack.source
            loaded = true
        end
    end)
    return loaded
end

state.bitmapText.applyFontPack = function(selection: string): ()
    local contract: any = state.bitmapText
    state.fontPack = selection
    contract.restoreFallbackAtlas()
    if selection == "Code" then

        contract.atlas.ready = false
        contract.atlas.generation += 1
        contract.source = "code-vector"
    end
    if selection ~= "Monocraft" and selection ~= "Code"
        and contract.packs[selection] then
        if not contract.probePack(selection)
            and contract._packWarned ~= selection then
            contract._packWarned = selection
            warn("[" .. PRODUCT.logPrefix .. ":Assets] font pack \""
                .. selection
                .. "\" is not installed; rendering the Monocraft fallback (OFL)")
        end
    end
    contract.flushPendingAdopt()
    for holder: any, record: any in pairs(contract._live) do
        if holder.Parent ~= nil and record.request ~= nil then
            pcall(function(): ()
                contract.draw(
                    record.request.parent,
                    record.request.segments,
                    record.request.options
                )
            end)
        end
    end
    for _, listener: () -> () in ipairs(contract.onReady) do
        pcall(listener)
    end
end

task.spawn(function(): ()
    local contract: any = state.bitmapText

    if state.fontPack == "Code" then
        contract.source = "code-vector"
        return
    end
    if type(state.resolveAsset) ~= "function" then
        state.bitmapText.source = "unavailable"
        return
    end

    local packLoaded: boolean = false
    if state.fontPack ~= "Monocraft" then
        packLoaded = contract.probePack(state.fontPack)
        if packLoaded then
            print("[" .. PRODUCT.logPrefix .. ":Assets] font pack loaded: "
                .. tostring(state.fontPack))
        elseif contract._packWarned ~= state.fontPack then
            contract._packWarned = state.fontPack
            warn("[" .. PRODUCT.logPrefix .. ":Assets] font pack \""
                .. tostring(state.fontPack)
                .. "\" is not installed; rendering the Monocraft fallback (OFL)")
        end
    end

    local assetId: string?, atlasError: string? =
        state.resolveAsset("bitmapFontAtlas")
    if assetId then
        contract._fallbackImage = assetId
        if not packLoaded then
            contract.atlas.image = assetId
            contract.atlas.ready = true
            contract.atlas.generation += 1
            contract.source = "monocraft-fallback"
        end

        for _, member: any in pairs(contract.family) do
            if member ~= contract.atlas and member.asset then
                pcall(function(): ()
                    local memberId: string? = (state.resolveAsset(member.asset))
                    if memberId then
                        member.image = memberId
                        member.ready = true
                    end
                end)
            end
        end
    elseif not packLoaded then
        contract.source = "unavailable"
        warn("[" .. PRODUCT.logPrefix .. ":Assets] no bitmap atlas ("
            .. tostring(atlasError)
            .. "); text renders on the vector stand-in")
        return
    end
    contract.flushPendingAdopt()
    for holder: any, record: any in pairs(contract._live) do
        if holder.Parent ~= nil and record.request ~= nil then
            pcall(function(): ()
                contract.draw(
                    record.request.parent,
                    record.request.segments,
                    record.request.options
                )
            end)
        end
    end
    for _, listener: () -> () in ipairs(contract.onReady) do
        pcall(listener)
    end
end)

state.onLayout(function(): ()
    for holder: any, record: any in pairs(state.bitmapText._live) do
        if holder.Parent ~= nil and record.request ~= nil then
            pcall(function(): ()
                state.bitmapText.draw(
                    record.request.parent,
                    record.request.segments,
                    record.request.options
                )
            end)
        end
    end
end)

return nil
end
end)()

LOADER_PARTS["config"] = (function()
-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- The saved profile: load, queued save, backup, colour encoding.

return function(deps: any): any
local CONFIG_FOLDER: any = deps.CONFIG_FOLDER
local CONFIG_PROFILE_FOLDER: any = deps.CONFIG_PROFILE_FOLDER
local CONFIG_GAME_ID: any = deps.CONFIG_GAME_ID
local CONFIG_FILE: any = deps.CONFIG_FILE
local CONFIG_FILE_LUA: any = deps.CONFIG_FILE_LUA
local CONFIG_FILE_BAK: any = deps.CONFIG_FILE_BAK
local HttpService: any = deps.HttpService

local configData: any = {
    version = 1,
    states = {},
    values = {},
    ui = {},
}
local configSaveQueued = false
local configSaveClosed = false
local configWriteAllowed: any = nil

local function serializeLuaValue(value: any, depth: number): string
    local kind: string = typeof(value)
    if kind == "string" then
        return string.format("%q", value)
    elseif kind == "number" then
        if value ~= value or value == math.huge or value == -math.huge then
            return "0"
        end
        return string.format("%.14g", value)
    elseif kind == "boolean" then
        return value and "true" or "false"
    elseif kind == "table" and depth < 6 then
        local parts: {string} = {}
        local length: number = #value
        for index: number = 1, length do
            table.insert(parts, serializeLuaValue(value[index], depth + 1))
        end
        for key: any, entry: any in pairs(value) do
            local keyType: string = typeof(key)
            local keyText: string? = nil
            if keyType == "string" then
                keyText = "[" .. string.format("%q", key) .. "]"
            elseif keyType == "number" then
                if key % 1 ~= 0 or key < 1 or key > length then
                    keyText = "[" .. string.format("%.14g", key) .. "]"
                end
            elseif keyType == "boolean" then
                keyText = "[" .. tostring(key) .. "]"
            end
            if keyText then
                table.insert(
                    parts,
                    keyText .. " = " .. serializeLuaValue(entry, depth + 1)
                )
            end
        end
        if #parts == 0 then
            return "{}"
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    return "nil"
end

local function decodeLuaConfig(source: string): any
    local compiler: any = (getfenv() :: any).loadstring
    if type(compiler) ~= "function" or type(source) ~= "string" then
        return nil
    end
    local built: boolean, chunk: any = pcall(compiler, source, "@WurstConfig")
    if not built or type(chunk) ~= "function" then
        return nil
    end
    local ran: boolean, result: any = pcall(chunk)
    if not ran or type(result) ~= "table" then
        return nil
    end
    return result
end

local function applyLoadedConfig(loaded: any): boolean
    if type(loaded) ~= "table" then
        return false
    end
    configData.version = type(loaded.version) == "number" and loaded.version or 1
    configData.states = type(loaded.states) == "table" and loaded.states or {}
    configData.values = type(loaded.values) == "table" and loaded.values or {}
    configData.ui = type(loaded.ui) == "table" and loaded.ui or {}
    return true
end

local function loadConfig()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then
        return
    end

    local function readLuaConfig(path: string): any
        local existsOk: boolean, exists: any = pcall(isfile, path)
        if not existsOk or exists ~= true then
            return nil
        end
        local readOk: boolean, source: any = pcall(readfile, path)
        if not readOk or type(source) ~= "string" then
            return nil
        end
        return decodeLuaConfig(source)
    end

    local loaded: any = readLuaConfig(CONFIG_FILE_LUA)
    if not applyLoadedConfig(loaded) then
        loaded = readLuaConfig(CONFIG_FILE_BAK)
    end
    if not applyLoadedConfig(loaded) then
        pcall(function()
            if isfile(CONFIG_FILE) then
                local decoded: any = HttpService:JSONDecode(readfile(CONFIG_FILE))
                if applyLoadedConfig(decoded) then
                    loaded = decoded
                end
            end
        end)
    end

    configData.ui.windowPosition = nil
    configData.ui.windowSize = nil
end

local function saveConfigNow()
    if configSaveClosed or type(writefile) ~= "function"
        or (type(configWriteAllowed) == "function" and not configWriteAllowed()) then
        return
    end

    pcall(function()
        if type(isfolder) == "function"
            and type(makefolder) == "function"
            and not isfolder(CONFIG_FOLDER) then
            makefolder(CONFIG_FOLDER)
        end
        if type(isfolder) == "function"
            and type(makefolder) == "function"
            and not isfolder(CONFIG_PROFILE_FOLDER) then
            makefolder(CONFIG_PROFILE_FOLDER)
        end
        local payload: string = "-- Wurst config for game "
            .. CONFIG_GAME_ID
            .. " · modules, options, keybinds and UI.\n"
            .. "return {\n"
            .. "    version = "
            .. serializeLuaValue(configData.version, 0)
            .. ",\n"
            .. "    states = "
            .. serializeLuaValue(configData.states, 0)
            .. ",\n"
            .. "    values = "
            .. serializeLuaValue(configData.values, 0)
            .. ",\n"
            .. "    ui = "
            .. serializeLuaValue(configData.ui, 0)
            .. ",\n"
            .. "}\n"

        if type(isfile) == "function" and type(readfile) == "function" then
            local existsOk: boolean, exists: any = pcall(isfile, CONFIG_FILE_LUA)
            if existsOk and exists == true then
                local readOk: boolean, previous: any =
                    pcall(readfile, CONFIG_FILE_LUA)
                if readOk and type(previous) == "string" and #previous > 0 then
                    writefile(CONFIG_FILE_BAK, previous)
                end
            end
        end
        if type(configWriteAllowed) == "function" and not configWriteAllowed() then
            return
        end
        writefile(CONFIG_FILE_LUA, payload)
    end)
end

local configSaveGeneration: number = 0
local function queueConfigSave()
    if configSaveClosed or configSaveQueued then
        return
    end
    configSaveQueued = true
    local generation: number = configSaveGeneration + 1
    configSaveGeneration = generation
    task.delay(0.35, function()
        if configSaveGeneration ~= generation then
            return
        end
        configSaveQueued = false
        saveConfigNow()
    end)
end

local function flushConfigSave()
    configSaveGeneration += 1
    configSaveQueued = false
    saveConfigNow()
end

-- Retired runtimes must not write an old profile from a delayed task or their
-- still-registered BindToClose callback after a manual reinjection.
local function closeConfigSave()
    if configSaveClosed then
        return
    end
    flushConfigSave()
    configSaveClosed = true
end

pcall(function(): ()
    (game :: any):BindToClose(function(): ()
        saveConfigNow()
    end)
end)

local function colorFromConfig(value, fallback)
    if type(value) == "table" then
        return Color3.fromRGB(
            math.clamp(tonumber(value[1]) or 0, 0, 255),
            math.clamp(tonumber(value[2]) or 0, 0, 255),
            math.clamp(tonumber(value[3]) or 0, 0, 255)
        )
    end
    return fallback
end

local function colorToConfig(color)
    return {
        math.round(color.R * 255),
        math.round(color.G * 255),
        math.round(color.B * 255),
    }
end

local function sharedRuntimeGenv(): any
    local getGenv: any = (getfenv() :: any).getgenv
    if type(getGenv) == "function" then
        local ok: boolean, genv: any = pcall(getGenv)
        if ok and type(genv) == "table" then
            return genv
        end
    end
    return nil
end

-- The teleport part decides who owns the profile once a session token exists.
local function setConfigWriteGuard(guard: () -> boolean): ()
    configWriteAllowed = guard
end

return {
    configData = configData,
    loadConfig = loadConfig,
    saveConfigNow = saveConfigNow,
    queueConfigSave = queueConfigSave,
    flushConfigSave = flushConfigSave,
    closeConfigSave = closeConfigSave,
    colorFromConfig = colorFromConfig,
    colorToConfig = colorToConfig,
    sharedRuntimeGenv = sharedRuntimeGenv,
    setConfigWriteGuard = setConfigWriteGuard,
}
end
end)()

LOADER_PARTS["controls"] = (function()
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
end)()

LOADER_PARTS["destructor"] = (function()
-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Tears the whole menu down, one guarded step at a time.

-- v195: the destruct runtime used to sit at the end of `bootstrap()`. Luau allows
-- 200 live locals per function and the main chunk is one function, so the five
-- locals this block declares (`runtimeCleaned`, `runtimeDestructed`,
-- `runtimeHandoff`, `cleanupStep`, `cleanupRuntime`) landed on top of the 196
-- already open and pushed the frame to 201. The player's executor then refused
-- to compile the file at all:
--     Out of local registers when trying to allocate cleanupRuntime
-- They now live in their own function frame. Everything they read from
-- `bootstrap()` arrives as a parameter, the returned closures are handed back
-- to `bootstrap()` which stores them on `state`, and nothing about the order of
-- cleanup, the flags or the genv handshake changed.
local function createRuntimeDestructor(deps: any): any
    local state = deps.state
    local PRODUCT = deps.PRODUCT
    local MenuBlur = deps.MenuBlur
    local ScreenGui = deps.ScreenGui
    local allFeatures = deps.allFeatures
    local featureConnections = deps.featureConnections
    local TaskManager = deps.TaskManager
    local closeConfigSave = deps.closeConfigSave
    local setMenuCursorUnlocked = deps.setMenuCursorUnlocked
    local disconnectFeatureConnection = deps.disconnectFeatureConnection
    local persistenceGenv = deps.persistenceGenv
    local logPrint: any = deps.logPrint
    local reportError: any = deps.warn

    local runtimeCleaned: boolean = false
    local runtimeDestructed: boolean = false
    local runtimeHandoff: any = nil

    local function cleanupStep(label: string, step: () -> ()): ()
        local ok: boolean, failure: any = pcall(step)
        if not ok then
            reportError("[" .. PRODUCT.name .. "] destruct/" .. label .. ": " .. tostring(failure))
        end
    end

    local function cleanupRuntime(): ()
        if runtimeCleaned then
            return
        end
        runtimeCleaned = true
    cleanupStep("teleport persistence", function(): ()
        if state.teleportPersist then
            state.teleportPersist.Close()
        end
    end)
    cleanupStep("blur", function(): ()
        if MenuBlur then
            MenuBlur:Destroy()
            MenuBlur = nil
        end
    end)
    cleanupStep("cursor", function(): ()
        setMenuCursorUnlocked(false)
    end)
    cleanupStep("session", function(): ()
        if type(state.destroySessionTracking) == "function" then
            state.destroySessionTracking()
        end
        state.sessionInfo = nil
    end)

    for _, feature in ipairs(allFeatures) do
        if feature.enabled then
            cleanupStep("feature " .. tostring(feature.name), function(): ()
                feature.onToggle(false)
            end)
            feature.enabled = false
        end
    end

    cleanupStep("held keybinds", function(): ()
        for _, binding: any in pairs(state.shortcutBindings) do
            if binding.hold and binding.pressed and binding.onRelease then
                binding.pressed = false
                binding.onRelease()
            end
        end
        table.clear(state.shortcutBindings)
    end)
    cleanupStep("feature connections", function(): ()
        for name in pairs(featureConnections) do
            disconnectFeatureConnection(name)
        end
    end)
    cleanupStep("ui connections", function(): ()
        for _, connection: RBXScriptConnection in ipairs(state.uiConnections) do
            connection:Disconnect()
        end
        table.clear(state.uiConnections)
    end)
    cleanupStep("projectile calibration", function(): ()
        local services: any = state.frameworkEnvironment
            and state.frameworkEnvironment.services
        local registry: any = services and services.projectileCalibration
        local calibration: any = registry and registry.get()
        if calibration and type(calibration.destroy) == "function" then
            calibration:destroy()
        end
        if registry then
            registry.set(nil)
        end
    end)
    cleanupStep("task manager", function(): ()
        TaskManager:Destroy()
    end)
    cleanupStep("global input", function(): ()
        for _, key: string in ipairs({
            "globalInputChangedConnection",
            "globalInputEndedConnection",
            "globalInputBeganConnection",
            "globalShortcutBeganConnection",
            "globalShortcutEndedConnection",
        }) do
            local connection: any = state[key]
            if connection then
                connection:Disconnect()
                state[key] = nil
            end
        end
    end)
    cleanupStep("colour picker", function(): ()

        local picker: any = state.colorPicker
        if not picker then
            return
        end
        if picker.inputChanged then
            picker.inputChanged:Disconnect()
        end
        if picker.inputEnded then
            picker.inputEnded:Disconnect()
        end
    end)
    for _, key: string in ipairs({
        -- Read from `state` at destruct time: the game module loads after the
        -- destructor is built, so passing its cleanup by value captured a no-op.
        "cleanupMM2Runtime",
        "cleanupFrameworkRuntime",
        "cleanupTRSRuntime",
        "cleanupVDRuntime",
        "cleanupBedFightRuntime",
        "cleanupX2DuelsRuntime",
    }) do
        local cleanup: any = state[key]
        if type(cleanup) == "function" then
            cleanupStep(key, cleanup)
        end
    end
    cleanupStep("config", closeConfigSave)
    local genv: any = persistenceGenv()
    if genv and genv.WURST_RUNTIME == runtimeHandoff then
        genv.WURST_RUNTIME = nil
    end
end


    local function destructRuntime(): ()
        if runtimeDestructed then
            return
        end
        runtimeDestructed = true
        -- Revoke before any other cleanup can yield. Stop is still useful after
        -- ordinary GUI teardown has preserved a queued teleport.
        cleanupStep("session kill switch", function(): ()
            if state.teleportPersist then
                state.teleportPersist.Stop()
            end
        end)
        if runtimeCleaned then
            return
        end
        cleanupStep("runtime", cleanupRuntime)
        cleanupStep("screen gui", function(): ()
            if ScreenGui.Parent then
                ScreenGui:Destroy()
            end
        end)

        logPrint("[" .. PRODUCT.name .. "] Destruct complete.")
    end

    local function bindHandoff(): ()
        runtimeHandoff = {Destruct = destructRuntime}
        local activeGenv: any = persistenceGenv()
        if activeGenv then
            activeGenv.WURST_RUNTIME = runtimeHandoff
        end
        ScreenGui.AncestryChanged:Connect(function(_: Instance, parent: Instance?): ()
            if not parent then
                cleanupRuntime()
            end
        end)
    end

    return {
        cleanupRuntime = cleanupRuntime,
        destructRuntime = destructRuntime,
        bindHandoff = bindHandoff,
    }
end

return createRuntimeDestructor
end)()

LOADER_PARTS["game_bridge"] = (function()
-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- What a game module tells the rest of the menu: roles, teams, extras.

return function(deps: any): any
local LocalPlayer: any = deps.LocalPlayer
local state: any = deps.state

state.itemEspProviders = {}
state.itemEspListeners = {}

state.gameBridge = {
    roleProvider = nil :: any,

    teamProvider = nil :: any,
    extras = {} :: {any},
    listeners = {} :: {(string, any) -> ()},
}

state.onGameBridge = function(listener: (string, any) -> ()): () -> ()
    table.insert(state.gameBridge.listeners, listener)

    if state.gameBridge.roleProvider then
        pcall(listener, "roles", state.gameBridge.roleProvider)
    end
    if state.gameBridge.teamProvider then
        pcall(listener, "team", state.gameBridge.teamProvider)
    end
    for _, extra: any in ipairs(state.gameBridge.extras) do
        pcall(listener, "extra", extra)
    end

    return function(): ()
        local index: number? = table.find(state.gameBridge.listeners, listener)
        if index then
            table.remove(state.gameBridge.listeners, index)
        end
    end
end

state.registerTeamProvider = function(provider: any): ()
    if type(provider) ~= "table"
        or (type(provider.IsFriendly) ~= "function"
            and type(provider.Get) ~= "function"
            and type(provider.GetRelation) ~= "function") then
        return
    end
    state.gameBridge.teamProvider = provider
    state.teamProvider = provider
    for _, listener: (string, any) -> () in ipairs(state.gameBridge.listeners) do
        pcall(listener, "team", provider)
    end
end

state.registerRoleProvider = function(provider: any): ()
    if type(provider) ~= "table" or type(provider.Get) ~= "function" then
        return
    end
    state.gameBridge.roleProvider = provider
    if type(state.clearRoleMemo) == "function" then
        state.clearRoleMemo()
    end
    for _, listener: (string, any) -> () in ipairs(state.gameBridge.listeners) do
        pcall(listener, "roles", provider)
    end
end

-- Ownership-aware removal: an old game's cleanup cannot erase a newer provider.
state.unregisterRoleProvider = function(provider: any): ()
    if state.gameBridge.roleProvider ~= provider then return end
    state.gameBridge.roleProvider = nil
    if state.clearRoleMemo then state.clearRoleMemo() end
    for _, listener in ipairs(state.gameBridge.listeners) do pcall(listener, "roles", nil) end
end

state.registerEspExtra = function(extra: any): ()
    if type(extra) ~= "table" or type(extra.Name) ~= "string" then
        return
    end
    table.insert(state.gameBridge.extras, extra)
    for _, listener: (string, any) -> () in ipairs(state.gameBridge.listeners) do
        pcall(listener, "extra", extra)
    end
end

local roleMemo: {[Player]: {role: string?, at: number}} =
    setmetatable({}, {__mode = "k"}) :: any
local roleColorMemo: {[Player]: {colour: Color3?, at: number}} =
    setmetatable({}, {__mode = "k"}) :: any
local ROLE_MEMO_SECONDS: number = 1 / 30

-- Advanced team analysis. Always enabled: it is not a module and currently
-- cannot be turned off. Every query tries several independent methods and
-- returns the first that can decide:
--   1. the game's own team provider (registered via registerTeamProvider)
--   2. role sides, when the game registers roles (MM2: Innocent/Hero/Sheriff
--      side together, the Murderer alone)
--   3. the Roblox Teams service (player.Team)
--   4. team colours, but only when the game actually uses teams
--   5. neutral players are never teammates
-- Anything the methods cannot decide is reported as unknown, never guessed.
local TEAM_SIDE_BY_ROLE: {[string]: string} = {
    ["murderer"] = "hostile",
    ["killer"] = "hostile",
    ["traitor"] = "hostile",
    ["zombie"] = "hostile",
    ["infected"] = "hostile",
    ["sheriff"] = "guard",
    ["hero"] = "guard",
    ["detective"] = "guard",
    ["innocent"] = "guard",
    ["survivor"] = "guard",
    ["crewmate"] = "guard",
    ["dead"] = "none",
}

state.teamCheck = {}

-- Team/faction attributes are explicit game data, not Roblox's shared
-- lobby Team. Check the same common names used by the entity library.
local TEAM_ATTRIBUTE_NAMES: {string} = {"Team", "TeamId", "TeamID", "Faction", "FactionId", "FactionID"}
local function normalizeTeamToken(value: any): string?
    if typeof(value) == "Instance" then value = value.Name end
    if type(value) ~= "string" and type(value) ~= "number" then return nil end
    local token: string = string.lower(string.gsub(tostring(value), "^%s*(.-)%s*$", "%1"))
    if token == "" or token == "none" or token == "unknown" or token == "outside" then return nil end
    return token
end

local function teamAttribute(player: Player): string?
    for _, name: string in ipairs(TEAM_ATTRIBUTE_NAMES) do
        local ok: boolean, value: any = pcall(player.GetAttribute, player, name)
        local token: string? = ok and normalizeTeamToken(value) or nil
        if token then return token end
    end
    -- Some games expose a StringValue/ObjectValue named Team instead of a
    -- Roblox Team property; retain Entity's existing support for that form.
    local ok: boolean, value: any = pcall(function(): any
        local child: Instance? = player:FindFirstChild("Team")
        return child and (child :: any).Value or nil
    end)
    return ok and normalizeTeamToken(value) or nil
end

local function providerToken(provider: any, player: Player): string?
    local ok: boolean, value: any = pcall(provider.Get, player)
    return ok and normalizeTeamToken(value) or nil
end

local function isFfaToken(token: string?): boolean
    return token == "ffa" or token == "freeforall"
end

function state.teamCheck.analyze(player: Player?): {[string]: any}
    if not player or player == LocalPlayer then
        return {sameTeam = false, method = "self", hostile = false}
    end

    local provider: any = state.gameBridge.teamProvider
    if provider and type(provider.GetRelation) == "function" then
        local ok: boolean, relation: any = pcall(provider.GetRelation, player)
        if ok and relation == "Teammate" then
            return {sameTeam = true, method = "provider", hostile = false}
        end
        if ok and relation == "Enemy" then
            return {sameTeam = false, method = "provider", hostile = true}
        end
        -- Unknown/Outside are not hostile confirmations. Never reinterpret
        -- them using a shared Roblox lobby Team.
        return {sameTeam = nil, method = "provider-unknown", hostile = nil}
    end
    if provider and type(provider.IsFriendly) == "function" then
        local ok: boolean, friendly: any = pcall(provider.IsFriendly, player)
        if ok and type(friendly) == "boolean" then
            return {sameTeam = friendly, method = "provider", hostile = not friendly}
        end
    end
    if provider and type(provider.Get) == "function" then
        local mine: string? = providerToken(provider, LocalPlayer)
        local theirs: string? = providerToken(provider, player :: Player)
        if mine and theirs then
            if isFfaToken(mine) and isFfaToken(theirs) then
                return {sameTeam = false, method = "provider-ffa", hostile = true}
            end
            if not isFfaToken(mine) and not isFfaToken(theirs) then
                return {sameTeam = mine == theirs, method = "provider", hostile = mine ~= theirs}
            end
        end
        -- A provider owns this decision even while its data is incomplete.
        return {sameTeam = nil, method = "provider-unknown", hostile = nil}
    end
    if provider then
        return {sameTeam = nil, method = "provider-unknown", hostile = nil}
    end

    local roleProvider: any = state.gameBridge.roleProvider
    if roleProvider and type(state.playerRole) == "function" then
        local myRole: any = state.playerRole(LocalPlayer)
        local theirRole: any = state.playerRole(player :: Player)
        if type(myRole) == "string" and type(theirRole) == "string" then
            local mySide: string? = TEAM_SIDE_BY_ROLE[string.lower(myRole)]
            local theirSide: string? = TEAM_SIDE_BY_ROLE[string.lower(theirRole)]
            if mySide and theirSide and mySide ~= "none" and theirSide ~= "none" then
                return {sameTeam = mySide == theirSide, method = "roles", hostile = mySide ~= theirSide}
            end
            if not mySide and not theirSide and myRole == theirRole
                and myRole ~= "Unknown" and myRole ~= "None" then
                return {sameTeam = true, method = "roles", hostile = false}
            end
        end
        if roleProvider.ReplacesTeams == true then
            return {sameTeam = nil, method = "roles-unknown", hostile = nil}
        end
    end

    local myAttribute: string? = teamAttribute(LocalPlayer)
    local theirAttribute: string? = teamAttribute(player :: Player)
    if myAttribute or theirAttribute then
        if not myAttribute or not theirAttribute then
            return {sameTeam = nil, method = "attributes-unknown", hostile = nil}
        end
        if isFfaToken(myAttribute) and isFfaToken(theirAttribute) then
            return {sameTeam = false, method = "attributes-ffa", hostile = true}
        end
        if isFfaToken(myAttribute) or isFfaToken(theirAttribute) then
            return {sameTeam = nil, method = "attributes-unknown", hostile = nil}
        end
        return {sameTeam = myAttribute == theirAttribute, method = "attributes", hostile = myAttribute ~= theirAttribute}
    end

    -- Neutral is checked before Team/TeamColor. An assigned but inactive Team
    -- must not make two neutral players allies.
    if LocalPlayer.Neutral == true or (player :: Player).Neutral == true then
        return {sameTeam = false, method = "neutral", hostile = true}
    end
    local myTeam: Team? = LocalPlayer.Team
    local theirTeam: Team? = (player :: Player).Team
    if myTeam ~= nil or theirTeam ~= nil then
        if myTeam == nil or theirTeam == nil then
            return {sameTeam = false, method = "teams", hostile = true}
        end
        return {
            sameTeam = (myTeam :: Team) == (theirTeam :: Team),
            method = "teams",
            hostile = (myTeam :: Team) ~= (theirTeam :: Team),
        }
    end

    local teamsService: any = game:FindService("Teams")
    if teamsService and #teamsService:GetTeams() > 0 then
        local sameColour: boolean = LocalPlayer.TeamColor == (player :: Player).TeamColor
        return {sameTeam = sameColour, method = "teamcolor", hostile = not sameColour}
    end
    return {sameTeam = nil, method = "unknown", hostile = nil}
end

function state.teamCheck.isSameTeam(player: Player?): boolean
    local verdict: any = state.teamCheck.analyze(player)
    return verdict.sameTeam == true
end

function state.teamCheck.isEnemy(player: Player?): boolean
    local verdict: any = state.teamCheck.analyze(player)
    if verdict.hostile ~= nil then
        return verdict.hostile
    end
    if verdict.sameTeam == false then
        return true
    end
    return false
end

state.playerRole = function(player: Player): string?
    local provider: any = state.gameBridge.roleProvider
    if not provider then
        return nil
    end
    local now: number = os.clock()
    local cached: any = roleMemo[player]
    if cached and now - cached.at < ROLE_MEMO_SECONDS then
        return cached.role
    end
    local resolved: string? = nil
    local ok: boolean, role: any = pcall(provider.Get, player)
    if ok and type(role) == "string" and role ~= "" then
        resolved = role
    end
    roleMemo[player] = {role = resolved, at = now}
    return resolved
end

state.playerRoleColor = function(player: Player): Color3?
    local provider: any = state.gameBridge.roleProvider
    if not provider then
        return nil
    end
    local now: number = os.clock()
    local cached: any = roleColorMemo[player]
    if cached and now - cached.at < ROLE_MEMO_SECONDS then
        return cached.colour
    end
    local role: string? = state.playerRole(player)
    local resolved: Color3? = nil
    if role then
        if type(provider.GetColor) == "function" then
            local ok: boolean, colour: any = pcall(provider.GetColor, role)
            if ok and typeof(colour) == "Color3" then
                resolved = colour
            end
        end
        if not resolved then
            local colour: any = provider.Colors and provider.Colors[role]
            if typeof(colour) == "Color3" then
                resolved = colour
            end
        end
    end
    roleColorMemo[player] = {colour = resolved, at = now}
    return resolved
end

state.playerPerk = function(player: Player): string?
    local provider: any = state.gameBridge.roleProvider
    if not provider or type(provider.GetPerk) ~= "function" then
        return nil
    end
    local ok: boolean, perk: any = pcall(provider.GetPerk, player)
    if ok and type(perk) == "string" and perk ~= "" then
        return perk
    end
    return nil
end

local function clearRoleMemo(): ()
    table.clear(roleMemo :: any)
    table.clear(roleColorMemo :: any)
end
state.clearRoleMemo = clearRoleMemo

state.invalidateGameRoles = function(): ()
    clearRoleMemo()
    for _, listener: (string, any) -> () in ipairs(state.gameBridge.listeners) do
        pcall(listener, "roleUpdate", state.gameBridge.roleProvider)
    end
end

state.emitGameBridgeEvent = function(eventType: string, payload: any): ()
    for _, listener: (string, any) -> () in ipairs(state.gameBridge.listeners) do
        pcall(listener, eventType, payload)
    end
end

return nil
end
end)()

LOADER_PARTS["games"] = (function()
-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Which supported game this is: by PlaceId first, then by the structure of
-- ReplicatedStorage. `Games.setActive` is the only writer of the active game.

return function(deps: any): any

local GAME_MODULES: {[number]: string} = {
    [71480482338212] = "BedFight",
    [142823291] = "MM2",
    [14315258385] = "TRS",
    [93978595733734] = "VD",
    [92876937625630] = "X2Duels",
    [135856908115931] = "X2Duels",
}

type GameFingerprint = {
    module: string,
    required: number,
    markers: {(ReplicatedStorage) -> boolean},
}

local GAME_FINGERPRINTS: {GameFingerprint} = {
    {
        module = "MM2",
        required = 4,
        markers = {

            function(replicated: ReplicatedStorage): boolean
                local remotes: Instance? = replicated:FindFirstChild("Remotes")
                local gameplay: Instance? = remotes
                    and remotes:FindFirstChild("Gameplay")
                if not gameplay then
                    return false
                end
                local found: number = 0
                for _, name: string in ipairs({
                    "RoundStart",
                    "RoundEndFade",
                    "GetCurrentPlayerData",
                    "PlayerDataChanged",
                }) do
                    if gameplay:FindFirstChild(name) then
                        found += 1
                    end
                end
                return found >= 3
            end,

            function(replicated: ReplicatedStorage): boolean
                local services: Instance? =
                    replicated:FindFirstChild("ClientServices")
                local weaponService: Instance? = services
                    and services:FindFirstChild("WeaponService")
                return weaponService ~= nil
                    and weaponService:FindFirstChild("GunFired") ~= nil
            end,

            function(replicated: ReplicatedStorage): boolean
                local mainGui: Instance? = replicated:FindFirstChild("MainGUI")
                local gameFrame: Instance? = mainGui
                    and mainGui:FindFirstChild("Game")
                return gameFrame ~= nil
                    and gameFrame:FindFirstChild("Timer") ~= nil
            end,

            function(_replicated: ReplicatedStorage): boolean
                local ok: boolean, groups: any = pcall(function(): any
                    return game:GetService("PhysicsService")
                        :GetRegisteredCollisionGroups()
                end)
                if not ok or type(groups) ~= "table" then
                    return false
                end
                for _, group: any in ipairs(groups) do
                    if type(group) == "table" and group.name == "Murderer" then
                        return true
                    end
                end
                return false
            end,

            function(_replicated: ReplicatedStorage): boolean
                for _, object: Instance in ipairs(workspace:GetChildren()) do
                    if object:IsA("Model")
                        and object.Name ~= "Lobby"
                        and (object:FindFirstChild("CoinContainer")
                            or object:FindFirstChild("CoinAreas")) then
                        return true
                    end
                end
                return false
            end,
        },
    },
    {
        module = "X2Duels",
        required = 3,
        markers = {
            function(replicated: ReplicatedStorage): boolean
                local packages: Instance? = replicated:FindFirstChild("Packages")
                local networking: Instance? = packages
                    and packages:FindFirstChild("Networking")
                local re: Instance? = networking and networking:FindFirstChild("RE")
                local match: Instance? = re and re:FindFirstChild("Match")
                if not match then
                    return false
                end
                local found: number = 0
                for _, name: string in ipairs({
                    "MatchResults", "WinNotification", "PlayerRespawned", "SetDead",
                }) do
                    if match:FindFirstChild(name) then
                        found += 1
                    end
                end
                return found >= 2
            end,
            function(replicated: ReplicatedStorage): boolean
                local packages: Instance? = replicated:FindFirstChild("Packages")
                local networking: Instance? = packages
                    and packages:FindFirstChild("Networking")
                local re: Instance? = networking and networking:FindFirstChild("RE")
                local rematch: Instance? = re and re:FindFirstChild("Rematch")
                return rematch ~= nil
                    and rematch:FindFirstChild("RematchVote") ~= nil
                    and rematch:FindFirstChild("RematchTeleport") ~= nil
            end,
            function(replicated: ReplicatedStorage): boolean
                local packages: Instance? = replicated:FindFirstChild("Packages")
                local net: Instance? = packages and packages:FindFirstChild("Net")
                local re: Instance? = net and net:FindFirstChild("RE")
                if not re then
                    return false
                end
                local found: number = 0
                for _, name: string in ipairs({
                    "ThrowEvent", "SlashEvent", "GunKill", "KnifeKill",
                }) do
                    if re:FindFirstChild(name) then
                        found += 1
                    end
                end
                return found >= 3
            end,
            function(replicated: ReplicatedStorage): boolean
                local client: Instance? = replicated:FindFirstChild("Client")
                local controllers: Instance? = client
                    and client:FindFirstChild("Controllers")
                return controllers ~= nil
                    and controllers:FindFirstChild("MatchController") ~= nil
                    and controllers:FindFirstChild("GunCrosshairController") ~= nil
            end,
            -- Current MVS capture: Packages.Networking RE/Combat plus the
            -- legacy client controllers. These markers do not depend on the
            -- hashed knife remote names or on the older X2 rematch schema.
            function(replicated: ReplicatedStorage): boolean
                local packages: Instance? = replicated:FindFirstChild("Packages")
                local networking: Instance? = packages
                    and packages:FindFirstChild("Networking")
                local re: Instance? = networking and networking:FindFirstChild("RE")
                local combat: Instance? = re and re:FindFirstChild("Combat")
                return combat ~= nil
                    and combat:FindFirstChild("Beam") ~= nil
                    and combat:FindFirstChild("PlaySound") ~= nil
            end,
            function(replicated: ReplicatedStorage): boolean
                local client: Instance? = replicated:FindFirstChild("Client")
                local legacy: Instance? = client
                    and client:FindFirstChild("LegacyClientScripts")
                return legacy ~= nil
                    and legacy:FindFirstChild("BeamHandle") ~= nil
                    and client:FindFirstChild("ClientRuntime") ~= nil
            end,
        },
    },

}

local function detectGameModuleByStructure(): (string?, number)
    local replicated: ReplicatedStorage = game:GetService("ReplicatedStorage")
    for _, fingerprint: GameFingerprint in ipairs(GAME_FINGERPRINTS) do
        local score: number = 0
        for _, marker: (ReplicatedStorage) -> boolean in ipairs(fingerprint.markers) do
            local ok: boolean, matched: any = pcall(marker, replicated)
            if ok and matched == true then
                score += 1
            end
        end
        if score >= fingerprint.required then
            return fingerprint.module, score
        end
    end
    return nil, 0
end

-- The place each module is registered under. The manifest adds the rest of the
-- place ids to GAME_MODULES once it is loaded.
local GAME_NAMES: {string} = {"MM2", "TRS", "VD", "BedFight", "X2Duels"}
local GAME_CHECK: any = {
    MM2 = 142823291,
    BedFight = 71480482338212,
    TRS = 14315258385,
    VD = 93978595733734,
    X2Duels = 92876937625630,
}

local Games: any = {
    names = GAME_NAMES,
    modules = GAME_MODULES,
    check = GAME_CHECK,
    detect = detectGameModuleByStructure,
    active = nil :: string?,
    source = "none",
    pending = true,
    fingerprintSeconds = 0,
}

function Games.setActive(moduleName: string?, source: string): ()
    Games.active = moduleName
    Games.source = source
    Games.pending = moduleName == nil
    for _, name: string in ipairs(GAME_NAMES) do
        GAME_CHECK[name .. "Active"] = moduleName == name
    end
    GAME_CHECK.source = source
end

function GAME_CHECK.matches(identifier: number): boolean
    if game.PlaceId == identifier then
        return true
    end

    for placeId: number, moduleName: string in pairs(GAME_MODULES) do
        if placeId == identifier then
            return Games.active == moduleName
        end
    end
    return false
end

local byPlaceId: string? = GAME_MODULES[game.PlaceId]
Games.setActive(byPlaceId, byPlaceId and "PlaceId" or "none")
if not byPlaceId then
    local fingerprintAt: number = os.clock()
    local detected: string?, score: number = detectGameModuleByStructure()
    Games.fingerprintSeconds = os.clock() - fingerprintAt
    if detected then
        Games.setActive(detected, "fingerprint " .. tostring(score) .. " markers")
    end
end

return Games
end
end)()

LOADER_PARTS["launcher"] = (function()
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
end)()

LOADER_PARTS["menu_visibility"] = (function()
-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Menu open/close: mouse cursor ownership, blur and listeners.

return function(deps: any): any
local LocalPlayer: any = deps.LocalPlayer
local MenuBlur: any = deps.MenuBlur
local UserInputService: any = deps.UserInputService
local state: any = deps.state
local trackUiConnection: any = deps.trackUiConnection

local menuCursorState: any = {
    owned = false,
    applying = false,
    behavior = nil,
    iconEnabled = nil,
    -- v162: how many times this menu session has re-asserted the cursor. A
    -- game that keeps setting it back (shift lock does exactly that, every
    -- frame) is not a bug to fight, it is the player's own state.
    fights = 0,
    fightStart = 0,
    yielded = false,
}
-- Re-assertions allowed before the menu lets the game own the cursor again.
local CURSOR_FIGHT_LIMIT: number = 8
local CURSOR_FIGHT_WINDOW: number = 1

-- v162 — SHIFT LOCK. Two rules, both learned from a reported regression:
--
-- 1. Only undo OUR OWN write. The old release path always wrote a behavior
--    back, so a shift lock the game had just enabled (pressing the same key
--    that closes the menu) was overwritten with Default on the way out: the
--    mouse stayed free and shift lock looked broken from then on.
-- 2. Never write LockCenter. If the player was shift-locked when the menu
--    opened, restoring that value would lock the camera without the game's own
--    shift-lock state, which is worse than releasing to Default.
local function setMenuCursorUnlocked(visible: boolean): ()
    if menuCursorState.applying then
        return
    end
    if visible then
        if menuCursorState.yielded then
            return
        end
        if not menuCursorState.owned then
            menuCursorState.behavior = UserInputService.MouseBehavior
            menuCursorState.iconEnabled = UserInputService.MouseIconEnabled
            menuCursorState.owned = true
        end
        menuCursorState.applying = true
        pcall(function(): ()
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            UserInputService.MouseIconEnabled = true
        end)
        menuCursorState.applying = false
        return
    end
    if not menuCursorState.owned then
        menuCursorState.yielded = false
        return
    end
    menuCursorState.applying = true
    pcall(function(): ()
        -- Rule 1: if the cursor is not where we left it, somebody else (the
        -- game) moved it on purpose and that state stays.
        if UserInputService.MouseBehavior == Enum.MouseBehavior.Default then
            local saved: any = menuCursorState.behavior
            if saved == Enum.MouseBehavior.LockCenter or saved == nil then
                saved = Enum.MouseBehavior.Default
            end
            UserInputService.MouseBehavior = saved
        end
        if UserInputService.MouseIconEnabled == true
            and menuCursorState.iconEnabled ~= nil then
            UserInputService.MouseIconEnabled = menuCursorState.iconEnabled
        end
    end)
    menuCursorState.applying = false
    menuCursorState.behavior = nil
    menuCursorState.iconEnabled = nil
    menuCursorState.owned = false
    menuCursorState.fights = 0
    menuCursorState.yielded = false
end

local function enforceMenuCursor(): ()
    if menuCursorState.applying then
        return
    end
    if state.visible ~= true or not menuCursorState.owned then
        return
    end

    local rightClicking: boolean = false
    pcall(function(): ()
        rightClicking = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    end)
    if rightClicking then
        return
    end
    if UserInputService.MouseBehavior == Enum.MouseBehavior.Default
        and UserInputService.MouseIconEnabled == true then
        return
    end
    -- Rule 3: a cursor that keeps being taken back is the player's shift lock.
    -- Re-assert a few times (a camera script may lock it once on open) and then
    -- stop, instead of fighting it sixty times a second for as long as the
    -- menu is open.
    local now: number = os.clock()
    if now - menuCursorState.fightStart > CURSOR_FIGHT_WINDOW then
        menuCursorState.fightStart = now
        menuCursorState.fights = 0
    end
    menuCursorState.fights += 1
    if menuCursorState.fights > CURSOR_FIGHT_LIMIT then
        menuCursorState.yielded = true
        menuCursorState.fights = 0
        return
    end
    setMenuCursorUnlocked(true)
end
pcall(function(): ()
    trackUiConnection(UserInputService:GetPropertyChangedSignal("MouseBehavior"):Connect(enforceMenuCursor))
    trackUiConnection(UserInputService:GetPropertyChangedSignal("MouseIconEnabled"):Connect(enforceMenuCursor))
    trackUiConnection(UserInputService.InputEnded:Connect(function(input: InputObject): ()
        if input.UserInputType == Enum.UserInputType.MouseButton2 and state.visible then
            task.defer(function(): ()
                if state.visible and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
                    setMenuCursorUnlocked(true)
                end
            end)
        end
    end))
    -- v162: a teleport/respawn can reset the cursor under us; releasing is
    -- always safe, holding a stale ownership is not.
    if LocalPlayer then
        pcall(function(): ()
            trackUiConnection(LocalPlayer.CharacterAdded:Connect(function(): ()
                if state.visible ~= true then
                    menuCursorState.owned = false
                    menuCursorState.yielded = false
                end
            end))
        end)
    end
end)

-- Roblox blurs the 3D scene, not GUI text; share the existing effect rather
-- than allocating a new BlurEffect every time a selector opens.
state.setChoiceBlur = function(active: boolean): ()
    state.choiceBlur = active
    if MenuBlur then
        MenuBlur.Enabled = state.visible == true or active
    end
end

local menuVisibilityListeners: {(boolean) -> ()} = {}
state.addMenuVisibilityListener = function(listener: (boolean) -> ()): ()
    table.insert(menuVisibilityListeners, listener)
end

local function setMenuVisibleCore(visible: boolean): ()
    state.visible = visible
    setMenuCursorUnlocked(visible)
    if MenuBlur then
        pcall(function(): ()
            MenuBlur.Enabled = visible == true or state.choiceBlur == true
        end)
    end
    for _, listener: (boolean) -> () in ipairs(menuVisibilityListeners) do
        pcall(listener, visible)
    end
end
state.setMenuVisible = setMenuVisibleCore

return setMenuCursorUnlocked
end
end)()

LOADER_PARTS["module_services"] = (function()
-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- The service table every module receives as `services`.

return function(deps: any): any
local LocalPlayer: any = deps.LocalPlayer
local state: any = deps.state

type OwnershipService = {
    set: (string, any?) -> (),
    apply: (Instance?) -> (),
}
type ModuleServices = {
    movementInput: any,
    aim: any,
    menu: any,
    mobileActions: any,
    protectedTargets: any,
    fovOwnership: OwnershipService,
    platformStandOwnership: OwnershipService,
    activity: any,
    spoofAvatar: any,
    projectileCalibration: any,
    gameBridge: any,
    shortcuts: any,
    registries: any,
}

local function makePropertyOwnership(propertyName: string): OwnershipService
    local owners: {[string]: any} = {}
    local baselines: any = setmetatable({}, {__mode = "k"})
    local sequence: number = 0
    local service: any = {}
    function service.set(ownerId: string, value: any?): ()
        if value == nil then
            owners[ownerId] = nil
            if next(owners) == nil then
                for instance: any, baseline: any in pairs(baselines) do
                    if instance.Parent then
                        instance[propertyName] = baseline
                    end
                end
                baselines = setmetatable({}, {__mode = "k"})
            end
            return
        end
        local owner: any = owners[ownerId]
        if not owner then
            sequence += 1
            owner = {sequence = sequence, value = value}
            owners[ownerId] = owner
        else
            owner.value = value
        end
    end
    function service.apply(instance: Instance?): ()
        if not instance then
            return
        end
        local target: any = instance
        if baselines[target] == nil then
            baselines[target] = target[propertyName]
        end
        local selected: any = nil
        for _, owner: any in pairs(owners) do
            if not selected or owner.sequence > selected.sequence then
                selected = owner
            end
        end
        if selected then
            target[propertyName] = selected.value
        end
    end
    return service :: OwnershipService
end

local protectedTargetProvider: (Player?) -> boolean = function(player: Player?): boolean
    return player == nil or player == LocalPlayer
end
local activityFlags: {[string]: boolean} = {}
local spoofEmotes: {any} = {}
local spoofDescription: HumanoidDescription? = nil
local spoofRig: Model? = nil
local projectileCalibrationOwner: any = nil

local SCREEN_CAPTURE_NAMES: {string} = {
    "screenshot",
    "captureScreenshot",
    "capture_screenshot",
    "getScreenshot",
}
local function findScreenCapture(): any
    local environment: any = getfenv()
    for _, name: string in ipairs(SCREEN_CAPTURE_NAMES) do
        local candidate: any = environment[name]
        if type(candidate) == "function" then
            return candidate
        end
    end
    return nil
end
local screenCaptureService: any = {
    isAvailable = function(): boolean
        return findScreenCapture() ~= nil
    end,
    capture = function(path: string): (boolean, string?)
        local environment: any = getfenv()
        local capture: any = findScreenCapture()
        if type(capture) ~= "function" then
            return false, "executor has no screen capture API"
        end
        local folder: string? = string.match(path, "^(.*)/[^/]+$")
        local isFolder: any = environment.isfolder
        local makeFolder: any = environment.makefolder
        if folder and type(isFolder) == "function" and type(makeFolder) == "function" then
            local parent: string? = string.match(folder :: string, "^(.*)/[^/]+$")
            if parent and not isFolder(parent) then
                pcall(makeFolder, parent)
            end
            if not isFolder(folder :: string) then
                pcall(makeFolder, folder)
            end
        end

        local ok: boolean, result: any = pcall(capture, path)
        if not ok then
            ok, result = pcall(capture)
        end
        if not ok then
            return false, tostring(result)
        end
        if result == false then
            return false, "screen capture API declined the request"
        end

        if type(result) == "string"
            and result ~= ""
            and type(environment.writefile) == "function" then
            pcall(environment.writefile, path, result)
        end
        return true, nil
    end,
    writeText = function(path: string, contents: string): boolean
        local environment: any = getfenv()
        if type(environment.writefile) ~= "function" then
            return false
        end
        return pcall(environment.writefile, path, contents) == true
    end,
}

local moduleServices: ModuleServices = {
    movementInput = {
        getVector = state.getMoveInput,
        isJumpHeld = state.isJumpHeld,
        onJumpRequest = state.onJumpRequest,
    },
    aim = {getRay = state.getAimRay},
    screenCapture = screenCaptureService,
    menu = {
        isVisible = function(): boolean return state.visible == true end,
        isCapturingInput = function(): boolean
            return state.keyCaptureCallback ~= nil or state.waitingForKey == true
        end,
        setVisible = function(visible: boolean): () state.setMenuVisible(visible) end,
    },
    mobileActions = {

        bindPlacement = function(...: any): any
            local bindPlacement: any = state.bindMobileActionPlacement
            if type(bindPlacement) == "function" then
                return bindPlacement(...)
            end
            return nil
        end,
    },
    protectedTargets = {
        isProtected = function(player: Player?): boolean
            return protectedTargetProvider(player)
        end,
        setProvider = function(provider: ((Player?) -> boolean)?): ()
            protectedTargetProvider = provider or function(player: Player?): boolean
                return player == nil or player == LocalPlayer
            end
        end,
    },
    fovOwnership = makePropertyOwnership("FieldOfView"),
    platformStandOwnership = makePropertyOwnership("PlatformStand"),
    activity = {
        set = function(name: string, active: boolean): () activityFlags[name] = active end,
        isActive = function(name: string): boolean return activityFlags[name] == true end,
    },
    spoofAvatar = {
        getEmotes = function(): {any} return spoofEmotes end,
        setEmotes = function(emotes: {any}): () spoofEmotes = emotes end,
        getDescription = function(): HumanoidDescription? return spoofDescription end,
        setDescription = function(value: HumanoidDescription?): () spoofDescription = value end,
        getRig = function(): Model? return spoofRig end,
        setRig = function(value: Model?): () spoofRig = value end,
    },
    projectileCalibration = {
        set = function(owner: any): () projectileCalibrationOwner = owner end,
        get = function(): any return projectileCalibrationOwner end,
    },
    itemEsp = {
        register = function(provider: any): (() -> ())?
            if type(provider) ~= "table"
                or type(provider.name) ~= "string"
                or #provider.name == 0
                or type(provider.setEnabled) ~= "function" then
                return nil
            end
            for _, existing: any in ipairs(state.itemEspProviders) do
                if existing.name == provider.name then
                    return nil
                end
            end
            table.insert(state.itemEspProviders, provider)
            for _, listener: () -> () in ipairs(state.itemEspListeners) do
                pcall(listener)
            end
            return function(): ()
                local index: number? =
                    table.find(state.itemEspProviders, provider)
                if index then
                    table.remove(state.itemEspProviders, index :: number)
                    for _, listener: () -> () in ipairs(state.itemEspListeners) do
                        pcall(listener)
                    end
                end
            end
        end,
        providers = function(): {any}
            return state.itemEspProviders
        end,
        onChanged = function(listener: () -> ()): (() -> ())?
            table.insert(state.itemEspListeners, listener)
            return function(): ()
                local index: number? =
                    table.find(state.itemEspListeners, listener)
                if index then
                    table.remove(state.itemEspListeners, index :: number)
                end
            end
        end,
    },
    gameBridge = {
        onEvent = state.onGameBridge,
        teamCheck = state.teamCheck,
        playerRole = state.playerRole,
        playerRoleColor = state.playerRoleColor,
        playerPerk = state.playerPerk,
        registerRoles = state.registerRoleProvider,
        unregisterRoles = state.unregisterRoleProvider,

        silentShot = function(): any
            return state.lastSilentShotInfo
        end,
    },
    shortcuts = {bindActivation = state.bindFeatureActivationKey},
    registries = {
        wurstOptions = function(): any return state.wurstOptions end,
        moduleSearch = function(): any return state.moduleSearch end,
    },
}
state.frameworkEnvironment.services = moduleServices
state.moduleServices = moduleServices

return moduleServices
end
end)()

LOADER_PARTS["player_input"] = (function()
-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Movement vector, jump requests and pointer ray for the modules.

return function(deps: any): any
local LocalPlayer: any = deps.LocalPlayer
local UserInputService: any = deps.UserInputService
local getCharacterParts: any = deps.getCharacterParts
local state: any = deps.state
local trackUiConnection: any = deps.trackUiConnection

do

local cachedControls: any = nil
local controlsFetchedAt: number = -math.huge

local function getControls(): any
    if cachedControls ~= nil or os.clock() - controlsFetchedAt < 2 then
        return cachedControls
    end
    controlsFetchedAt = os.clock()
    local ok: boolean, controls: any = pcall(function(): any
        local scripts: Instance? = LocalPlayer:FindFirstChildOfClass("PlayerScripts")
        local playerModule: Instance? = scripts and scripts:FindFirstChild("PlayerModule")
        if not playerModule then
            return nil
        end
        return (state.requireModule(playerModule) :: any):GetControls()
    end)
    if ok and type(controls) == "table" then
        cachedControls = controls
    end
    return cachedControls
end

state.getMoveInput = function(): (number, number)
    local controls: any = getControls()
    if controls then
        local ok: boolean, move: any = pcall(controls.GetMoveVector, controls)
        if ok and typeof(move) == "Vector3" and move.Magnitude > 0.001 then

            return -move.Z, move.X
        end
    end

    local _, humanoid: Humanoid? = getCharacterParts()
    if humanoid and humanoid.MoveDirection.Magnitude > 0.001 then
        local camera: Camera? = workspace.CurrentCamera
        if camera then
            local forward: Vector3 = camera.CFrame.LookVector
            local right: Vector3 = camera.CFrame.RightVector
            local flatForward: Vector3 = Vector3.new(forward.X, 0, forward.Z)
            local flatRight: Vector3 = Vector3.new(right.X, 0, right.Z)
            if flatForward.Magnitude > 0.001 and flatRight.Magnitude > 0.001 then
                local direction: Vector3 = humanoid.MoveDirection
                return direction:Dot(flatForward.Unit), direction:Dot(flatRight.Unit)
            end
        end
    end

    local forwardScalar: number = 0
    local rightScalar: number = 0
    if UserInputService.KeyboardEnabled then
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then
            forwardScalar += 1
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then
            forwardScalar -= 1
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then
            rightScalar += 1
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then
            rightScalar -= 1
        end
    end
    return forwardScalar, rightScalar
end

local lastJumpRequestAt: number = -math.huge
trackUiConnection(UserInputService.JumpRequest:Connect(function(): ()
    lastJumpRequestAt = os.clock()
end))

state.onJumpRequest = function(callback: () -> ()): RBXScriptConnection
    return UserInputService.JumpRequest:Connect(function(): ()
        if state.keyCaptureCallback
            or state.waitingForKey
            or UserInputService:GetFocusedTextBox() then
            return
        end
        callback()
    end)
end

state.isJumpHeld = function(): boolean
    if UserInputService:GetFocusedTextBox() then
        return false
    end
    if UserInputService.KeyboardEnabled
        and UserInputService:IsKeyDown(Enum.KeyCode.Space) then
        return true
    end
    if UserInputService.GamepadEnabled
        and UserInputService:IsKeyDown(Enum.KeyCode.ButtonA) then
        return true
    end
    local _, humanoid: Humanoid? = getCharacterParts()
    if humanoid and humanoid.Jump then
        return true
    end

    return os.clock() - lastJumpRequestAt < 0.2
end

state.getAimRay = function(): Ray?
    local camera: Camera? = workspace.CurrentCamera
    if not camera then
        return nil
    end
    local pointer: Vector2
    if UserInputService.MouseEnabled then
        pointer = UserInputService:GetMouseLocation()
    else
        pointer = camera.ViewportSize / 2
    end
    return camera:ViewportPointToRay(pointer.X, pointer.Y)
end
end

return nil
end
end)()

LOADER_PARTS["sections"] = (function()
-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Registers menu sections and starts them, reporting each failure.

return function(deps: any): any
local PRODUCT: any = deps.PRODUCT
local print: any = deps.print
local state: any = deps.state
local warn: any = deps.warn

local SectionManager = {
    entries = {},
}

function SectionManager.register(sectionName, builder)
    SectionManager.entries[sectionName] = {
        builder = builder,
        loaded = false,
        loading = false,
    }
end

function SectionManager.initialize(sectionName: string): (boolean, string?)
    local entry = SectionManager.entries[sectionName]
    if not entry or entry.loaded or entry.loading then
        return entry ~= nil and entry.loaded == true, nil
    end

    entry.loading = true

    local success, errorMessage = xpcall(entry.builder, function(message)
        local text = tostring(message)
        if debug and type(debug.traceback) == "function" then
            return debug.traceback(text, 2)
        end
        return text
    end)

    entry.loading = false
    if success then
        entry.loaded = true
        return true, nil
    end

    warn(
        "[" .. PRODUCT.name .. "] "
            .. sectionName
            .. " failed to initialize: "
            .. tostring(errorMessage)
    )
    return false, tostring(errorMessage)
end

function SectionManager.initializeAllAsync(): ()
    local sectionNames: {string} = {}
    for sectionName: string in pairs(SectionManager.entries) do
        table.insert(sectionNames, sectionName)
    end
    table.sort(sectionNames)

    local total: number = #sectionNames
    local completed: number = 0
    local failures: number = 0

    local function finishLoading(): ()
        print("[" .. PRODUCT.logPrefix .. ":Bootstrap] Load complete · failures=" .. tostring(failures))
        -- With no game-specific section, the universal menu is already built.
        -- It still needs to release its launcher, especially on mobile.
        local function finish(): ()
            state.menuReady = true
            if type(state.refreshLauncher) == "function" then
                pcall(state.refreshLauncher)
            end
        end
        if type(task) == "table" and type(task.defer) == "function" then
            task.defer(finish)
        else
            finish()
        end
    end

    if total == 0 then
        finishLoading()
        return
    end

    for _, sectionName: string in ipairs(sectionNames) do
        task.spawn(function(): ()
            print("[" .. PRODUCT.logPrefix .. ":Bootstrap] Initializing section " .. sectionName)
            local success: boolean, errorMessage: string? =
                SectionManager.initialize(sectionName)
            if not success then
                failures += 1
                local environment=state.frameworkEnvironment
                if environment and type(environment.notify)=="function" then
                    environment.notify("Could not load "..sectionName.." — check the console")
                end
                warn(
                    "[" .. PRODUCT.logPrefix .. ":Bootstrap] Section "
                        .. sectionName
                        .. " failed: "
                        .. tostring(errorMessage)
                )
            end
            completed += 1
            if completed >= total then
                finishLoading()
            end
        end)
    end
end

return SectionManager
end
end)()

LOADER_PARTS["shortcuts"] = (function()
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
end)()

LOADER_PARTS["sources"] = (function()
-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Fetches Lua sources (bundle, GitHub or local copy) and compiles them.

return function(deps: any): any
local BOOT_STARTED_AT: any = deps.BOOT_STARTED_AT
local Games: any = deps.Games
local PRODUCT: any = deps.PRODUCT
local REPOSITORY_RAW_BASE: any = deps.REPOSITORY_RAW_BASE
local RUNTIME_BRANCH: any = deps.RUNTIME_BRANCH
local SOURCE_STAMP: any = deps.SOURCE_STAMP
local print: any = deps.print
local state: any = deps.state

state.boot = {
    stamp = SOURCE_STAMP,
    bundle = nil :: {[string]: string}?,
    sources = {} :: {[string]: string},
    timing = {} :: {[string]: number},
    started = BOOT_STARTED_AT,
}

state.boot.timing.gui = os.clock() - BOOT_STARTED_AT

state.markBoot = function(phase: string, startedAt: number): ()
    state.boot.timing[phase] = os.clock() - startedAt
end

state.summarizeBoot = function(): ()
    local timing: any = state.boot.timing
    local total: number = os.clock() - (state.boot.started or os.clock())
    print(string.format(
        "[" .. PRODUCT.logPrefix .. ":Timing] fingerprint %.2fs · gui %.2fs · bundle %.2fs · manifest %.2fs · widgets %.2fs · framework %.2fs · libraries %.2fs · modules %.2fs (%d/%d) · game module %.2fs · total %.2fs",
        Games.fingerprintSeconds,
        tonumber(timing.gui) or 0,
        tonumber(timing.bundle) or 0,
        tonumber(timing.manifest) or 0,
        tonumber(timing.widgets) or 0,
        tonumber(timing.framework) or 0,
        tonumber(timing.libraries) or 0,
        tonumber(timing.modules) or 0,
        tonumber(timing.moduleCount) or 0,
        tonumber(timing.moduleTotal) or 0,
        tonumber(timing.game) or 0,
        total
    ))
end

state.sourceLooksValid = function(source: any, minimum: number): boolean
    if type(source) ~= "string" or #source < minimum then
        return false
    end
    local head: string = string.lower(string.sub(source, 1, 512))
    return string.find(head, "404: not found", 1, true) == nil
        and string.find(head, "<!doctype html", 1, true) == nil
        and string.find(head, "<html", 1, true) == nil
end

-- v195: a failed download used to be reported as whatever body came back, so a
-- wrong branch surfaced as `Bundle: 404: Not Found` (or as nothing at all when
-- the executor threw). The branch is the most common cause -- a branch that was
-- never pushed returns the same text as a missing file -- so the message names
-- it explicitly and the reason is short enough to fit in one console line.
state.describeHttpFailure = function(body: any): string
    local text: string = ""
    if type(body) == "string" then
        text = string.sub(body, 1, 512)
    else
        text = tostring(body)
    end
    local lowered: string = string.lower(text)
    local cause: string
    if string.find(lowered, "404: not found", 1, true) then
        cause = "HTTP 404"
    elseif string.find(lowered, "<!doctype html", 1, true)
        or string.find(lowered, "<html", 1, true) then
        cause = "HTML answer, not Lua"
    elseif #text < 32 then
        cause = "empty answer (" .. tostring(#text) .. " bytes)"
    else
        cause = string.sub(string.gsub(text, "%s+", " "), 1, 160)
    end
    return cause .. " · branch " .. RUNTIME_BRANCH
end

state.httpGetPath = function(path: string): (string?, string?)
    local url: string = REPOSITORY_RAW_BASE .. path .. "?v=" .. SOURCE_STAMP
    local ok: boolean, body: any = pcall(function(): string
        return (game :: any):HttpGet(url, true)
    end)
    if ok and state.sourceLooksValid(body, 32) then
        return body :: string, nil
    end
    if not ok then
        return nil, "HttpGet threw: " .. tostring(body) .. " · branch " .. RUNTIME_BRANCH
    end
    return nil, state.describeHttpFailure(body)
end

state.fetchRepositorySource = function(path: string): (string?, string?)
    local bundled: any = state.boot.bundle and state.boot.bundle[path]
    if type(bundled) == "string" then
        return bundled, nil
    end
    local remembered: string? = state.boot.sources[path]
    if remembered then
        return remembered, nil
    end
    local downloaded: string?, downloadError: string? = state.httpGetPath(path)
    if downloaded then
        state.boot.sources[path] = downloaded
        return downloaded, nil
    end
    return nil, downloadError or ("Download failed: " .. path)
end

-- Old builds wrote one file per source plus a stamp into the executor folder.
-- Nothing reads that any more; clear it once, in the background, so it neither
-- slows the boot nor keeps several hundred KB on the device.
state.purgeLegacySourceCache = function(): number
    local environment: any = getfenv()
    local listFiles: any = environment.listfiles
    local deleteFile: any = environment.delfile
    local isFolder: any = environment.isfolder
    if type(listFiles) ~= "function" or type(deleteFile) ~= "function" then
        return 0
    end
    local removed: number = 0
    local function purge(folder: string): ()
        local listed: boolean, entries: any = pcall(listFiles, folder)
        if not listed or type(entries) ~= "table" then
            return
        end
        for _, raw: any in ipairs(entries) do
            local entry: string = tostring(raw)
            local directory: boolean = false
            if type(isFolder) == "function" then
                local checked: boolean, verdict: any = pcall(isFolder, entry)
                directory = checked and verdict == true
            end
            if directory then
                purge(entry)
            else
                if pcall(deleteFile, entry) then
                    removed += 1
                end
            end
        end
    end
    purge("Wurst/src")
    pcall(deleteFile, "Wurst/.stamp")
    return removed
end

state.compileRepositorySource = function(path: string, source: string): (any, string?)
    local environment: any = getfenv()
    if type(environment.loadstring) ~= "function" then
        return nil, "The executor does not support loadstring"
    end
    local chunk: any, compileError: any = environment.loadstring(source, "@" .. path)
    if type(chunk) ~= "function" then
        return nil, "Compilation failed (" .. path .. "): " .. tostring(compileError)
    end
    if type(environment.setfenv) == "function" and state.frameworkEnvironment then
        environment.setfenv(chunk, state.frameworkEnvironment)
    end
    local ran: boolean, result: any = pcall(chunk)
    if not ran then
        return nil, "Execution failed (" .. path .. "): " .. tostring(result)
    end
    return result, nil
end

state.fetchRepositoryChunk = function(path: string): (any, string?)
    local source: string?, sourceError: string? = state.fetchRepositorySource(path)
    if not source then
        return nil, sourceError
    end
    return state.compileRepositorySource(path, source :: string)
end

state.downloadSourcesParallel = function(paths: {string}): ()
    local pending: number = #paths
    if pending == 0 then
        return
    end
    local index: number = 0
    local workers: number = math.min(8, pending)
    local timedOut: boolean = false
    for _ = 1, workers do
        task.spawn(function(): ()
            while not timedOut do
                index += 1
                local current: number = index
                if current > #paths then
                    return
                end
                local path: string = paths[current]
                if not state.boot.sources[path] then

                    local ok: boolean, source: any = pcall(
                        state.fetchRepositorySource,
                        path
                    )
                    if ok and type(source) == "string" then
                        state.boot.sources[path] = source
                    end
                end
                pending -= 1
            end
        end)
    end
    local deadline: number = os.clock() + 12
    while pending > 0 and os.clock() < deadline do
        task.wait(0.03)
    end
    if pending > 0 then
        timedOut = true

        for _, path: string in ipairs(paths) do
            if not state.boot.sources[path] then
                local source: string? = state.fetchRepositorySource(path)
                if source then
                    state.boot.sources[path] = source
                end
            end
        end
    end
end

return nil
end
end)()

LOADER_PARTS["task_manager"] = (function()
-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- The per-frame scheduler every module registers its work with.

return function(deps: any): any
local PRODUCT: any = deps.PRODUCT
local RunService: any = deps.RunService
local state: any = deps.state
local warn: any = deps.warn

type TaskHandle = {
    Connected: boolean,
    Disconnect: (self: TaskHandle) -> (),
    label: string,
}

type ScheduledTask = {
    callback: (...any) -> (),
    handle: TaskHandle,
    failures: number,
    label: string,
    costMs: number,
    calls: number,
    warned: boolean,
}

-- Scheduler callbacks are timed individually. These elapsed durations can
-- include yielding/scheduling delays and cannot by themselves prove why a
-- frame was long. The frame interval and the maximum callback are reported
-- separately; no frame is attributed to whichever callback happens to run next.
local TASK_WARN_MS: number = 3
local PERFORMANCE_EVERY: number = 0.5

local TaskManager: any = {
    tasks = {} :: {ScheduledTask},
    renderTasks = {} :: {ScheduledTask},
    taskCount = 0,
    renderCount = 0,
    nextId = 0,
    connection = nil :: RBXScriptConnection?,
    renderConnection = nil :: RBXScriptConnection?,
    tasksMs = 0,
    renderMs = 0,
}

state.performance = {
    fps = 60,
    frameMs = 1000 / 60,
    tasksMs = 0,
    renderMs = 0,
    taskCount = 0,
    renderCount = 0,
    slowestTask = nil :: (string | nil),
    slowestMs = 0,
    -- Heartbeat intervals and callback durations are independent measurements.
    spikeMs = 0,
    spikeCount = 0,
    spikeAgo = -1,
    spikeAt = nil :: (number | nil),
    spikeWarnedAt = nil :: (number | nil),
    worstSpikeMs = 0,
    peakTask = nil :: (string | nil),
    peakTaskMs = 0,
    peakTaskPhase = nil :: (string | nil),
    peakTaskAt = nil :: (number | nil),
    observedSince = os.clock(),
}

local function describeTask(callback: any): string
    -- "n" is the inferred function name (usually present for a named local
    -- function), "s" is the chunk/source. A chunk path ("something/file.rs:12")
    -- is not a module name, so those are skipped instead of filling the
    -- performance report with noise.
    for _, kind: string in ipairs({"n", "s"}) do
        local ok: boolean, info: any = pcall(debug.info, callback, kind)
        if ok and type(info) == "string" and info ~= "" then
            local name: string = tostring(info)
            if not string.find(name, "/", 1, true)
                and not string.find(name, "@", 1, true)
                and string.find(name, ".rs:", 1, true) == nil then
                if #name > 64 then
                    name = string.sub(name, 1, 64)
                end
                return name
            end
        end
    end
    return "task"
end

-- Swap-remove keeps the buckets as dense arrays, so the per-frame loop is an
-- ipairs over contiguous memory instead of pairs over a hash with holes.
local function removeFromBucket(bucket: {ScheduledTask}, index: number): ()
    local last: number = #bucket
    if index ~= last then
        bucket[index] = bucket[last]
        bucket[last].handle.index = index
    end
    bucket[last] = nil
end

function TaskManager:Connect(
    callback: (...any) -> (),
    phase: string?,
    label: string?
): TaskHandle
    self.nextId += 1
    local bucket: {ScheduledTask} = phase == "render"
        and self.renderTasks
        or self.tasks
    local handle: TaskHandle
    handle = {
        Connected = true,
        label = label or describeTask(callback),
        index = 0,
        Disconnect = function(selfHandle: any): ()
            if not selfHandle.Connected then
                return
            end
            selfHandle.Connected = false
            local current: {ScheduledTask} = selfHandle.bucket
            local index: number = selfHandle.index
            if current and index >= 1 and index <= #current
                and current[index] ~= nil and current[index].handle == selfHandle then
                removeFromBucket(current, index)
            end
        end,
    } :: any
    handle.bucket = bucket
    handle.index = #bucket + 1
    bucket[handle.index] = {
        callback = callback,
        handle = handle,
        failures = 0,
        label = handle.label,
        costMs = 0,
        calls = 0,
        warned = false,
    }
    if phase == "render" then
        self.renderCount = #self.renderTasks
    else
        self.taskCount = #self.tasks
    end
    return handle
end

function TaskManager:Stats(): any
    local slowest: any = nil
    local list: {any} = {}
    for _, bucket: {ScheduledTask} in ipairs({self.tasks, self.renderTasks}) do
        for _, scheduled: ScheduledTask in ipairs(bucket) do
            table.insert(list, {
                label = scheduled.label,
                ms = scheduled.costMs,
                calls = scheduled.calls,
            })
            if not slowest or scheduled.costMs > slowest.ms then
                slowest = {label = scheduled.label, ms = scheduled.costMs}
            end
        end
    end
    table.sort(list, function(left: any, right: any): boolean
        return left.ms > right.ms
    end)
    return {
        taskCount = #self.tasks,
        renderCount = #self.renderTasks,
        tasksMs = self.tasksMs,
        renderMs = self.renderMs,
        slowest = slowest,
        top = list,
    }
end

function TaskManager:Destroy(): ()
    for _, bucket: {ScheduledTask} in ipairs({self.tasks, self.renderTasks}) do
        for _, scheduled: ScheduledTask in ipairs(bucket) do
            scheduled.handle.Connected = false
        end
        table.clear(bucket)
    end
    self.taskCount = 0
    self.renderCount = 0
    if self.connection then
        self.connection:Disconnect()
        self.connection = nil
    end
    if self.renderConnection then
        self.renderConnection:Disconnect()
        self.renderConnection = nil
    end
end

local function runBucket(
    bucket: {ScheduledTask},
    deltaTime: number,
    phase: string
): number
    local total: number = 0
    local index: number = 1
    while index <= #bucket do
        local scheduled: ScheduledTask = bucket[index]
        local startedAt: number = os.clock()
        local success: boolean, message: any = pcall(
            scheduled.callback,
            deltaTime
        )
        -- Elapsed time, not a CPU profiler; a yielding callback may include
        -- time spent waiting. Retain the peak for the internal session metrics.
        local finishedAt: number = os.clock()
        local cost: number = math.max(0, (finishedAt - startedAt) * 1000)
        local performance: any = state.performance
        if cost > (performance.peakTaskMs or 0) then
            performance.peakTaskMs = cost
            performance.peakTask = scheduled.label
            performance.peakTaskPhase = phase
            performance.peakTaskAt = finishedAt
        end
        total += cost
        scheduled.calls += 1
        -- Fast attack, slow decay: a single spike is visible in the report but
        -- does not fire the warning; a task that is genuinely heavy will.
        if cost > scheduled.costMs then
            scheduled.costMs = cost
        else
            scheduled.costMs += (cost - scheduled.costMs) * 0.05
        end
        if not success then
            scheduled.failures += 1
            warn(
                "[" .. PRODUCT.name .. "] scheduled task "
                    .. scheduled.label
                    .. " failed: "
                    .. tostring(message)
            )
            if scheduled.failures >= 3 then
                scheduled.handle.Connected = false
            end
        else
            -- A recovered task should not lose its failure budget forever.
            -- Only three consecutive failing frames disable it.
            scheduled.failures = 0
        end
        if not scheduled.warned and scheduled.costMs >= TASK_WARN_MS then
            scheduled.warned = true
            warn(
                "[" .. PRODUCT.name .. ":Perf] "
                    .. scheduled.label
                    .. string.format(" recent callback score %.2f ms", scheduled.costMs)
                    .. " (decaying peak; elapsed may include waits). Compare with the module off."
            )
        end
        if not scheduled.handle.Connected then
            -- Disabled by its third failure (a real Disconnect already took it
            -- out of the bucket). Drop it now and let the task that the
            -- swap-remove moved into this slot run in this same frame.
            if bucket[index] == scheduled then
                removeFromBucket(bucket, index)
            end
        else
            -- It ran from this slot; the next task is index + 1. If it is no
            -- longer here, another task's disconnect swapped our slot and it
            -- already ran, so advancing is still correct.
            index += 1
        end
    end
    return total
end

local function publishPerformance(deltaTime: number): ()
    local performance: any = state.performance
    local frameMs: number = math.max(deltaTime, 1 / 1000) * 1000
    performance.frameMs += (frameMs - performance.frameMs) * 0.1
    performance.fps = 1000 / math.max(performance.frameMs, 1 / 1000)
    local stats: any = TaskManager:Stats()
    performance.taskCount = stats.taskCount
    performance.renderCount = stats.renderCount
    performance.tasksMs = stats.tasksMs
    performance.renderMs = stats.renderMs
    performance.slowestTask = stats.slowest and stats.slowest.label or nil
    performance.slowestMs = stats.slowest and stats.slowest.ms or 0
    performance.spikeAgo = if performance.spikeAt
        then math.max(0, os.clock() - performance.spikeAt)
        else -1
    performance.updatedAt = os.clock()
end

local performanceElapsed: number = 0

-- v139.1: a spike is one frame far over budget (a hitch), not a steady cost.
-- 45 ms is ~2.7 frames at 60 FPS: low enough to catch a real stutter, high
-- enough that ordinary jitter does not spam the console.
local SPIKE_MS: number = 45
local SPIKE_WARN_EVERY: number = 5

TaskManager.connection = RunService.Heartbeat:Connect(function(
    deltaTime: number
): ()
    -- deltaTime describes the interval since the previous frame; tasks run
    -- below now. Do not pair this delta with the current frame's task label.
    local total: number = runBucket(TaskManager.tasks, deltaTime, "heartbeat")
    TaskManager.tasksMs = total
    performanceElapsed += deltaTime
    if performanceElapsed >= PERFORMANCE_EVERY then
        performanceElapsed = 0
        publishPerformance(deltaTime)
    end

    local frameMs: number = math.max(0, deltaTime) * 1000
    local performance: any = state.performance
    if frameMs >= SPIKE_MS then
        performance.spikeCount += 1
        performance.spikeMs = frameMs
        performance.spikeAt = os.clock()
        if frameMs > performance.worstSpikeMs then
            performance.worstSpikeMs = frameMs
        end
        local now: number = os.clock()
        if now - (performance.spikeWarnedAt or -math.huge) >= SPIKE_WARN_EVERY then
            performance.spikeWarnedAt = now
            warn(string.format(
                "[%s:Perf] frame interval %.0f ms (cause not determined)",
                PRODUCT.name,
                frameMs
            ))
        end
    end
end)

TaskManager.renderConnection = RunService.RenderStepped:Connect(function(
    deltaTime: number
): ()
    local total: number = runBucket(TaskManager.renderTasks, deltaTime, "render")
    TaskManager.renderMs = total
end)

state.taskManager = TaskManager

return TaskManager
end
end)()

LOADER_PARTS["teleport"] = (function()
-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Keeps the menu across teleports and lets Destruct revoke that.

return function(deps: any): any
local CONFIG_FOLDER: any = deps.CONFIG_FOLDER
local CONFIG_PROFILE_FOLDER: any = deps.CONFIG_PROFILE_FOLDER
local CONFIG_GAME_ID: any = deps.CONFIG_GAME_ID
local HttpService: any = deps.HttpService
local LocalPlayer: any = deps.LocalPlayer
local PRODUCT: any = deps.PRODUCT
local RUNTIME_BRANCH: any = deps.RUNTIME_BRANCH
local RUNTIME_RAW_BASE: any = deps.RUNTIME_RAW_BASE
local configData: any = deps.configData
local realWarn: any = deps.realWarn
local setConfigWriteGuard: any = deps.setConfigWriteGuard
local sharedRuntimeGenv: any = deps.sharedRuntimeGenv
local state: any = deps.state
local warn: any = deps.warn

local persistenceEnvironment: any = getfenv()
local persistenceGenv = sharedRuntimeGenv

-- These failures affect Destruct/Keep even in a release build, whose normal
-- debug warnings are muted. Keep them visible in the executor console.
local function teleportWarn(message: string): ()
    local logger: any = type(realWarn) == "function" and realWarn or warn
    logger("[" .. PRODUCT.logPrefix .. "] " .. message)
end

local function resolveTeleportQueue(): any
    for _, name: string in ipairs({"queue_on_teleport", "queueonteleport"}) do
        local queue: any = persistenceEnvironment[name]
        if type(queue) == "function" then
            return queue
        end
    end
    for _, providerName: string in ipairs({"syn", "fluxus"}) do
        local provider: any = persistenceEnvironment[providerName]
        if type(provider) == "table"
            and type(provider.queue_on_teleport) == "function" then
            return provider.queue_on_teleport
        end
    end
    return nil
end

-- The authorization lives beside the per-universe profile, not in getgenv:
-- executor environments may be recreated during a teleport. When storage
-- works, each boot/toggle gets a new token for its guarded queued snippet.
local teleportTokenPath: string = CONFIG_PROFILE_FOLDER
    .. "/Teleport_" .. CONFIG_GAME_ID .. ".txt"
local function newTeleportOwner(): string
    local ok: boolean, guid: any = pcall(function(): string
        return HttpService:GenerateGUID(false)
    end)
    if ok and type(guid) == "string" and #guid > 0 then
        return guid
    end
    return tostring(os.time()) .. ":" .. tostring(os.clock()) .. ":"
        .. tostring(math.random(1, 1073741824)) .. ":" .. tostring({})
end

local teleportOwner: string = newTeleportOwner()
local teleportSerial: number = 0
local teleportToken: string = ""
local teleportGuarded: boolean = false
local function writeTeleportToken(value: string): boolean
    if type(readfile) ~= "function" or type(writefile) ~= "function" then
        return false
    end
    local ok: boolean = pcall(function(): ()
        if type(isfolder) == "function" and type(makefolder) == "function" then
            if not isfolder(CONFIG_FOLDER) then
                makefolder(CONFIG_FOLDER)
            end
            if not isfolder(CONFIG_PROFILE_FOLDER) then
                makefolder(CONFIG_PROFILE_FOLDER)
            end
        end
        writefile(teleportTokenPath, value)
    end)
    if not ok then
        return false
    end
    local readOk: boolean, stored: any = pcall(readfile, teleportTokenPath)
    return readOk and stored == value
end

local function claimTeleportToken(): ()
    teleportSerial += 1
    teleportToken = teleportOwner .. ":" .. tostring(teleportSerial)
    teleportGuarded = writeTeleportToken(teleportToken)
end

local function revokeTeleportToken(): ()
    if not teleportGuarded then
        return
    end
    if type(readfile) ~= "function" then
        teleportWarn("could not read the teleport token; revocation is unverified")
        return
    end
    local ok: boolean, stored: any = pcall(readfile, teleportTokenPath)
    if not ok then
        teleportWarn("could not read the teleport token; revocation is unverified")
        return
    end
    if stored ~= teleportToken then
        return -- A newer runtime already owns this universe's authorization.
    end
    if not writeTeleportToken("stopped:" .. teleportToken) then
        -- If overwriting stopped working, try deleting only our own token.
        local checked: boolean, current: any = pcall(readfile, teleportTokenPath)
        local removed: boolean = false
        if checked and current == teleportToken and type(delfile) == "function" then
            local deleted: boolean, result: any = pcall(delfile, teleportTokenPath)
            removed = deleted and result ~= false
        end
        local stillOk: boolean, remaining: any = pcall(readfile, teleportTokenPath)
        if (stillOk and remaining == teleportToken) or (not stillOk and not removed) then
            teleportWarn("could not revoke the teleport token")
        end
    end
end

local function buildTeleportSnippet(token: string, guarded: boolean): string
    -- Arm on GameId, not PlaceId: instanced places in one game share a universe.
    local armedGameId: number = game.GameId
    local guardLines: {string} = guarded and {
        "    if type(readfile) ~= \"function\" then return false end",
        "    local ok, value = pcall(readfile, " .. string.format("%q", teleportTokenPath) .. ")",
        "    return ok and value == " .. string.format("%q", token),
    } or {"    return true"}
    return table.concat({
        "local genv = (type(getgenv) == \"function\" and getgenv()) or {}",
        "local function authorized()",
        table.concat(guardLines, "\n"),
        "end",
        "local function allowed()",
        "    return genv.WURST_STOPPED ~= true and game.GameId == "
            .. tostring(armedGameId) .. " and authorized()",
        "end",
        "if genv.WURST_STOPPED == true or not authorized() then return end",
        "if not game:IsLoaded() then game.Loaded:Wait() end",
        "if not allowed() then return end",
        "task.wait(1)",
        "if not allowed() then return end",
        "local ok, err = pcall(function()",
        "    local source = game:HttpGet("
            .. string.format("%q", RUNTIME_RAW_BASE .. "src/Wurst.lua?t=")
            .. " .. tostring(os.time()))",
        "    if not allowed() then return end",
        "    genv.WURST_BRANCH = " .. string.format("%q", RUNTIME_BRANCH),
        "    loadstring(source)()",
        "end)",
        "if not ok then warn(\"[Wurst] teleport reinject failed: \" .. tostring(err)) end",
    }, "\n")
end

local queueTeleport: any = resolveTeleportQueue()
local contract: any = {
    supported = type(queueTeleport) == "function",
    enabled = false,
    closed = false,
    queued = false,
}
state.teleportPersist = contract
local teleportConnection: any = nil
local appliedTeleportSetting: boolean? = nil
local initialGenv: any = persistenceGenv()
if initialGenv then
    initialGenv.WURST_TP_OWNER = teleportOwner
end
claimTeleportToken()

local function ownsTeleportSession(): boolean
    local genv: any = persistenceGenv()
    return not genv or genv.WURST_TP_OWNER == teleportOwner
end

-- A previous VM can still have delayed profile/telemetry writers even when
-- getgenv was replaced. Do not let them overwrite the new universe owner.
local function ownsRuntimeData(): boolean
    local genv: any = persistenceGenv()
    if genv and genv.WURST_TP_OWNER ~= nil
        and genv.WURST_TP_OWNER ~= teleportOwner then
        return false
    end
    if teleportGuarded and type(readfile) == "function" then
        local ok: boolean, value: any = pcall(readfile, teleportTokenPath)
        if ok then
            return value == teleportToken or value == "stopped:" .. teleportToken
        end
    end
    -- If the storage API becomes unreadable, ownership cannot be verified
    -- across VMs; retain the existing best-effort getgenv behaviour.
    return true
end
setConfigWriteGuard(ownsRuntimeData)
state.ownsRuntimeData = ownsRuntimeData

local function disconnectTeleport(): ()
    if teleportConnection then
        pcall(function(): ()
            teleportConnection:Disconnect()
        end)
        teleportConnection = nil
    end
end
local function markTeleportStopped(): ()
    local genv: any = persistenceGenv()
    if genv and genv.WURST_TP_OWNER == teleportOwner then
        genv.WURST_STOPPED = true
        genv.WURST_TP_OWNER = nil
    end
end

local function warnUnguardedTeleport(): ()
    if not teleportGuarded and not contract._unguardedSaid then
        contract._unguardedSaid = true
        teleportWarn("teleport token storage unavailable; "
            .. "a queue already submitted during teleport may not be revocable")
    end
end

local function onTeleport(status: any): ()
    if contract.closed or not contract.enabled or not ownsTeleportSession() then
        return
    end
    if status == Enum.TeleportState.Failed then
        if contract.queued then
            -- A failed teleport may leave its old source in an executor queue.
            contract.queued = false
            revokeTeleportToken()
            claimTeleportToken()
        end
        return
    end
    if status ~= Enum.TeleportState.Started
        and status ~= Enum.TeleportState.WaitingForServer
        and status ~= Enum.TeleportState.InProgress then
        return
    end
    if contract.queued then
        return
    end
    warnUnguardedTeleport()
    local ok: boolean, result: any = pcall(
        queueTeleport,
        buildTeleportSnippet(teleportToken, teleportGuarded)
    )
    if ok and result ~= false then
        contract.queued = true
    else
        teleportWarn("teleport queue failed: " .. tostring(result))
    end
end

contract.SetEnabled = function(enabled: boolean): ()
    if contract.closed or not ownsTeleportSession() then
        return
    end
    local wanted: boolean = enabled == true
    contract.enabled = wanted
    if appliedTeleportSetting == wanted then
        return
    end
    if appliedTeleportSetting ~= nil then
        revokeTeleportToken()
        claimTeleportToken()
    end
    appliedTeleportSetting = wanted
    contract.queued = false
    disconnectTeleport()
    local genv: any = persistenceGenv()
    if genv and genv.WURST_TP_OWNER == teleportOwner then
        genv.WURST_STOPPED = not wanted
    end
    if not wanted then
        return
    end
    if not contract.supported then
        if not contract._unsupportedSaid then
            contract._unsupportedSaid = true
            teleportWarn("queue_on_teleport is not available; "
                .. "the menu cannot follow teleports here")
        end
        return
    end
    warnUnguardedTeleport()
    local connected: boolean, result: any = pcall(function(): any
        return LocalPlayer.OnTeleport:Connect(onTeleport)
    end)
    if connected then
        teleportConnection = result
    else
        contract.supported = false
        teleportWarn("could not observe teleport: " .. tostring(result))
    end
end
contract.Sync = function(): ()
    contract.SetEnabled(contract.enabled)
end

-- Ordinary GUI teardown during a teleport must leave the submitted token
-- intact. Explicit Destruct always revokes it, including after teardown.
contract.Close = function(): ()
    if contract.closed then
        return
    end
    local preserve: boolean = contract.queued and contract.enabled and ownsTeleportSession()
    contract.closed = true
    disconnectTeleport()
    if not preserve then
        revokeTeleportToken()
        markTeleportStopped()
    end
    contract.enabled = false
end
contract.Stop = function(): ()
    contract.closed = true
    contract.enabled = false
    disconnectTeleport()
    revokeTeleportToken()
    markTeleportStopped()
end
contract.SetEnabled(configData.states["ClickGUI.Keepafterteleport"] ~= false)

return persistenceGenv
end
end)()

LOADER_PARTS["theme"] = (function()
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
end)()

LOADER_PARTS["toasts"] = (function()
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
end)()

LOADER_PARTS["touch_controls"] = (function()
-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Hides the phone controls Roblox spawns on touchscreen PCs.

return function(deps: any): any
local PlayerGui: any = deps.PlayerGui
local UserInputService: any = deps.UserInputService

-- v192/v193: a Windows touchscreen laptop reports TouchEnabled = true, so
-- Roblox spawns its phone controls (PlayerGui.TouchGui) and games switch their
-- own HUD to the touch layout. The player's screenshot showed Murder Mystery 2
-- doing exactly that: its `TouchInteractButtons` ScreenGui (Throw / Equip /
-- Perk) is a StarterGui template with ResetOnSpawn = false, so it sits in
-- PlayerGui and gets Enabled = true the moment the game believes the device is
-- a phone.
--
-- A machine with a keyboard is a desktop, so the two GUIs that ARE the phone
-- controls are hidden: Roblox's `TouchGui` and the game's `TouchInteractButtons`.
-- This is deliberately the least intrusive fix available:
--
--   * it writes ONLY `ScreenGui.Enabled` on those two GUIs, never anything the
--     game reads as state (v192 wrote the `Device` attribute of PlayerGui, which
--     changes game logic and can make the game rebuild its whole HUD -- removed);
--   * it never writes TouchEnabled (a client cannot), never touches the mouse
--     icon, MouseBehavior, the camera or a keybind;
--   * on a device without a keyboard nothing happens at all.
--
-- Re-applied whenever one of those GUIs appears and whenever the game turns one
-- back on, because Murder Mystery 2 does that on every HUD refresh.
local DESKTOP_HIDDEN_GUIS: {[string]: boolean} = {
    TouchGui = true,
    TouchInteractButtons = true,
}

local function isDesktopMachine(): boolean
    if not UserInputService.KeyboardEnabled then
        return false
    end
    if UserInputService.MouseEnabled then
        return true
    end
    -- No mouse reported (a few touch drivers say so): a mouse or keyboard key
    -- as the last input still means the player is not using thumbs.
    local ok: boolean, lastInput: any = pcall(function(): any
        return UserInputService:GetLastInputType()
    end)
    if not ok then
        return false
    end
    return lastInput == Enum.UserInputType.MouseButton1
        or lastInput == Enum.UserInputType.MouseMovement
        or lastInput == Enum.UserInputType.MouseWheel
        or lastInput == Enum.UserInputType.Keyboard
end

local function suppressTouchControls(): ()
    if not UserInputService.TouchEnabled or not isDesktopMachine() then
        return
    end
    for name in pairs(DESKTOP_HIDDEN_GUIS) do
        local ok: boolean, gui: any = pcall(function(): any
            return PlayerGui:FindFirstChild(name)
        end)
        if ok and gui and gui:IsA("ScreenGui") and gui.Enabled then
            pcall(function(): ()
                gui.Enabled = false
            end)
        end
    end
end

-- Keep watching the GUIs that the game turns back on. The handler calls the
-- same guarded write, so the property change it causes finds nothing to do and
-- there is no loop.
pcall(function(): ()
    local function watch(gui: Instance): ()
        pcall(function(): ()
            gui:GetPropertyChangedSignal("Enabled"):Connect(function(): ()
                if gui.Enabled then
                    task.defer(suppressTouchControls)
                end
            end)
        end)
    end

    suppressTouchControls()
    PlayerGui.ChildAdded:Connect(function(child: Instance): ()
        if DESKTOP_HIDDEN_GUIS[child.Name] then
            watch(child)
            task.defer(suppressTouchControls)
        end
    end)
    for _, child: Instance in ipairs(PlayerGui:GetChildren()) do
        if DESKTOP_HIDDEN_GUIS[child.Name] then
            watch(child)
        end
    end
end)

return suppressTouchControls
end
end)()

LOADER_PARTS["window_input"] = (function()
-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Menu key, key capture and viewport changes.

return function(deps: any): any
local ScreenGui: any = deps.ScreenGui
local UserInputService: any = deps.UserInputService
local configData: any = deps.configData
local notify: any = deps.notify
local queueConfigSave: any = deps.queueConfigSave
local setKeySlotCapture: any = deps.setKeySlotCapture
local state: any = deps.state
local trackUiConnection: any = deps.trackUiConnection

do
local function initializeWindowInput(): ()

local function reflowForViewport(force: boolean?): ()
    task.defer(function(): ()
        if not ScreenGui.Parent then
            return
        end
        if not state.refreshLayout(force) then return end
        if state.floatingUi and state.floatingUi.reclamp then
            state.floatingUi.reclamp()
        end
    end)
end

local viewportConnection: RBXScriptConnection? = nil
local function bindViewport(): ()
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end
    local camera: Camera? = workspace.CurrentCamera
    if not camera then
        return
    end
    viewportConnection = trackUiConnection(
        camera:GetPropertyChangedSignal("ViewportSize"):Connect(function(): ()
            reflowForViewport(false)
        end)
    )
end

bindViewport()

trackUiConnection(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(
    function(): ()
        bindViewport()
        reflowForViewport(true)
    end
))

state.globalInputBeganConnection = UserInputService.InputBegan:Connect(function(input)
    if state.keyCaptureCallback then
        if input.UserInputType == Enum.UserInputType.Keyboard
            and input.KeyCode ~= Enum.KeyCode.Unknown then
            if input.KeyCode == Enum.KeyCode.Escape then
                if state.keyCaptureCancel then
                    state.keyCaptureCancel()
                end
                return
            end
            local callback = state.keyCaptureCallback
            callback(input.KeyCode)
            task.defer(function(): ()
                if state.keyCaptureCallback == callback then
                    state.keyCaptureCallback = nil
                end
            end)
        end
        return
    end

    if state.waitingForKey then
        if input.UserInputType == Enum.UserInputType.Keyboard
            and input.KeyCode ~= Enum.KeyCode.Unknown then
            if input.KeyCode == Enum.KeyCode.Escape then
                state.waitingForKey = false
                if state.keybindButton then
                    state.keybindButton.Text = state.keyDisplayName(state.toggleKey.Name)
                    setKeySlotCapture(state.keybindButton, false)
                end
                return
            end
            state.toggleKey = input.KeyCode
            if state.keybindButton then
                state.keybindButton.Text = state.keyDisplayName(input.KeyCode.Name)
                setKeySlotCapture(state.keybindButton, false)
            end
            configData.ui.toggleKey = input.KeyCode.Name
            queueConfigSave()
            notify("Menu key: " .. input.KeyCode.Name)
            task.defer(function(): ()
                state.waitingForKey = false
            end)
        end
        return
    end

    if UserInputService:GetFocusedTextBox() then
        return
    end

    if input.UserInputType == Enum.UserInputType.Keyboard
        and input.KeyCode == state.toggleKey then
        state.openMenuSurface()
    end
end)
end
initializeWindowInput()

task.defer(function(): ()
    state.refreshLayout(true)
end)
end

return nil
end
end)()

local function include(name: string): any
    return LOADER_PARTS[name]
end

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
