export type Runtime = {
    framework: any,
    entity: any,
    host: any,
}

local Module = {
    Name = "DexAutoSave",
    PlaceId = 0,
    Events = {} :: {[string]: any},
    Initialized = false,
}

local activeCleanup: (() -> ())? = nil

-- Dex Explorer is a live view of the DataModel: the tree, per-instance
-- properties and script sources all disappear when the session ends. This
-- module keeps that same view on disk, refreshed on a timer, so nothing has to
-- be copied by hand.
--
-- Layout under <executor workspace>/Wurst/DexAutoSave/<placeId>/:
--     tree.txt           indented "name [Class]" tree, the way Dex lists it
--     tree.paths.txt     flat "Service.Child.Leaf [Class]" lines, greppable
--     tree.json          path/class/name/depth/properties/attributes records
--     scripts/           one file per LuaSourceContainer, path-shaped name
--     scripts/index.json which scripts were written and how (or why not)
--     snapshots/         rolling "name [Class]" history, "Snapshots kept" deep
--     changes.log        appended when instances appear or vanish
--     manifest.json      last cycle: counts, tree hash, settings, folder

local DEFAULT_DEX_URL: string =
    "https://raw.githubusercontent.com/Concealium/Dex-Explorer/main/DexExplorer.lua"

-- Writes that carry properties are throttled: the tree itself usually changes
-- far more often than the data worth re-serialising.
local PROPERTY_WRITE_INTERVAL: number = 60

local function executorEnvironment(): any
    local ok: boolean, environment: any = pcall(getfenv)
    if ok and type(environment) == "table" then
        return environment
    end
    return {}
end

local function trimSlash(path: string): string
    return (path:gsub("/+$", ""))
end

local function sanitizeSegment(text: string): string
    local cleaned: string = tostring(text):gsub("[^%w%-%._ ]", "_")
    cleaned = cleaned:gsub("%s+", "_")
    if cleaned == "" then
        return "unnamed"
    end
    if #cleaned > 96 then
        cleaned = cleaned:sub(1, 96)
    end
    return cleaned
end

local function jsonEscape(text: string): string
    local escaped: string = text:gsub('[%c"\\]', function(character: string): string
        if character == '"' then
            return '\\"'
        elseif character == "\\" then
            return "\\\\"
        elseif character == "\n" then
            return "\\n"
        elseif character == "\r" then
            return "\\r"
        elseif character == "\t" then
            return "\\t"
        end
        return string.format("\\u%04x", string.byte(character))
    end)
    return '"' .. escaped .. '"'
end

local function encodeJson(value: any, depth: number): string
    depth = depth or 0
    local kind: string = typeof(value)
    if kind == "nil" then
        return "null"
    end
    if kind == "boolean" then
        return value and "true" or "false"
    end
    if kind == "number" then
        if value ~= value or value == math.huge or value == -math.huge then
            return "null"
        end
        if value % 1 == 0 and math.abs(value) < 1e15 then
            return string.format("%d", value)
        end
        return string.format("%.6f", value)
    end
    if kind == "string" then
        return jsonEscape(value)
    end
    if kind == "table" then
        local indent: string = string.rep("  ", depth + 1)
        local closingIndent: string = string.rep("  ", depth)

        local keyCount: number = 0
        for _key: any in pairs(value) do
            keyCount += 1
        end
        local arrayLength: number = 0
        while value[arrayLength + 1] ~= nil do
            arrayLength += 1
        end

        if keyCount > 0 and arrayLength == keyCount then
            local parts: {string} = {}
            for index: number = 1, arrayLength do
                table.insert(parts, indent .. encodeJson(value[index], depth + 1))
            end
            return "[\n" .. table.concat(parts, ",\n") .. "\n" .. closingIndent .. "]"
        end
        if keyCount == 0 and arrayLength == 0 then
            return "{}"
        end

        local keys: {string} = {}
        for key: any in pairs(value) do
            table.insert(keys, tostring(key))
        end
        table.sort(keys)
        local parts: {string} = {}
        for _, key: string in ipairs(keys) do
            local entry: any = value[key]
            if entry ~= nil then
                table.insert(
                    parts,
                    indent .. jsonEscape(key) .. ": " .. encodeJson(entry, depth + 1)
                )
            end
        end
        return "{\n" .. table.concat(parts, ",\n") .. "\n" .. closingIndent .. "}"
    end
    return jsonEscape(tostring(value))
end

local function hashText(text: string): string
    local hash: number = 5381
    local length: number = #text
    local index: number = 1
    while index <= length do
        local window: string = text:sub(index, index + 2047)
        for byteIndex: number = 1, #window do
            hash = (hash * 33 + string.byte(window, byteIndex)) % 4294967296
        end
        index += #window
    end
    return string.format("%08x", hash)
end

function Module.init(context: Runtime): any
    local host: any = context.host
    local product: any = host.PRODUCT
    local notify: any = host.notify
    local createUniversalFeature: any = host.createUniversalFeature
    local addToggleOption: any = host.addToggleOption
    local addNumberOption: any = host.addNumberOption
    local addTextOption: any = host.addTextOption
    local addActionOption: any = host.addActionOption
    local addInformationOption: any = host.addInformationOption

    local env: any = executorEnvironment()
    local writeFile: any = env.writefile
    local makeFolder: any = env.makefolder
    local isFolder: any = env.isfolder
    local isFile: any = env.isfile
    local deleteFile: any = env.delfile
    local appendFile: any = env.appendfile
    local readFile: any = env.readfile

    local canWrite: boolean = type(writeFile) == "function"
        and type(makeFolder) == "function"

    local rootFolder: string = trimSlash(tostring(product.storageFolder or "Wurst"))
        .. "/DexAutoSave"

    -- Widgets stores every option under "<configKey>.<label without symbols>",
    -- so the timer resumes with the numbers the user typed last session.
    local configData: any = host.configData
    local CONFIG_KEY: string = "Universal.DexAutoSave"

    local function optionKey(label: string): string
        return CONFIG_KEY .. "." .. (label:gsub("%W", ""))
    end

    local function storedOption(label: string): any
        if type(configData) ~= "table" then
            return nil
        end
        local states: any = configData.states
        if type(states) == "table" and states[optionKey(label)] ~= nil then
            return states[optionKey(label)]
        end
        local values: any = configData.values
        if type(values) == "table" and values[optionKey(label)] ~= nil then
            return values[optionKey(label)]
        end
        return nil
    end

    local function storedBoolean(label: string, fallback: boolean): boolean
        local value: any = storedOption(label)
        if type(value) == "boolean" then
            return value
        end
        return fallback
    end

    local function storedNumber(label: string, fallback: number): number
        local value: number? = tonumber(storedOption(label))
        if value == nil or value ~= value then
            return fallback
        end
        return value
    end

    local settings = {
        interval = math.max(5, storedNumber("Interval", 45)),
        properties = storedBoolean("Properties", true),
        scripts = storedBoolean("Script sources", true),
        maxInstances = math.max(2000, storedNumber("Max instances", 20000)),
        snapshots = math.max(0, storedNumber("Snapshots kept", 5)),
        dexUrl = tostring(storedOption("DexURL") or DEFAULT_DEX_URL),
    }

    local savedScripts: {[string]: string} = {}
    local scriptFileOwners: {[string]: string} = {}
    local snapshotFiles: {string} = {}
    local previousPaths: {[string]: boolean}? = nil
    local lastTreeHash: string? = nil
    local lastPropertyWriteAt: number = 0
    local lastWriteHadProperties: boolean = false
    local busy: boolean = false
    local running: boolean = false
    local workerToken: number = 0
    local nextCycleAt: number = 0

    local stats = {
        instances = 0,
        scripts = 0,
        scriptsSaved = 0,
        scriptsCached = 0,
        scriptsUnavailable = 0,
        cycles = 0,
        truncated = false,
        hash = "",
    }

    Module.stats = stats
    Module.folder = rootFolder

    local function placeFolder(): string
        return rootFolder .. "/" .. tostring(game.PlaceId)
    end

    local function timestamp(): string
        return os.date("!%Y-%m-%dT%H:%M:%SZ") :: string
    end

    local function fileStamp(): string
        return os.date("!%Y%m%d-%H%M%S") :: string
    end

    -- makefolder does not create parents, so every segment is created in order.
    local function ensureTree(path: string): boolean
        local built: string = ""
        for segment: string in tostring(path):gmatch("[^/]+") do
            built = built == "" and segment or (built .. "/" .. segment)
            if type(isFile) == "function" then
                local okFile: boolean, exists: any = pcall(isFile, built)
                if okFile and exists then
                    continue
                end
            end
            if type(isFolder) == "function" then
                local okFolder: boolean, exists: any = pcall(isFolder, built)
                if okFolder and exists then
                    continue
                end
            end
            pcall(makeFolder, built)
        end
        if type(isFolder) == "function" then
            local ok: boolean, exists: any = pcall(isFolder, path)
            return ok and exists == true
        end
        return built ~= ""
    end

    local function writeText(relativePath: string, contents: string): boolean
        if not canWrite then
            return false
        end
        local fullPath: string = placeFolder() .. "/" .. relativePath
        if pcall(writeFile, fullPath, contents) then
            return true
        end
        -- Executors drop their workspace between sessions; rebuild and retry.
        local parent: string = fullPath:match("^(.*)/[^/]+$") or placeFolder()
        ensureTree(parent)
        return pcall(writeFile, fullPath, contents) == true
    end

    local function appendLine(relativePath: string, contents: string): ()
        local fullPath: string = placeFolder() .. "/" .. relativePath
        if type(appendFile) == "function" and pcall(appendFile, fullPath, contents) then
            return
        end
        if type(readFile) == "function" then
            local ok: boolean, previous: any = pcall(readFile, fullPath)
            if ok and type(previous) == "string" then
                pcall(writeFile, fullPath, previous .. contents)
                return
            end
        end
        pcall(writeFile, fullPath, contents)
    end

    local paths = setmetatable({}, {__mode = "k"}) :: {[Instance]: string}

    local function pathOf(instance: Instance): string
        local cached: string? = paths[instance]
        if cached then
            return cached
        end
        local segments: {string} = {}
        local node: Instance? = instance
        local guard: number = 0
        while node and node ~= (game :: any) and guard < 512 do
            guard += 1
            local known: string? = paths[node]
            if known then
                table.insert(segments, 1, known)
                break
            end
            table.insert(segments, 1, node.Name)
            node = node.Parent
        end
        local path: string = table.concat(segments, ".")
        if path == "" then
            path = instance.Name
        end
        paths[instance] = path
        return path
    end

    local function describeValue(value: any): any
        local kind: string = typeof(value)
        if value == nil then
            return nil
        end
        if kind == "boolean" or kind == "number" then
            return value
        end
        if kind == "string" then
            if #value > 4096 then
                return (value :: string):sub(1, 4096) .. "..."
            end
            return value
        end
        if kind == "EnumItem" then
            return "Enum." .. tostring(value)
        end
        if kind == "Instance" then
            local target: Instance = value :: Instance
            local okPath: boolean, targetPath: any = pcall(pathOf, target)
            if okPath and type(targetPath) == "string" then
                return "«" .. target.ClassName .. " " .. targetPath .. "»"
            end
            return "«" .. target.ClassName .. "»"
        end
        if kind == "table" then
            return "<table>"
        end
        local ok: boolean, rendered: any = pcall(tostring, value)
        if ok and type(rendered) == "string" then
            return kind .. ": " .. rendered
        end
        return "<" .. kind .. ">"
    end

    local executorPropertyGetters: {string} = {"getproperties", "getcustomproperties"}
    local propertyCache: {[string]: {string}} = {}

    local PROPERTY_GROUPS: {any} = {
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("BasePart")
            end,
            names = {
                "Anchored", "CanCollide", "CanQuery", "CanTouch", "CastShadow",
                "Color", "Material", "Size", "Position", "Orientation", "CFrame",
                "Transparency", "Reflectance", "Shape", "Massless", "Locked",
                "AssemblyLinearVelocity", "CollisionGroup",
            },
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("MeshPart")
            end,
            names = {"MeshId", "TextureID", "RenderFidelity"},
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("Model")
            end,
            names = {"PrimaryPart", "WorldPivot"},
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("Humanoid")
            end,
            names = {
                "Health", "MaxHealth", "WalkSpeed", "JumpPower", "JumpHeight",
                "UseJumpPower", "HipHeight", "DisplayName", "MoveDirection",
                "FloorMaterial", "RigType", "WalkToPart",
            },
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("Player")
            end,
            names = {
                "DisplayName", "UserId", "Team", "TeamColor", "AccountAge",
                "MembershipType", "Character", "CameraMode", "Neutral",
            },
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("TextLabel") or instance:IsA("TextButton")
                    or instance:IsA("TextBox")
            end,
            names = {
                "Text", "TextColor3", "TextSize", "TextScaled", "TextTransparency",
                "TextWrapped", "RichText", "Font", "PlaceholderText",
            },
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("ImageLabel") or instance:IsA("ImageButton")
            end,
            names = {"Image", "ImageColor3", "ImageTransparency", "ScaleType"},
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("GuiObject")
            end,
            names = {
                "Visible", "Size", "Position", "AnchorPoint", "BackgroundColor3",
                "BackgroundTransparency", "BorderSizePixel", "ZIndex",
                "ClipsDescendants", "LayoutOrder", "Rotation", "Interactable",
            },
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("LayerCollector")
            end,
            names = {"Enabled", "DisplayOrder", "IgnoreGuiInset", "ResetOnSpawn"},
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("ValueBase")
            end,
            names = {"Value"},
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("Light")
            end,
            names = {"Brightness", "Color", "Range", "Enabled", "Shadows"},
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("ProximityPrompt")
            end,
            names = {
                "ActionText", "ObjectText", "MaxActivationDistance",
                "HoldDuration", "RequiresLineOfSight", "Enabled",
                "KeyboardKeyCode", "ClickablePrompt",
            },
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("ClickDetector")
            end,
            names = {"MaxActivationDistance", "MouseIcon"},
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("Attachment")
            end,
            names = {
                "Position", "Orientation", "CFrame", "WorldPosition", "WorldCFrame",
            },
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("Camera")
            end,
            names = {"CFrame", "FieldOfView", "Focus", "CameraType", "CameraSubject"},
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("Sound")
            end,
            names = {
                "SoundId", "Volume", "Playing", "Looped", "PlaybackSpeed",
                "TimePosition", "RollOffMode", "SoundGroup",
            },
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("ParticleEmitter")
            end,
            names = {"Texture", "Rate", "Lifetime", "Speed", "Enabled", "Color"},
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("Tool")
            end,
            names = {"CanBeDropped", "RequiresHandle", "Enabled", "ToolTip", "Grip"},
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("Team")
            end,
            names = {"TeamColor", "AutoAssignable"},
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("BillboardGui") or instance:IsA("SurfaceGui")
            end,
            names = {
                "Adornee", "StudsOffset", "Size", "AlwaysOnTop", "Enabled",
                "LightInfluence",
            },
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("LuaSourceContainer")
            end,
            names = {"Enabled", "RunContext", "Disabled"},
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("Accessory") or instance:IsA("Accoutrement")
            end,
            names = {"AttachmentForward", "AttachmentUp", "AttachmentRight"},
        },
        {
            matches = function(instance: Instance): boolean
                return instance:IsA("Terrain")
            end,
            names = {"WaterColor", "WaterWaveSize", "WaterWaveSpeed", "Decoration"},
        },
    }

    local function propertyNamesFor(instance: Instance): {string}
        local className: string = instance.ClassName
        local cached: {string}? = propertyCache[className]
        if cached then
            return cached
        end
        local names: {string} = {}
        for _, group: any in ipairs(PROPERTY_GROUPS) do
            local ok: boolean, matched: any = pcall(group.matches, instance)
            if ok and matched then
                for _, name: string in ipairs(group.names) do
                    table.insert(names, name)
                end
            end
        end
        propertyCache[className] = names
        return names
    end

    -- Static readers keep the per-property pcall free of closure allocation;
    -- a full pass touches tens of thousands of properties.
    local function readProperty(instance: any, name: string): any
        return instance[name]
    end

    local function readAttributes(instance: any): any
        return instance:GetAttributes()
    end

    local collectionService: any = nil
    local function readTags(instance: any): any
        if collectionService == nil then
            local ok: boolean, service: any = pcall(function(): any
                return game:GetService("CollectionService")
            end)
            collectionService = ok and service or false
        end
        if not collectionService then
            return {}
        end
        return collectionService:GetTags(instance)
    end

    local function collectProperties(instance: Instance): {[string]: any}?
        local collected: {[string]: any} = {}

        local usedExecutorGetter: boolean = false
        for _, getterName: string in ipairs(executorPropertyGetters) do
            local getter: any = env[getterName]
            if type(getter) == "function" then
                local ok: boolean, result: any = pcall(getter, instance)
                if ok and type(result) == "table" then
                    usedExecutorGetter = true
                    for key: any, value: any in pairs(result) do
                        local keyName: string = tostring(key)
                        if keyName ~= "Parent" then
                            local described: any = describeValue(value)
                            if described ~= nil then
                                collected[keyName] = described
                            end
                        end
                    end
                end
                break
            end
        end

        if not usedExecutorGetter then
            for _, name: string in ipairs(propertyNamesFor(instance)) do
                local ok: boolean, value: any = pcall(readProperty, instance, name)
                if ok and value ~= nil then
                    local described: any = describeValue(value)
                    if described ~= nil then
                        collected[name] = described
                    end
                end
            end
        end

        local okAttributes: boolean, attributes: any = pcall(readAttributes, instance)
        if okAttributes and type(attributes) == "table" then
            for key: any, value: any in pairs(attributes) do
                local described: any = describeValue(value)
                if described ~= nil then
                    collected["$" .. tostring(key)] = described
                end
            end
        end

        local okTags: boolean, tags: any = pcall(readTags, instance)
        if okTags and type(tags) == "table" and #tags > 0 then
            collected["$tags"] = table.concat(tags, ",")
        end

        if next(collected) == nil then
            return nil
        end
        return collected
    end

    local function readScriptSource(script: Instance, scriptPath: string): (string?, string)
        if type(env.decompile) == "function" then
            local ok: boolean, source: any = pcall(env.decompile, script)
            if ok and type(source) == "string" and #source > 0 then
                return source, "decompile"
            end
        end
        if type(env.getscriptbytecode) == "function" then
            local ok: boolean, bytecode: any = pcall(env.getscriptbytecode, script)
            if ok and type(bytecode) == "string" and #bytecode > 0 then
                local header: string = "-- Luau bytecode dump, not source\n-- "
                    .. scriptPath
                    .. "\n-- Run this through a Luau decompiler.\n"
                return header .. bytecode, "bytecode"
            end
        end
        if type(env.getscriptclosure) == "function"
            and type(env.dumpstring) == "function" then
            local ok: boolean, closure: any = pcall(env.getscriptclosure, script)
            if ok and closure ~= nil then
                local dumpedOk: boolean, dumped: any = pcall(env.dumpstring, closure)
                if dumpedOk and type(dumped) == "string" and #dumped > 0 then
                    return "-- dumped bytecode\n" .. dumped, "dumpstring"
                end
            end
        end
        local ok: boolean, source: any = pcall(function(): any
            return (script :: any).Source
        end)
        if ok and type(source) == "string" and #source > 0 then
            return source, "source"
        end
        return nil, "unavailable"
    end

    type TreeEntry = {
        path: string,
        name: string,
        class: string,
        depth: number,
        parent: string?,
        properties: {[string]: any}?,
    }

    local function captureTree(wantProperties: boolean): ({TreeEntry}, {Instance}, boolean)
        -- Paths are cached inside one pass only: a rename or a move between
        -- passes has to show up in the next snapshot, not the old name.
        paths = setmetatable({}, {__mode = "k"}) :: {[Instance]: string}
        local entries: {TreeEntry} = {}
        local scripts: {Instance} = {}
        local truncated: boolean = false
        local limit: number = math.max(500, math.floor(settings.maxInstances))
        local visited: number = 0
        local sliceStart: number = os.clock()

        local stack: {any} = {}
        local depths: {number} = {}
        local roots: {Instance} = game:GetChildren()
        for index: number = #roots, 1, -1 do
            table.insert(stack, roots[index])
            table.insert(depths, 1)
        end

        while #stack > 0 do
            local instance: Instance = table.remove(stack) :: Instance
            local depth: number = table.remove(depths) :: number

            visited += 1
            if visited > limit then
                truncated = true
                break
            end

            local instancePath: string = pathOf(instance)
            local entry: TreeEntry = {
                path = instancePath,
                name = instance.Name,
                class = instance.ClassName,
                depth = depth,
                parent = depth > 1 and pathOf(instance.Parent :: Instance) or nil,
            }
            if wantProperties then
                local okProps: boolean, props: any = pcall(collectProperties, instance)
                if okProps and type(props) == "table" then
                    entry.properties = props
                end
            end
            table.insert(entries, entry)

            if instance:IsA("LuaSourceContainer") then
                table.insert(scripts, instance)
            end

            local okChildren: boolean, children: any = pcall(function(): any
                return instance:GetChildren()
            end)
            if okChildren and type(children) == "table" then
                for index: number = #children, 1, -1 do
                    table.insert(stack, children[index])
                    table.insert(depths, depth + 1)
                end
            end

            if os.clock() - sliceStart > 0.25 then
                sliceStart = os.clock()
                task.wait()
            end
        end

        table.sort(entries, function(left: TreeEntry, right: TreeEntry): boolean
            return left.path < right.path
        end)
        return entries, scripts, truncated
    end

    local function buildTreeText(entries: {TreeEntry}): string
        local lines: {string} = {
            "-- Dex AutoSave · place " .. tostring(game.PlaceId)
                .. " · " .. timestamp()
                .. " · " .. tostring(#entries) .. " instances",
            "",
        }
        for _, entry: TreeEntry in ipairs(entries) do
            table.insert(
                lines,
                string.rep("  ", math.max(0, entry.depth - 1))
                    .. entry.name
                    .. "  ["
                    .. entry.class
                    .. "]"
            )
        end
        return table.concat(lines, "\n") .. "\n"
    end

    local function buildPathsText(entries: {TreeEntry}): string
        local lines: {string} = {
            "-- Dex AutoSave flat paths · place " .. tostring(game.PlaceId),
        }
        for _, entry: TreeEntry in ipairs(entries) do
            table.insert(lines, entry.path .. "  [" .. entry.class .. "]")
        end
        return table.concat(lines, "\n") .. "\n"
    end

    local function buildTreeJson(entries: {TreeEntry}, truncated: boolean): string
        local records: {any} = table.create(#entries)
        for index: number = 1, #entries do
            local entry: TreeEntry = entries[index]
            records[index] = {
                path = entry.path,
                name = entry.name,
                class = entry.class,
                depth = entry.depth,
                parent = entry.parent,
                properties = entry.properties,
            }
        end
        return encodeJson({
            place = game.PlaceId,
            jobId = game.JobId,
            savedAt = timestamp(),
            truncated = truncated,
            instances = #entries,
            tree = records,
        }, 0) .. "\n"
    end

    local function saveScripts(scripts: {Instance}): ()
        if not settings.scripts then
            return
        end
        ensureTree(placeFolder() .. "/scripts")

        local index: {any} = {}
        local sliceStart: number = os.clock()

        for _, script: Instance in ipairs(scripts) do
            local scriptPath: string = pathOf(script)
            local record: any = {
                path = scriptPath,
                class = script.ClassName,
            }

            local cached: string? = savedScripts[scriptPath]
            if cached then
                stats.scriptsCached += 1
                record.status = "cached"
                record.file = "scripts/" .. cached
            else
                local baseName: string = sanitizeSegment(scriptPath)
                local suffix: string = script.ClassName == "ModuleScript" and ".module.lua"
                    or script.ClassName == "LocalScript" and ".client.lua"
                    or ".server.lua"
                local fileName: string = baseName .. suffix
                local counter: number = 1
                while scriptFileOwners[fileName] ~= nil do
                    counter += 1
                    fileName = baseName .. "-" .. tostring(counter) .. suffix
                end

                local source: string?, status: string = readScriptSource(script, scriptPath)
                if source and writeText("scripts/" .. fileName, source) then
                    savedScripts[scriptPath] = fileName
                    scriptFileOwners[fileName] = scriptPath
                    stats.scriptsSaved += 1
                    record.status = status
                    record.file = "scripts/" .. fileName
                else
                    stats.scriptsUnavailable += 1
                    record.status = source and "write-failed" or status
                end
            end

            table.insert(index, record)
            if os.clock() - sliceStart > 0.25 then
                sliceStart = os.clock()
                task.wait()
            end
        end

        writeText("scripts/index.json", encodeJson(index, 0) .. "\n")
    end

    local function writeSnapshot(treeText: string): ()
        local keep: number = math.max(0, math.floor(settings.snapshots))
        if keep <= 0 then
            return
        end
        ensureTree(placeFolder() .. "/snapshots")
        local fileName: string = "snapshots/" .. fileStamp() .. ".tree.txt"
        if table.find(snapshotFiles, fileName) then
            return
        end
        if writeText(fileName, treeText) then
            table.insert(snapshotFiles, fileName)
            while #snapshotFiles > keep do
                local oldest: string = table.remove(snapshotFiles, 1) :: string
                if type(deleteFile) == "function" then
                    pcall(deleteFile, placeFolder() .. "/" .. oldest)
                end
            end
        end
    end

    local function logChanges(entries: {TreeEntry}): ()
        local current: {[string]: boolean} = {}
        for _, entry: TreeEntry in ipairs(entries) do
            current[entry.path] = true
        end

        if previousPaths then
            local added: {string} = {}
            local removed: {string} = {}
            for path: string in pairs(current) do
                if not previousPaths[path] then
                    table.insert(added, path)
                end
            end
            for path: string in pairs(previousPaths) do
                if not current[path] then
                    table.insert(removed, path)
                end
            end
            if #added > 0 or #removed > 0 then
                table.sort(added)
                table.sort(removed)
                local lines: {string} = {
                    string.format("[%s] +%d / -%d", timestamp(), #added, #removed),
                }
                for index: number = 1, math.min(#added, 25) do
                    table.insert(lines, "  + " .. added[index])
                end
                if #added > 25 then
                    table.insert(lines, "  + ... " .. tostring(#added - 25) .. " more")
                end
                for index: number = 1, math.min(#removed, 25) do
                    table.insert(lines, "  - " .. removed[index])
                end
                if #removed > 25 then
                    table.insert(lines, "  - ... " .. tostring(#removed - 25) .. " more")
                end
                appendLine("changes.log", table.concat(lines, "\n") .. "\n")
            end
        end
        previousPaths = current
    end

    local function writeManifest(reason: string, changed: boolean): ()
        writeText("manifest.json", encodeJson({
            place = game.PlaceId,
            jobId = game.JobId,
            savedAt = timestamp(),
            reason = reason,
            changed = changed,
            instances = stats.instances,
            treeHash = stats.hash,
            truncated = stats.truncated,
            cycles = stats.cycles,
            scripts = {
                found = stats.scripts,
                dumped = stats.scriptsSaved,
                cached = stats.scriptsCached,
                unavailable = stats.scriptsUnavailable,
            },
            settings = {
                interval = settings.interval,
                properties = settings.properties,
                scripts = settings.scripts,
                maxInstances = settings.maxInstances,
                snapshots = settings.snapshots,
            },
            folder = placeFolder(),
        }, 0) .. "\n")
    end

    local function runCycle(reason: string): boolean
        if busy then
            return false
        end
        if not canWrite then
            notify("Dex AutoSave: executor has no writefile/makefolder")
            return false
        end
        busy = true

        local cycleOk: boolean, failure: any = pcall(function(): ()
            if not ensureTree(placeFolder()) then
                error("could not create " .. placeFolder())
            end

            stats.scriptsSaved = 0
            stats.scriptsCached = 0
            stats.scriptsUnavailable = 0
            stats.cycles += 1

            local entries, scripts, truncated = captureTree(settings.properties)
            stats.instances = #entries
            stats.scripts = #scripts
            stats.truncated = truncated

            local treeText: string = buildTreeText(entries)
            local treeHash: string = hashText(treeText)
            stats.hash = treeHash
            local changed: boolean = treeHash ~= lastTreeHash

            local propertyWriteDue: boolean = lastWriteHadProperties ~= settings.properties
                or (settings.properties
                    and os.clock() - lastPropertyWriteAt >= PROPERTY_WRITE_INTERVAL)

            if changed then
                writeText("tree.txt", treeText)
                writeText("tree.paths.txt", buildPathsText(entries))
                writeSnapshot(treeText)
                logChanges(entries)
                lastTreeHash = treeHash
            end
            if changed or propertyWriteDue then
                writeText("tree.json", buildTreeJson(entries, truncated))
                lastPropertyWriteAt = os.clock()
                lastWriteHadProperties = settings.properties
            end

            saveScripts(scripts)
            writeManifest(reason, changed)

            if changed or reason == "manual" then
                notify(
                    string.format(
                        "Dex AutoSave: %d instances%s · %d scripts",
                        stats.instances,
                        truncated and " (capped)" or "",
                        stats.scripts
                    )
                )
            end
        end)

        busy = false
        if not cycleOk then
            notify("Dex AutoSave: " .. tostring(failure))
        end
        return cycleOk
    end

    local function stopWorker(): ()
        running = false
        workerToken += 1
    end

    local function startWorker(): ()
        stopWorker()
        local token: number = workerToken
        running = true
        task.spawn(function(): ()
            while running and workerToken == token do
                if os.clock() >= nextCycleAt then
                    nextCycleAt = os.clock() + math.max(5, settings.interval)
                    pcall(runCycle, "timer")
                end
                task.wait(0.5)
            end
        end)
    end

    local function toggleAutoSave(enabled: boolean): ()
        if not enabled then
            stopWorker()
            return
        end
        nextCycleAt = 0
        startWorker()
    end

    local function openDex(): ()
        local url: string = tostring(settings.dexUrl or ""):gsub("%s+$", "")
        if url == "" then
            notify("Dex AutoSave: set a Dex URL first")
            return
        end
        local loadString: any = env.loadstring
        if type(loadString) ~= "function" then
            notify("Dex AutoSave: executor has no loadstring")
            return
        end

        local fetchedOk: boolean, source: any = pcall(function(): any
            return (game :: any):HttpGet(url, true)
        end)
        if not fetchedOk or type(source) ~= "string" or #source < 64 then
            notify("Dex AutoSave: could not download Dex")
            return
        end

        local chunk: any = loadString(source, "@DexExplorer")
        if type(chunk) ~= "function" then
            notify("Dex AutoSave: Dex did not compile")
            return
        end
        if type(env.setfenv) == "function" then
            pcall(env.setfenv, chunk, env)
        end
        local started: boolean, failure: any = pcall(chunk)
        if not started then
            notify("Dex AutoSave: Dex failed — " .. tostring(failure))
            return
        end
        notify("Dex AutoSave: Dex opened · autosave mirrors the same tree")
    end

    local DexFeature = createUniversalFeature(
        "Dex AutoSave",
        "Mirror what Dex shows — tree, properties, scripts — to files on a timer",
        41,
        toggleAutoSave,
        {configKey = "Universal.DexAutoSave", categoryName = "Utilities"}
    )

    addNumberOption(
        DexFeature,
        "Interval",
        settings.interval,
        5,
        600,
        function(value: number): ()
            settings.interval = math.max(5, math.round(value))
            if running then
                nextCycleAt = os.clock() + settings.interval
            end
        end,
        "Seconds between passes. An unchanged tree costs one walk and no writes.",
        5
    )

    addToggleOption(
        DexFeature,
        "Properties",
        settings.properties,
        function(value: boolean): ()
            settings.properties = value
            -- Force the next pass to rewrite tree.json so a toggle off actually
            -- drops the properties instead of leaving the last copy behind.
            lastPropertyWriteAt = 0
        end,
        "Save properties, attributes and tags per instance, like Dex's Properties tab."
    )

    addToggleOption(
        DexFeature,
        "Script sources",
        settings.scripts,
        function(value: boolean): ()
            settings.scripts = value
        end,
        "Dump every script with decompile, bytecode or dumpstring — whichever the "
            .. "executor exposes."
    )

    addNumberOption(
        DexFeature,
        "Max instances",
        settings.maxInstances,
        2000,
        200000,
        function(value: number): ()
            settings.maxInstances = math.max(2000, math.round(value))
        end,
        "Ceiling for one pass, so a huge map cannot stall the game.",
        1000
    )

    addNumberOption(
        DexFeature,
        "Snapshots kept",
        settings.snapshots,
        0,
        50,
        function(value: number): ()
            settings.snapshots = math.max(0, math.round(value))
        end,
        "Timestamped tree history to keep. 0 disables history.",
        1
    )

    addActionOption(DexFeature, "Save now", function(): ()
        nextCycleAt = os.clock() + math.max(5, settings.interval)
        task.spawn(function(): ()
            pcall(runCycle, "manual")
        end)
    end, "One pass immediately, regardless of the timer.")

    addActionOption(DexFeature, "Rescan scripts", function(): ()
        savedScripts = {}
        scriptFileOwners = {}
        notify("Dex AutoSave: script cache cleared — next pass re-dumps")
    end, "Forget which scripts were written so the next pass dumps them again.")

    addActionOption(DexFeature, "Copy folder path", function(): ()
        local copy: any = env.setclipboard or env.toclipboard
        if type(copy) ~= "function" then
            notify("Dex AutoSave: " .. placeFolder())
            return
        end
        pcall(copy, placeFolder())
        notify("Dex AutoSave: copied " .. placeFolder())
    end, placeFolder())

    addActionOption(DexFeature, "Open Dex", function(): ()
        task.spawn(openDex)
    end, "Loads Dex Explorer from the URL below, next to the saved files.")

    addTextOption(
        DexFeature,
        "Dex URL",
        DEFAULT_DEX_URL,
        function(value: string): ()
            settings.dexUrl = value
        end,
        true,
        "Any Dex build — swap it for your own fork, a mirror, or a raw file."
    )

    addInformationOption(
        DexFeature,
        "The card switch starts and stops the timer: each pass walks the "
            .. "DataModel and writes only what changed. Dex itself reads the same "
            .. "tree, so this is that view on disk — tree.txt and tree.paths.txt "
            .. "to read, tree.json for tools, scripts/ for sources, snapshots/ for "
            .. "history, changes.log for what appeared or vanished."
    )

    Module.runCycle = runCycle
    Module.toggleAutoSave = toggleAutoSave
    Module.openDex = openDex
    Module.folder = placeFolder()
    activeCleanup = function(): ()
        stopWorker()
        previousPaths = nil
    end
    Module.Initialized = true
    return DexFeature
end

function Module.destroy(): ()
    if activeCleanup then
        pcall(activeCleanup)
    end
    activeCleanup = nil
    Module.Initialized = false
end

return Module
