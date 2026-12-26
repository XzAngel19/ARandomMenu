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
