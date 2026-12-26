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
