-- Check for table that is shared between executions.
if not shared then
	return warn("No shared, no script.")
end

-- Initialize Luraph globals if they do not exist.
loadstring("getfenv().LPH_NO_VIRTUALIZE = function(...) return ... end")()

getfenv().PP_SCRAMBLE_NUM = function(...) return ... end
getfenv().PP_SCRAMBLE_STR = function(...) return ... end
getfenv().PP_SCRAMBLE_RE_NUM = function(...) return ... end

if not game:IsLoaded() then
	game.Loaded:Wait()
end

-- Services.
local playersService = game:GetService("Players")
local userInputService = game:GetService("UserInputService")
local tweenService = game:GetService("TweenService")
local httpService = game:GetService("HttpService")
local teleportService = game:GetService("TeleportService")
local coreGui = game:GetService("CoreGui")

local localPlayer = playersService.LocalPlayer

-- UI state (window, panel, config) and the feature API used by the modules.
local ZenithHub = {
	connections = {},
	panelObjects = {},
	configUi = {},
	actions = {},
	order = 0,
}

local AngelHub = {
	values = {},
	defaults = {},
	setters = {},
	actions = {},
	cycleOptions = {},
	listOptions = {},
	connections = {},
	keybinds = {},
	keyLabels = {},
	pages = {},
	searchables = {},
	boxes = {},
	boxRows = {},
	boxContent = {},
	sectionBoxes = {},
	unsaved = {},
	listening = nil,
}

-- Constants.
local TITLE = "Zenith Hub | MvSD"
local MM2_PLACE_ID = 142823291
local WINDOW_WIDTH = 480
local WINDOW_HEIGHT = 540
local PANEL_WIDTH = 190
local MIN_WIDTH = 380
local MIN_HEIGHT = 300
local MAX_WIDTH = 800
local MAX_HEIGHT = 950
local FONT = Enum.Font.GothamMedium
local FONT_LIGHT = Enum.Font.Gotham
local WHITE = Color3.new(1, 1, 1)
local WINDOW_COLOR = Color3.fromRGB(25, 25, 27)
local PANEL_COLOR = Color3.fromRGB(27, 27, 27)
local BORDER_COLOR = Color3.fromRGB(40, 40, 42)
local CONTROL_COLOR = Color3.fromRGB(30, 30, 32)
local TRACK_COLOR = Color3.fromRGB(20, 20, 20)
local FILL_COLOR = Color3.fromRGB(190, 190, 190)
local TEXT_COLOR = Color3.fromRGB(252, 252, 252)
local MUTED_COLOR = Color3.fromRGB(150, 150, 150)
local DIM_COLOR = Color3.fromRGB(105, 105, 105)
local SOFT_COLOR = Color3.fromRGB(190, 190, 190)
local CONFIG_FOLDER = "ZenithHub/configs"
local TAB_NAMES = { "Main", "Extra", "Visuals", "Config" }
local EDITABLE_SLIDERS = { ["Speed Value"] = true, ["Fly Horizontal Speed"] = true, ["Fly Vertical Speed"] = true, ["Gravity Value"] = true }
local UNSAFE_AUTOLOAD = { "Auto Shoot", "Auto Throw", "Auto Stab", "Auto Dodge", "Click Teleport", "Walk Fling", "FreeCam", "Air Walk", "Air Swim", "Zoom Through Walls" }

local COLOR_PRESETS = {
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(255, 70, 70),
	Color3.fromRGB(70, 255, 120),
	Color3.fromRGB(70, 160, 255),
	Color3.fromRGB(255, 210, 70),
	Color3.fromRGB(210, 90, 255),
	Color3.fromRGB(0, 0, 0),
}

-- Embedded images (png, white with alpha).
local LOGO_ENCODED = [=[
iVBORw0KGgoAAAANSUhEUgAAAYAAAAFoCAMAAABpDtxiAAADAFBMVEX///////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////////////+/LkhhAAAAIHRSTlMACBAZ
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
AAAASUVORK5CYII=
]=]

local ICON_ENCODED = [=[
iVBORw0KGgoAAAANSUhEUgAAAHgAAABjCAMAAABnqzS4AAADAFBMVEX///////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////////////+/LkhhAAAAIHRSTlMACBAZ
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
]=]


---Create an instance and apply properties.
---@param className string
---@param properties table
---@param parent Instance
---@return Instance
local function create(className, properties, parent)
	local instance = Instance.new(className)

	for property, value in pairs(properties) do
		instance[property] = value
	end

	instance.Parent = parent
	return instance
end

---Add rounded corners.
local function addCorner(parent, radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

---Add a border stroke.
local function addStroke(parent, color, thickness)
	return create("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

---Add the same padding on every side.
local function addPadding(parent, amount)
	return create("UIPadding", {
		PaddingTop = UDim.new(0, amount),
		PaddingBottom = UDim.new(0, amount),
		PaddingLeft = UDim.new(0, amount),
		PaddingRight = UDim.new(0, amount),
	}, parent)
end

---Create a text label with the shared style.
local function createLabel(parent, properties)
	local merged = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Font = FONT,
		TextSize = 13,
		TextColor3 = TEXT_COLOR,
		TextXAlignment = Enum.TextXAlignment.Left,
	}

	for property, value in pairs(properties) do
		merged[property] = value
	end

	return create("TextLabel", merged, parent)
end

---Create an image label, skipped when the asset failed to load.
local function createImage(parent, asset, properties)
	if not asset then
		return nil
	end

	properties.Image = asset
	properties.BackgroundTransparency = 1
	properties.BorderSizePixel = 0
	return create("ImageLabel", properties, parent)
end

---Check if a screen point is inside a gui object.
local function isInside(guiObject, point)
	local position, size = guiObject.AbsolutePosition, guiObject.AbsoluteSize
	return point.X >= position.X and point.X <= position.X + size.X and point.Y >= position.Y and point.Y <= position.Y + size.Y
end

---Play a short tween.
---@param object Instance
---@param duration number
---@param properties table
---@param style Enum.EasingStyle?
---@return Tween
local function tween(object, duration, properties, style)
	local playing = tweenService:Create(object, TweenInfo.new(duration, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties)
	playing:Play()
	return playing
end

---Connect an input signal that the modules clean up when the gui is destroyed.
local function connectInput(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(AngelHub.connections, connection)
	return connection
end

---Central off-thread scheduler: ONE thread steps every registered task.
---Every module loop goes through here instead of connecting to
---Heartbeat/BindToRenderStep or spawning a thread per feature: the game's
---render/step callbacks are never touched, tasks unregister instantly on
---cleanup, and one failing task cannot take the others down with it.
local TaskManager = {
	tasks = {}, -- { callback, interval, elapsed, name, onError, active }
	started = false,
	lastWarning = {}, -- name -> os.clock() of the last printed error
}

---Throttled error report for tasks without their own onError.
function TaskManager:_report(name, err)
	local now = os.clock()
	if now - (self.lastWarning[name] or -math.huge) >= 5 then
		self.lastWarning[name] = now
		warn("[ZenithHub] Task " .. name .. ": " .. tostring(err))
	end
end

---The single scheduler thread. Sleeps longer while nothing is registered.
function TaskManager:_run()
	if self.started then
		return
	end
	self.started = true
	task.spawn(function()
		while true do
			local dt = task.wait(#self.tasks == 0 and 0.25 or nil)
			for index = #self.tasks, 1, -1 do
				local entry = self.tasks[index]
				if not entry.active then
					table.remove(self.tasks, index)
				else
					entry.elapsed += dt
					if entry.elapsed >= entry.interval then
						local stepDt = entry.elapsed
						entry.elapsed = 0
						local ok, callbackErr = pcall(entry.callback, stepDt)
						if not ok then
							if entry.onError then
								local handlerOk, handlerErr = pcall(entry.onError, callbackErr)
								if not handlerOk then
									self:_report(entry.name, handlerErr)
								end
							else
								self:_report(entry.name, callbackErr)
							end
						end
					end
				end
			end
		end
	end)
end

---Run `callback(dt)` on the manager thread every `interval` seconds
---(0 or omitted = every frame). Returns a handle; `handle:Disconnect()`
---unregisters the task at the next tick. `onError(err)` is optional.
function TaskManager:Connect(callback, interval, name, onError)
	interval = math.max(tonumber(interval) or 0, 0)
	local entry = {
		callback = callback,
		interval = interval,
		elapsed = interval, -- first tick runs right away
		name = name or "task",
		onError = onError,
		active = true,
	}
	table.insert(self.tasks, entry)
	self:_run()
	return { Disconnect = function()
		entry.active = false
	end }
end

---Check if an input starts or moves a press (mouse or touch).
local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

---Get the pointer position of an input in a consistent space.
local function getPointer(input)
	if input and input.UserInputType == Enum.UserInputType.Touch then
		return Vector2.new(input.Position.X, input.Position.Y)
	end

	return userInputService:GetMouseLocation()
end

---Write an embedded png to the workspace folder and return its asset id.
---@param fileName string
---@param encoded string
---@return string?
local function loadAsset(fileName, encoded)
	local success, asset = pcall(function()
		writefile(fileName, (base64decode or crypt.base64decode)((encoded:gsub("%s", ""))))
		return getcustomasset(fileName)
	end)

	return success and asset or nil
end

---Show a message in the status line at the bottom of the window.
local function setStatus(message)
	local label = ZenithHub.statusLabel

	if not label then
		return
	end

	message = tostring(message)
	label.Text = message
	label.TextTransparency = 0

	task.delay(3, function()
		if label.Parent and label.Text == message then
			tween(label, 0.35, { TextTransparency = 1 })
		end
	end)
end

---Create a holder that scales a fixed-pixel design.
---@param gui ScreenGui
---@param width number
---@param height number
---@return table
local function createHolder(gui, width, height)
	local holder = create("Frame", { Size = UDim2.fromOffset(width, height), BackgroundTransparency = 1 }, gui)

	local body = create("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = WINDOW_COLOR,
		BorderSizePixel = 0,
	}, holder)

	local uiScale = create("UIScale", {}, body)
	local object = { holder = holder, body = body, uiScale = uiScale, width = width, height = height, scale = 1, open = true }

	---Apply a scale to the body and resize the holder to match.
	function object.setScale(scale)
		object.scale = scale
		uiScale.Scale = scale
		holder.Size = UDim2.fromOffset(object.width * scale, object.height * scale)
	end

	---Change the design size of the body.
	function object.setSize(newWidth, newHeight)
		object.width, object.height = newWidth, newHeight
		body.Size = UDim2.fromOffset(newWidth, newHeight)
		holder.Size = UDim2.fromOffset(newWidth * object.scale, newHeight * object.scale)
	end

	---Fade and pop the holder in or out.
	function object.setOpen(open)
		object.open = open

		if open then
			holder.Visible = true
			body.GroupTransparency = 1
			uiScale.Scale = object.scale * 0.94
			tween(body, 0.2, { GroupTransparency = 0 })
			tween(uiScale, 0.22, { Scale = object.scale }, Enum.EasingStyle.Back)
			return
		end

		tween(uiScale, 0.15, { Scale = object.scale * 0.94 })

		tween(body, 0.15, { GroupTransparency = 1 }).Completed:Connect(function()
			if not object.open then
				holder.Visible = false
			end
		end)
	end

	return object
end

---Rebuild the keybind panel from the modules that have a key.
function ZenithHub.refreshPanel()
	local panel = ZenithHub.panel

	if not panel then
		return
	end

	for _, object in ipairs(ZenithHub.panelObjects) do
		object:Destroy()
	end

	table.clear(ZenithHub.panelObjects)

	local names = {}

	for name, keyCode in pairs(AngelHub.keybinds) do
		if keyCode then
			table.insert(names, name)
		end
	end

	table.sort(names)
	panel.setSize(PANEL_WIDTH, 34 + math.max(#names, 1) * 17)

	if #names == 0 then
		table.insert(ZenithHub.panelObjects, createLabel(panel.body, {
			Position = UDim2.fromOffset(10, 28),
			Size = UDim2.new(1, -20, 0, 16),
			Text = "Right click a module to bind",
			Font = FONT_LIGHT,
			TextSize = 11,
			TextColor3 = DIM_COLOR,
		}))

		return
	end

	for index, name in ipairs(names) do
		local centerY = 31.5 + (index - 1) * 17
		local active = AngelHub.values[name] == true

		local dot = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(11.5, centerY),
			Size = UDim2.fromOffset(5, 5),
			BackgroundColor3 = active and WHITE or Color3.fromRGB(62, 62, 62),
			BorderSizePixel = 0,
		}, panel.body)

		addCorner(dot, 4)

		local nameLabel = createLabel(panel.body, {
			Position = UDim2.fromOffset(23, centerY - 8),
			Size = UDim2.fromOffset(PANEL_WIDTH - 70, 16),
			Text = name,
			TextSize = 11,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = active and TEXT_COLOR or Color3.fromRGB(118, 118, 118),
		})

		local keyLabel = createLabel(panel.body, {
			Position = UDim2.fromOffset(0, centerY - 8),
			Size = UDim2.new(1, -11, 0, 16),
			Text = "[" .. tostring(AngelHub.values[name .. " Keybind"]) .. "]",
			Font = FONT_LIGHT,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = active and TEXT_COLOR or Color3.fromRGB(100, 100, 100),
		})

		table.insert(ZenithHub.panelObjects, dot)
		table.insert(ZenithHub.panelObjects, nameLabel)
		table.insert(ZenithHub.panelObjects, keyLabel)
	end
end

---Show or hide the panel depending on the menu and the panel toggle.
function ZenithHub.updatePanel()
	local panel, window = ZenithHub.panel, ZenithHub.window

	if not panel or not window then
		return
	end

	local open = window.open and AngelHub.values["Keybind Panel"] ~= false

	if panel.open ~= open then
		panel.setOpen(open)
	end
end

---Show or hide the window and the keybind panel.
function ZenithHub.setVisible(open)
	ZenithHub.window.setOpen(open)
	ZenithHub.updatePanel()
end

---Get the container a new row goes into.
local function getContainer(parent)
	return AngelHub.sectionBoxes[parent] or parent
end

---Create a layout row inside the current section and register it for search.
---@param className string
---@param parent Instance
---@param name string
---@param height number
---@param plain boolean? Skip search and group registration.
---@return GuiObject
local function createRow(className, parent, name, height, plain)
	local container = getContainer(parent)
	ZenithHub.order = ZenithHub.order + 1

	local row = create(className, {
		Name = name,
		LayoutOrder = ZenithHub.order,
		Size = UDim2.new(1, 0, 0, height),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, container)

	if className == "TextButton" then
		row.Text = ""
		row.AutoButtonColor = false
	end

	if plain then
		return row
	end

	local group = AngelHub.currentGroup

	if group then
		table.insert(group.cards, row)
		row:SetAttribute("GroupHidden", group.collapsed)
		row.Visible = not group.collapsed
	end

	AngelHub.boxRows[container] = AngelHub.boxRows[container] or {}
	table.insert(AngelHub.boxRows[container], row)
	table.insert(AngelHub.searchables, row)
	return row
end

---Style a TextButton as a template button with hover feedback.
local function styleButton(button)
	button.BackgroundTransparency = 0
	button.BackgroundColor3 = CONTROL_COLOR
	button.TextColor3 = TEXT_COLOR
	button.Font = FONT
	button.TextSize = 13

	addCorner(button, 4)
	local stroke = addStroke(button, BORDER_COLOR, 1)
	local hovered = false

	button.MouseEnter:Connect(function()
		hovered = true
		tween(button, 0.12, { BackgroundColor3 = Color3.fromRGB(40, 40, 43) })
		tween(stroke, 0.12, { Color = Color3.fromRGB(80, 80, 84) })
	end)

	button.MouseLeave:Connect(function()
		hovered = false
		tween(button, 0.12, { BackgroundColor3 = CONTROL_COLOR })
		tween(stroke, 0.12, { Color = BORDER_COLOR })
	end)

	button.MouseButton1Down:Connect(function()
		tween(button, 0.05, { BackgroundColor3 = Color3.fromRGB(20, 20, 22) })
	end)

	button.MouseButton1Up:Connect(function()
		tween(button, 0.1, { BackgroundColor3 = hovered and Color3.fromRGB(40, 40, 43) or CONTROL_COLOR })
	end)
end

---Create a titled group box. Rows added to the same column go inside it.
local function addSection(parent, text)
	ZenithHub.order = ZenithHub.order + 1

	local box = create("Frame", {
		Name = text .. " Box",
		LayoutOrder = ZenithHub.order,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, parent)

	addCorner(box, 5)
	addStroke(box, BORDER_COLOR, 1)

	local content = create("Frame", {
		Name = "Content",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, box)

	create("UIPadding", {
		PaddingTop = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 7),
		PaddingLeft = UDim.new(0, 5),
		PaddingRight = UDim.new(0, 5),
	}, content)

	create("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, content)

	local title = createLabel(box, {
		Name = "Title",
		Position = UDim2.fromOffset(5, -8),
		Size = UDim2.fromOffset(0, 16),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 0,
		BackgroundColor3 = WINDOW_COLOR,
		Text = text,
		Font = FONT_LIGHT,
		TextSize = 12,
		TextColor3 = SOFT_COLOR,
	})

	create("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }, title)

	AngelHub.sectionBoxes[parent] = content
	AngelHub.boxContent[box] = content
	table.insert(AngelHub.boxes, box)
	AngelHub.currentGroup = nil
end

---Add a small dim note line inside the current section.
local function addNote(parent, text)
	local row = createRow("Frame", parent, text, 14, true)

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -12, 1, 0),
		Text = text,
		Font = FONT_LIGHT,
		TextSize = 11,
		TextColor3 = DIM_COLOR,
	})

	return row
end

---Add a checkbox row. Modules can be bound to a key with a right click.
local function addToggle(parent, text, keybind, default, isModule)
	local row = createRow("TextButton", parent, text, 18)
	local boxSize = 11
	local center = UDim2.fromOffset(10.5, 9)
	local glows = {}

	for _, glow in ipairs({
		{ extra = 8, rest = 0.92, peak = 0.7, radius = 5 },
		{ extra = 4, rest = 0.8, peak = 0.45, radius = 4 },
	}) do
		glow.frame = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = center,
			Size = UDim2.fromOffset(boxSize + glow.extra, boxSize + glow.extra),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		}, row)

		addCorner(glow.frame, glow.radius)
		table.insert(glows, glow)
	end

	local box = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = center,
		Size = UDim2.fromOffset(boxSize, boxSize),
		BorderSizePixel = 0,
	}, row)

	addCorner(box, 3)
	local stroke = addStroke(box, BORDER_COLOR, 1)
	create("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(190, 190, 190)) }, box)

	createLabel(row, {
		Position = UDim2.fromOffset(21, 0),
		Size = UDim2.new(1, isModule and -78 or -26, 1, 0),
		Text = text == "Auto Get Gun" and "Auto Pickup Gun" or text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local keyLabel

	if isModule then
		keyLabel = createLabel(row, {
			Size = UDim2.new(1, -6, 1, 0),
			Text = "",
			Font = FONT_LIGHT,
			TextSize = 12,
			TextColor3 = DIM_COLOR,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
	end

	local state = default == true
	local hovered = false

	local function getStrokeColor()
		if state then
			return Color3.fromRGB(150, 150, 150)
		end

		return hovered and Color3.fromRGB(120, 120, 124) or BORDER_COLOR
	end

	local function render(animate)
		local boxColor = state and Color3.fromRGB(205, 205, 205) or Color3.fromRGB(24, 24, 24)

		if not animate then
			box.BackgroundColor3 = boxColor
			stroke.Color = getStrokeColor()

			for _, glow in ipairs(glows) do
				glow.frame.BackgroundTransparency = state and glow.rest or 1
			end

			return
		end

		tween(box, 0.15, { BackgroundColor3 = boxColor })
		tween(stroke, 0.15, { Color = getStrokeColor() })

		if not state then
			for _, glow in ipairs(glows) do
				tween(glow.frame, 0.2, { BackgroundTransparency = 1 })
			end

			return
		end

		tween(box, 0.1, { Size = UDim2.fromOffset(boxSize + 3, boxSize + 3) }).Completed:Connect(function()
			tween(box, 0.18, { Size = UDim2.fromOffset(boxSize, boxSize) }, Enum.EasingStyle.Back)
		end)

		for _, glow in ipairs(glows) do
			glow.frame.BackgroundTransparency = glow.peak
			tween(glow.frame, 0.5, { BackgroundTransparency = glow.rest })
		end
	end

	AngelHub.values[text] = state
	AngelHub.defaults[text] = state

	AngelHub.setters[text] = function(value)
		state = value == true
		AngelHub.values[text] = state
		render(true)

		if isModule then
			ZenithHub.refreshPanel()
		end
	end

	if isModule then
		local keybindName = text .. " Keybind"

		local function applyKey(keyName)
			local keyCode = nil

			if keyName and keyName ~= "" then
				for _, item in ipairs(Enum.KeyCode:GetEnumItems()) do
					if item.Name == keyName then
						keyCode = item
						break
					end
				end
			end

			AngelHub.keybinds[text] = keyCode
			AngelHub.values[keybindName] = keyCode and keyName or ""
			keyLabel.Text = keyCode and ("[ " .. keyName .. " ]") or ""
			ZenithHub.refreshPanel()
		end

		AngelHub.defaults[keybindName] = keybind or ""
		AngelHub.setters[keybindName] = applyKey
		applyKey(keybind)

		row.MouseButton2Click:Connect(function()
			if AngelHub.cancelListening then
				AngelHub.cancelListening()
			end

			local previousKey = AngelHub.values[keybindName]
			keyLabel.Text = "[ ... ]"

			AngelHub.cancelListening = function()
				AngelHub.listening = nil
				AngelHub.cancelListening = nil
				applyKey(previousKey)
			end

			AngelHub.listening = function(keyCode)
				AngelHub.listening = nil
				AngelHub.cancelListening = nil

				if keyCode.EnumType ~= Enum.KeyCode then
					return applyKey(previousKey)
				end

				applyKey(keyCode == Enum.KeyCode.Escape and "" or keyCode.Name)
			end
		end)
	end

	row.MouseButton1Click:Connect(function()
		AngelHub.setters[text](not state)
	end)

	row.MouseEnter:Connect(function()
		hovered = true
		tween(stroke, 0.1, { Color = getStrokeColor() })
	end)

	row.MouseLeave:Connect(function()
		hovered = false
		tween(stroke, 0.1, { Color = getStrokeColor() })
	end)

	render(false)
	return row
end

---Add a module toggle (supports a keybind).
local function addModule(parent, text, keybind, default)
	return addToggle(parent, text, keybind, default, true)
end

---Add a numeric slider.
local function addSlider(parent, text, minValue, maxValue, default, decimals)
	local editable = EDITABLE_SLIDERS[text] == true
	local row = createRow("Frame", parent, text, 30)

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -70, 0, 18),
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local valueLabel = create(editable and "TextBox" or "TextLabel", {
		Position = UDim2.new(1, -62, 0, 0),
		Size = UDim2.fromOffset(56, 18),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = tostring(default),
		TextColor3 = MUTED_COLOR,
		Font = FONT_LIGHT,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, row)

	if editable then
		valueLabel.ClearTextOnFocus = false
	end

	local track = create("Frame", {
		Position = UDim2.fromOffset(6, 17),
		Size = UDim2.new(1, -12, 0, 12),
		BackgroundColor3 = TRACK_COLOR,
		BorderSizePixel = 0,
	}, row)

	addCorner(track, 4)
	local trackStroke = addStroke(track, Color3.fromRGB(34, 34, 36), 1)
	addPadding(track, 1)

	local startAlpha = math.clamp((default - minValue) / (maxValue - minValue), 0, 1)

	local fill = create("Frame", {
		Size = UDim2.fromScale(startAlpha, 1),
		BackgroundColor3 = FILL_COLOR,
		BorderSizePixel = 0,
	}, track)

	addCorner(fill, 3)
	create("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(160, 160, 160)) }, fill)

	local hitbox = create("Frame", {
		Position = UDim2.fromOffset(6, 17),
		Size = UDim2.new(1, -12, 0, 12),
		BackgroundTransparency = 1,
	}, row)

	AngelHub.values[text] = default
	AngelHub.defaults[text] = default

	local function setValue(value)
		if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then
			return
		end

		local factor = 10 ^ decimals
		local lower = editable and (text == "Gravity Value" and minValue or -10000) or minValue
		value = math.floor(math.clamp(value, lower, maxValue) * factor + 0.5) / factor

		local alpha = math.clamp((value - minValue) / (maxValue - minValue), 0, 1)
		tween(fill, 0.08, { Size = UDim2.fromScale(alpha, 1) })
		valueLabel.Text = tostring(value)
		AngelHub.values[text] = value
	end

	AngelHub.setters[text] = setValue

	if editable then
		valueLabel.FocusLost:Connect(function()
			local value = tonumber(valueLabel.Text)

			if value then
				AngelHub.setters[text](value)
			else
				valueLabel.Text = tostring(AngelHub.values[text])
			end
		end)
	end

	local slider = {}

	---Update the value from a screen x position.
	function slider.update(positionX)
		local width = track.AbsoluteSize.X

		if width <= 0 then
			return
		end

		setValue(minValue + (maxValue - minValue) * math.clamp((positionX - track.AbsolutePosition.X) / width, 0, 1))
	end

	---Brighten the fill while it is being dragged.
	function slider.grab(active)
		tween(fill, 0.12, { BackgroundColor3 = active and Color3.fromRGB(235, 235, 235) or FILL_COLOR })
	end

	hitbox.InputBegan:Connect(function(input)
		if not isPress(input) then
			return
		end

		ZenithHub.activeSlider = slider
		slider.grab(true)
		slider.update(input.Position.X)
	end)

	row.MouseEnter:Connect(function()
		tween(trackStroke, 0.12, { Color = Color3.fromRGB(70, 70, 74) })
	end)

	row.MouseLeave:Connect(function()
		tween(trackStroke, 0.12, { Color = Color3.fromRGB(34, 34, 36) })
	end)

	return row
end

---Create a dropdown row. Returns the dropdown object.
---@param parent Instance
---@param text string
---@param options table
---@param onChange function?
---@param noSave boolean? Do not register it as a saved setting.
local function createDropdown(parent, text, options, onChange, noSave)
	local row = createRow("Frame", parent, text, 38)
	row.ClipsDescendants = true

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -12, 0, 18),
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local box = create("TextButton", {
		Position = UDim2.fromOffset(6, 17),
		Size = UDim2.new(1, -12, 0, 21),
		BackgroundColor3 = CONTROL_COLOR,
		BorderSizePixel = 0,
		Text = options[1] or "...",
		TextColor3 = TEXT_COLOR,
		Font = FONT,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		AutoButtonColor = false,
	}, row)

	addCorner(box, 4)
	local boxStroke = addStroke(box, BORDER_COLOR, 1)
	create("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 18) }, box)

	createLabel(row, {
		Position = UDim2.new(1, -24, 0, 17),
		Size = UDim2.fromOffset(14, 21),
		Text = "v",
		Font = FONT_LIGHT,
		TextSize = 11,
		TextColor3 = DIM_COLOR,
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	local list = create("ScrollingFrame", {
		Position = UDim2.fromOffset(6, 41),
		Size = UDim2.new(1, -12, 0, 0),
		BackgroundColor3 = CONTROL_COLOR,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, row)

	addCorner(list, 4)
	addStroke(list, Color3.fromRGB(56, 56, 58), 1)
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)
	create("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }, list)

	local dropdown = { row = row, box = box, value = options[1] or "...", options = options, isOpen = false }
	local buttons = {}
	local hovering = {}

	-- Track the mouse with gui events so outside clicks do not depend on screen coordinates.
	local function track(object)
		object.MouseEnter:Connect(function()
			hovering[object] = true
		end)

		object.MouseLeave:Connect(function()
			hovering[object] = nil
		end)
	end

	---Check if the mouse is over the dropdown (box, list or an option).
	function dropdown.isHovered()
		return next(hovering) ~= nil
	end

	track(row)
	track(box)
	track(list)

	local function getListHeight()
		return math.min(#dropdown.options, 7) * 18 + 4
	end

	local function render()
		box.Text = tostring(dropdown.value)

		for option, button in pairs(buttons) do
			button.TextColor3 = option == dropdown.value and WHITE or SOFT_COLOR
		end
	end

	---Close the option list.
	function dropdown.close()
		if not dropdown.isOpen then
			return
		end

		dropdown.isOpen = false
		table.clear(hovering)

		if ZenithHub.openDropdown == dropdown then
			ZenithHub.openDropdown = nil
		end

		tween(row, 0.1, { Size = UDim2.new(1, 0, 0, 38) }).Completed:Connect(function()
			if not dropdown.isOpen then
				list.Visible = false
			end
		end)
	end

	---Open the option list.
	function dropdown.open()
		if ZenithHub.openDropdown then
			ZenithHub.openDropdown.close()
		end

		dropdown.isOpen = true
		ZenithHub.openDropdown = dropdown
		list.Size = UDim2.new(1, -12, 0, getListHeight())
		list.Visible = true
		tween(row, 0.14, { Size = UDim2.new(1, 0, 0, 44 + getListHeight()) })
	end

	---Set the displayed value without validation.
	function dropdown.set(value)
		dropdown.value = tostring(value)
		render()
	end

	---Replace the options of the list.
	function dropdown.setOptions(items)
		for _, button in pairs(buttons) do
			hovering[button] = nil
			button:Destroy()
		end

		table.clear(buttons)
		dropdown.options = items

		if dropdown.isOpen then
			list.Size = UDim2.new(1, -12, 0, getListHeight())
			row.Size = UDim2.new(1, 0, 0, 44 + getListHeight())
		end

		for index, option in ipairs(items) do
			local button = create("TextButton", {
				LayoutOrder = index,
				Size = UDim2.new(1, 0, 0, 18),
				BackgroundTransparency = 1,
				Text = option,
				Font = FONT,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				AutoButtonColor = false,
			}, list)

			create("UIPadding", { PaddingLeft = UDim.new(0, 6) }, button)
			buttons[option] = button
			track(button)

			button.MouseEnter:Connect(function()
				tween(button, 0.1, { TextColor3 = WHITE })
			end)

			button.MouseLeave:Connect(function()
				tween(button, 0.1, { TextColor3 = option == dropdown.value and WHITE or SOFT_COLOR })
			end)

			button.MouseButton1Click:Connect(function()
				dropdown.value = option

				if not noSave then
					AngelHub.values[text] = option
				end

				render()
				dropdown.close()

				if onChange then
					onChange(option)
				end
			end)
		end

		render()
	end

	box.MouseButton1Click:Connect(function()
		if dropdown.isOpen then
			dropdown.close()
		else
			dropdown.open()
		end
	end)

	box.MouseEnter:Connect(function()
		tween(box, 0.12, { BackgroundColor3 = Color3.fromRGB(38, 38, 41) })
		tween(boxStroke, 0.12, { Color = Color3.fromRGB(70, 70, 74) })
	end)

	box.MouseLeave:Connect(function()
		tween(box, 0.12, { BackgroundColor3 = CONTROL_COLOR })
		tween(boxStroke, 0.12, { Color = BORDER_COLOR })
	end)

	dropdown.setOptions(options)

	if noSave then
		return dropdown
	end

	AngelHub.values[text] = dropdown.value
	AngelHub.defaults[text] = dropdown.value

	AngelHub.setters[text] = function(value)
		if not table.find(dropdown.options, value) then
			return
		end

		dropdown.value = value
		AngelHub.values[text] = value
		render()

		if onChange then
			onChange(value)
		end
	end

	AngelHub.cycleOptions[text] = function(items)
		if type(items) ~= "table" then
			return
		end

		local nextOptions = {}

		for _, item in ipairs(items) do
			if type(item) == "string" and item ~= "" and not table.find(nextOptions, item) then
				table.insert(nextOptions, item)
			end
		end

		if #nextOptions == 0 then
			nextOptions = { "Waiting for maps" }
		end

		local selected = AngelHub.values[text]
		dropdown.setOptions(nextOptions)
		AngelHub.setters[text](nextOptions[table.find(nextOptions, selected) or 1])
	end

	return dropdown
end

---Add a dropdown that picks one of a few options.
local function addCycle(parent, text, options, onChange)
	return createDropdown(parent, text, options, onChange, false).row
end

---Add a button. The callback falls back to AngelHub.actions[text].
local function addButton(parent, text, callback)
	local row = createRow("TextButton", parent, text, 21)
	row.Text = text == "Get All Emotes" and "Get All Emotes (local)" or text
	styleButton(row)

	row.MouseButton1Click:Connect(function()
		local action = callback or AngelHub.actions[text]

		if action then
			action()
		end
	end)

	return row
end

---Create a text input row. Returns the row and the TextBox.
local function createInput(parent, text, placeholder, default, noSave)
	local row = createRow("Frame", parent, text, 38)

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -12, 0, 18),
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local box = create("TextBox", {
		Position = UDim2.fromOffset(6, 17),
		Size = UDim2.new(1, -12, 0, 21),
		BackgroundColor3 = CONTROL_COLOR,
		BorderSizePixel = 0,
		Text = default or "",
		PlaceholderText = placeholder or "",
		PlaceholderColor3 = Color3.fromRGB(120, 120, 120),
		TextColor3 = TEXT_COLOR,
		Font = FONT,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
	}, row)

	addCorner(box, 4)
	create("UIPadding", { PaddingLeft = UDim.new(0, 6) }, box)
	local stroke = addStroke(box, BORDER_COLOR, 1)

	box.Focused:Connect(function()
		tween(stroke, 0.12, { Color = Color3.fromRGB(110, 110, 115) })
	end)

	box.FocusLost:Connect(function()
		tween(stroke, 0.12, { Color = BORDER_COLOR })
	end)

	if noSave then
		return row, box
	end

	AngelHub.values[text] = default or ""
	AngelHub.defaults[text] = default or ""

	AngelHub.setters[text] = function(value)
		box.Text = tostring(value)
		AngelHub.values[text] = box.Text
	end

	box:GetPropertyChangedSignal("Text"):Connect(function()
		AngelHub.values[text] = box.Text
	end)

	return row, box
end

---Add a text box setting.
local function addText(parent, text, placeholder, default)
	return (createInput(parent, text, placeholder, default, false))
end

---Add a keybind setting (keyboard key or right/middle mouse button).
local function addKeybind(parent, text, default)
	local row = createRow("Frame", parent, text, 18)

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -90, 1, 0),
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local keyButton = create("TextButton", {
		Position = UDim2.new(1, -90, 0, 0),
		Size = UDim2.fromOffset(84, 18),
		BackgroundTransparency = 1,
		Text = "",
		Font = FONT_LIGHT,
		TextSize = 12,
		TextColor3 = MUTED_COLOR,
		TextXAlignment = Enum.TextXAlignment.Right,
		AutoButtonColor = false,
	}, row)

	local keybindName = text .. " Value"
	AngelHub.defaults[keybindName] = default
	AngelHub.values[keybindName] = default or ""

	local function applyKey(keyName)
		AngelHub.values[keybindName] = keyName or ""
		keyButton.Text = (keyName and keyName ~= "") and ("[ " .. keyName .. " ]") or "[ None ]"
	end

	AngelHub.setters[keybindName] = applyKey
	applyKey(default)

	keyButton.MouseEnter:Connect(function()
		tween(keyButton, 0.1, { TextColor3 = WHITE })
	end)

	keyButton.MouseLeave:Connect(function()
		tween(keyButton, 0.1, { TextColor3 = MUTED_COLOR })
	end)

	keyButton.MouseButton1Click:Connect(function()
		if AngelHub.cancelListening then
			AngelHub.cancelListening()
		end

		local previousKey = AngelHub.values[keybindName]
		keyButton.Text = "[ ... ]"

		AngelHub.cancelListening = function()
			AngelHub.listening = nil
			AngelHub.cancelListening = nil
			applyKey(previousKey)
		end

		AngelHub.listening = function(keyCode)
			AngelHub.listening = nil
			AngelHub.cancelListening = nil
			applyKey(keyCode == Enum.KeyCode.Escape and "" or keyCode.Name)
		end
	end)

	return row
end

---Add a colour setting that cycles through presets.
local function addColor(parent, text, default)
	local row = createRow("Frame", parent, text, 18)

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -50, 1, 0),
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local swatch = create("TextButton", {
		Position = UDim2.new(1, -38, 0, 2),
		Size = UDim2.fromOffset(32, 14),
		BackgroundColor3 = default or COLOR_PRESETS[1],
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
	}, row)

	addCorner(swatch, 3)
	addStroke(swatch, BORDER_COLOR, 1)

	local index = 1
	AngelHub.values[text] = default or COLOR_PRESETS[1]
	AngelHub.defaults[text] = default or COLOR_PRESETS[1]

	AngelHub.setters[text] = function(value)
		swatch.BackgroundColor3 = value
		AngelHub.values[text] = value
	end

	swatch.MouseButton1Click:Connect(function()
		index = index % #COLOR_PRESETS + 1
		AngelHub.setters[text](COLOR_PRESETS[index])
	end)

	return row
end

---Add a selectable list of names (players, ...).
local function addList(parent, text, items, height)
	height = height or 90
	local row = createRow("Frame", parent, text, height + 22)

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -12, 0, 18),
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local scroller = create("ScrollingFrame", {
		Position = UDim2.fromOffset(6, 19),
		Size = UDim2.new(1, -12, 0, height),
		BackgroundColor3 = CONTROL_COLOR,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, row)

	addCorner(scroller, 4)
	addStroke(scroller, BORDER_COLOR, 1)
	create("UIListLayout", { Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder }, scroller)
	create("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2) }, scroller)

	local rows = {}
	AngelHub.values[text] = items[1]
	AngelHub.defaults[text] = items[1]

	local function selectItem(name)
		if name ~= nil and not rows[name] then
			return false
		end

		AngelHub.values[text] = name

		for itemName, itemRow in pairs(rows) do
			itemRow.BackgroundTransparency = itemName == name and 0.2 or 1
			itemRow.TextColor3 = itemName == name and WHITE or SOFT_COLOR
		end
	end

	local function refresh(itemsNow)
		if type(itemsNow) ~= "table" then
			return
		end

		local selected = AngelHub.values[text]

		for _, itemRow in pairs(rows) do
			itemRow:Destroy()
		end

		table.clear(rows)
		local first = nil

		for _, itemName in ipairs(itemsNow) do
			if type(itemName) == "string" and itemName ~= "" and not rows[itemName] then
				local itemRow = create("TextButton", {
					Size = UDim2.new(1, 0, 0, 18),
					BackgroundColor3 = Color3.fromRGB(54, 54, 56),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Text = itemName,
					TextColor3 = SOFT_COLOR,
					Font = FONT,
					TextSize = 12,
					AutoButtonColor = false,
				}, scroller)

				addCorner(itemRow, 3)
				rows[itemName] = itemRow
				first = first or itemName

				itemRow.MouseButton1Click:Connect(function()
					selectItem(itemName)
				end)
			end
		end

		selectItem(rows[selected] and selected or first)
	end

	AngelHub.setters[text] = selectItem
	AngelHub.listOptions[text] = refresh
	refresh(items)
	return row
end

---Add a read-only counter.
local function addCounter(parent, text, default)
	local row = createRow("Frame", parent, text, 18)

	createLabel(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -70, 1, 0),
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local valueLabel = createLabel(row, {
		Position = UDim2.new(1, -66, 0, 0),
		Size = UDim2.fromOffset(60, 18),
		Text = tostring(default or 0),
		TextColor3 = SOFT_COLOR,
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	AngelHub.values[text] = default or 0
	AngelHub.defaults[text] = default or 0
	AngelHub.unsaved[text] = true

	AngelHub.setters[text] = function(value)
		valueLabel.Text = tostring(value)
		AngelHub.values[text] = value
	end

	return row
end

---Start a collapsible group; rows created until endGroup belong to it.
local function beginGroup(parent, text, open)
	local group = { cards = {}, collapsed = not open }
	local button = createRow("TextButton", parent, text .. " Options", 21)
	button.Text = (open and "-  Hide " or "+  Show ") .. text
	styleButton(button)
	button.TextSize = 12
	button.TextColor3 = SOFT_COLOR

	button.MouseButton1Click:Connect(function()
		group.collapsed = not group.collapsed
		button.Text = (group.collapsed and "+  Show " or "-  Hide ") .. text

		for _, card in ipairs(group.cards) do
			card:SetAttribute("GroupHidden", group.collapsed)
			card.Visible = not group.collapsed
		end
	end)

	AngelHub.currentGroup = group
end

---End the current collapsible group.
local function endGroup()
	AngelHub.currentGroup = nil
end

---Create a scrolling column on a page.
---@param page Instance
---@param side string "left" or "right"
local function createColumn(page, side)
	local column = create("ScrollingFrame", {
		Position = side == "left" and UDim2.new(0, 7, 0, 0) or UDim2.new(0.5, 3, 0, 0),
		Size = UDim2.new(0.5, -10, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = SOFT_COLOR,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, page)

	create("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }, column)

	create("UIPadding", {
		PaddingTop = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 2),
		PaddingRight = UDim.new(0, 5),
	}, column)

	return column
end

---Create the main window.
---@return table, Frame, TextBox
local function createWindow(gui)
	local holder = createHolder(gui, WINDOW_WIDTH, WINDOW_HEIGHT)
	local window = holder.body

	addCorner(window, 6)
	addStroke(window, BORDER_COLOR, 1)

	-- Inner container that clips the watermark.
	local container = create("Frame", {
		Position = UDim2.fromOffset(4, 20),
		Size = UDim2.new(1, -8, 1, -25),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, window)

	addCorner(container, 4)
	addStroke(container, BORDER_COLOR, 1)

	createImage(container, ZenithHub.logoAsset, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(379, 355),
		ImageTransparency = 0.93,
	})

	local titleBar = create("Frame", { Size = UDim2.new(1, 0, 0, 19), BackgroundTransparency = 1 }, window)

	createImage(titleBar, ZenithHub.iconAsset, {
		Position = UDim2.fromOffset(5, 4),
		Size = UDim2.fromOffset(13, 11),
	})

	createLabel(titleBar, {
		Position = UDim2.fromOffset(23, 0),
		Size = UDim2.new(1, -170, 0, 19),
		Text = TITLE,
		TextColor3 = WHITE,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local searchBox = create("TextBox", {
		Position = UDim2.new(1, -126, 0, 1),
		Size = UDim2.fromOffset(91, 18),
		BackgroundColor3 = Color3.fromRGB(22, 22, 25),
		BorderSizePixel = 0,
		Text = "",
		PlaceholderText = "Search",
		PlaceholderColor3 = Color3.fromRGB(120, 120, 120),
		TextColor3 = TEXT_COLOR,
		Font = FONT,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
	}, window)

	addCorner(searchBox, 4)
	local searchStroke = addStroke(searchBox, Color3.fromRGB(34, 34, 36), 1)
	create("UIPadding", { PaddingLeft = UDim.new(0, 8) }, searchBox)

	searchBox.Focused:Connect(function()
		tween(searchStroke, 0.12, { Color = Color3.fromRGB(110, 110, 115) })
	end)

	searchBox.FocusLost:Connect(function()
		tween(searchStroke, 0.12, { Color = Color3.fromRGB(34, 34, 36) })
	end)

	-- Close button hides the window; the menu key opens it again.
	local closeButton = create("TextButton", {
		Position = UDim2.new(1, -27, 0, 1),
		Size = UDim2.fromOffset(20, 18),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
	}, window)

	local closeLines = {}

	for _, rotation in ipairs({ 45, -45 }) do
		table.insert(closeLines, create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(9, 1),
			Rotation = rotation,
			BackgroundColor3 = Color3.fromRGB(170, 170, 170),
			BorderSizePixel = 0,
		}, closeButton))
	end

	closeButton.MouseEnter:Connect(function()
		for _, line in ipairs(closeLines) do
			tween(line, 0.12, { BackgroundColor3 = Color3.fromRGB(255, 95, 95) })
		end
	end)

	closeButton.MouseLeave:Connect(function()
		for _, line in ipairs(closeLines) do
			tween(line, 0.12, { BackgroundColor3 = Color3.fromRGB(170, 170, 170) })
		end
	end)

	closeButton.MouseButton1Click:Connect(function()
		ZenithHub.setVisible(false)
	end)

	ZenithHub.statusLabel = createLabel(window, {
		Position = UDim2.new(0, 10, 1, -21),
		Size = UDim2.new(1, -20, 0, 14),
		Text = "",
		Font = FONT_LIGHT,
		TextSize = 11,
		TextColor3 = MUTED_COLOR,
		TextTransparency = 1,
	})

	local tabBar = create("Frame", {
		Position = UDim2.fromOffset(9, 24),
		Size = UDim2.new(1, -18, 0, 22),
		BackgroundColor3 = Color3.fromRGB(21, 21, 23),
		BorderSizePixel = 0,
	}, window)

	addCorner(tabBar, 4)
	addStroke(tabBar, BORDER_COLOR, 1)
	addPadding(tabBar, 1)
	create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, tabBar)

	local pages, buttons = AngelHub.pages, {}
	local currentTab = nil

	---Show a tab page and highlight its button.
	function ZenithHub.selectTab(name)
		if ZenithHub.openDropdown then
			ZenithHub.openDropdown.close()
		end

		currentTab = name

		for tabName, page in pairs(pages) do
			local active = tabName == name

			if active and not page.Visible then
				page.Visible = true
				page.GroupTransparency = 1
				tween(page, 0.2, { GroupTransparency = 0 })
			elseif not active then
				page.Visible = false
			end

			tween(buttons[tabName], 0.15, {
				BackgroundTransparency = active and 0 or 1,
				TextColor3 = active and TEXT_COLOR or Color3.fromRGB(215, 215, 215),
			})
		end
	end

	for index, tabName in ipairs(TAB_NAMES) do
		pages[tabName] = create("CanvasGroup", {
			Position = UDim2.fromOffset(0, 46),
			Size = UDim2.new(1, 0, 1, -68),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Visible = false,
		}, window)

		local button = create("TextButton", {
			LayoutOrder = index,
			Size = UDim2.new(1 / #TAB_NAMES - 0.001, 0, 1, 0),
			BackgroundColor3 = Color3.fromRGB(54, 54, 56),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = tabName,
			TextColor3 = Color3.fromRGB(215, 215, 215),
			Font = FONT,
			TextSize = 13,
			AutoButtonColor = false,
		}, tabBar)

		addCorner(button, 3)
		buttons[tabName] = button

		button.MouseButton1Click:Connect(function()
			ZenithHub.selectTab(tabName)
		end)

		button.MouseEnter:Connect(function()
			if currentTab ~= tabName then
				tween(button, 0.12, { BackgroundTransparency = 0.75, TextColor3 = WHITE })
			end
		end)

		button.MouseLeave:Connect(function()
			if currentTab ~= tabName then
				tween(button, 0.12, { BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(215, 215, 215) })
			end
		end)
	end

	-- Edge and corner handles used to resize the window from different sides.
	local function createHandle(mode, position, size)
		local handle = create("TextButton", {
			Position = position,
			Size = size,
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
		}, window)

		handle.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end

			ZenithHub.resizing = {
				target = holder,
				mode = mode,
				mouse = userInputService:GetMouseLocation(),
				position = holder.holder.Position,
				width = holder.width,
				height = holder.height,
			}
		end)

		return handle
	end

	for _, edge in ipairs({
		{ "e", UDim2.new(1, -4, 0, 22), UDim2.new(0, 4, 1, -44) },
		{ "w", UDim2.new(0, 0, 0, 22), UDim2.new(0, 4, 1, -44) },
		{ "s", UDim2.new(0, 22, 1, -4), UDim2.new(1, -44, 0, 4) },
	}) do
		local handle = createHandle(edge[1], edge[2], edge[3])

		handle.MouseEnter:Connect(function()
			tween(handle, 0.12, { BackgroundTransparency = 0.88 })
		end)

		handle.MouseLeave:Connect(function()
			tween(handle, 0.12, { BackgroundTransparency = 1 })
		end)
	end

	for _, corner in ipairs({
		{ "se", UDim2.new(1, -17, 1, -17), false },
		{ "sw", UDim2.new(0, 5, 1, -17), true },
	}) do
		local grip = createHandle(corner[1], corner[2], UDim2.fromOffset(12, 12))
		local lines = {}

		for step = 1, 3 do
			local distance = step * 4

			table.insert(lines, create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(corner[3] and distance / 2 or 12 - distance / 2, 12 - distance / 2),
				Size = UDim2.fromOffset(distance * 1.414, 1),
				Rotation = corner[3] and 45 or -45,
				BackgroundColor3 = Color3.fromRGB(110, 110, 114),
				BorderSizePixel = 0,
			}, grip))
		end

		grip.MouseEnter:Connect(function()
			for _, line in ipairs(lines) do
				tween(line, 0.12, { BackgroundColor3 = Color3.fromRGB(225, 225, 225) })
			end
		end)

		grip.MouseLeave:Connect(function()
			for _, line in ipairs(lines) do
				tween(line, 0.12, { BackgroundColor3 = Color3.fromRGB(110, 110, 114) })
			end
		end)
	end

	return holder, titleBar, searchBox
end

---Create the keybind list panel.
---@return table
local function createPanel(gui)
	local holder = createHolder(gui, PANEL_WIDTH, 60)
	local panel = holder.body
	panel.BackgroundColor3 = PANEL_COLOR

	addCorner(panel, 4)
	addStroke(panel, Color3.fromRGB(56, 56, 56), 1)
	create("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, panel)

	createLabel(panel, {
		Position = UDim2.fromOffset(10, 7),
		Size = UDim2.fromOffset(100, 16),
		Text = "Keybinds",
		Font = FONT_LIGHT,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(205, 205, 205),
	})

	return holder
end

-- MvSD bridge: teams come from the game's MatchState (same duel + TeamId), so players in other
-- matches are never targeted. Falls back to Roblox teams if the module is unavailable.
local Sharp = { modules = {}, failed = {} }
AngelHub.sharp = Sharp

-- The live match tables ({ matches = PlayerMatches, games = RunningGames }), found in the background
-- so nothing yields inside a render step.
local sources = nil

local function loaded(matches, games)
	if matches and games and matches.Data ~= nil and games.Data ~= nil then
		return { matches = matches, games = games }
	end
	return nil
end

local function findSources()
	-- The game publishes its replicator in its own _G: that copy is the one with data.
	local ok, found = pcall(function()
		local replicator = getrenv()._G.ReplicatorClientReference
		return loaded(replicator.get("PlayerMatches"), replicator.get("RunningGames"))
	end)
	if ok and found then
		return found
	end

	ok, found = pcall(function()
		local globals = require(game:GetService("ReplicatedStorage").Client.Modules.ClientGlobals)
		return loaded(globals.PlayerMatches, globals.RunningGames)
	end)
	return ok and found or nil
end

task.spawn(function()
	local attempts = 0
	while not sources and attempts < 100 do
		attempts += 1
		sources = findSources()
		if not sources then
			if attempts == 5 then
				warn("[ZenithHub] MvSD: match data not found yet, using Roblox teams meanwhile")
			end
			task.wait(3)
		end
	end
end)

local function gameId(player)
	return sources.matches:TryIndex({ tostring(player.UserId) })
end

local function matchRelation(player)
	local id = gameId(localPlayer)
	if id == nil then
		return "Neutral"
	end
	if gameId(player) ~= id then
		return "Other"
	end

	local match = sources.games:TryIndex({ id })
	local participants = match and match.Participants
	local me = participants and participants[tostring(localPlayer.UserId)]
	local them = participants and participants[tostring(player.UserId)]
	if not them then
		return "Other"
	end
	if them.Alive == false and match.Phase ~= "Voting" then
		return "Dead"
	end
	return me and me.TeamId ~= nil and me.TeamId == them.TeamId and "Ally" or "Enemy"
end

function Sharp.module()
	return nil
end

---The character model of a player (Player.Character, or a model named after them in workspace).
local function getCharacter(player)
	if not player then
		return nil
	end

	local character = player.Character
	if character and character.Parent then
		return character
	end

	local fallback = workspace:FindFirstChild(player.Name)
	if fallback and fallback:IsA("Model") and fallback:FindFirstChildOfClass("Humanoid") then
		return fallback
	end

	return character
end

Sharp.getCharacter = getCharacter

---"Ally", "Enemy", "Other" (another duel), "Dead" or "Neutral" (you are not in a match).
function Sharp.relation(player)
	if player == localPlayer then
		return "Ally"
	end

	if sources then
		local ok, relation = pcall(matchRelation, player)
		if ok then
			return relation
		end
	end

	if player.Team and localPlayer.Team and not player.Neutral and not localPlayer.Neutral then
		return player.Team == localPlayer.Team and "Ally" or "Enemy"
	end

	return #game:GetService("Teams"):GetTeams() > 0 and "Neutral" or "Enemy"
end

function Sharp.teamName(player)
	return player.Team and player.Team.Name or nil
end

function Sharp.gameRole()
	return nil
end

function Sharp.localRole()
	return nil
end

---Visual role used by ESP / Chams: Dead, Ally, Enemy or Neutral.
function Sharp.role(player, humanoid)
	if humanoid and humanoid.Health <= 0 then
		return "Dead"
	end

	return Sharp.relation(player)
end

local DEFAULT_COLOURS = {
	Enemy = Color3.fromRGB(255, 70, 70),
	Ally = Color3.fromRGB(70, 255, 120),
	Neutral = Color3.fromRGB(235, 235, 235),
	Dead = Color3.fromRGB(120, 120, 124),
}

function Sharp.colour(role)
	local V = AngelHub.values

	if V["Team Colours"] ~= false and (role == "Ally" or role == "Enemy") then
		return V[role .. " Colour"] or DEFAULT_COLOURS[role]
	end

	return DEFAULT_COLOURS[role] or DEFAULT_COLOURS.Neutral
end

function Sharp.allowed(role)
	if role == "Dead" then
		return false
	end

	if role == "Other" then
		return false
	end

	return not (AngelHub.values["Team Check"] and role == "Ally")
end

---Every other player with a live character: { player, character, humanoid, root }.
function Sharp.targets()
	local list = {}

	for _, player in ipairs(playersService:GetPlayers()) do
		if player ~= localPlayer then
			local character = getCharacter(player)
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and (character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart)

			if humanoid and root and root:IsA("BasePart") and humanoid.Health > 0 then
				table.insert(list, { player = player, character = character, humanoid = humanoid, root = root })
			end
		end
	end

	return list
end

function Sharp.entityTargets()
	return {}
end

---True while a keybind value ("MouseButton2", "Q", ...) is held.
function Sharp.isBindHeld(name)
	if type(name) ~= "string" or name == "" then
		return false
	end

	local ok, held = pcall(function()
		if string.sub(name, 1, 11) == "MouseButton" then
			return userInputService:IsMouseButtonPressed(Enum.UserInputType[name])
		end

		return userInputService:IsKeyDown(Enum.KeyCode[name])
	end)

	return ok and held == true
end

---Screen point the aim features work from: centre when the mouse is locked, else the cursor.
function Sharp.aimOrigin(camera)
	local viewport = camera.ViewportSize

	if userInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
		return Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
	end

	local ok, mouse = pcall(function()
		return userInputService:GetMouseLocation()
	end)

	return ok and mouse or Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
end

-- Where a target will be when a shot or a thrown knife arrives, and which point of it can be seen.
-- Shared by Sharp, MvSD, Duels and MM2 FFA.
-- Each player is predicted in three ways: by speed and gravity, by where they drift on average, and
-- by repeating what they did last time they moved like now (people jump and zigzag with a rhythm).
-- The one that would have hit that player most often in the last seconds is used, and Motion.chance
-- tells how often that was. Movement stops at walls; falls stop at the floor.
local Motion = { samples = {} }
AngelHub.motion = Motion

local HISTORY = 3.6 -- seconds of movement remembered per player
local DRIFT = 0.6 -- seconds used for the average direction
local SIDE, UP = 1.4, 2.2 -- studs a throw may be off and still hit the body
local LAGS = { 3, 6, 10, 15 } -- how far back (samples of 0.03 s) two moments are compared

-- Body points checked per frame when no part's centre is visible (whole server / one player).
local FRAME_POINTS, PLAYER_POINTS = 160, 48
local pointsLeft = FRAME_POINTS

---Measure how every target really moves. Call once per frame.
function Motion.step(targets)
	pointsLeft = FRAME_POINTS
	local now = os.clock()
	for _, target in ipairs(targets) do
		local root = target.root
		local position = root.Position
		local assembly = root.AssemblyLinearVelocity or Vector3.new()
		local sample = Motion.samples[root]
		local dt = sample and now - sample.time or math.huge

		if dt > 0.25 or (position - sample.position).Magnitude > 150 * dt + 1 then
			-- New, or teleported: what it did before says nothing.
			sample = { time = now, position = position, velocity = assembly, history = {}, scores = {} }
			Motion.samples[root] = sample
		elseif dt > 0.002 then
			local measured = (position - sample.position) / dt
			sample.velocity += (measured - sample.velocity) * (1 - math.exp(-dt / 0.06))
			sample.position, sample.time = position, now
		end

		local history = sample.history
		local last = history[#history]
		if not last or now - last.time >= 0.03 then
			local velocity = Motion.velocity(root)
			table.insert(history, { time = now, position = position, velocity = velocity })
			while history[1] and now - history[1].time > HISTORY do
				table.remove(history, 1)
			end
			if now - (sample.scored or 0) > 0.12 then
				sample.scored, sample.scores = now, {}
			end
		end
	end

	for root, sample in pairs(Motion.samples) do
		if now - sample.time > 2 then
			Motion.samples[root] = nil
		end
	end
end

---The replicated velocity reacts first, but the measured one wins when they disagree.
function Motion.velocity(root)
	local assembly = root.AssemblyLinearVelocity or Vector3.new()
	local sample = Motion.samples[root]
	if sample and os.clock() - sample.time < 0.25 and (assembly - sample.velocity).Magnitude > 8 then
		return sample.velocity
	end
	return assembly
end

---Average horizontal velocity at history[index] over the last DRIFT seconds, nil without enough data.
local function driftAt(history, index)
	local here = history[index]
	for before = index - 1, 1, -1 do
		local span = here.time - history[before].time
		if span >= DRIFT or (before == 1 and span >= DRIFT * 0.5) then
			local move = here.position - history[before].position
			return Vector3.new(move.X, 0, move.Z) / span
		end
	end
	return nil
end

local function flatten(vector)
	return Vector3.new(vector.X, 0, vector.Z)
end

---Position at a fractional index of the history.
local function positionAt(history, index)
	local low = math.clamp(math.floor(index), 1, #history)
	local high = math.min(low + 1, #history)
	return history[low].position:Lerp(history[high].position, math.clamp(index - low, 0, 1))
end

---Past moment most like history[index] whose next `ahead` samples are already known, or nil.
local function similarMoment(history, index, ahead)
	local reach = LAGS[#LAGS]
	if index <= reach then
		return nil
	end
	local shape = {}
	for slot, lag in ipairs(LAGS) do
		shape[slot] = history[index].position - history[index - lag].position
	end

	local best, bestDifference = nil, math.huge
	for candidate = math.floor(index - ahead) - 1, reach + 1, -1 do
		local here, difference = history[candidate].position, 0
		for slot, lag in ipairs(LAGS) do
			difference += (here - history[candidate - lag].position - shape[slot]).Magnitude
			if difference >= bestDifference then
				break
			end
		end
		if difference < bestDifference then
			best, bestDifference = candidate, difference
		end
	end
	return best
end

local function samplesPerSecond(history)
	local span = #history > 1 and history[#history].time - history[1].time or 0
	return span > 0 and (#history - 1) / span or 30
end

---How often each way of predicting `time` seconds ahead would have hit this player lately.
local function score(sample, time)
	local slot = math.clamp(math.floor(time / 0.1 + 0.5), 1, 10)
	local known = sample.scores[slot]
	if known then
		return known
	end

	local history = sample.history
	local ahead = slot * 0.1 * samplesPerSecond(history)
	local totals = { speed = 0, drift = 0, pattern = 0, fall = 0, level = 0, patternUp = 0 }
	local function tally(name, miss, allowed)
		-- Nearly a hit or nothing; the small share of the distance only breaks ties.
		totals[name] += (miss <= allowed and 1 or 0) - math.min(miss, 20) * 0.004
	end
	local count, patterns = 0, 0
	local floor, sum = math.huge, 0
	for _, entry in ipairs(history) do
		floor = math.min(floor, entry.position.Y)
		sum += entry.position.Y
	end
	sample.level = #history > 0 and sum / #history or nil

	-- Recent moments first; a stride keeps it cheap.
	for index = math.floor(#history - ahead), 2, -4 do
		local from, to = history[index], positionAt(history, index + ahead)
		local drift = driftAt(history, index)
		if drift then
			local span = slot * 0.1
			local moved = to - from.position
			local flat, up = flatten(moved), moved.Y
			count += 1
			tally("speed", (flatten(from.velocity) * span - flat).Magnitude, SIDE)
			tally("drift", (drift * span - flat).Magnitude, SIDE)

			local fall = 0
			if math.abs(from.velocity.Y) > 2 then
				fall = math.max(from.velocity.Y * span - 0.5 * workspace.Gravity * span * span, floor - from.position.Y)
			end
			tally("fall", math.abs(fall - up), UP)
			tally("level", math.abs(sample.level - from.position.Y - up), UP)

			local like = similarMoment(history, index, ahead)
			if like then
				local then_ = positionAt(history, like + ahead) - history[like].position
				patterns += 1
				tally("pattern", (flatten(then_) - flat).Magnitude, SIDE)
				tally("patternUp", math.abs(then_.Y - up), UP)
			end
		end
	end

	local result = { side = "speed", up = "fall", chance = 1 }
	if count >= 3 then
		local function average(name)
			if name == "pattern" or name == "patternUp" then
				return patterns >= 3 and totals[name] / patterns or -math.huge
			end
			return totals[name] / count
		end
		local function pick(names)
			local best = names[1]
			for _, name in ipairs(names) do
				-- Simple movement wins unless another way is clearly better.
				if average(name) > average(best) + 0.12 then
					best = name
				end
			end
			return best, average(best)
		end
		local side, up
		result.side, side = pick({ "speed", "drift", "pattern" })
		result.up, up = pick({ "fall", "level", "patternUp" })
		result.chance = math.clamp(side, 0, 1) * math.clamp(up, 0, 1)
	end
	sample.scores[slot] = result
	return result
end

---Chance (0-1) that a throw arriving in `time` seconds hits this player.
---1 while there is not enough history to tell.
function Motion.chance(target, time)
	local sample = Motion.samples[target.root]
	return sample and time > 0.03 and score(sample, time).chance or 1
end

---Function (seconds) -> how far the target will have moved by then.
function Motion.predictor(target)
	local root, humanoid = target.root, target.humanoid
	local sample = Motion.samples[root]
	local now = os.clock()
	if sample and sample.predictor and now - sample.predictorTime < 0.015 then
		return sample.predictor
	end

	local velocity = Motion.velocity(root)
	local flat = flatten(velocity)
	local drift = sample and driftAt(sample.history, #sample.history) or nil
	local start = root.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { target.character, getCharacter(localPlayer), workspace.CurrentCamera }
	params.RespectCanCollide = true
	params.IgnoreWater = true

	local maxTravel = math.huge
	if flat.Magnitude > 1 then
		local wall = workspace:Raycast(start, flat * 1.5, params)
		if wall then
			maxTravel = math.max(0, (wall.Position - start).Magnitude - 1)
		end
	end

	-- Other players' humanoid states are not reliable on your screen, so look at the floor too.
	local airborne, lowest = false, -math.huge
	if humanoid then
		local ok, state = pcall(function()
			return humanoid:GetState()
		end)
		airborne = ok and (state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall)

		if airborne or math.abs(velocity.Y) > 2 then
			local floor = workspace:Raycast(start, Vector3.new(0, -200, 0), params)
			if floor then
				local standing = (tonumber(humanoid.HipHeight) or 2) + root.Size.Y / 2
				if target.character:FindFirstChild("Torso") then
					standing += 2 -- R6 legs are not part of HipHeight
				end
				local gap = start.Y - floor.Position.Y - standing
				lowest = math.min(0, -gap)
				airborne = airborne or gap > 0.7 or velocity.Y > 25
			end
		end
	end

	local likes = {} -- the similar past moment is looked up once per tenth of a second of flight
	local function repeated(time)
		local history = sample.history
		local rate = samplesPerSecond(history)
		local slot = math.ceil(time / 0.1)
		if likes[slot] == nil then
			likes[slot] = similarMoment(history, #history, slot * 0.1 * rate + 1) or false
		end
		local like = likes[slot]
		if not like then
			return nil
		end
		like += (now - history[#history].time) * rate
		return positionAt(history, like + time * rate) - positionAt(history, like)
	end

	local function predict(time)
		local how = sample and time > 0.03 and score(sample, time) or nil
		local pattern = how and (how.side == "pattern" or how.up == "patternUp") and repeated(time) or nil

		local move = flat * time
		if how and how.side == "pattern" and pattern then
			move = flatten(pattern)
		elseif how and how.side == "drift" and drift then
			move = drift * time
		end
		if move.Magnitude > maxTravel then
			move = move.Unit * maxTravel
		end

		local up = 0
		if how and how.up == "patternUp" and pattern then
			up = pattern.Y
		elseif how and how.up == "level" and sample.level then
			up = sample.level - start.Y
		elseif airborne then
			up = math.max(velocity.Y * time - 0.5 * workspace.Gravity * time * time, lowest)
		elseif math.abs(velocity.Y) > 1 then
			up = velocity.Y * math.min(time, 0.5) -- stairs and ramps
		end
		return move + Vector3.new(0, up, 0)
	end

	if sample then
		sample.predictor, sample.predictorTime = predict, now
	end
	return predict
end

---------------------------------------------------------------- Smallest visible point
-- A part's aim point is its centre, or the uncovered spot found by Visible.find.
local Visible = {}
AngelHub.visible = Visible

local spots = setmetatable({}, { __mode = "k" }) -- part -> spot in the part's own space
local remembered = setmetatable({}, { __mode = "k" }) -- character -> { part, spot, cursor }

local GRID = {}
for _, spot in ipairs({
	{ 0, 0.45, 0 }, { 0.45, 0, 0 }, { -0.45, 0, 0 }, { 0, -0.45, 0 }, { 0, 0, 0.45 }, { 0, 0, -0.45 },
	{ 0.42, 0.42, 0.42 }, { -0.42, 0.42, 0.42 }, { 0.42, 0.42, -0.42 }, { -0.42, 0.42, -0.42 },
	{ 0.42, -0.42, 0.42 }, { -0.42, -0.42, 0.42 }, { 0.42, -0.42, -0.42 }, { -0.42, -0.42, -0.42 },
}) do
	table.insert(GRID, Vector3.new(spot[1], spot[2], spot[3]))
end

---Where to aim at this part right now.
function Visible.point(part)
	local spot = spots[part]
	return spot and part.CFrame:PointToWorldSpace(spot) or part.Position
end

---Aim at the centre of this part again, or at a spot given by Visible.spot.
function Visible.reset(part, spot)
	spots[part] = spot
end

function Visible.spot(part)
	return spots[part]
end

---First part of `parts` the weapon can reach: centres first, then their edges and corners, so a
---single uncovered corner is enough. `test(part)` must check Visible.point(part) from `from`.
function Visible.find(character, parts, from, test)
	for _, part in ipairs(parts) do
		spots[part] = nil
		if test(part) then
			return part
		end
	end
	if #parts == 0 then
		return nil
	end

	local memory = remembered[character]
	if not memory then
		memory = { cursor = 0 }
		remembered[character] = memory
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local function try(part, spot)
		pointsLeft -= 1
		spots[part] = spot
		if test(part) then
			-- Rounded parts do not fill their box: the spot has to be on the body itself.
			params.FilterDescendantsInstances = { part }
			local point = Visible.point(part)
			if workspace:Raycast(from, (point - from) * 1.05 + (point - from).Unit, params) then
				memory.part, memory.spot = part, spot
				return true
			end
		end
		spots[part] = nil
		return false
	end

	if memory.part and memory.part.Parent and table.find(parts, memory.part) and try(memory.part, memory.spot) then
		return memory.part
	end
	memory.part = nil

	-- The search goes on where it stopped last frame, so many hidden players never cost frames.
	local total = #parts * #GRID
	for _ = 1, math.min(PLAYER_POINTS, total, pointsLeft) do
		local index = memory.cursor % total
		memory.cursor = index + 1
		local part = parts[index % #parts + 1]
		if try(part, GRID[index // #parts + 1] * part.Size) then
			return part
		end
	end
	return nil
end
-- Independent Extra movement: only Fly, Speed and Gravity are connected.
local function installMovementFeatures(screenGui)
    local V = AngelHub.values
    local initialGravity = workspace.Gravity
    local stopped = false
    local fly = {velocity=Vector3.zero, up={}, down={}, burst=0}
    local speed = {velocity=Vector3.zero, sprintKey=nil, touch={}, burst=0}
    local mm2 = game.PlaceId == 142823291
    local gravity = {}
    local function parts()
        local character=getCharacter(localPlayer)
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if not humanoid or humanoid.Health<=0 or not root or not root:IsA("BasePart") then return end
        return character,humanoid,root
    end
    local function number(name,default)
        local n=tonumber(V[name]);if not n or n~=n or math.abs(n)==math.huge then return default end
        return n
    end
    local function slide(character,root,velocity,dt)
        if velocity.Magnitude<.001 then return velocity end
        local ok,hit=pcall(function()
            local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances={character};params.RespectCanCollide=true;params.IgnoreWater=true
            local step=velocity*math.min(dt,.1)
            if workspace.Blockcast then return workspace:Blockcast(root.CFrame,root.Size*.9,step,params) end
            return workspace:Raycast(root.Position,step,params)
        end)
        if not ok then return Vector3.zero end
        if not hit then return velocity end
        local normal=hit.Normal
        if not normal then return Vector3.zero end
        local dot=velocity:Dot(normal)
        return dot<0 and velocity-normal*dot or velocity
    end
    local function releaseVelocity(owner)
        if owner.root and owner.applied then pcall(function()
            if owner.root.AssemblyLinearVelocity==owner.applied then
                local y=owner.preserveY and owner.applied.Y or math.min(owner.applied.Y,0)
                owner.root.AssemblyLinearVelocity=Vector3.new(0,y,0)
            end
        end) end
        owner.root=nil;owner.applied=nil;owner.velocity=Vector3.zero
    end
    local function applyVelocity(owner,root,value,preserveY)
        if owner.root and owner.root~=root then releaseVelocity(owner) end
        root.AssemblyLinearVelocity=value
        owner.root=root;owner.applied=value;owner.preserveY=preserveY
    end
    local function restoreSpeed()
        if speed.humanoid and speed.appliedWalk~=nil then pcall(function()
            if speed.humanoid.WalkSpeed==speed.appliedWalk then speed.humanoid.WalkSpeed=speed.oldWalk end
        end) end
        speed.humanoid=nil;speed.oldWalk=nil;speed.appliedWalk=nil
    end
    local function writeSpeed(humanoid,value)
        if speed.humanoid~=humanoid then restoreSpeed();speed.humanoid=humanoid;speed.oldWalk=humanoid.WalkSpeed end
        if speed.appliedWalk~=nil and humanoid.WalkSpeed~=speed.appliedWalk then speed.oldWalk=humanoid.WalkSpeed end
        if humanoid.WalkSpeed~=value then humanoid.WalkSpeed=value end
        speed.appliedWalk=value
    end
    local function skipBurst(owner,dt,interval)
        if interval<=0 then owner.burst=0;return false end
        owner.burst+=dt
        if owner.burst>=interval then owner.burst=0;return true end
        return false
    end
    local function clearFlyInput()
        table.clear(fly.up);table.clear(fly.down)
    end
    local function removePlatform()
        if fly.platform then pcall(function()fly.platform:Destroy()end);fly.platform=nil end
    end
    local function removeButtons()
        if fly.buttons then pcall(function()fly.buttons:Destroy()end);fly.buttons=nil end
    end
    local function makeButtons()
        if not userInputService.TouchEnabled or fly.buttons then return end
        local frame=create("Frame",{Name="AngelHubFlyControls",Size=UDim2.fromScale(1,1),BackgroundTransparency=1},screenGui)
        fly.buttons=frame
        for _,spec in ipairs({{"Up","+",-152,fly.up},{"Down","-",-96,fly.down}}) do
            local button=create("TextButton",{Name=spec[1],Text=spec[2],Size=UDim2.fromOffset(48,48),
                Position=UDim2.new(1,-70,1,spec[3]),TextSize=18,TextColor3=Color3.fromRGB(255,255,255),
                BackgroundColor3=Color3.fromRGB(25,25,25),BackgroundTransparency=.3,ZIndex=31},frame)
            create("UICorner",{CornerRadius=UDim.new(0,8)},button)
            local held=spec[4]
            button.InputBegan:Connect(function(input)
                if not stopped and V["Enable Fly"] and (input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1) then held[input]=true end
            end)
            button.InputEnded:Connect(function(input)held[input]=nil end)
        end
    end
    local function clearSprintTrail()
        if speed.trail then pcall(function()speed.trail:Destroy()end);speed.trail=nil end
        if speed.left then pcall(function()speed.left:Destroy()end);speed.left=nil end
        if speed.right then pcall(function()speed.right:Destroy()end);speed.right=nil end
        speed.trailRoot=nil
    end
    local windowFocused = true
    local function isSprintBindingHeld()
        if not windowFocused or AngelHub.listening or userInputService:GetFocusedTextBox() then return false end
        local keyName = V["Sprint Key Value"]
        if type(keyName) ~= "string" or keyName == "" then return false end
        if type(userInputService.IsKeyDown) == "function" then
            local okKey, keyEnum = pcall(function() return Enum.KeyCode[keyName] end)
            if okKey and keyEnum then
                local okDown, down = pcall(userInputService.IsKeyDown, userInputService, keyEnum)
                if okDown and down == true then return true end
            end
        end
        if type(userInputService.IsMouseButtonPressed) == "function" then
            local okBtn, btnEnum = pcall(function() return Enum.UserInputType[keyName] end)
            if okBtn and btnEnum then
                local okDown, down = pcall(userInputService.IsMouseButtonPressed, userInputService, btnEnum)
                if okDown and down == true then return true end
            end
        end
        return false
    end
    local function sprintHeld()
        return mm2 and ((speed.sprintKey~=nil and speed.sprintKey==V["Sprint Key Value"]) or isSprintBindingHeld() or next(speed.touch)~=nil)
    end
    local function updateSprintTrail(root,moving)
        if speed.trailRoot~=root then clearSprintTrail() end
        if not speed.trail then
            local left=Instance.new("Attachment");speed.left=left;left.Name="AngelSprintLeft"
            left.Position=Vector3.new(-.8,-.5,.75);left.Parent=root
            local right=Instance.new("Attachment");speed.right=right;right.Name="AngelSprintRight"
            right.Position=Vector3.new(.8,-.5,.75);right.Parent=root
            local trail=Instance.new("Trail");speed.trail=trail;trail.Name="AngelSprintTail"
            trail.Attachment0=left;trail.Attachment1=right
            trail.Color=ColorSequence.new(Color3.fromRGB(255,220,55),Color3.fromRGB(175,115,20))
            trail.Lifetime=.38;trail.LightEmission=.25;trail.FaceCamera=true
            trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.2),NumberSequenceKeypoint.new(1,1)})
            trail.Parent=root;speed.trailRoot=root
        end
        speed.trail.Enabled=moving
    end
    local function stopSprintIfReleased()
        if sprintHeld() then return end
        clearSprintTrail()
        if not V["Enable Speed"] then restoreSpeed();releaseVelocity(speed) end
    end
    local function speedStep(dt)
        local sprint=sprintHeld()
        if not V["Enable Speed"] and not sprint then restoreSpeed();releaseVelocity(speed);clearSprintTrail();return end
        if V["Enable Fly"] then restoreSpeed();releaseVelocity(speed);clearSprintTrail();return end
        local character,humanoid,root=parts()
        if not character or root.Anchored or humanoid.Sit or humanoid.SeatPart then
            restoreSpeed();releaseVelocity(speed);clearSprintTrail();return
        end
        local move=humanoid.MoveDirection
        if sprint then updateSprintTrail(root,move.Magnitude>.05) else clearSprintTrail() end
        -- The MM2 sprint action also works with Speed OFF; release restores the prior WalkSpeed.
        if not V["Enable Speed"] then
            releaseVelocity(speed)
            local baseline=speed.humanoid==humanoid and speed.oldWalk or humanoid.WalkSpeed
            writeSpeed(humanoid,math.max(tonumber(baseline) or 16,30))
            return
        end
        local mode=V["Speed Mode"]
        local value=math.clamp(number("Speed Value",54),-10000,250)
        if sprint then value=math.max(value,30) end
        if V["Speed Auto Jump"] and move.Magnitude>.01 and humanoid.FloorMaterial~=Enum.Material.Air then humanoid.Jump=true end
        if mode=="WalkSpeed" and value>=0 then releaseVelocity(speed);writeSpeed(humanoid,value);return end
        -- Character controllers can overwrite physics velocity each frame. Keep
        -- a matching local WalkSpeed while using positive Velocity, too; restore
        -- the previous value on disable, mode change, respawn or Fly priority.
        if mode=="Velocity" and value>=0 then writeSpeed(humanoid,value) else restoreSpeed() end
        local target=Vector3.new(move.X*value,0,move.Z*value)
        local response=math.max(number("Speed Response",1),.05)
        local braking=math.max(number("Speed Braking",.2),0)
        local rate=move.Magnitude>.01 and 12*response or (braking<=.001 and 10000 or 1/braking)
        speed.velocity=speed.velocity:Lerp(target,1-math.exp(-rate*dt))
        local desired=speed.velocity
        if V["Speed Wall Check"] then desired=slide(character,root,desired,dt) end
        if skipBurst(speed,dt,number("Speed Burst Delay",.1)) then return end
        if mode=="CFrame" then
            releaseVelocity(speed);speed.velocity=desired
            root.CFrame=root.CFrame+desired*dt
        else
            local y=V["Speed Keep Vertical"] and root.AssemblyLinearVelocity.Y or 0
            applyVelocity(speed,root,Vector3.new(desired.X,y,desired.Z),true)
        end
    end
    local function flyStep(dt)
        if not V["Enable Fly"] then return end
        local character,humanoid,root=parts()
        if not character or root.Anchored or humanoid.Sit or humanoid.SeatPart then
            releaseVelocity(fly);removePlatform();fly.hoverY=nil;clearFlyInput();return
        end
        local up=next(fly.up)~=nil;local down=next(fly.down)~=nil
        local vertical=(up and 1 or 0)-(down and 1 or 0)
        local move=humanoid.MoveDirection
        local flat=Vector3.new(move.X,0,move.Z)
        if flat.Magnitude>1 then flat=flat.Unit end
        local h=math.clamp(number("Fly Horizontal Speed",173),-10000,250)
        local v=math.clamp(number("Fly Vertical Speed",60),-10000,250)
        local desired=flat*h+Vector3.new(0,vertical*v,0)
        local float=V["Fly Float"]
        if float=="Hover" and vertical==0 then
            fly.hoverY=fly.hoverY or root.Position.Y
            desired=Vector3.new(desired.X,math.clamp((fly.hoverY-root.Position.Y)*8,-math.abs(v),math.abs(v)),desired.Z)
        else fly.hoverY=nil end
        local alpha=1-math.exp(-10*math.max(number("Fly Response Multiplier",1),.05)*dt)
        fly.velocity=fly.velocity:Lerp(desired,alpha)
        local velocity=fly.velocity
        if V["Fly Wall Check"] then velocity=slide(character,root,velocity,dt) end
        if float=="Platform" then
            if not fly.platform then
                local platform=Instance.new("Part");platform.Name="AngelFlyPlatform";platform.Size=Vector3.new(6,1,6)
                platform.Transparency=1;platform.Anchored=true;platform.CanCollide=true;platform.CanTouch=false;platform.CanQuery=false
                platform.Parent=workspace;fly.platform=platform
            end
            fly.platform.CFrame=CFrame.new(root.Position-Vector3.new(0,humanoid.HipHeight+root.Size.Y/2+.5,0))
        else removePlatform() end
        if V["Fly Face Camera"] and workspace.CurrentCamera then
            local look=workspace.CurrentCamera.CFrame.LookVector;local direction=Vector3.new(look.X,0,look.Z)
            if direction.Magnitude>.001 then root.CFrame=CFrame.lookAt(root.Position,root.Position+direction) end
        end
        if skipBurst(fly,dt,number("Fly Burst Interval",.2)) then return end
        if V["Fly Method"]=="CFrame" then
            applyVelocity(fly,root,Vector3.zero,false)
            root.CFrame=root.CFrame+velocity*dt
        else applyVelocity(fly,root,velocity,false) end
    end
    local function restoreWorldGravity()
        if gravity.applied~=nil then pcall(function()
            if workspace.Gravity==gravity.applied then workspace.Gravity=gravity.before end
        end) end
        gravity.applied=nil;gravity.before=nil
    end
    local function clearForce()
        if gravity.force then pcall(function()gravity.force:Destroy()end);gravity.force=nil end
        if gravity.attachment then pcall(function()gravity.attachment:Destroy()end);gravity.attachment=nil end
    end
    local function gravityStep()
        if not V["Enable Gravity"] then return end
        local value=math.clamp(number("Gravity Value",initialGravity),-500,500)
        if V["Gravity Method"]~="Force" then
            clearForce()
            if gravity.applied==nil or workspace.Gravity~=gravity.applied then gravity.before=workspace.Gravity end
            if workspace.Gravity~=value then workspace.Gravity=value end
            gravity.applied=value
        else
            restoreWorldGravity()
            local _,_,root=parts()
            if not root or root.Anchored then clearForce();return end
            if not gravity.attachment or gravity.attachment.Parent~=root then
                clearForce()
                local attachment=Instance.new("Attachment");attachment.Name="AngelGravityAtt";attachment.Parent=root
                gravity.attachment=attachment
                local force=Instance.new("VectorForce");force.Name="AngelGravityForce";force.Attachment0=attachment
                force.RelativeTo=Enum.ActuatorRelativeTo.World;force.ApplyAtCenterOfMass=true;force.Parent=root
                gravity.attachment,gravity.force=attachment,force
            end
            gravity.force.Force=Vector3.new(0,root.AssemblyMass*(workspace.Gravity-value),0)
        end
    end
    local oldFly=AngelHub.setters["Enable Fly"]
    AngelHub.setters["Enable Fly"]=function(value)
        local on=value==true and not stopped
        oldFly(on);releaseVelocity(fly);removePlatform();clearFlyInput();fly.hoverY=nil;fly.burst=0
        if on then makeButtons() else removeButtons() end
    end
    local oldSpeed=AngelHub.setters["Enable Speed"]
    AngelHub.setters["Enable Speed"]=function(value)
        oldSpeed(value==true and not stopped);restoreSpeed();releaseVelocity(speed);speed.burst=0
    end
    for _,name in ipairs({"Fly Up Key Value","Fly Down Key Value","Sprint Key Value"}) do
        local old=AngelHub.setters[name]
        if old then AngelHub.setters[name]=function(value)
            old(value)
            if name=="Sprint Key Value" then speed.sprintKey=nil;table.clear(speed.touch);stopSprintIfReleased()
            else clearFlyInput() end
        end end
    end
    local oldGravity=AngelHub.setters["Enable Gravity"]
    AngelHub.setters["Enable Gravity"]=function(value)
        oldGravity(value==true and not stopped);clearForce();restoreWorldGravity()
    end
    AngelHub.resetGravity=function()
        if stopped then return end
        AngelHub.setters["Gravity Value"](initialGravity)
        if not V["Enable Gravity"] then workspace.Gravity=initialGravity end
    end
    if mm2 and userInputService.TouchEnabled then
        local button=create("TextButton",{Name="AngelHubSprintButton",Text="SPRINT",Size=UDim2.fromOffset(72,48),
            Position=UDim2.new(1,-158,1,-96),TextSize=14,TextColor3=Color3.fromRGB(255,255,255),
            BackgroundColor3=Color3.fromRGB(25,25,25),BackgroundTransparency=.3,ZIndex=31},screenGui)
        create("UICorner",{CornerRadius=UDim.new(0,8)},button)
        button.InputBegan:Connect(function(input)
            if not stopped and (input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1) then speed.touch[input]=true end
        end)
        button.InputEnded:Connect(function(input)speed.touch[input]=nil;stopSprintIfReleased() end)
    end
    connectInput(userInputService.InputBegan,function(input,processed)
        windowFocused=true
        if stopped or AngelHub.listening or userInputService:GetFocusedTextBox() then return end
        local isKeyboard=input.UserInputType==Enum.UserInputType.Keyboard
        local name=(isKeyboard and input.KeyCode and input.KeyCode.Name) or (input.UserInputType and input.UserInputType.Name)
        if not name or name=="" or name=="Unknown" then return end
        if mm2 and name==V["Sprint Key Value"] then speed.sprintKey=name end
        if processed or not isKeyboard then return end
        if V["Enable Fly"] and name==V["Fly Up Key Value"] then fly.up[input.KeyCode]=true end
        if V["Enable Fly"] and name==V["Fly Down Key Value"] then fly.down[input.KeyCode]=true end
    end)
    connectInput(userInputService.InputEnded,function(input)
        local keyName=input.KeyCode and input.KeyCode.Name
        local typeName=input.UserInputType and input.UserInputType.Name
        if input.KeyCode then
            fly.up[input.KeyCode]=nil;fly.down[input.KeyCode]=nil
        end
        if speed.sprintKey and (keyName==speed.sprintKey or typeName==speed.sprintKey) then
            speed.sprintKey=nil;stopSprintIfReleased()
        end
        fly.up[input]=nil;fly.down[input]=nil
        if speed.touch[input] then speed.touch[input]=nil;stopSprintIfReleased() end
    end)
    local function clearKeys()windowFocused=false;clearFlyInput();speed.sprintKey=nil;table.clear(speed.touch);stopSprintIfReleased() end
    connectInput(userInputService.WindowFocusReleased,clearKeys)
    if userInputService.WindowFocused then connectInput(userInputService.WindowFocused,function()windowFocused=true end) end
    connectInput(userInputService.TextBoxFocused,function()clearFlyInput();speed.sprintKey=nil;table.clear(speed.touch);stopSprintIfReleased() end)
    local function runMovement(step,name,dt)
        if not V[name] then return end
        local ok,err=pcall(step,dt)
        if not ok then warn("Angel Hub "..name..": "..tostring(err));AngelHub.setters[name](false) end
    end
    local wasSprinting=false
    -- Off-thread: movement runs on its own thread, not on Heartbeat.
    local movementTask = TaskManager:Connect(function(delta)
        local dt=math.clamp(tonumber(delta) or 0,0,.1)
        if dt<=0 then return end
        local sprinting=sprintHeld()
        if V["Enable Speed"] or sprinting then
            local ok,err=pcall(speedStep,dt)
            if not ok then
                warn("Angel Hub Speed/Sprint: "..tostring(err));speed.sprintKey=nil;table.clear(speed.touch)
                clearSprintTrail();AngelHub.setters["Enable Speed"](false)
            end
        elseif wasSprinting then
            stopSprintIfReleased()
        end
        wasSprinting=sprinting
        runMovement(flyStep,"Enable Fly",dt)
        runMovement(gravityStep,"Enable Gravity",dt)
    end, 0, "Movement", function(err)
        warn("Angel Hub Movement: "..tostring(err))
    end)
    screenGui.Destroying:Connect(function()
        stopped=true;movementTask:Disconnect();clearKeys();removeButtons();removePlatform();releaseVelocity(fly);releaseVelocity(speed)
        clearSprintTrail();restoreSpeed();clearForce();restoreWorldGravity();AngelHub.resetGravity=nil
    end)
end


-- Standalone collision shield, backed by the Wurst MM2-independent module.
local function installAntiFlingFeatures(screenGui)
    local V=AngelHub.values
    local connections, options = {}, {}
    local stopped=false
    local host={Players=playersService, LocalPlayer=localPlayer, workspace=workspace, featureConnections=connections}
    host.getCharacterParts=function()
        local character=getCharacter(localPlayer)
        return character, character and character:FindFirstChildOfClass("Humanoid"), character and character:FindFirstChild("HumanoidRootPart")
    end
    -- Off-thread: the shield steps on its own thread; the fake connection's
    -- Disconnect() just flips the flag that stops that thread.
    host.TaskManager={Connect=function(_,callback)
        return TaskManager:Connect(callback,0,"Anti Fling",function(err) warn("Angel Hub Anti Fling: "..tostring(err)) end)
    end}
    host.disconnectFeatureConnection=function(key)
        local connection=connections[key]
        if connection then connection:Disconnect();connections[key]=nil end
    end
    host.createUniversalFeature=function(_,_,_,toggle)return {toggle=toggle} end
    host.addToggleOption=function(_,name,_,callback)options[name]=callback end
    host.addFeatureTooltip=function()end
    local framework={GetModule=function() return nil end}
    local activity={isActive=function(name)
        return (name=="fling" and AngelHub.mm2FlingBusy==true) or (name=="walkfling" and V["Walk Fling"]==true)
    end}
    local Shield=(function()
type Runtime = {
    framework: any,
    entity: any,
    host: any,
    services: any,
}

local Module = {
    Name = "AntiFling",
    PlaceId = 0,
    Events = {} :: {[string]: any},
    Initialized = false,
}

local activeCleanup: (() -> ())? = nil

function Module.init(context: Runtime): any
    local host: any = context.host
    local services: any = context.services
    local activity: any = services and services.activity
    local framework: any = context.framework
    local players: any = host.Players
    local localPlayer: any = host.LocalPlayer
    local world: any = host.workspace or workspace
    local featureConnections: any = host.featureConnections
    local disconnect: any = host.disconnectFeatureConnection

    local enabled: boolean = false
    local playerShield: boolean = true
    local impactShield: boolean = true
    local feature: any = nil
    local character: Model? = nil
    local links: {[BasePart]: {[BasePart]: any}} = {}
    local hazardSeen: {[BasePart]: number} = setmetatable({}, {__mode = "k"}) :: any
    local nextScan: number = 0
    local dangerUntil: number = 0
    local suspended: boolean = false
    local warnedOverlap: boolean = false

    -- Limits are deliberately conservative. The shield is local physics, not
    -- server authority; do not change other people's CanCollide or global groups.
    local SCAN_INTERVAL: number = 0.15
    local RADIUS: number = 30
    local HAZARD_HOLD: number = 0.75
    local LINEAR_LIMIT: number = 80
    local SURFACE_LIMIT: number = 70
    local MAX_LINKS: number = 2048
    local MAX_PARTS: number = 200

    local function isBusy(): boolean
        return activity ~= nil and type(activity.isActive) == "function"
            and (activity.isActive("fling") or activity.isActive("walkfling"))
    end

    local function destroyLinks(): ()
        for _, perLocal: {[BasePart]: any} in pairs(links) do
            for _, constraint: any in pairs(perLocal) do
                pcall(function(): () constraint:Destroy() end)
            end
        end
        table.clear(links)
        table.clear(hazardSeen)
        dangerUntil = 0
    end

    local function isToolPart(part: Instance): boolean
        local ok: boolean, result: any = pcall(function(): any
            return part:FindFirstAncestorOfClass("Tool")
        end)
        return ok and result ~= nil
    end

    local function listBodyParts(model: Model?, onlyCollidable: boolean): {BasePart}
        local parts: {BasePart} = {}
        if not model or not model.Parent then return parts end
        local ok: boolean, descendants: any = pcall(function(): any return model:GetDescendants() end)
        if not ok or type(descendants) ~= "table" then return parts end
        for _, object: Instance in ipairs(descendants) do
            if object:IsA("BasePart") and not isToolPart(object) then
                local part: BasePart = object :: BasePart
                if not onlyCollidable or part.CanCollide then table.insert(parts, part) end
            end
        end
        return parts
    end

    local function fastPart(part: BasePart, scale: number?): boolean
        local multiplier: number = scale or 1
        local radius: number = math.min(part.Size.Magnitude * 0.5, 20)
        return part.AssemblyLinearVelocity.Magnitude > LINEAR_LIMIT * multiplier
            or part.AssemblyAngularVelocity.Magnitude * radius > SURFACE_LIMIT * multiplier
    end

    local function supportAssembly(root: BasePart, humanoid: Humanoid, owner: Model): (BasePart?, boolean)
        local ok: boolean, result: any = pcall(function(): any
            local params: RaycastParams = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {owner}
            params.IgnoreWater = true
            params.RespectCanCollide = true
            local distance: number = math.max(4, (tonumber(humanoid.HipHeight) or 2) + root.Size.Y * 0.5 + 2)
            return world:Raycast(root.Position, Vector3.new(0, -distance, 0), params)
        end)
        if not ok then return nil, false end
        local ground: any = result and result.Instance
        if ground and ground:IsA("BasePart") then
            return ground.AssemblyRootPart or ground, true
        end
        return nil, true
    end

    local function synchronize(owner: Model, humanoid: Humanoid, root: BasePart, now: number): ()
        local ownParts: {BasePart} = listBodyParts(owner, true)
        local desired: {[BasePart]: boolean} = {}
        local candidates: {any} = {}
        local characterModels: {[Model]: boolean} = {}
        local roster: any = players:GetPlayers()

        -- Track every visible player body, not the shared world collision group.
        -- Nearest bodies get the bounded constraint budget first on large servers.
        for _, player: Player in ipairs(roster) do
            local other: Model? = player ~= localPlayer and getCharacter(player) or nil
            if other and other ~= owner and other.Parent then
                characterModels[other] = true
                local otherRoot: BasePart? = other:FindFirstChild("HumanoidRootPart") :: BasePart?
                local distance: number = otherRoot and (otherRoot.Position - root.Position).Magnitude or math.huge
                table.insert(candidates, {model = other, distance = distance,
                    parts = if playerShield then listBodyParts(other, false) else {}})
            end
        end
        table.sort(candidates, function(a: any, b: any): boolean return a.distance < b.distance end)
        if playerShield then
            for _, candidate: any in ipairs(candidates) do
                for _, part: BasePart in ipairs(candidate.parts) do
                    desired[part] = true
                    if candidate.distance <= RADIUS and fastPart(part, nil) then
                        dangerUntil = math.max(dangerUntil, now + HAZARD_HOLD)
                    end
                end
            end
        end

        -- The query is local and bounded. Anchored geometry, the supporting
        -- platform/assembly, seats and tools keep their normal interactions.
        -- A fast loose part is suppressed only briefly while it remains risky.
        if impactShield and not humanoid.Sit and not humanoid.SeatPart then
            local overlap: any = nil
            pcall(function(): ()
                overlap = OverlapParams.new()
                overlap.FilterType = Enum.RaycastFilterType.Exclude
                overlap.FilterDescendantsInstances = {owner}
                overlap.MaxParts = MAX_PARTS
                overlap.RespectCanCollide = true
            end)
            local ok: boolean, nearby: any = pcall(function(): any
                return world:GetPartBoundsInRadius(root.Position, RADIUS, overlap)
            end)
            if not ok or type(nearby) ~= "table" then
                if not warnedOverlap and type(host.notify) == "function" then
                    warnedOverlap = true
                    host.notify("Anti Fling: moving-object scan unavailable; player protection remains active.")
                end
            else
                local floorAssembly: BasePart?, floorChecked: boolean = supportAssembly(root, humanoid, owner)
                if not floorChecked then table.clear(hazardSeen) end
                for _, instance: Instance in ipairs(if floorChecked then nearby else {}) do
                    if instance:IsA("BasePart") then
                        local part: BasePart = instance :: BasePart
                        local isCharacterPart: boolean = false
                        local ancestor: Instance? = part.Parent
                        while ancestor and ancestor ~= world do
                            if characterModels[ancestor :: any] then isCharacterPart = true break end
                            ancestor = ancestor.Parent
                        end
                        local inOwner: boolean = part:IsDescendantOf(owner)
                        local isTool: boolean = isToolPart(part)
                        local assembly: BasePart? = part.AssemblyRootPart or part
                        -- Ordinary weapon/tools remain interactive. An extreme
                        -- spinning/flying handle is treated as a hazard, at 3x
                        -- the loose-object threshold, only while it is nearby.
                        if part.Parent and part.CanCollide and not part.Anchored and not inOwner
                            and (not isCharacterPart or isTool)
                            and (not floorAssembly or assembly ~= floorAssembly)
                            and fastPart(part, if isTool then 3 else nil) then
                            hazardSeen[part] = now
                            dangerUntil = math.max(dangerUntil, now + HAZARD_HOLD)
                        end
                    end
                end
            end
            for part: BasePart, seen: number in pairs(hazardSeen) do
                if not part.Parent or now - seen > HAZARD_HOLD then
                    hazardSeen[part] = nil
                else
                    desired[part] = true
                end
            end
        else
            table.clear(hazardSeen)
        end

        -- Allocate the finite budget afresh in priority order: newly dangerous
        -- objects first, then nearest players. Otherwise 2,048 older/farther
        -- links could permanently starve a new incoming threat.
        local ordered: {BasePart} = {}
        local included: {[BasePart]: boolean} = {}
        local function include(part: BasePart): ()
            if desired[part] and part.Parent and not included[part] then
                included[part] = true
                table.insert(ordered, part)
            end
        end
        local hazards: {BasePart} = {}
        for part: BasePart in pairs(hazardSeen) do table.insert(hazards, part) end
        table.sort(hazards, function(a: BasePart, b: BasePart): boolean
            return (a.Position - root.Position).Magnitude < (b.Position - root.Position).Magnitude
        end)
        for _, part: BasePart in ipairs(hazards) do include(part) end
        if playerShield then
            for _, candidate: any in ipairs(candidates) do
                for _, part: BasePart in ipairs(candidate.parts) do include(part) end
            end
        end
        local accepted: {[BasePart]: {[BasePart]: boolean}} = {}
        local allocated: number = 0
        for _, other: BasePart in ipairs(ordered) do
            if allocated >= MAX_LINKS then break end
            local perLocal: {[BasePart]: boolean} = {}
            for _, own: BasePart in ipairs(ownParts) do
                if allocated >= MAX_LINKS then break end
                if own ~= other then
                    perLocal[own] = true
                    allocated += 1
                end
            end
            if next(perLocal) then accepted[other] = perLocal end
        end
        -- Remove old or lower-priority pairs before filling the new budget.
        for other: BasePart, perLocal: {[BasePart]: any} in pairs(links) do
            local wanted: {[BasePart]: boolean}? = accepted[other]
            for own: BasePart, constraint: any in pairs(perLocal) do
                if not wanted or not wanted[own] or not own.Parent or not other.Parent then
                    pcall(function(): () constraint:Destroy() end)
                    perLocal[own] = nil
                end
            end
            if next(perLocal) == nil then links[other] = nil end
        end
        for other: BasePart, wanted: {[BasePart]: boolean} in pairs(accepted) do
            local perLocal: {[BasePart]: any} = links[other] or {}
            links[other] = perLocal
            for own: BasePart in pairs(wanted) do
                if not perLocal[own] then
                    local ok: boolean, constraint: any = pcall(function(): any
                        local link: NoCollisionConstraint = Instance.new("NoCollisionConstraint")
                        link.Part0, link.Part1 = own, other
                        link.Parent = own
                        return link
                    end)
                    if ok and constraint then perLocal[own] = constraint end
                end
            end
            if next(perLocal) == nil then links[other] = nil end
        end
    end

    local function step(): ()
        if not enabled then return end
        local owner: Model?, humanoid: Humanoid?, root: BasePart? = host.getCharacterParts()
        if owner ~= character then
            destroyLinks()
            character = owner
            nextScan = 0
        end
        if not owner or not humanoid or not root or not owner.Parent or humanoid.Health <= 0 then
            destroyLinks()
            return
        end
        if isBusy() then
            if not suspended then destroyLinks() end
            suspended = true
            return
        end
        if suspended then suspended = false nextScan = 0 end
        local now: number = os.clock()
        if now >= nextScan then
            nextScan = now + SCAN_INTERVAL
            local ok: boolean, err: any = pcall(synchronize, owner, humanoid, root, now)
            if not ok then
                -- A streaming object may disappear during the scan. Retry on
                -- the next interval, without leaving partial constraints stuck.
                destroyLinks()
                if type(host.warn) == "function" then host.warn("Anti Fling: " .. tostring(err)) end
            end
        end
        if now > dangerUntil or root.Anchored or humanoid.Sit or humanoid.SeatPart then return end
        -- Emergency damping is only armed by a nearby extreme mover. Normal
        -- sprinting, jumps, vehicles and game launch pads are not capped merely
        -- because this feature is on.
        local walkSpeed: number = math.max(16, tonumber(humanoid.WalkSpeed) or 16)
        local speed: any = framework and framework:GetModule("Speed Hack")
        if speed and speed.Enabled and speed.Options.Speed then
            walkSpeed = math.max(walkSpeed, tonumber(speed.Options.Speed.Value) or 0)
        end
        local jumpPower: number = math.max(50, tonumber(humanoid.JumpPower) or 50)
        local velocity: Vector3 = root.AssemblyLinearVelocity
        local planar: Vector3 = Vector3.new(velocity.X, 0, velocity.Z)
        local limit: number = math.max(120, walkSpeed * 4)
        local riseLimit: number = math.max(180, jumpPower * 4)
        local nextVelocity: Vector3 = velocity
        local changed: boolean = false
        if planar.Magnitude > limit then
            local move: Vector3 = humanoid.MoveDirection
            local direction: Vector3 = move.Magnitude > 0.05 and move.Unit * walkSpeed or Vector3.zero
            nextVelocity = Vector3.new(direction.X, nextVelocity.Y, direction.Z)
            changed = true
        end
        if nextVelocity.Y > riseLimit then
            nextVelocity = Vector3.new(nextVelocity.X, riseLimit, nextVelocity.Z)
            changed = true
        end
        pcall(function(): ()
            if root.AssemblyAngularVelocity.Magnitude > 25 then
                root.AssemblyAngularVelocity = Vector3.zero
            end
            if changed then root.AssemblyLinearVelocity = nextVelocity end
        end)
    end

    local function toggleAntiFling(value: boolean): ()
        enabled = value == true
        disconnect("AntiFling")
        destroyLinks()
        character = nil
        nextScan = 0
        suspended = false
        if enabled then
            featureConnections.AntiFling = host.TaskManager:Connect(step, nil, "Anti Fling")
        end
    end

    feature = host.createUniversalFeature(
        "Anti Fling",
        "Collision Shield: local player and extreme-object protection",
        2,
        toggleAntiFling,
        {categoryName = "Utilities"}
    )
    host.addToggleOption(feature, "Player Shield", true, function(value: boolean): ()
        playerShield = value == true
        nextScan = 0
        if not playerShield and not impactShield then destroyLinks() end
    end, "Prevent local physical collisions with other character bodies without changing their collision settings.")
    host.addToggleOption(feature, "Impact Shield", true, function(value: boolean): ()
        impactShield = value == true
        nextScan = 0
        if not playerShield and not impactShield then destroyLinks() end
    end, "Temporarily avoid nearby extreme-speed loose objects; support platforms, seated vehicles and ordinary tools are left alone.")
    host.addFeatureTooltip(feature,
        "Collision Shield only changes local collision pairs. Extremely fast/streamed objects and server-owned physics can still launch you.")

    activeCleanup = function(): ()
        toggleAntiFling(false)
    end
    Module.Initialized = true
    return feature
end

function Module.destroy(): ()
    if activeCleanup then pcall(activeCleanup) end
    activeCleanup = nil
    Module.Initialized = false
end

return Module

    end)()
    local feature=Shield.init({host=host, framework=framework, services={activity=activity}})
    AngelHub.suspendAntiFling=function()
        if not stopped and V["Anti Fling"] then feature.toggle(false);feature.toggle(true) end
    end
    for _,name in ipairs({"Player Shield","Impact Shield"}) do
        local old=AngelHub.setters[name]
        if old then AngelHub.setters[name]=function(value) old(value);options[name](V[name]==true) end end
        options[name](V[name]==true)
    end
    local old=AngelHub.setters["Anti Fling"]
    AngelHub.setters["Anti Fling"]=function(value)
        local on=not stopped and value==true
        old(on);feature.toggle(on)
    end
    screenGui.Destroying:Connect(function()stopped=true;Shield.destroy();AngelHub.suspendAntiFling=nil end)
end

-- Shared player collection and projection for ESP, Nametags and HP.
-- GUI primitives replace executor-only Drawing so the same path works on mobile.
local function installPlayerVisuals(screenGui)
    local V=AngelHub.values
    local isMM2=game.PlaceId==142823291
    local stopped=false
    local pool={}
    local layer=create("Frame",{Name="AngelPlayerVisuals",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=true,ZIndex=3},screenGui)
    local selfText=create("TextLabel",{Name="AngelSelfHP",AnchorPoint=Vector2.new(.5,0),Size=UDim2.fromOffset(140,26),
        BackgroundTransparency=1,BorderSizePixel=0,Text="",Visible=false,Font=Enum.Font.SourceSansBold,
        TextStrokeTransparency=0,TextSize=18,ZIndex=5},layer)
    local dark=Color3.fromRGB(0,0,0)
    local gray=Color3.fromRGB(120,120,120)
    local white=Color3.fromRGB(235,235,235)
    local low,mid,high=Color3.fromRGB(255,70,70),Color3.fromRGB(255,220,60),Color3.fromRGB(85,255,85)
    local r6={{"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},{"Torso","Left Leg"},{"Torso","Right Leg"}}
    local r15={{"Head","UpperTorso"},{"UpperTorso","LowerTorso"},{"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
        {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
        {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
        {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"}}
    local function rect(parent,name,transparency,z)
        return create("Frame",{Name=name,BackgroundTransparency=transparency or 0,BorderSizePixel=0,Visible=false,ZIndex=z or 4},parent)
    end
    local function label(parent,name,z)
        return create("TextLabel",{Name=name,BackgroundTransparency=1,BorderSizePixel=0,Text="",Visible=false,
            Font=Enum.Font.SourceSansBold,TextStrokeTransparency=0,TextColor3=white,ZIndex=z or 5},parent)
    end
    local function item()
        local frame=create("Frame",{Name="PlayerVisual",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false},layer)
        return {frame=frame}
    end
    local function ensureEsp(e)
        if e.edges then return end
        local frame=e.frame;e.edges={};e.shadows={};e.bones={}
        e.fill=rect(frame,"Fill",.88,3)
        for i=1,8 do e.shadows[i]=rect(frame,"BoxOutline"..i,0,3);e.edges[i]=rect(frame,"Box"..i,0,4) end
        for i=1,14 do e.bones[i]=rect(frame,"Bone"..i,0,4) end
        e.tracerShadow=rect(frame,"TracerOutline",0,3);e.tracer=rect(frame,"Tracer",0,4)
    end
    local function ensureTag(e)
        if e.name then return end
        e.name=label(e.frame,"Name");e.detail=label(e.frame,"Details")
    end
    local function ensureHP(e)
        if e.hp then return end
        e.hpBack=rect(e.frame,"HPOutline",0,3);e.hp=rect(e.frame,"HPBar",0,4);e.hpText=label(e.frame,"HPText")
    end
    local function hideAll(list)for _,object in ipairs(list)do object.Visible=false end end
    local function hideEsp(e)
        if not e.edges then return end
        e.fill.Visible=false;e.tracer.Visible=false;e.tracerShadow.Visible=false
        hideAll(e.edges);hideAll(e.shadows);hideAll(e.bones)
    end
    local function hideTag(e)if e.name then e.name.Visible=false;e.detail.Visible=false end end
    local function hideHP(e)if e.hp then e.hp.Visible=false;e.hpBack.Visible=false;e.hpText.Visible=false end end
    local function remove(player)
        local entry=pool[player];pool[player]=nil
        if entry then entry.frame:Destroy() end
    end
    local function clear() for player in pairs(pool)do remove(player)end end
    local function line(obj,x1,y1,x2,y2,thickness,color)
        local dx,dy=x2-x1,y2-y1
        local length=math.sqrt(dx*dx+dy*dy)
        obj.AnchorPoint=Vector2.new(.5,.5);obj.Position=UDim2.fromOffset((x1+x2)*.5,(y1+y2)*.5)
        obj.Size=UDim2.fromOffset(length,thickness);obj.Rotation=math.deg(math.atan2(dy,dx))
        obj.BackgroundColor3=color;obj.Visible=length>.1
    end
    local function finite(n)return type(n)=="number" and n==n and math.abs(n)<1e7 end
    local function project(camera,position)
        local v=camera:WorldToViewportPoint(position)
        if v and finite(v.X) and finite(v.Y) and finite(v.Z) and v.Z>.1 then return v end
    end
    local function boxOf(camera,root,humanoid,viewport)
        local half=root.Size.Y*.5
        local isR6=humanoid.RigType==Enum.HumanoidRigType.R6
        local top=project(camera,root.Position+Vector3.new(0,(isR6 and 2 or 2.6)*half,0))
        local bottom=project(camera,root.Position-Vector3.new(0,isR6 and 3*half or (humanoid.HipHeight+half),0))
        if not top or not bottom then return end
        local height=math.floor(bottom.Y-top.Y+.5)
        if height<0 or height>4000 then return end
        height=math.max(4,height)
        local width=math.floor(height*.55+.5);local x=math.floor((top.X+bottom.X)*.5+.5)
        local y=math.floor(top.Y+.5)
        if x+width*.5<0 or x-width*.5>viewport.X or y+height<0 or y>viewport.Y then return end
        return {x=x-width*.5,y=y,w=width,h=height,cx=x}
    end
    local visibleCache=setmetatable({}, {__mode="k"})
    local function visible(player,character,root,camera)
        local now=os.clock();local cached=visibleCache[player]
        if cached and cached.character==character and now-cached.at<.1 then return cached.visible end
        local ok,result=pcall(function()
            local origin=camera.CFrame.Position
            local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.IgnoreWater=true
            local excluded={};if getCharacter(localPlayer) then table.insert(excluded,getCharacter(localPlayer))end
            for _=1,8 do
                params.FilterDescendantsInstances=excluded
                local hit=workspace:Raycast(origin,root.Position-origin,params)
                if not hit then return true end
                local part=hit.Instance
                if part and part:IsDescendantOf(character) then return true end
                if part and part:IsA("BasePart") and part.Transparency>=.95 and not part.CanCollide then
                    table.insert(excluded,part)
                else return false end
            end
            return false
        end)
        local yes=ok and result==true
        visibleCache[player]={character=character,at=now,visible=yes}
        return yes
    end
    local function getRole(player,human)
        return AngelHub.sharp.role(player,human)
    end
    local function colour(role)
        return AngelHub.sharp.colour(role) or white
    end
    local function allowed(role)
        return AngelHub.sharp.allowed(role)
    end
    local function health(humanoid)
        local n=tonumber(humanoid.Health) or 0;local max=tonumber(humanoid.MaxHealth) or 100
        if not finite(n) then n=0 end;if not finite(max) or max<=0 then max=100 end
        return math.max(0,n),math.clamp(n/max,0,1)
    end
    local function healthColor(f)return f<.5 and low:Lerp(mid,f*2) or mid:Lerp(high,(f-.5)*2)end
    local function setRect(obj,x,y,w,h,color)
        obj.Position=UDim2.fromOffset(x,y);obj.Size=UDim2.fromOffset(w,h);obj.BackgroundColor3=color;obj.Visible=true
    end
    local function updateESP(e,b,character,human,camera,color,viewport)
        ensureEsp(e)
        local mode=V["ESP Boxes"] or "Corner";local thickness=math.clamp(tonumber(V["Box Thickness"]) or 1,1,5)
        e.fill.Visible=V["Filled Box"]==true and mode~="Off"
        if e.fill.Visible then setRect(e.fill,b.x,b.y,b.w,b.h,color)end
        local x,y,w,h=b.x,b.y,b.w,b.h;local cw,ch=w*.3,h*.2
        local segments=mode=="Full" and {{x,y,x+w,y},{x+w,y,x+w,y+h},{x+w,y+h,x,y+h},{x,y+h,x,y}}
            or {{x,y,x+cw,y},{x,y,x,y+ch},{x+w,y,x+w-cw,y},{x+w,y,x+w,y+ch},
                {x,y+h,x+cw,y+h},{x,y+h,x,y+h-ch},{x+w,y+h,x+w-cw,y+h},{x+w,y+h,x+w,y+h-ch}}
        for i=1,8 do
            local segment=mode~="Off" and segments[i] or nil
            if segment then
                line(e.shadows[i],segment[1],segment[2],segment[3],segment[4],thickness+2,dark)
                line(e.edges[i],segment[1],segment[2],segment[3],segment[4],thickness,color)
            else e.shadows[i].Visible=false;e.edges[i].Visible=false end
        end
        local bones=human.RigType==Enum.HumanoidRigType.R6 and r6 or r15
        for i=1,14 do
            local pair=V["Skeleton"] and bones[i]
            local a=pair and character:FindFirstChild(pair[1]);local bpart=pair and character:FindFirstChild(pair[2])
            local p1=a and a:IsA("BasePart") and project(camera,a.Position)
            local p2=bpart and bpart:IsA("BasePart") and project(camera,bpart.Position)
            if p1 and p2 then line(e.bones[i],p1.X,p1.Y,p2.X,p2.Y,1,color)else e.bones[i].Visible=false end
        end
        local tracer=V["Tracers"] or "Off"
        if tracer~="Off" then
            local x0,y0=viewport.X*.5,viewport.Y*.5
            if tracer=="Bottom" then y0=viewport.Y
            elseif tracer=="Cursor" then
                local ok,mouse=pcall(function()return userInputService:GetMouseLocation()end)
                if ok and mouse then x0,y0=mouse.X,mouse.Y end
            end
            line(e.tracerShadow,x0,y0,b.cx,b.y+b.h,3,dark);line(e.tracer,x0,y0,b.cx,b.y+b.h,1,color)
        else e.tracer.Visible=false;e.tracerShadow.Visible=false end
    end
    local function updateTag(e,b,player,role,dist,color,viewport)
        ensureTag(e)
        local size=math.clamp(tonumber(V["Nametag Text Size"]) or 14,10,24)
        local name=V["Display Name"] and player.DisplayName or player.Name
        local detail={}
        if V["Account Name"] and name~=player.Name then table.insert(detail,"@"..player.Name)end
        if V["Show Role"] and role then table.insert(detail,AngelHub.sharp.teamName(player) or role)end
        if V["Nametag Distance"] then table.insert(detail,math.floor(dist+.5).." studs")end
        local text=table.concat(detail,"  ·  ")
        local width=math.max(10,math.min(240,viewport.X-8));local height=size+(text~="" and size or 0)
        local cx=math.clamp(b.cx,width*.5,math.max(width*.5,viewport.X-width*.5))
        local y=math.clamp(b.y-height-4,2,math.max(2,viewport.Y-height))
        e.name.Position=UDim2.fromOffset(cx-width*.5,y);e.name.Size=UDim2.fromOffset(width,size+2)
        e.name.Text=name;e.name.TextSize=size;e.name.TextColor3=color;e.name.Visible=true
        e.detail.Visible=text~=""
        if text~="" then e.detail.Position=UDim2.fromOffset(cx-width*.5,y+size);e.detail.Size=UDim2.fromOffset(width,size)
            e.detail.Text=text;e.detail.TextSize=math.max(10,size-2);e.detail.TextColor3=Color3.fromRGB(190,190,190) end
    end
    local function updateHP(e,b,human,dt)
        ensureHP(e)
        local value,frac=health(human)
        if e.humanoid~=human then e.humanoid=human;e.fraction=frac end
        e.fraction+=(frac-e.fraction)*math.min(1,math.max(0,dt)*10)
        local fh=math.max(1,math.floor(b.h*e.fraction+.5));local c=healthColor(e.fraction)
        setRect(e.hpBack,b.x-7,b.y-1,5,b.h+2,dark);setRect(e.hp,b.x-6,b.y+b.h-fh,3,fh,c)
        e.hpText.Visible=V["HP Health Text"]==true
        if e.hpText.Visible then e.hpText.Position=UDim2.fromOffset(b.x-46,b.y+b.h-fh-6)
            e.hpText.Size=UDim2.fromOffset(36,14);e.hpText.Text=tostring(math.ceil(value));e.hpText.TextSize=11;e.hpText.TextColor3=c end
    end
    local function frame(dt)
        local cam=workspace.CurrentCamera;local any=V["Player ESP"] or V["Nametags"] or V["HP Players"]
        if not cam then for _,e in pairs(pool)do e.frame.Visible=false end;selfText.Visible=false;return end
        local vp=cam.ViewportSize
        if not vp or vp.X<1 or vp.Y<1 then return end
        local myChar=getCharacter(localPlayer);local myRoot=myChar and myChar:FindFirstChild("HumanoidRootPart")
        local origin=cam.CFrame.Position
        local seen={}
        if any then for _,player in ipairs(playersService:GetPlayers())do
            if player~=localPlayer then
                local character=getCharacter(player);local hum=character and character:FindFirstChildOfClass("Humanoid")
                local root=character and character:FindFirstChild("HumanoidRootPart")
                if character and character.Parent and hum and root and root:IsA("BasePart") then
                    local role=getRole(player,hum);local alive=hum.Health>0
                    local dist=(root.Position-origin).Magnitude
                    local b=allowed(role) and alive and dist<=(tonumber(V["ESP Max Distance"]) or 5000) and boxOf(cam,root,hum,vp)
                    if b then
                        local showESP=V["Player ESP"]
                        local showTag=V["Nametags"] and (V["Nametag Through Walls"] or visible(player,character,root,cam))
                        local showHP=V["HP Players"] and alive and (V["HP Through Walls"] or visible(player,character,root,cam))
                        if showESP or showTag or showHP then
                            seen[player]=true;local e=pool[player] or item();pool[player]=e;e.frame.Visible=true
                            local c=colour(role)
                            if showESP then
                                local espColor=c
                                if V["ESP Visibility Check"] and not visible(player,character,root,cam) then espColor=c:Lerp(gray,.55)end
                                updateESP(e,b,character,hum,cam,espColor,vp)
                            else hideEsp(e)end
                            if showTag then updateTag(e,b,player,role,dist,c,vp)else hideTag(e) end
                            if showHP then updateHP(e,b,hum,dt)else hideHP(e) end
                        end
                    end
                end
            end
        end end
        for player,e in pairs(pool)do if not seen[player]then e.frame.Visible=false end end
        local human=myChar and myChar:FindFirstChildOfClass("Humanoid")
        selfText.Visible=V["Self HP"]==true and human~=nil and human.Health>0
        if selfText.Visible then
            local hp,fraction=health(human);selfText.Text=tostring(math.ceil(hp));selfText.TextColor3=healthColor(fraction)
            selfText.TextSize=math.floor(18*math.clamp(tonumber(V["Self HP Scale"]) or 1,.8,1.6))
            selfText.Position=V["Self HP Position"]=="Bottom" and UDim2.new(.5,0,1,-110) or UDim2.new(.5,6,.5,30)
        end
    end
    -- Off-thread: the ESP frame runs on its own thread, not on BindToRenderStep.
    local lastWarning=-math.huge
    local espTask = TaskManager:Connect(function(delta)
        if not (V["Player ESP"] or V["Nametags"] or V["HP Players"] or V["Self HP"]) then return end
        frame(math.clamp(delta,0,.25))
    end, 0, "Player ESP", function(err)
        for _,e in pairs(pool)do e.frame.Visible=false end;selfText.Visible=false
        local now=os.clock();if now-lastWarning>=5 then lastWarning=now;warn("Angel Hub player visuals: "..tostring(err))end
    end)
    if playersService.PlayerRemoving then connectInput(playersService.PlayerRemoving,function(p)remove(p);visibleCache[p]=nil end)end
    for _,name in ipairs({"Player ESP","Nametags","HP Players","Self HP"})do
        local old=AngelHub.setters[name]
        if old then AngelHub.setters[name]=function(value)
            old(not stopped and value==true)
            if isMM2 and V[name] and AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles() end
            if not (V["Player ESP"] or V["Nametags"] or V["HP Players"]) then clear()
            else
                for _,e in pairs(pool)do
                    if not V["Player ESP"] then hideEsp(e)end
                    if not V["Nametags"] then hideTag(e) end
                    if not V["HP Players"] then hideHP(e) end
                end
            end
            if not V["Self HP"] then selfText.Visible=false end
            if not V[name] and AngelHub.releaseMM2Roles then AngelHub.releaseMM2Roles() end
        end end
    end
    screenGui.Destroying:Connect(function()stopped=true;espTask:Disconnect();clear();layer:Destroy()end)
end

local function installChams(screenGui)
    local V=AngelHub.values
    local mm2=game.PlaceId==142823291
    local highlights,perks={},{}
    local stopped=false
    local elapsed=0
    local function remove(player)
        local item=highlights[player];highlights[player]=nil
        if item then pcall(function()item:Destroy()end) end
        local label=perks[player];perks[player]=nil;if label then pcall(function()label.billboard:Destroy()end) end
    end
    local function clearHighlights()
        for player,item in pairs(highlights)do
            highlights[player]=nil
            pcall(function()item:Destroy()end)
        end
    end
    local function clearPerks()
        for player,label in pairs(perks)do
            perks[player]=nil
            pcall(function()label.billboard:Destroy()end)
        end
    end
    local function clear()clearHighlights();clearPerks() end
    local function safeHighlightParent()
        return workspace.CurrentCamera or screenGui
    end
    local function safeBillboardParent()
        local ok,pg=pcall(function()return localPlayer:FindFirstChildOfClass("PlayerGui")end)
        return (ok and pg) or workspace.CurrentCamera or screenGui
    end
    local function update()
        local showChams=V["Chams"]==true
        local showPerk=mm2 and V["Chams Show Perk"]==true
        local seenChams,seenPerks={},{}
        for _,player in ipairs(playersService:GetPlayers())do
            local character=getCharacter(player)
            local human=character and character:FindFirstChildOfClass("Humanoid")
            if player~=localPlayer and character and character.Parent and human then
                local role=AngelHub.sharp.role(player,human)
                local accepted=AngelHub.sharp.allowed(role)
                if accepted and (human.Health>0 or role=="Dead") then
                    if showChams then
                        seenChams[player]=true
                        local h=highlights[player]
                        if not h then h=Instance.new("Highlight");h.Name="AngelHubChams";h.Parent=safeHighlightParent();highlights[player]=h end
                        local color=AngelHub.sharp.colour(role)
                        h.Adornee=character;h.FillColor=color;h.OutlineColor=color
                        h.FillTransparency=math.clamp(tonumber(V["Chams Fill Transparency"]) or .5,0,1)
                        h.OutlineTransparency=math.clamp(tonumber(V["Chams Outline Transparency"]) or 0,0,1)
                        h.DepthMode=V["Chams Through Walls"] and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
                    end
                    local perk=showPerk and role=="Murderer" and AngelHub.getMM2Perk and AngelHub.getMM2Perk(player)
                    local head=perk and (character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart"))
                    if head and type(perk)=="string" and perk~="" then
                        seenPerks[player]=true
                        local item=perks[player]
                        if not item then
                            local billboard=Instance.new("BillboardGui");billboard.Name="AngelHubChamsPerk"
                            billboard.Size=UDim2.fromOffset(160,24);billboard.StudsOffset=Vector3.new(0,3,0)
                            billboard.AlwaysOnTop=true;billboard.Parent=safeBillboardParent()
                            local label=Instance.new("TextLabel");label.Name="Perk";label.Size=UDim2.fromScale(1,1)
                            label.BackgroundTransparency=1;label.TextColor3=Color3.fromRGB(255,255,255)
                            label.TextStrokeTransparency=0.3;label.Font=Enum.Font.SourceSansBold;label.TextSize=14;label.Parent=billboard
                            item={billboard=billboard,label=label};perks[player]=item
                        end
                        item.billboard.Adornee=head;item.label.Text=string.sub(perk,1,48)
                        item.billboard.AlwaysOnTop=(not showChams) or (V["Chams Through Walls"]==true)
                    end
                end
            end
        end
        for player in pairs(highlights)do if not seenChams[player]then local item=highlights[player];highlights[player]=nil;pcall(function()item:Destroy()end)end end
        for player in pairs(perks)do if not seenPerks[player]then local label=perks[player];perks[player]=nil;pcall(function()label.billboard:Destroy()end)end end
    end
    local old=AngelHub.setters["Chams"]
    AngelHub.setters["Chams"]=function(value)
        local on=not stopped and value==true;old(on);elapsed=.2
        if on then if mm2 and AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles() end
        else clearHighlights();if not V["Chams Show Perk"] then clearPerks() end;if AngelHub.releaseMM2Roles then AngelHub.releaseMM2Roles()end end
    end
    local oldPerk=AngelHub.setters["Chams Show Perk"]
    if oldPerk then
        AngelHub.setters["Chams Show Perk"]=function(value)
            local on=not stopped and value==true;oldPerk(on);elapsed=.2
            if on then if mm2 and AngelHub.refreshMM2Roles then AngelHub.refreshMM2Roles() end
            else clearPerks();if AngelHub.releaseMM2Roles then AngelHub.releaseMM2Roles()end end
        end
    end
    local chamsTask = TaskManager:Connect(function(dt)
        if not V["Chams"] and not (mm2 and V["Chams Show Perk"]) then return end
        elapsed+=math.max(tonumber(dt) or 0,0);if elapsed<.2 then return end;elapsed=0
        update()
    end, 0, "Chams", function(err)
        warn("Angel Hub Chams: "..tostring(err));AngelHub.setters["Chams"](false)
    end)
    if playersService.PlayerRemoving then connectInput(playersService.PlayerRemoving,remove)end
    screenGui.Destroying:Connect(function()stopped=true;chamsTask:Disconnect();clear()end)
end

-- Universal utilities are independent of MM2 and restore only values they own.
local function installBasicUtilities(screenGui)
    local V=AngelHub.values
    local lighting=game:GetService("Lighting")
    local stopped=false
    local groups={}
    local noclip=setmetatable({}, {__mode="k"})
    local noclipCharacter=nil
    local clockValue=nil
    local jumpKey,jumpTouch,lastJump=nil,nil,-math.huge
    local function restore(name)
        local group=groups[name];groups[name]=nil
        if not group then return end
        for property,entry in pairs(group.fields)do pcall(function()
            if group.object[property]==entry.applied then group.object[property]=entry.previous end
        end)end
    end
    local function apply(name,object,properties)
        local group=groups[name]
        if not object then restore(name);return end
        if group and group.object~=object then restore(name);group=nil end
        if not group then group={object=object,fields={}};groups[name]=group end
        for property,value in pairs(properties)do
            local entry=group.fields[property]
            if not entry then entry={previous=object[property]};group.fields[property]=entry
            elseif object[property]~=entry.applied then entry.previous=object[property] end
            object[property]=value;entry.applied=value
        end
    end
    local function releaseNoclip()
        for part,entry in pairs(noclip)do
            pcall(function()if part.CanCollide==entry.applied then part.CanCollide=entry.previous end end)
            noclip[part]=nil
        end
        noclipCharacter=nil
    end
    local function noClipStep(character)
        if character~=noclipCharacter then releaseNoclip();noclipCharacter=character end
        if not character then return end
        for _,part in ipairs(character:GetDescendants())do
            if part:IsA("BasePart") then
                local record=noclip[part]
                if not record then record={previous=part.CanCollide};noclip[part]=record
                elseif part.CanCollide~=record.applied then record.previous=part.CanCollide end
                part.CanCollide=false;record.applied=false
            end
        end
        for part,record in pairs(noclip)do
            if not part:IsDescendantOf(character) then
                pcall(function()if part.CanCollide==record.applied then part.CanCollide=record.previous end end)
                noclip[part]=nil
            end
        end
    end
    local function update(dt)
        local character=getCharacter(localPlayer)
        local human=character and character:FindFirstChildOfClass("Humanoid")
        if V["Noclip"] then noClipStep(character) elseif noclipCharacter then releaseNoclip() end
        if V["Custom Jump Power"] and human and human.Health>0 then
            apply("jump",human,{UseJumpPower=true,JumpPower=tonumber(V["Jump Power"]) or 50})
            if V["Jump Auto Jump"] and human.MoveDirection.Magnitude>.01 and human.FloorMaterial~=Enum.Material.Air then human.Jump=true end
        else restore("jump") end
        if V["Fullbright"] then apply("bright",lighting,{Brightness=tonumber(V["Fullbright Brightness"]) or 1})else restore("bright")end
        if V["Time Changer"] then
            if V["Fast Time"] then
                clockValue=((clockValue or lighting.ClockTime)+math.min(dt,.25)*6)%24
                apply("clock",lighting,{ClockTime=clockValue})
            else clockValue=nil;apply("clock",lighting,{ClockTime=tonumber(V["Time Value"]) or 14})end
        else clockValue=nil;restore("clock")end
        if V["Custom FOV"] then apply("fov",workspace.CurrentCamera,{FieldOfView=tonumber(V["FOV Value"]) or 70})else restore("fov")end
        if V["Custom Zoom"] then
            local max=tonumber(V["Zoom Max Distance"]) or 400;local min=math.min(tonumber(V["Zoom Min Distance"]) or .5,max)
            apply("zoom",localPlayer,{CameraMinZoomDistance=min,CameraMaxZoomDistance=max})
            if V["Unlock Forced First Person"] then apply("cameraMode",localPlayer,{CameraMode=Enum.CameraMode.Classic})else restore("cameraMode")end
        else restore("zoom");restore("cameraMode")end
    end
    local releases={["Noclip"]=releaseNoclip,["Custom Jump Power"]=function()restore("jump")end,
        ["Fullbright"]=function()restore("bright")end,["Time Changer"]=function()clockValue=nil;restore("clock")end,
        ["Custom FOV"]=function()restore("fov")end,["Custom Zoom"]=function()restore("zoom");restore("cameraMode")end}
    for name,release in pairs(releases)do
        local old=AngelHub.setters[name]
        if old then AngelHub.setters[name]=function(value)
            local on=not stopped and value==true;old(on)
            if not on then release() end
        end end
    end
    local oldJump=AngelHub.setters["Infinite Jump"]
    AngelHub.setters["Infinite Jump"]=function(value)
        oldJump(not stopped and value==true);jumpKey=nil;jumpTouch=nil;lastJump=-math.huge
    end
    local function jumpParts()
        local character=getCharacter(localPlayer)
        local human=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if not human or human.Health<=0 or human.Sit or human.SeatPart or not root or root.Anchored then return end
        return human,root
    end
    local function jumpButtonTouch(input)
        local gui=localPlayer:FindFirstChildOfClass("PlayerGui")
        local touchGui=gui and gui:FindFirstChild("TouchGui")
        local button=touchGui and touchGui:FindFirstChild("JumpButton",true)
        if not button or not button.Visible or not input.Position then return false end
        local p,at,size=input.Position,button.AbsolutePosition,button.AbsoluteSize
        return p.X>=at.X and p.Y>=at.Y and p.X<=at.X+size.X and p.Y<=at.Y+size.Y
    end
    connectInput(userInputService.InputBegan,function(input,processed)
        if stopped or not V["Infinite Jump"] or AngelHub.listening or userInputService:GetFocusedTextBox() then return end
        if not processed and (input.KeyCode==Enum.KeyCode.Space or input.KeyCode==Enum.KeyCode.ButtonA) then jumpKey=input.KeyCode
        elseif input.UserInputType==Enum.UserInputType.Touch and jumpButtonTouch(input) then jumpTouch=input end
    end)
    connectInput(userInputService.InputEnded,function(input)
        if jumpKey and input.KeyCode==jumpKey then jumpKey=nil end
        if jumpTouch==input then jumpTouch=nil end
    end)
    local function clearJump()jumpKey=nil;jumpTouch=nil end
    connectInput(userInputService.WindowFocusReleased,clearJump)
    connectInput(userInputService.TextBoxFocused,clearJump)
    connectInput(userInputService.JumpRequest,function()
        if stopped or not V["Infinite Jump"] or V["Infinite Jump Mode"]~="Normal" or V["Enable Fly"]
            or userInputService:GetFocusedTextBox() then return end
        local human,root=jumpParts()
        if not human or human.FloorMaterial~=Enum.Material.Air then return end
        local now=os.clock();local interval=math.clamp(tonumber(V["Infinite Jump Interval"]) or .1,.05,.6)
        if now-lastJump<interval then return end;lastJump=now
        local vel=root.AssemblyLinearVelocity;root.AssemblyLinearVelocity=Vector3.new(vel.X,tonumber(V["Infinite Jump Power"]) or 50,vel.Z)
    end)
    local lastWarning=-math.huge
    -- Off-thread: utilities run on their own thread, not on Heartbeat.
    local utilitiesTask = TaskManager:Connect(function(dt)
        if V["Infinite Jump"] and V["Infinite Jump Mode"]=="Rise" and not V["Enable Fly"] and (jumpKey or jumpTouch) then
            local human,root=jumpParts()
            if human and root then local vel=root.AssemblyLinearVelocity;root.AssemblyLinearVelocity=Vector3.new(vel.X,tonumber(V["Infinite Jump Power"]) or 50,vel.Z) end
        end
        if not (V["Noclip"] or V["Custom Jump Power"] or V["Fullbright"] or V["Time Changer"] or V["Custom FOV"] or V["Custom Zoom"]) then return end
        update(math.clamp(tonumber(dt) or 0,0,.25))
    end, 0, "Basic Utilities", function(err)
        local now=os.clock();if now-lastWarning>=5 then lastWarning=now;warn("Angel Hub utilities: "..tostring(err))end
    end)
    if localPlayer.Idled then connectInput(localPlayer.Idled,function()
        if stopped or not V["Anti AFK"] then return end
        pcall(function()
            local virtual=game:GetService("VirtualUser");local camera=workspace.CurrentCamera
            local viewport=camera and camera.ViewportSize
            local p=viewport and Vector2.new(viewport.X*.5,viewport.Y*.5) or Vector2.new(400,300)
            virtual:CaptureController();virtual:Button2Down(p,camera and camera.CFrame);virtual:Button2Up(p,camera and camera.CFrame)
        end)
    end)end
    screenGui.Destroying:Connect(function()
        stopped=true;utilitiesTask:Disconnect();clearJump();releaseNoclip()
        for name in pairs(groups)do restore(name)end
    end)
end

-- Button actions are explicit and never run merely because the menu loaded.
local function installBasicActions(screenGui)
    local V=AngelHub.values
    local isMM2=game.PlaceId==142823291
    local stopped=false
    local function parts()
        local character=getCharacter(localPlayer)
        local human=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if not human or human.Health<=0 or human.Sit or human.SeatPart or not root or root.Anchored then return end
        return character,human,root
    end
    local function motionConflict()
        return (AngelHub.mm2FlingBusy and AngelHub.mm2FlingOwner~="farm" and AngelHub.mm2FlingOwner~="win")
            or (AngelHub.mm2KnifeKillBusy and AngelHub.mm2KnifeKillOwner~="farm")
            or V["Enable Fly"] or V["Auto Fling Selected Target"] or V["Walk Fling"] or V["Auto Vote"]
    end
    local function teleport(destination)
        local character,_,root=parts()
        if stopped or motionConflict() or not character or not destination or not destination:IsA("BasePart")
            or not destination:IsDescendantOf(workspace) then return false end
        return pcall(function()
            character:PivotTo(destination.CFrame+Vector3.new(0,3,0))
            root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
        end)
    end
    local function spawnPart(container)
        if not container then return end
        if container:IsA("BasePart") then return container end
        return container:FindFirstChildWhichIsA("SpawnLocation",true) or container:FindFirstChildWhichIsA("BasePart",true)
    end
    AngelHub.actions["High Jump"]=function()
        if stopped or motionConflict() then return end
        local _,_,root=parts();if not root then return end
        local velocity=root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity=Vector3.new(velocity.X,tonumber(V["High Jump Velocity"]) or 100,velocity.Z)
    end
    AngelHub.actions["Long Jump"]=function()
        if stopped or motionConflict() then return end
        local _,human,root=parts();if not root then return end
        local move=human.MoveDirection
        if move.Magnitude<.01 then
            local camera=workspace.CurrentCamera;local look=camera and camera.CFrame.LookVector
            if not look then return end;move=Vector3.new(look.X,0,look.Z)
        end
        if move.Magnitude<.01 then return end
        local target=move.Unit*(tonumber(V["Long Jump Speed"]) or 80)
        if V["Long Jump Mode"]=="Impulse" then
            local old=root.AssemblyLinearVelocity
            root:ApplyImpulse(Vector3.new(target.X-old.X,0,target.Z-old.Z)*root.AssemblyMass)
        elseif V["Long Jump Mode"]=="CFrame" then
            root.CFrame=root.CFrame+target*.15
        else
            local old=root.AssemblyLinearVelocity;root.AssemblyLinearVelocity=Vector3.new(target.X,old.Y,target.Z)
        end
    end
    AngelHub.actions["Teleport To Player"]=function()
        local query=string.lower(string.match(tostring(V["Teleport Player Name"] or ""),"^%s*(.-)%s*$"))
        if query=="" then return end
        local found,exact,ambiguous
        for _,player in ipairs(playersService:GetPlayers())do if player~=localPlayer then
            local name,display=string.lower(player.Name),string.lower(player.DisplayName)
            if name==query then exact=player;break end
            if string.sub(name,1,#query)==query or string.sub(display,1,#query)==query then
                if found then ambiguous=true else found=player end
            end
        end end
        local target=exact or (not ambiguous and found)
        local root=target and getCharacter(target) and getCharacter(target):FindFirstChild("HumanoidRootPart")
        teleport(root)
    end
    screenGui.Destroying:Connect(function()stopped=true end)
end


-- Simple Disguise: copies target avatar appearance and equipped emote slots (no movement animations).
local function installDisguise(screenGui)
    local V = AngelHub.values
    local players = game:GetService("Players")
    local stopped = false
    local generation = 0
    local restoring = false
    local snapshot = nil
    local emotesApplied = false
    local filterConnection = nil
    local filteredCharacter = nil
    local cloned = setmetatable({}, { __mode = "k" })
    local disguisedItems = setmetatable({}, { __mode = "k" })
    local SCALE_FIELDS = { "HeightScale", "WidthScale", "DepthScale", "HeadScale", "BodyTypeScale", "ProportionScale" }

    local function message(text)
        if AngelHub.status then AngelHub.status(text) end
    end

    local function isAppearanceItem(obj)
        if not obj then return false end
        return obj:IsA("Accessory") or obj:IsA("ShirtGraphic") or obj:IsA("Shirt")
            or obj:IsA("Pants") or obj:IsA("BodyColors")
            or ((obj:IsA("Decal") or obj:IsA("Texture")) and string.lower(obj.Name or "") == "face")
    end

    local function isInsideCharacter(obj, character)
        local ok, result = pcall(function() return obj:IsDescendantOf(character) end)
        return ok and result == true
    end

    local function rebindAccessory(character, accessory)
        local ok, desc = pcall(function() return accessory:GetDescendants() end)
        if not ok or type(desc) ~= "table" then return end
        for _, item in ipairs(desc) do
            if item:IsA("Weld") and item.Part1 then
                local part = character:FindFirstChild(item.Part1.Name)
                if part and part:IsA("BasePart") then item.Part1 = part end
            elseif item:IsA("RigidConstraint") and item.Attachment1 then
                local att = character:FindFirstChild(item.Attachment1.Name, true)
                if att and att:IsA("Attachment") then item.Attachment1 = att end
            end
        end
    end

    local function cloneTable(tbl)
        if type(tbl) ~= "table" then return tbl end
        local copy = {}
        for k, v in pairs(tbl) do
            copy[k] = type(v) == "table" and cloneTable(v) or v
        end
        return copy
    end

    local function getAppliedDescription(humanoid)
        local child = humanoid:FindFirstChildOfClass("HumanoidDescription")
        if child then return child, false end
        local ok, desc = pcall(function() return humanoid:GetAppliedDescription() end)
        if ok and desc then return desc, true end
        return nil, false
    end

    local function readDescriptionEmotes(description)
        local ok, emotes, equipped = pcall(function()
            return description:GetEmotes(), description:GetEquippedEmotes()
        end)
        if not ok or type(emotes) ~= "table" or type(equipped) ~= "table" then
            return nil, nil
        end
        return cloneTable(emotes), cloneTable(equipped)
    end

    local function applyDescriptionToHumanoid(humanoid, description)
        local lastErr = "ApplyDescription unavailable"
        for _, methodName in ipairs({ "ApplyDescriptionResetAsync", "ApplyDescriptionAsync", "ApplyDescriptionReset", "ApplyDescription" }) do
            local method = humanoid[methodName]
            if type(method) == "function" then
                local ok, err = pcall(method, humanoid, description)
                if ok then return true, nil end
                lastErr = tostring(err)
            end
        end
        return false, lastErr
    end

    local function setHumanoidEmotes(humanoid, emotes, equippedEmotes)
        if type(emotes) ~= "table" or type(equippedEmotes) ~= "table" then
            return false, "No emote data"
        end
        local description, isTemp = getAppliedDescription(humanoid)
        if not description then return false, "No HumanoidDescription" end
        local ok, err = pcall(function()
            description:SetEmotes(cloneTable(emotes))
            description:SetEquippedEmotes(cloneTable(equippedEmotes))
        end)
        if not ok then
            if isTemp then pcall(function() description:Destroy() end) end
            return false, tostring(err)
        end
        if not isTemp then return true, nil end
        local applied, applyErr = applyDescriptionToHumanoid(humanoid, description)
        pcall(function() description:Destroy() end)
        return applied, applyErr
    end

    local function destroySnapshot()
        local cur = snapshot
        snapshot = nil
        emotesApplied = false
        if cur then
            for _, entry in ipairs(cur.items) do
                pcall(function() entry.object:Destroy() end)
            end
        end
    end

    local function captureSnapshot(character, humanoid)
        local items, scales = {}, {}
        local okDesc, desc = pcall(function() return character:GetDescendants() end)
        if okDesc and type(desc) == "table" then
            for _, obj in ipairs(desc) do
                if isAppearanceItem(obj) then
                    local ok, copy = pcall(function() return obj:Clone() end)
                    if ok and copy then
                        pcall(function() copy.Parent = nil end)
                        table.insert(items, { object = copy, parent = obj.Parent })
                    end
                end
            end
        end
        local appliedDesc, isTemp = getAppliedDescription(humanoid)
        if appliedDesc then
            for _, field in ipairs(SCALE_FIELDS) do
                local ok, val = pcall(function() return appliedDesc[field] end)
                if ok and type(val) == "number" then scales[field] = val end
            end
        end
        local emotes, equipped = appliedDesc and readDescriptionEmotes(appliedDesc)
        if isTemp and appliedDesc then pcall(function() appliedDesc:Destroy() end) end
        return {
            character = character,
            items = items,
            scales = scales,
            emotes = emotes or {},
            equippedEmotes = equipped or {},
        }
    end

    local function ensureSnapshot(character, humanoid)
        if snapshot and snapshot.character == character then return snapshot end
        destroySnapshot()
        snapshot = captureSnapshot(character, humanoid)
        return snapshot
    end

    local function stopFilter()
        if filterConnection then pcall(function() filterConnection:Disconnect() end); filterConnection = nil end
        filteredCharacter = nil
    end

    local function installFilter(character)
        if filteredCharacter == character and filterConnection then return end
        stopFilter()
        filteredCharacter = character
        if character.DescendantAdded then
            filterConnection = character.DescendantAdded:Connect(function(obj)
                if restoring or stopped or not V["Disguise"] or not isAppearanceItem(obj)
                    or cloned[obj] or disguisedItems[obj] then return end
                task.defer(function()
                    if restoring or stopped or not V["Disguise"] or cloned[obj] or disguisedItems[obj] then return end
                    pcall(function() obj:Destroy() end)
                end)
            end)
        end
    end

    local function restoreOriginalAppearance(character, humanoid)
        stopFilter()
        local cur = snapshot
        if not cur or cur.character ~= character then return end
        restoring = true
        if emotesApplied and humanoid then
            if setHumanoidEmotes(humanoid, cur.emotes, cur.equippedEmotes) then
                emotesApplied = false
            end
        end
        local removals = {}
        table.clear(disguisedItems)
        table.clear(cloned)
        local okDesc, desc = pcall(function() return character:GetDescendants() end)
        if okDesc and type(desc) == "table" then
            for _, obj in ipairs(desc) do
                if isAppearanceItem(obj) then table.insert(removals, obj) end
            end
        end
        for _, obj in ipairs(removals) do pcall(function() obj:Destroy() end) end
        for _, entry in ipairs(cur.items) do
            local ok, copy = pcall(function() return entry.object:Clone() end)
            if ok and copy then
                local parent = entry.parent or character
                if parent ~= character and not isInsideCharacter(parent, character) then
                    if (copy:IsA("Decal") or copy:IsA("Texture")) and string.lower(copy.Name or "") == "face" then
                        parent = character:FindFirstChild("Head") or character
                    else
                        parent = character
                    end
                end
                if copy:IsA("Accessory") then rebindAccessory(character, copy) end
                pcall(function() copy.Parent = parent end)
            end
        end
        restoring = false
    end

    local function resolveUserId(raw)
        local trimmed = tostring(raw or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if trimmed == "" then return nil, "Enter a UserID or username" end
        local numeric = tonumber(trimmed)
        if numeric and numeric > 0 and numeric % 1 == 0 then return numeric, nil end
        for _, p in ipairs(players:GetPlayers()) do
            if string.lower(p.Name) == string.lower(trimmed)
                or (p.DisplayName and string.lower(p.DisplayName) == string.lower(trimmed)) then
                return p.UserId, nil
            end
        end
        if type(players.GetUserIdFromNameAsync) == "function" then
            local ok, resolved = pcall(players.GetUserIdFromNameAsync, players, trimmed)
            if ok and type(resolved) == "number" and resolved > 0 then return resolved, nil end
        end
        return nil, "Invalid UserID"
    end

    local function fetchDescription(userId)
        if type(players.GetHumanoidDescriptionFromUserIdAsync) == "function" then
            local ok, desc = pcall(players.GetHumanoidDescriptionFromUserIdAsync, players, userId)
            if ok and desc then return desc end
        end
        if type(players.GetHumanoidDescriptionFromUserId) == "function" then
            local ok, desc = pcall(players.GetHumanoidDescriptionFromUserId, players, userId)
            if ok and desc then return desc end
        end
        return nil
    end

    local function copyAppearanceFromClone(character, clone)
        local realHead = character:FindFirstChild("Head")
        for _, source in ipairs(clone:GetChildren()) do
            if isAppearanceItem(source) then
                cloned[source] = true
                disguisedItems[source] = true
                if source:IsA("Accessory") then rebindAccessory(character, source) end
                source.Parent = character
            end
        end
        local targetFace = clone:FindFirstChild("face", true)
        if targetFace and isAppearanceItem(targetFace) and realHead then
            cloned[targetFace] = true
            disguisedItems[targetFace] = true
            targetFace.Parent = realHead
        end
    end

    local function applyDisguise()
        generation += 1
        local token = generation
        if stopped or not V["Disguise"] then return end
        local character = getCharacter(localPlayer)
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not (character and humanoid) then return end

        local userId, errMsg = resolveUserId(V["UserID"])
        if not userId then message("Disguise: " .. tostring(errMsg)); return end

        task.spawn(function()
            local description = fetchDescription(userId)
            if not description then
                if not stopped and token == generation and V["Disguise"] then
                    message("Disguise: could not load UserID " .. tostring(userId))
                end
                return
            end
            if stopped or token ~= generation or not V["Disguise"] or getCharacter(localPlayer) ~= character then
                pcall(function() description:Destroy() end)
                return
            end

            local current = ensureSnapshot(character, humanoid)
            restoreOriginalAppearance(character, humanoid)
            for _, field in ipairs(SCALE_FIELDS) do
                if current.scales[field] ~= nil then
                    pcall(function() description[field] = current.scales[field] end)
                end
            end

            local oldArchivable = character.Archivable
            character.Archivable = true
            local cloneOk, clone = pcall(function() return character:Clone() end)
            character.Archivable = oldArchivable
            if not cloneOk or not clone then
                pcall(function() description:Destroy() end)
                message("Disguise: could not stage avatar")
                return
            end
            pcall(function() clone.Parent = game end)
            local cloneHuman = clone:FindFirstChildOfClass("Humanoid")
            if not cloneHuman then
                pcall(function() description:Destroy() end)
                pcall(function() clone:Destroy() end)
                return
            end

            local applied = applyDescriptionToHumanoid(cloneHuman, description)
            if not applied or stopped or token ~= generation or not V["Disguise"] or getCharacter(localPlayer) ~= character then
                pcall(function() description:Destroy() end)
                pcall(function() clone:Destroy() end)
                return
            end

            local targetEmotes, targetEquipped = readDescriptionEmotes(description)
            if targetEmotes and targetEquipped then
                if setHumanoidEmotes(humanoid, targetEmotes, targetEquipped) then
                    emotesApplied = true
                end
            end

            installFilter(character)
            restoring = true
            local oldItems = {}
            local okDesc, desc = pcall(function() return character:GetDescendants() end)
            if okDesc and type(desc) == "table" then
                for _, obj in ipairs(desc) do
                    if isAppearanceItem(obj) then table.insert(oldItems, obj) end
                end
            end
            for _, obj in ipairs(oldItems) do pcall(function() obj:Destroy() end) end
            restoring = false

            pcall(copyAppearanceFromClone, character, clone)
            pcall(function() clone:Destroy() end)
            pcall(function() description:Destroy() end)
            message("Disguise: applied " .. tostring(userId))
        end)
    end

    local oldDisguise = AngelHub.setters["Disguise"]
    if oldDisguise then
        AngelHub.setters["Disguise"] = function(value)
            local on = not stopped and value == true
            oldDisguise(on)
            if on then
                applyDisguise()
            else
                generation += 1
                local character = getCharacter(localPlayer)
                local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                if character then restoreOriginalAppearance(character, humanoid) end
                destroySnapshot()
                message("Disguise: off")
            end
        end
    end

    local oldUserId = AngelHub.setters["UserID"]
    if oldUserId then
        AngelHub.setters["UserID"] = function(value)
            oldUserId(value)
            if not stopped and V["Disguise"] then applyDisguise() end
        end
    end

    if AngelHub.disguiseUserIdBox and AngelHub.disguiseUserIdBox.FocusLost then
        connectInput(AngelHub.disguiseUserIdBox.FocusLost, function()
            if not stopped and V["Disguise"] then applyDisguise() end
        end)
    end

    if localPlayer.CharacterAdded then
        connectInput(localPlayer.CharacterAdded, function(character)
            if stopped or not V["Disguise"] then return end
            task.spawn(function()
                if character.WaitForChild then pcall(function() character:WaitForChild("Humanoid", 5) end) end
                if not stopped and V["Disguise"] and getCharacter(localPlayer) == character then
                    applyDisguise()
                end
            end)
        end)
    end

    screenGui.Destroying:Connect(function()
        stopped = true
        generation += 1
        local character = getCharacter(localPlayer)
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if character then restoreOriginalAppearance(character, humanoid) end
        destroySnapshot()
    end)
end

-- Independent free camera with PC and touch controls; no player movement on injection.
local function installFreeCam(screenGui)
    local V=AngelHub.values
    local enabled=V
    local stopped=false
        local freecam = {}
        local actionId = "AngelHubFreeCam_" .. tostring(screenGui):gsub("[^%w]", "")
        local actionService, camera, saved, writtenFrame, writtenFocus, position, yaw, pitch
        local controls, controlsEnabled, touchGui, touchEnabled, overlay
        local connections, held = {}, {}
        local dragging, mouseMode, mouseIcon, moveTouch, lookTouch, stickX, stickY = false,nil,nil,nil,nil,0,0
        local serial = 0
        local directions = {
            W="Forward", Up="Forward", S="Back", Down="Back", A="Left", Left="Left", D="Right", Right="Right",
            E="Up", Space="Up", Q="Down", LeftControl="Down",
        }
        local function connect(signal, fn)
            if signal then table.insert(connections,signal:Connect(fn)) end
        end
        local function releaseMouse()
            if not dragging then return end
            dragging = false
            pcall(function()
                if userInputService.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition then userInputService.MouseBehavior = mouseMode end
                if userInputService.MouseIconEnabled == false then userInputService.MouseIconEnabled = mouseIcon end
            end)
        end
        local function resetInput()
            table.clear(held); moveTouch,lookTouch,stickX,stickY = nil,nil,0,0
            releaseMouse()
        end
        local function restoreCamera()
            if camera and saved then pcall(function()
                if camera.CameraType == Enum.CameraType.Scriptable then
                    camera.CameraType = saved.kind
                    if camera.CFrame == writtenFrame then camera.CFrame = saved.frame end
                    if camera.Focus == writtenFocus then camera.Focus = saved.focus end
                end
            end) end
            camera,saved,writtenFrame,writtenFocus = nil,nil,nil,nil
        end
        local function releaseControls()
            if controls and controlsEnabled then pcall(function() controls:Enable() end) end
            controls,controlsEnabled = nil,nil
            if touchGui then pcall(function() if touchGui.Enabled == false then touchGui.Enabled = touchEnabled end end) end
            touchGui,touchEnabled = nil,nil
        end
        function freecam.cleanup()
            serial += 1; resetInput()
            if freecam.task then freecam.task:Disconnect(); freecam.task = nil end
            if actionService then pcall(function() actionService:UnbindAction(actionId) end) end
            for _, connection in ipairs(connections) do connection:Disconnect() end
            table.clear(connections)
            releaseControls(); restoreCamera()
            if overlay then pcall(function() overlay:Destroy() end); overlay = nil end
            position,yaw,pitch = nil,nil,nil
        end
        function freecam.available()
            local ok, svc = pcall(function() return game:GetService("ContextActionService") end)
            if not ok or not svc or not workspace.CurrentCamera then return false end
            actionService = svc; return true
        end
        local function hold(name, source, down)
            if not name then return end
            held[name] = held[name] or {}; held[name][source] = down and true or nil
        end
        local function active(name) return held[name] and next(held[name]) ~= nil end
        local function pan(delta)
            local sens = math.rad(math.clamp(tonumber(V["FreeCam Sensitivity"]) or .2,.05,.6))
            yaw -= delta.X*sens; pitch = math.clamp(pitch-delta.Y*sens,-math.rad(89),math.rad(89))
        end
        local function overMenu(p)
            local window = AngelHub.mainWindow
            if not p or not window or not window.Visible then return false end
            local a,s = window.AbsolutePosition,window.AbsoluteSize
            return a and s and p.X >= a.X and p.Y >= a.Y and p.X <= a.X+s.X and p.Y <= a.Y+s.Y
        end
        local function render(dt)
            if stopped or not enabled["FreeCam"] then return end
            if camera ~= workspace.CurrentCamera then restoreCamera(); camera = workspace.CurrentCamera end
            if not camera then return end
            if not saved then
                saved = {kind=camera.CameraType,frame=camera.CFrame,focus=camera.Focus}
                if not position then
                    position = camera.CFrame.Position
                    local look = camera.CFrame.LookVector
                    pitch,yaw = math.asin(math.clamp(look.Y,-1,1)),math.atan2(-look.X,-look.Z)
                end
            elseif writtenFrame and camera.CameraType ~= Enum.CameraType.Scriptable then
                saved = {kind=camera.CameraType,frame=camera.CFrame,focus=camera.Focus}
            elseif writtenFrame and camera.CFrame ~= writtenFrame then
                saved.frame,saved.focus = camera.CFrame,camera.Focus
            end
            if userInputService.TouchEnabled then
                local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
                local currentTouch = playerGui and playerGui:FindFirstChild("TouchGui")
                if currentTouch ~= touchGui then
                    if touchGui then pcall(function() if touchGui.Enabled == false then touchGui.Enabled = touchEnabled end end) end
                    touchGui = currentTouch; touchEnabled = touchGui and touchGui.Enabled
                end
                if touchGui and touchGui.Enabled ~= false then touchGui.Enabled = false end
            end
            local char = getCharacter(localPlayer)
            local human = char and char:FindFirstChildOfClass("Humanoid")
            if not controls and human then pcall(function() human:Move(Vector3.new(0,0,0),false) end) end
            local rotation = CFrame.fromOrientation(pitch,yaw,0)
            if not userInputService:GetFocusedTextBox() and not AngelHub.listening then
                local movement = Vector3.new((active("Right") and 1 or 0)-(active("Left") and 1 or 0)+stickX,
                    (active("Up") and 1 or 0)-(active("Down") and 1 or 0),
                    (active("Back") and 1 or 0)-(active("Forward") and 1 or 0)+stickY)
                local direction = rotation:VectorToWorldSpace(Vector3.new(movement.X,0,movement.Z)) + Vector3.new(0,movement.Y,0)
                if direction.Magnitude > 1 then direction = direction.Unit end
                position += direction * math.clamp(tonumber(V["FreeCam Speed"]) or 50,-10000,250) * math.clamp(dt,0,.1)
            end
            local frame = CFrame.new(position) * rotation
            camera.CameraType = Enum.CameraType.Scriptable
            camera.CFrame = frame; camera.Focus = frame * CFrame.new(0,0,-16)
            writtenFrame,writtenFocus = camera.CFrame,camera.Focus
        end
        function freecam.start()
            freecam.cleanup(); serial += 1; local ticket = serial
            local keyCodes = {Enum.KeyCode.W,Enum.KeyCode.Up,Enum.KeyCode.S,Enum.KeyCode.Down,Enum.KeyCode.A,Enum.KeyCode.Left,
                Enum.KeyCode.D,Enum.KeyCode.Right,Enum.KeyCode.E,Enum.KeyCode.Space,Enum.KeyCode.Q,Enum.KeyCode.LeftControl}
            actionService:BindActionAtPriority(actionId,function(_,state,input)
                local key = input.KeyCode and input.KeyCode.Name
                local direction = directions[key]
                if userInputService:GetFocusedTextBox() or AngelHub.listening then hold(direction,key,false); return Enum.ContextActionResult.Pass end
                hold(direction,key,state == Enum.UserInputState.Begin or state == Enum.UserInputState.Change)
                return Enum.ContextActionResult.Sink
            end,false,Enum.ContextActionPriority.High.Value+1,table.unpack(keyCodes))
            connect(userInputService.InputBegan,function(input,processed)
                if processed or not position or AngelHub.listening or userInputService:GetFocusedTextBox() or overMenu(input.Position) then return end
                if input.UserInputType == Enum.UserInputType.MouseButton2 then
                    dragging = true; mouseMode,mouseIcon = userInputService.MouseBehavior,userInputService.MouseIconEnabled
                    userInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition; userInputService.MouseIconEnabled = false
                end
            end)
            connect(userInputService.InputChanged,function(input)
                if dragging and input.UserInputType == Enum.UserInputType.MouseMovement and not userInputService:GetFocusedTextBox() and not AngelHub.listening then pan(input.Delta) end
            end)
            connect(userInputService.InputEnded,function(input) if input.UserInputType == Enum.UserInputType.MouseButton2 then releaseMouse() end end)
            connect(userInputService.WindowFocusReleased,resetInput); connect(userInputService.TextBoxFocused,resetInput)
            if userInputService.TouchEnabled then
                overlay = Instance.new("Frame"); overlay.Name = "AngelHubFreeCamControls"; overlay.Size = UDim2.fromScale(1,1)
                overlay.BackgroundTransparency = 1; overlay.ZIndex = 30; overlay.Parent = screenGui
                local function button(name,text,positionValue,sizeValue)
                    local obj = Instance.new("TextButton"); obj.Name = name; obj.Text = text; obj.Position = positionValue; obj.Size = sizeValue
                    obj.Font = Enum.Font.SourceSansBold; obj.TextSize = 20; obj.TextColor3 = Color3.new(1,1,1)
                    obj.BackgroundColor3 = Color3.fromRGB(25,25,25); obj.BackgroundTransparency = .3; obj.ZIndex = 31; obj.Parent = overlay
                    return obj
                end
                local pad = button("Move","",UDim2.new(0,20,1,-150),UDim2.fromOffset(104,104))
                local knob = Instance.new("Frame"); knob.Name="Stick"; knob.Size=UDim2.fromOffset(26,26)
                knob.AnchorPoint=Vector2.new(.5,.5); knob.Position=UDim2.fromScale(.5,.5); knob.BackgroundColor3=Color3.fromRGB(220,220,220); knob.ZIndex=32; knob.Parent=pad
                local function move(input)
                    local center = pad.AbsolutePosition+pad.AbsoluteSize*.5
                    local v = (Vector2.new(input.Position.X,input.Position.Y)-center)/42
                    if v.Magnitude > 1 then v = v.Unit end
                    if v.Magnitude < .12 then v = Vector2.new(0,0) end
                    stickX,stickY = v.X,v.Y; knob.Position = UDim2.new(.5,v.X*36,.5,v.Y*36)
                end
                connect(pad.InputBegan,function(input) if input.UserInputType == Enum.UserInputType.Touch and not moveTouch then moveTouch=input; move(input) end end)
                for _, definition in ipairs({{"Up","+",-152},{"Down","−",-96}}) do
                    local obj = button(definition[1],definition[2],UDim2.new(1,-70,1,definition[3]),UDim2.fromOffset(48,48))
                    connect(obj.InputBegan,function(input) if input.UserInputType == Enum.UserInputType.Touch then hold(definition[1],input,true) end end)
                    connect(obj.InputEnded,function(input) hold(definition[1],input,false) end)
                end
                local exit = button("Exit","Exit FreeCam",UDim2.new(.5,-66,0,48),UDim2.fromOffset(132,30))
                connect(exit.Activated,function() if AngelHub.setters["FreeCam"] then AngelHub.setters["FreeCam"](false) end end)
                connect(userInputService.TouchStarted,function(input,processed)
                    if not processed and not lookTouch and input ~= moveTouch and workspace.CurrentCamera and not overMenu(input.Position)
                        and input.Position.X > workspace.CurrentCamera.ViewportSize.X*.45 and not userInputService:GetFocusedTextBox() then lookTouch=input end
                end)
                connect(userInputService.TouchMoved,function(input)
                    if input == moveTouch then move(input)
                    elseif input == lookTouch and position and not AngelHub.listening and not userInputService:GetFocusedTextBox() then pan(input.Delta) end
                end)
                connect(userInputService.TouchEnded,function(input)
                    hold("Up",input,false); hold("Down",input,false)
                    if input == moveTouch then moveTouch=nil;stickX,stickY=0,0;knob.Position=UDim2.fromScale(.5,.5) end
                    if input == lookTouch then lookTouch=nil end
                end)
                local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
                touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
                if touchGui then touchEnabled = touchGui.Enabled; touchGui.Enabled = false end
            end
            task.spawn(function()
                if stopped or serial ~= ticket or not enabled["FreeCam"] then return end
                local ok, result = pcall(function()
                    local scripts = localPlayer:FindFirstChild("PlayerScripts")
                    local module = scripts and scripts:FindFirstChild("PlayerModule")
                    return module and require(module):GetControls()
                end)
                if not ok or stopped or serial ~= ticket or not enabled["FreeCam"] or type(result) ~= "table" then return end
                if type(result.Disable) == "function" and type(result.Enable) == "function" and type(result.controlsEnabled) == "boolean" then
                    local prior = result.controlsEnabled
                    controls,controlsEnabled = result,prior
                    local success = pcall(function() result:Disable() end)
                    if serial ~= ticket or stopped or not enabled["FreeCam"] then
                        if prior then
                            if not stopped and enabled["FreeCam"] and controls == result then controlsEnabled = true
                            else pcall(function() result:Enable() end) end
                        end
                    elseif not success then
                        if prior then pcall(function() result:Enable() end) end
                        controls,controlsEnabled = nil,nil
                    end
                end
            end)
            -- Off-thread via the TaskManager: FreeCam renders on the manager
            -- thread instead of a BindToRenderStep hook inside the game's
            -- render step; cleanup() disconnects the task.
            freecam.task = TaskManager:Connect(function(dt)
                render(dt)
            end, 0, "FreeCam", function(err)
                warn("Angel Hub FreeCam: "..tostring(err)); if AngelHub.setters["FreeCam"] then AngelHub.setters["FreeCam"](false) end
            end)
        end

    local function conflict()
        return (AngelHub.mm2FlingBusy and AngelHub.mm2FlingOwner~="farm" and AngelHub.mm2FlingOwner~="win")
            or (AngelHub.mm2KnifeKillBusy and AngelHub.mm2KnifeKillOwner~="farm")
            or V["Enable Speed"] or V["Infinite Jump"] or V["Enable Fly"] or V["Air Walk"] or V["Air Swim"]
            or V["Walk Fling"] or V["Auto Fling Selected Target"] or V["Auto Vote"] or V["Noclip"]
    end
    local old=AngelHub.setters["FreeCam"]
    AngelHub.setters["FreeCam"]=function(value)
        if value==true then
            if stopped or conflict() or not freecam.available() then
                old(false); if AngelHub.setFreeCamStatus then AngelHub.setFreeCamStatus("FreeCam: desactiva movimiento o comprueba la camara") end;return false
            end
            if V["FreeCam"] then return true end
            old(true)
            local ok,err=pcall(freecam.start)
            if not ok then freecam.cleanup();old(false);warn("Angel Hub FreeCam: "..tostring(err));if AngelHub.setFreeCamStatus then AngelHub.setFreeCamStatus("FreeCam: error al iniciar")end;return false end
            if AngelHub.setFreeCamStatus then AngelHub.setFreeCamStatus("FreeCam activo") end
            return true
        end
        old(false);freecam.cleanup();if AngelHub.setFreeCamStatus then AngelHub.setFreeCamStatus("FreeCam apagado")end;return true
    end
    for _,name in ipairs({"Enable Speed","Infinite Jump","Enable Fly","Air Walk","Air Swim","Walk Fling","Auto Fling Selected Target","Auto Vote","Noclip"})do
        local setter=AngelHub.setters[name]
        if setter then AngelHub.setters[name]=function(value)
            if value==true and V["FreeCam"] then if AngelHub.status then AngelHub.status("Desactiva FreeCam primero") end;return false end
            return setter(value)
        end end
    end
    screenGui.Destroying:Connect(function()stopped=true;freecam.cleanup()end)
end

-- Air Walk uses an opt-in local support platform and releases it on disable.
local function installAirWalk(screenGui)
    local V=AngelHub.values
    local enabled=V
    local stopped=false
    local airWalk = {}
    do
        local platform, controls, tracked, airY = nil, nil, nil, nil
        local heldUp, heldDown, controlConnections = {}, {}, {}
        local function clearInput() table.clear(heldUp); table.clear(heldDown) end
        local function destroyPlatform()
            if platform then pcall(function() platform:Destroy() end); platform = nil end
            tracked, airY = nil, nil
        end
        local function destroyControls()
            for _, connection in ipairs(controlConnections) do connection:Disconnect() end
            table.clear(controlConnections)
            if controls then pcall(function() controls:Destroy() end); controls = nil end
        end
        function airWalk.toggle(value)
            destroyPlatform(); destroyControls(); clearInput()
            if not value or not userInputService.TouchEnabled then return end
            controls = Instance.new("Frame")
            controls.Name = "AngelHubAirWalkControls"; controls.Size = UDim2.fromScale(1, 1)
            controls.BackgroundTransparency = 1; controls.Parent = screenGui
            for _, spec in ipairs({{"Up", "+", -152, heldUp}, {"Down", "−", -96, heldDown}}) do
                local button = Instance.new("TextButton")
                button.Name = spec[1]; button.Text = spec[2]
                button.Position = UDim2.new(1, -70, 1, spec[3]); button.Size = UDim2.fromOffset(48, 48)
                button.TextSize = 18; button.TextColor3 = Color3.new(1, 1, 1)
                button.BackgroundColor3 = Color3.fromRGB(25, 25, 25); button.BackgroundTransparency = 0.3
                button.ZIndex = 31; button.Parent = controls
                local bucket = spec[4]
                table.insert(controlConnections, button.InputBegan:Connect(function(input)
                    if enabled["Air Walk"] and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then bucket[input] = true end
                end))
                table.insert(controlConnections, button.InputEnded:Connect(function(input) bucket[input] = nil end))
            end
        end
        function airWalk.step(dt, character, humanoid, root)
            if not enabled["Air Walk"] then return end
            if not character or not character.Parent or not humanoid or humanoid.Health<=0 or not root or root.Anchored or humanoid.Sit or humanoid.SeatPart then destroyPlatform(); clearInput(); return end
            local hip = tonumber(humanoid.HipHeight) or 2
            if hip <= 0 then hip = 2 end
            local foot = root.Position.Y - hip - root.Size.Y * 0.5 - 0.5
            if tracked ~= character or not airY then tracked, airY = character, foot end
            if not platform or not platform.Parent then
                platform = Instance.new("Part")
                platform.Name = "AngelHubAirWalkPlatform"; platform.Anchored = true; platform.CanCollide = true
                platform.CanQuery = false; platform.CanTouch = false; platform.CastShadow = false
                platform.Size = Vector3.new(16, 1, 16); platform.Transparency = 1; platform.Parent = workspace
            end
            local up, down = next(heldUp) ~= nil, next(heldDown) ~= nil
            local step = math.clamp(tonumber(dt) or 0, 0, 0.1)
            local velocity = root.AssemblyLinearVelocity
            if up and not down then
                airY = math.max(airY, foot) + 22 * step
                if velocity.Y < 22 then root.AssemblyLinearVelocity = Vector3.new(velocity.X, 22, velocity.Z) end
            elseif down and not up then
                airY = foot - 22 * step - 1.4
                if velocity.Y > -22 then root.AssemblyLinearVelocity = Vector3.new(velocity.X, -22, velocity.Z) end
            else
                airY = math.max(airY, foot)
            end
            platform.CFrame = CFrame.new(root.Position.X, airY, root.Position.Z)
        end
        function airWalk.inputBegan(input, processed)
            if not enabled["Air Walk"] or processed or AngelHub.listening or userInputService:GetFocusedTextBox() then return end
            if input.UserInputType == Enum.UserInputType.Keyboard then
                if input.KeyCode == Enum.KeyCode.Space then heldUp[input.KeyCode] = true
                elseif input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then heldDown[input.KeyCode] = true end
            end
        end
        function airWalk.inputEnded(input)
            heldUp[input], heldDown[input] = nil, nil
            if input.UserInputType == Enum.UserInputType.Keyboard then heldUp[input.KeyCode], heldDown[input.KeyCode] = nil, nil end
        end
        function airWalk.clearInput() clearInput() end
        function airWalk.cleanup() airWalk.toggle(false) end
    end

    local function conflict()
        return (AngelHub.mm2FlingBusy and AngelHub.mm2FlingOwner~="farm" and AngelHub.mm2FlingOwner~="win")
            or (AngelHub.mm2KnifeKillBusy and AngelHub.mm2KnifeKillOwner~="farm")
            or V["Auto Vote"] or V["Enable Fly"] or V["Noclip"] or V["Air Swim"] or V["Walk Fling"] or V["FreeCam"] or V["Auto Fling Selected Target"]
    end
    local old=AngelHub.setters["Air Walk"]
    AngelHub.setters["Air Walk"]=function(value)
        if value==true and (stopped or conflict()) then
            old(false);airWalk.cleanup();if AngelHub.setAirWalkStatus then AngelHub.setAirWalkStatus("Air Walk: desactiva movimiento incompatible")end;return false
        end
        old(not stopped and value==true)
        local ok,err=pcall(airWalk.toggle,V["Air Walk"]==true)
        if not ok then old(false);airWalk.cleanup();warn("Angel Hub Air Walk: "..tostring(err));return false end
        if AngelHub.setAirWalkStatus then AngelHub.setAirWalkStatus(V["Air Walk"] and "Air Walk activo" or "Air Walk apagado")end
        return V["Air Walk"]
    end
    for _,name in ipairs({"Noclip","Enable Fly","Air Swim","Walk Fling","Auto Vote","Auto Fling Selected Target"})do
        local setter=AngelHub.setters[name]
        if setter then AngelHub.setters[name]=function(value)
            if value==true and V["Air Walk"] then if AngelHub.status then AngelHub.status("Desactiva Air Walk primero")end;return false end
            return setter(value)
        end end
    end
    local connections={}
    local function listen(signal,fn)if signal then table.insert(connections,signal:Connect(fn))end end
    listen(userInputService.InputBegan,airWalk.inputBegan)
    listen(userInputService.InputEnded,airWalk.inputEnded)
    listen(userInputService.WindowFocusReleased,airWalk.clearInput)
    listen(userInputService.TextBoxFocused,airWalk.clearInput)
    -- Off-thread: Air Walk steps on its own thread, not on Heartbeat.
    local airWalkTask = TaskManager:Connect(function(dt)
        if not V["Air Walk"] then return end
        local character=getCharacter(localPlayer)
        local human=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        airWalk.step(dt,character,human,root)
    end, 0, "Air Walk", function(err)
        warn("Angel Hub Air Walk: "..tostring(err));AngelHub.setters["Air Walk"](false)
    end)
    screenGui.Destroying:Connect(function()
        stopped=true;airWalkTask:Disconnect();airWalk.cleanup();for _,c in ipairs(connections)do c:Disconnect()end
    end)
end

-- Air Swim changes only empty voxels locally, tracking and restoring each one.
local function installAirSwim(screenGui)
    local V=AngelHub.values;local enabled=V
    local stopped=false
    local function message(text)if AngelHub.setSwimStatus then AngelHub.setSwimStatus(text)elseif AngelHub.status then AngelHub.status(text)end end
    local airSwim = {}
    do
        local terrain, active, tracked, lastKey, elapsed = nil, nil, nil, nil, 0
        local function restore()
            local old = active
            if not old then return true end
            local ok = pcall(function()
                local materials, occupancy = old.terrain:ReadVoxels(old.region,4)
                local changed = false
                for _, cell in ipairs(old.cells) do
                    local x,y,z = cell[1],cell[2],cell[3]
                    if materials[x][y][z] == Enum.Material.Water and occupancy[x][y][z] == 1 then
                        materials[x][y][z] = Enum.Material.Air; occupancy[x][y][z] = 0; changed = true
                    end
                end
                if changed then old.terrain:WriteVoxels(old.region,4,materials,occupancy) end
            end)
            if ok then active = nil; return true end
            return false
        end
        function airSwim.available()
            local ok, result = pcall(function() return workspace:FindFirstChildOfClass("Terrain") end)
            if not ok or not result then return false end
            terrain = result; return true
        end
        function airSwim.toggle()
            tracked, lastKey, elapsed = nil,nil,1
            return restore()
        end
        function airSwim.cleanup()
            tracked, lastKey = nil,nil
            return restore()
        end
        function airSwim.step(dt, character, human, root)
            if not enabled["Air Swim"] then return end
            if not character or not character.Parent or not human or not root or root.Anchored or human.Sit or human.SeatPart then
                tracked, lastKey = nil,nil
                if not restore() then error("terrain restoration failed") end
                return
            end
            elapsed += math.max(0,dt); if elapsed < .2 then return end; elapsed = 0
            local pos = root.Position - Vector3.new(0,1,0)
            local size = 6
            local gx,gy,gz = math.floor(pos.X/4),math.floor(pos.Y/4),math.floor(pos.Z/4)
            local key = tostring(gx)..":"..tostring(gy)..":"..tostring(gz)..":"..tostring(size)
            if character == tracked and key == lastKey then return end
            if not restore() then error("terrain restoration failed") end
            if not terrain or not terrain.Parent then error("terrain unavailable") end
            local center = Vector3.new(gx*4,gy*4,gz*4)
            local extent = Vector3.new(size,size,size)
            local region = Region3.new(center-extent,center+extent):ExpandToGrid(4)
            local materials, occupancy = terrain:ReadVoxels(region,4)
            local cells = {}
            for x, plane in ipairs(materials) do for y, row in ipairs(plane) do for z, material in ipairs(row) do
                if material == Enum.Material.Air and occupancy[x][y][z] == 0 then
                    table.insert(cells,{x,y,z}); materials[x][y][z] = Enum.Material.Water; occupancy[x][y][z] = 1
                end
            end end end
            if #cells > 0 then
                active = {terrain=terrain,region=region,cells=cells}
                terrain:WriteVoxels(region,4,materials,occupancy)
            end
            tracked,lastKey = character,key
        end
    end

    local function conflict()
        return (AngelHub.mm2FlingBusy and AngelHub.mm2FlingOwner~="farm" and AngelHub.mm2FlingOwner~="win")
            or (AngelHub.mm2KnifeKillBusy and AngelHub.mm2KnifeKillOwner~="farm")
            or V["Auto Vote"] or V["Enable Fly"] or V["Noclip"] or V["Air Walk"] or V["Walk Fling"] or V["FreeCam"] or V["Auto Fling Selected Target"]
    end
    local old=AngelHub.setters["Air Swim"]
    AngelHub.setters["Air Swim"]=function(value)
        if value==true and (stopped or conflict() or not airSwim.available()) then
            old(false);airSwim.toggle();message("Air Swim: terreno no disponible o movimiento incompatible");return false
        end
        local restored=airSwim.toggle()
        old(restored and not stopped and value==true)
        message(not restored and "Air Swim: restauracion pendiente; reintentando" or (V["Air Swim"] and "Air Swim activo; terreno local temporal" or "Air Swim apagado"))
        return V["Air Swim"]
    end
    for _,name in ipairs({"Noclip","Enable Fly","Air Walk","Walk Fling","Auto Vote","Auto Fling Selected Target"})do
        local setter=AngelHub.setters[name]
        if setter then AngelHub.setters[name]=function(value)
            if value==true and V["Air Swim"] then message("Desactiva Air Swim primero");return false end
            return setter(value)
        end end
    end
    local retry=0
    -- Off-thread: Air Swim steps on its own thread, not on Heartbeat.
    local airSwimTask = TaskManager:Connect(function(dt)
        if not V["Air Swim"] then
            retry+=math.max(tonumber(dt) or 0,0)
            if retry>=1 then retry=0;if airSwim.cleanup() then return end;message("Air Swim: restauracion pendiente; reintentando")end
            return
        end
        local character=getCharacter(localPlayer)
        local human=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if human and human.Health<=0 then human=nil end
        airSwim.step(dt,character,human,root)
    end, 0, "Air Swim", function(err)
        warn("Angel Hub Air Swim: "..tostring(err));AngelHub.setters["Air Swim"](false);message("Air Swim detenido: error de terreno")
    end)
    screenGui.Destroying:Connect(function()stopped=true;airSwimTask:Disconnect();if not airSwim.cleanup() then warn("Angel Hub Air Swim: terrain restore failed")end end)
end

-- Voluntary fixed-power Walk Fling (Infinite Yield walkfling, POWER=30000); restore every owned property on disable.
local function installWalkFling(screenGui)
    local V=AngelHub.values
    local enabled=V
    local run=game:GetService("RunService")
    local stopped=false
    local walkFling = {}
    do
        local collisions = setmetatable({}, {__mode = "k"})
        local trackedCharacter, pulse = nil, nil
        local oscillation = 0.1
        local POWER = 30000
        local function nearSpikeVector(value, spike)
            return math.abs(value.X - spike.X) <= math.max(50, math.abs(spike.X) * 0.05)
                and math.abs(value.Y - spike.Y) <= math.max(50, math.abs(spike.Y) * 0.05)
                and math.abs(value.Z - spike.Z) <= math.max(50, math.abs(spike.Z) * 0.05)
        end
        local function restorePulse()
            local state = pulse; pulse = nil
            if not state then return end
            pcall(function()
                local value = state.root.AssemblyLinearVelocity
                local nearSpike = value == state.spike or nearSpikeVector(value, state.spike)
                local nearOscillation = state.oscillated and (value == state.oscillated or (value - state.oscillated).Magnitude <= 1)
                if nearSpike or nearOscillation then
                    state.root.AssemblyLinearVelocity = state.velocity
                    state.root.Velocity = state.velocity
                end
            end)
        end
        local function restoreCollisions()
            for part, original in pairs(collisions) do
                pcall(function() if part.CanCollide == false then part.CanCollide = original end end)
                collisions[part] = nil
            end
            trackedCharacter = nil
        end
        function walkFling.cleanup()
            restorePulse(); restoreCollisions(); oscillation = 0.1
        end
        function walkFling.heartbeat(character, humanoid, root)
            if not enabled["Walk Fling"] then return end
            restorePulse()
            if not character or not character.Parent or not humanoid or not root or root.Anchored or humanoid.Sit or humanoid.SeatPart then
                restoreCollisions(); return
            end
            if trackedCharacter ~= character then restoreCollisions(); trackedCharacter = character end
            for _, part in ipairs(character:GetChildren()) do
                if part:IsA("BasePart") then
                    if collisions[part] == nil then collisions[part] = part.CanCollide end
                    part.CanCollide = false
                end
            end
            local velocity = root.AssemblyLinearVelocity
            local spike = velocity * POWER + Vector3.new(0, POWER, 0)
            pulse = {character=character, root=root, velocity=velocity, spike=spike}
            root.Velocity = spike; root.AssemblyLinearVelocity = spike
        end
        function walkFling.render()
            local state = pulse
            if not enabled["Walk Fling"] or not state or state.character ~= getCharacter(localPlayer) then return end
            pcall(function()
                if state.root then
                    state.root.Velocity = state.velocity
                    state.root.AssemblyLinearVelocity = state.velocity
                    state.restored = true
                end
            end)
        end
        function walkFling.stepped()
            local state = pulse
            if not enabled["Walk Fling"] or not state or not state.restored or state.character ~= getCharacter(localPlayer) then return end
            pcall(function()
                if state.root then
                    local motion = state.velocity + Vector3.new(0, oscillation, 0)
                    state.oscillated = motion
                    state.root.Velocity = motion; state.root.AssemblyLinearVelocity = motion
                    oscillation = -oscillation
                end
            end)
        end
    end

    local function conflict()
        return (AngelHub.mm2FlingBusy and AngelHub.mm2FlingOwner~="farm" and AngelHub.mm2FlingOwner~="win")
            or (AngelHub.mm2KnifeKillBusy and AngelHub.mm2KnifeKillOwner~="farm")
            or V["Auto Vote"] or V["Enable Fly"] or V["Enable Speed"] or V["Noclip"]
            or V["Air Walk"] or V["Air Swim"] or V["Auto Fling Selected Target"] or V["FreeCam"]
    end
    local old=AngelHub.setters["Walk Fling"]
    AngelHub.setters["Walk Fling"]=function(value)
        if value==true and (stopped or conflict() or not run.RenderStepped or not run.Stepped) then
            old(false);walkFling.cleanup();if AngelHub.setWalkFlingStatus then AngelHub.setWalkFlingStatus("Walk Fling: desactiva movimiento o revisa fisica") end;return false
        end
        old(value==true and not stopped);walkFling.cleanup()
        if V["Walk Fling"] and AngelHub.suspendAntiFling then AngelHub.suspendAntiFling() end
        if AngelHub.setWalkFlingStatus then AngelHub.setWalkFlingStatus(V["Walk Fling"] and "Walk Fling activo" or "Walk Fling apagado") end
        return V["Walk Fling"]
    end
    for _,name in ipairs({"Enable Fly","Enable Speed","Noclip","Air Walk","Air Swim","Auto Vote","Auto Fling Selected Target"})do
        local setter=AngelHub.setters[name]
        if setter then AngelHub.setters[name]=function(value)
            if value==true and V["Walk Fling"] then if AngelHub.status then AngelHub.status("Desactiva Walk Fling primero") end;return false end
            return setter(value)
        end end
    end
    local connections={}
    local function listen(signal,fn)if signal then table.insert(connections,signal:Connect(fn))end end
    local function safe(fn,...)
        local ok,err=pcall(fn,...)
        if not ok then warn("Angel Hub Walk Fling: "..tostring(err));AngelHub.setters["Walk Fling"](false) end
    end
    -- Off-thread: the pulse is set from our own thread. The RenderStepped/Stepped
    -- listeners below stay as phase hooks: that trick only works between those
    -- exact physics steps, so it cannot move to a plain wait loop.
    local walkFlingTask = TaskManager:Connect(function()
        if not V["Walk Fling"] then return end
        local character=getCharacter(localPlayer)
        local human=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if human and human.Health<=0 then human=nil end
        safe(walkFling.heartbeat,character,human,root)
    end, 0, "Walk Fling")
    listen(run.RenderStepped,function()if not stopped then safe(walkFling.render)end end)
    listen(run.Stepped,function()if not stopped then safe(walkFling.stepped)end end)
    screenGui.Destroying:Connect(function()
        stopped=true;walkFlingTask:Disconnect();walkFling.cleanup();for _,c in ipairs(connections)do c:Disconnect()end
    end)
end

-- Local-only X-Ray; bounded work per frame and conditional restoration.
local function installXRay(screenGui)
    local V=AngelHub.values
    local stopped=false
    local records,indexed=setmetatable({}, {__mode="k"}),setmetatable({}, {__mode="k"})
    local parts,cursor,pause,generation={},1,0,0
    local function restore(part)
        local record=records[part];if not record then return end
        pcall(function()if part.LocalTransparencyModifier==record.applied then part.LocalTransparencyModifier=record.base end end)
        records[part]=nil
    end
    local function clear()
        for part in pairs(records)do restore(part)end
        table.clear(parts);table.clear(indexed);cursor,pause=1,0
    end
    local function add(part)
        if part:IsA("BasePart") and not indexed[part] then indexed[part]=true;table.insert(parts,part)end
    end
    local function step(dt)
        if stopped or not V["X-Ray"] then return end
        pause=math.max(0,pause-math.max(tonumber(dt) or 0,0));if pause>0 then return end
        for _=1,200 do
            local part=parts[cursor]
            if not part then cursor=1;pause=.2;break end
            if not part.Parent or not part:IsDescendantOf(workspace) then
                restore(part);indexed[part]=nil;parts[cursor]=parts[#parts];parts[#parts]=nil
            else
                local valid=part.Transparency<.98 and part.Anchored
                local ancestor=part.Parent
                while valid and ancestor and ancestor~=workspace do
                    if ancestor:IsA("Tool") or (ancestor:IsA("Model") and ancestor:FindFirstChildOfClass("Humanoid")) then valid=false end
                    ancestor=ancestor.Parent
                end
                if valid then
                    local current=part.LocalTransparencyModifier;local record=records[part]
                    if not record then record={base=current};records[part]=record
                    elseif current~=record.applied then record.base=current end
                    record.applied=math.max(record.base,math.clamp(tonumber(V["XRay Transparency"]) or .5,0,1))
                    if current~=record.applied then part.LocalTransparencyModifier=record.applied end
                else restore(part)end
                cursor+=1
            end
        end
    end
    local old=AngelHub.setters["X-Ray"]
    AngelHub.setters["X-Ray"]=function(value)
        generation+=1;clear();old(not stopped and value==true)
        if V["X-Ray"] then
            local ticket=generation
            task.spawn(function()
                local ok,err=pcall(function()
                    for i,part in ipairs(workspace:GetDescendants())do
                        if stopped or ticket~=generation then return end
                        add(part);if i%200==0 then task.wait()end
                    end
                end)
                if not ok then warn("Angel Hub X-Ray: "..tostring(err));if ticket==generation then AngelHub.setters["X-Ray"](false)end end
            end)
        end
    end
    local added=workspace.DescendantAdded:Connect(function(part)if V["X-Ray"] then add(part)end end)
    -- Off-thread: X-Ray steps on its own thread, not on Heartbeat.
    local xrayTask = TaskManager:Connect(function(dt)
        step(dt)
    end, 0, "X-Ray", function(err)
        warn("Angel Hub X-Ray: "..tostring(err));AngelHub.setters["X-Ray"](false)
    end)
    screenGui.Destroying:Connect(function()stopped=true;xrayTask:Disconnect();generation+=1;added:Disconnect();clear()end)
end

-- Reversible local visual performance options.
local function installFPSOptions(screenGui)
    local V=AngelHub.values
    local lighting=game:GetService("Lighting")
    local stopped=false
    local connections={}
    local function listen(signal,callback)if signal then table.insert(connections,signal:Connect(callback))end end
    local function message(text)if AngelHub.status then AngelHub.status(text)else warn("Angel Hub: "..tostring(text))end end
    local function characterParts()
        local character=getCharacter(localPlayer)
        local human=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        return character,human,root
    end
            local fps = {}
            local names = {
                "Remove Textures","Disable Particles","Disable Shadows","Simple Materials","Lowest Render Quality",
                "Low Detail Meshes","Hide Distant Scenery","Simplify Terrain","Disable Post Effects","Simple Lighting",
                "Disable Local Lights","Simplify Game UI","Hide World UI","Hide Game UI","Hide Roblox Panels",
            }
            local enabledOptions, saved, jobs, scenery, coreSaved = {}, {}, {}, {}, {}
            local sequence, elapsed = 0, 0
            local function own(option,object,property,value)
                if not object then return end
                pcall(function()
                    local records = saved[option] or {}; saved[option] = records
                    local entry = records[object] or {}; records[object] = entry
                    if not entry[property] then entry[property] = {original=object[property],applied=value}
                    elseif object[property] ~= entry[property].applied then entry[property].original = object[property] end
                    object[property] = value; entry[property].applied = value
                end)
            end
            local function restoreProperty(option,object,property)
                local records = saved[option]; local entry = records and records[object]; local record = entry and entry[property]
                if not record then return end
                pcall(function() if object[property] == record.applied then object[property] = record.original end end)
                entry[property] = nil
                if not next(entry) then records[object] = nil end
            end
            local function restore(option)
                local records = saved[option]; saved[option] = nil
                if records then for object,entry in pairs(records) do for property,record in pairs(entry) do
                    pcall(function() if object[property] == record.applied then object[property] = record.original end end)
                end end end
            end
            local function protected(object)
                local cur = object
                while cur do
                    if cur == screenGui or cur.Name == "TouchGui" or cur.Name == "Chat" or cur.Name == "BubbleChat" then return true end
                    cur = cur.Parent
                end
                return false
            end
            local function staticMapPart(part)
                if not part.Anchored or not part.CanCollide then return false end
                local cur = part.Parent
                while cur and cur ~= workspace do
                    if cur:IsA("Tool") or cur:IsA("Accessory") or cur:FindFirstChildOfClass("Humanoid") then return false end
                    cur = cur.Parent
                end
                return cur == workspace
            end
            local function sceneryUpdate(part)
                if not enabledOptions["Hide Distant Scenery"] then return end
                local _,human,root = characterParts()
                if part.Parent and human and root and staticMapPart(part) and (part.Position-root.Position).Magnitude > 350 then
                    own("Hide Distant Scenery",part,"LocalTransparencyModifier",1)
                else restoreProperty("Hide Distant Scenery",part,"LocalTransparencyModifier") end
            end
            local function applyOne(option,object)
                if not enabledOptions[option] or not object then return end
                pcall(function()
                    if object ~= workspace and object ~= lighting and object.Parent == nil then return end
                    if option == "Remove Textures" then
                        if object:IsA("Decal") or object:IsA("Texture") then own(option,object,"Transparency",1)
                        elseif object:IsA("MeshPart") then own(option,object,"TextureID","")
                        elseif object:IsA("SpecialMesh") then own(option,object,"TextureId","") end
                    elseif option == "Disable Particles" and (object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam") or object:IsA("Smoke") or object:IsA("Fire") or object:IsA("Sparkles")) then
                        own(option,object,"Enabled",false)
                    elseif option == "Disable Shadows" then
                        if object == lighting then own(option,object,"GlobalShadows",false)
                        elseif object:IsA("BasePart") then own(option,object,"CastShadow",false) end
                    elseif option == "Simple Materials" and object:IsA("BasePart") then
                        own(option,object,"Material",Enum.Material.SmoothPlastic); own(option,object,"Reflectance",0)
                    elseif option == "Low Detail Meshes" and (object:IsA("MeshPart") or object:IsA("PartOperation")) then
                        own(option,object,"RenderFidelity",Enum.RenderFidelity.Performance)
                    elseif option == "Hide Distant Scenery" and object:IsA("BasePart") then
                        scenery[object] = true; sceneryUpdate(object)
                    elseif option == "Simplify Terrain" and object:IsA("Terrain") then
                        own(option,object,"Decoration",false); own(option,object,"WaterWaveSize",0)
                        own(option,object,"WaterWaveSpeed",0); own(option,object,"WaterReflectance",0)
                    elseif option == "Disable Post Effects" and object:IsA("PostEffect") then own(option,object,"Enabled",false)
                    elseif option == "Simple Lighting" and object == lighting then
                        own(option,object,"EnvironmentDiffuseScale",0); own(option,object,"EnvironmentSpecularScale",0)
                    elseif option == "Disable Local Lights" and object:IsA("Light") then own(option,object,"Enabled",false)
                    elseif not protected(object) then
                        if option == "Simplify Game UI" then
                            if object:IsA("UIStroke") or object:IsA("UIGradient") then own(option,object,"Enabled",false)
                            elseif object:IsA("ViewportFrame") then own(option,object,"Visible",false) end
                        elseif option == "Hide World UI" and (object:IsA("BillboardGui") or object:IsA("SurfaceGui")) then own(option,object,"Enabled",false)
                        elseif option == "Hide Game UI" and object:IsA("ScreenGui") then own(option,object,"Enabled",false) end
                    end
                end)
            end
            local function containers()
                local out = {workspace,lighting}
                local gui = localPlayer:FindFirstChildOfClass("PlayerGui")
                if gui then table.insert(out,gui) end
                return out
            end
            local function queue(option)
                sequence += 1; local token = sequence
                local items = {}
                for _, container in ipairs(containers()) do
                    table.insert(items,container)
                    local ok, descendants = pcall(function() return container:GetDescendants() end)
                    if ok and type(descendants) == "table" then for _,object in ipairs(descendants) do table.insert(items,object) end end
                end
                jobs[option] = {items=items,index=1,token=token}
            end
            local function restorePanels()
                local starter = coreSaved.service
                if starter then for kind,value in pairs(coreSaved) do if kind ~= "service" then
                    pcall(function() if starter:GetCoreGuiEnabled(kind) == false then starter:SetCoreGuiEnabled(kind,value) end end)
                end end end
                table.clear(coreSaved)
            end
            function fps.toggle(option,on)
                if not on then
                    enabledOptions[option] = nil; jobs[option] = nil
                    if option == "Hide Roblox Panels" then restorePanels() end
                    if option == "Hide Distant Scenery" then table.clear(scenery) end
                    restore(option); return true
                end
                if enabledOptions[option] then return true end
                if option == "Lowest Render Quality" then
                    local ok, rendering = pcall(function() return settings().Rendering end)
                    if not ok or not rendering then return false end
                    local okRead, original = pcall(function() return rendering.QualityLevel end)
                    local okWrite = okRead and pcall(function() rendering.QualityLevel = Enum.QualityLevel.Level01 end)
                    if not okWrite then return false end
                    saved[option] = {[rendering]={QualityLevel={original=original,applied=Enum.QualityLevel.Level01}}}
                elseif option == "Hide Roblox Panels" then
                    local ok, starter = pcall(function() return game:GetService("StarterGui") end)
                    if not ok or not starter then return false end
                    coreSaved.service = starter
                    local successes = 0
                    for _,kind in ipairs({Enum.CoreGuiType.PlayerList,Enum.CoreGuiType.Backpack,Enum.CoreGuiType.Chat,Enum.CoreGuiType.EmotesMenu}) do
                        local good, original = pcall(function() return starter:GetCoreGuiEnabled(kind) end)
                        if good and type(original) == "boolean" then
                            local changed = pcall(function() starter:SetCoreGuiEnabled(kind,false) end)
                            if changed then coreSaved[kind] = original; successes += 1 end
                        end
                    end
                    if successes == 0 then table.clear(coreSaved); return false end
                else
                    enabledOptions[option] = true; queue(option)
                end
                enabledOptions[option] = true; return true
            end
            function fps.step(dt)
                local budget = 200
                for option,job in pairs(jobs) do
                    while budget > 0 and job.index <= #job.items do
                        applyOne(option,job.items[job.index]); job.index += 1; budget -= 1
                    end
                    if job.index > #job.items then jobs[option] = nil end
                    if budget == 0 then break end
                end
                elapsed += math.max(0,dt)
                if elapsed >= 1 then
                    elapsed = 0
                    if enabledOptions["Hide Distant Scenery"] and not jobs["Hide Distant Scenery"] then
                        local items = {}; for part in pairs(scenery) do table.insert(items,part) end
                        jobs["Hide Distant Scenery"] = {items=items,index=1}
                    end
                end
            end
            function fps.cleanup()
                for _,name in ipairs(names) do fps.toggle(name,false) end
            end
            for _,container in ipairs(containers()) do
                if container.DescendantAdded then listen(container.DescendantAdded,function(object)
                    for option in pairs(enabledOptions) do applyOne(option,object) end
                end) end
            end
            for _,name in ipairs(names) do
                local old = AngelHub.setters[name]
                old = old or function(value) V[name] = value == true end
                do AngelHub.setters[name] = function(value)
                    local on = value == true
                    if on and name=="Hide Distant Scenery" and V["X-Ray"] then message("Desactiva X-Ray primero");return false end
                    if stopped and on then return false end
                    local ok,result=pcall(fps.toggle,name,on)
                    if not ok or not result then fps.toggle(name,false);old(false);message(name..": unavailable on this client");return false end
                    old(on);return true
                end end
            end

    local xray=AngelHub.setters["X-Ray"]
    AngelHub.setters["X-Ray"]=function(value)
        if value==true and V["Hide Distant Scenery"] then message("Desactiva Hide Distant Scenery primero");return false end
        return xray(value)
    end
    -- Off-thread: FPS upkeep steps on its own thread, not on Heartbeat.
    local fpsTask = TaskManager:Connect(function(dt)
        fps.step(dt)
    end, 0, "FPS Options", function(err)
        warn("Angel Hub FPS: "..tostring(err))
    end)
    screenGui.Destroying:Connect(function()
        stopped=true;fpsTask:Disconnect();for _,c in ipairs(connections)do c:Disconnect()end;fps.cleanup()
    end)
end

-- Reversible camera occlusion override, adapted from CameraAccess.
local function installZoomThroughWalls(screenGui)
    local V=AngelHub.values;local old=AngelHub.setters["Zoom Through Walls"]
    local stopped=false;local generation=0;local patch;local pending=false;local retryAt=0
    local function status(text)if AngelHub.setZoomStatus then AngelHub.setZoomStatus(text)end end
    local function restore()
        local p=patch;patch=nil
        if not p then return end
        pcall(function()
            if p.object.Update==p.replacement then
                p.object.Update=p.update
                if p.enabled and type(p.object.Enable)=="function" then p.object:Enable(true)end
            end
        end)
    end
    local function refresh()
        if stopped or not V["Zoom Through Walls"] or pending or os.clock()<retryAt then return end
        retryAt=os.clock()+1;pending=true;local ticket=generation
        task.spawn(function()
            local ok,obj=pcall(function()
                local scripts=localPlayer:FindFirstChild("PlayerScripts")
                local source=scripts and scripts:FindFirstChild("PlayerModule")
                if not source then return nil end
                local success,mod=pcall(require,source)
                local cameras=success and type(mod)=="table" and type(mod.GetCameras)=="function" and mod:GetCameras()
                local occlusion=type(cameras)=="table" and cameras.activeOcclusionModule
                if type(occlusion)=="table" and type(occlusion.Update)=="function" then return occlusion end
                local cameraModule=source:FindFirstChild("CameraModule")
                local popper=cameraModule and cameraModule:FindFirstChild("Poppercam")
                if popper then local good,result=pcall(require,popper);if good then return result end end
            end)
            pending=false
            if stopped or ticket~=generation or not V["Zoom Through Walls"] then return end
            if not ok or type(obj)~="table" or type(obj.Update)~="function" then
                restore();old(false);status("Zoom Through Walls no disponible en esta camara");return
            end
            if patch and patch.object==obj and obj.Update==patch.replacement then return end
            restore()
            local wasEnabled=false
            if type(obj.GetEnabled)=="function" and type(obj.Enable)=="function" then
                local worked,value=pcall(obj.GetEnabled,obj);wasEnabled=worked and value==true
                if wasEnabled then pcall(obj.Enable,obj,false)end
            end
            local cleaned=setmetatable({}, {__mode="k"})
            local replacement=function(instance,_,cameraFrame,focus)
                if not cleaned[instance] then cleaned[instance]=true;if type(instance.Cleanup)=="function" then pcall(instance.Cleanup,instance)end end
                local extrapolator=instance.focusExtrapolator
                if extrapolator and type(extrapolator.Reset)=="function" then pcall(extrapolator.Reset,extrapolator)end
                return cameraFrame,focus
            end
            local update=obj.Update
            local applied=pcall(function()obj.Update=replacement end)
            if not applied then
                if wasEnabled then pcall(obj.Enable,obj,true)end
                old(false);status("Zoom Through Walls: camara protegida");return
            end
            patch={object=obj,update=update,replacement=replacement,enabled=wasEnabled}
            status("Zoom Through Walls activo")
        end)
    end
    AngelHub.setters["Zoom Through Walls"]=function(value)
        generation+=1;retryAt=0;old(not stopped and value==true)
        if V["Zoom Through Walls"] then status("Zoom: buscando camara");refresh()
        else restore();status("Zoom Through Walls apagado")end
    end
    -- Off-thread: refresh() already throttles itself to once a second and
    -- no-ops while disabled, so it can poll from our own thread.
    local zoomTask = TaskManager:Connect(function()refresh()end, 0, "Zoom Through Walls")
    screenGui.Destroying:Connect(function()stopped=true;zoomTask:Disconnect();generation+=1;restore()end)
end

-- Sharp visuals: world look, crosshair, head dots, view lines, arrows, radar, self chams and hit feedback.
-- Every property written is recorded first and restored when the option turns off or the menu unloads.
local function installSharpVisuals(screenGui)
	local V = AngelHub.values
	local Sharp = AngelHub.sharp
	local lighting = game:GetService("Lighting")
	local soundService = game:GetService("SoundService")
	local stopped = false
	local dark = Color3.fromRGB(0, 0, 0)

	-- Property ownership: remember the previous value, write ours, restore only if still ours.
	local owned = {}

	local function own(group, object, property, value)
		local list = owned[group]
		if not list then
			list = {}
			owned[group] = list
		end

		local key = object
		local entry = list[key]
		if not entry then
			entry = { object = object, fields = {} }
			list[key] = entry
		end

		local field = entry.fields[property]
		local ok, current = pcall(function()
			return object[property]
		end)

		if not ok then
			return
		end

		if not field then
			field = { previous = current }
			entry.fields[property] = field
		elseif current ~= field.applied then
			field.previous = current
		end

		if current ~= value then
			pcall(function()
				object[property] = value
			end)
		end

		field.applied = value
	end

	local function release(group)
		local list = owned[group]
		owned[group] = nil

		for _, entry in pairs(list or {}) do
			for property, field in pairs(entry.fields) do
				pcall(function()
					if entry.object[property] == field.applied then
						entry.object[property] = field.previous
					end
				end)
			end
		end
	end

	local created = {}

	local function ensure(name, className, parent)
		local object = created[name]
		if object and object.Parent == parent then
			return object
		end

		if object then
			pcall(function()
				object:Destroy()
			end)
		end

		object = Instance.new(className)
		object.Name = "Zenith" .. name
		object.Parent = parent
		created[name] = object
		return object
	end

	local function destroyCreated(name)
		local object = created[name]
		created[name] = nil
		if object then
			pcall(function()
				object:Destroy()
			end)
		end
	end

	---------------------------------------------------------------- World
	local SKY_FACES = { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" }
	local CLASSIC_SKY = {
		"rbxasset://textures/sky/sky512_bk.tex", "rbxasset://textures/sky/sky512_dn.tex",
		"rbxasset://textures/sky/sky512_ft.tex", "rbxasset://textures/sky/sky512_lf.tex",
		"rbxasset://textures/sky/sky512_rt.tex", "rbxasset://textures/sky/sky512_up.tex",
	}

	local function skyTextures()
		if V["Skybox Preset"] == "Classic" then
			return CLASSIC_SKY
		end

		local ids = {}
		for id in string.gmatch(tostring(V["Skybox ID"] or ""), "%d+") do
			table.insert(ids, "rbxassetid://" .. id)
		end

		if #ids == 1 then
			return { ids[1], ids[1], ids[1], ids[1], ids[1], ids[1] }
		elseif #ids >= 6 then
			return ids
		end

		return nil
	end

	local function updateWorld()
		-- Skybox.
		local textures = V["Skybox Changer"] and skyTextures()
		if textures then
			local sky = lighting:FindFirstChildOfClass("Sky")
			if not sky then
				sky = ensure("Sky", "Sky", lighting)
			end

			for index, face in ipairs(SKY_FACES) do
				own("sky", sky, face, textures[index])
			end

			own("sky", sky, "CelestialBodiesShown", not V["Hide Sun And Moon"])
		else
			release("sky")
			destroyCreated("Sky")
		end

		-- Colour correction (our own effect, never the game's).
		if V["Color Correction"] then
			local effect = ensure("ColorCorrection", "ColorCorrectionEffect", lighting)
			effect.Enabled = true
			effect.Brightness = tonumber(V["CC Brightness"]) or 0
			effect.Contrast = tonumber(V["CC Contrast"]) or 0
			effect.Saturation = tonumber(V["CC Saturation"]) or 0
			effect.TintColor = V["CC Tint"] or Color3.new(1, 1, 1)
		else
			destroyCreated("ColorCorrection")
		end

		-- Fog and atmosphere.
		if V["No Fog"] then
			own("fog", lighting, "FogStart", 100000)
			own("fog", lighting, "FogEnd", 100000)

			for _, child in ipairs(lighting:GetChildren()) do
				if child:IsA("Atmosphere") then
					own("fog", child, "Density", 0)
					own("fog", child, "Haze", 0)
				end
			end
		else
			release("fog")
		end

		-- Ambient.
		if V["Ambient Colour"] then
			local colour = V["Ambient Tint"] or Color3.fromRGB(170, 170, 170)
			own("ambient", lighting, "Ambient", colour)
			own("ambient", lighting, "OutdoorAmbient", colour)
		else
			release("ambient")
		end
	end

	---------------------------------------------------------------- 2D primitives
	local layer = create("Frame", {
		Name = "ZenithSharpVisuals",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, screenGui)

	local function rect(parent, z)
		return create("Frame", { BorderSizePixel = 0, Visible = false, ZIndex = z or 6 }, parent or layer)
	end

	local function line(object, x1, y1, x2, y2, thickness, colour)
		local dx, dy = x2 - x1, y2 - y1
		local length = math.sqrt(dx * dx + dy * dy)
		object.AnchorPoint = Vector2.new(0.5, 0.5)
		object.Position = UDim2.fromOffset((x1 + x2) * 0.5, (y1 + y2) * 0.5)
		object.Size = UDim2.fromOffset(length, thickness)
		object.Rotation = math.deg(math.atan2(dy, dx))
		object.BackgroundColor3 = colour
		object.Visible = length > 0.1
	end

	local function circle(parent, z)
		local frame = rect(parent, z)
		addCorner(frame, 999)
		return frame
	end

	---------------------------------------------------------------- Crosshair
	local cross = {}
	for index = 1, 4 do
		cross[index] = { shadow = rect(layer, 7), bar = rect(layer, 8) }
	end
	local crossDot = circle(layer, 8)
	local crossRing = create("Frame", { BackgroundTransparency = 1, Visible = false, ZIndex = 8, AnchorPoint = Vector2.new(0.5, 0.5) }, layer)
	addCorner(crossRing, 999)
	local crossRingStroke = addStroke(crossRing, Color3.new(1, 1, 1), 1)

	local function hideCrosshair()
		for _, piece in ipairs(cross) do
			piece.shadow.Visible = false
			piece.bar.Visible = false
		end
		crossDot.Visible = false
		crossRing.Visible = false
	end

	local function updateCrosshair(camera)
		if not V["Custom Crosshair"] then
			hideCrosshair()
			return
		end

		local origin = Sharp.aimOrigin(camera)
		local style = V["Crosshair Style"] or "Cross"
		local size = tonumber(V["Crosshair Size"]) or 8
		local thickness = tonumber(V["Crosshair Thickness"]) or 2
		local gap = tonumber(V["Crosshair Gap"]) or 4
		local colour = V["Crosshair Colour"] or Color3.new(1, 1, 1)
		local showCross = style == "Cross" or style == "Cross + Dot"
		local dirs = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

		for index, piece in ipairs(cross) do
			if showCross then
				local d = dirs[index]
				local x1, y1 = origin.X + d[1] * gap, origin.Y + d[2] * gap
				local x2, y2 = origin.X + d[1] * (gap + size), origin.Y + d[2] * (gap + size)
				line(piece.shadow, x1, y1, x2, y2, thickness + 2, dark)
				line(piece.bar, x1, y1, x2, y2, thickness, colour)
			else
				piece.shadow.Visible = false
				piece.bar.Visible = false
			end
		end

		local showDot = style == "Dot" or style == "Cross + Dot"
		crossDot.Visible = showDot
		if showDot then
			local dot = math.max(2, thickness + 1)
			crossDot.AnchorPoint = Vector2.new(0.5, 0.5)
			crossDot.Position = UDim2.fromOffset(origin.X, origin.Y)
			crossDot.Size = UDim2.fromOffset(dot, dot)
			crossDot.BackgroundColor3 = colour
		end

		crossRing.Visible = style == "Circle"
		if crossRing.Visible then
			local diameter = (size + gap) * 2
			crossRing.Position = UDim2.fromOffset(origin.X, origin.Y)
			crossRing.Size = UDim2.fromOffset(diameter, diameter)
			crossRingStroke.Color = colour
			crossRingStroke.Thickness = thickness
		end
	end

	---------------------------------------------------------------- Per player: head dot, view line, arrow
	local pool = {}

	local function entryFor(player)
		local entry = pool[player]
		if entry then
			return entry
		end

		entry = {
			dot = circle(layer, 7),
			viewShadow = rect(layer, 6),
			view = rect(layer, 7),
			arrowA = rect(layer, 8),
			arrowB = rect(layer, 8),
			arrowText = create("TextLabel", {
				BackgroundTransparency = 1,
				Visible = false,
				Font = Enum.Font.SourceSansBold,
				TextSize = 12,
				TextStrokeTransparency = 0,
				TextColor3 = Color3.new(1, 1, 1),
				Size = UDim2.fromOffset(60, 14),
				AnchorPoint = Vector2.new(0.5, 0.5),
				ZIndex = 8,
			}, layer),
			blip = circle(nil, 12),
		}

		pool[player] = entry
		return entry
	end

	local function hideEntry(entry)
		entry.dot.Visible = false
		entry.viewShadow.Visible = false
		entry.view.Visible = false
		entry.arrowA.Visible = false
		entry.arrowB.Visible = false
		entry.arrowText.Visible = false
		entry.blip.Visible = false
	end

	local function removeEntry(player)
		local entry = pool[player]
		pool[player] = nil
		if entry then
			for _, object in pairs(entry) do
				pcall(function()
					object:Destroy()
				end)
			end
		end
	end

	---------------------------------------------------------------- Radar
	local radar = create("Frame", {
		Name = "ZenithRadar",
		Position = UDim2.fromOffset(20, 80),
		Size = UDim2.fromOffset(150, 150),
		BackgroundColor3 = Color3.fromRGB(20, 20, 22),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Visible = false,
		Active = true,
		ZIndex = 10,
	}, screenGui)
	addCorner(radar, 999)
	addStroke(radar, BORDER_COLOR, 1)

	local radarCrossH = rect(radar, 11)
	local radarCrossV = rect(radar, 11)
	radarCrossH.BackgroundColor3 = Color3.fromRGB(60, 60, 64)
	radarCrossV.BackgroundColor3 = Color3.fromRGB(60, 60, 64)
	local radarSelf = circle(radar, 13)
	radarSelf.BackgroundColor3 = Color3.new(1, 1, 1)

	local radarDrag = nil
	radar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			radarDrag = { start = Vector2.new(input.Position.X, input.Position.Y), origin = radar.Position }
		end
	end)

	connectInput(userInputService.InputChanged, function(input)
		if radarDrag and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = Vector2.new(input.Position.X, input.Position.Y) - radarDrag.start
			radar.Position = UDim2.fromOffset(radarDrag.origin.X.Offset + delta.X, radarDrag.origin.Y.Offset + delta.Y)
		end
	end)

	connectInput(userInputService.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			radarDrag = nil
		end
	end)

	local function layoutRadar()
		local size = math.floor(tonumber(V["Radar Size"]) or 150)
		radar.Size = UDim2.fromOffset(size, size)
		radarCrossH.Visible = true
		radarCrossV.Visible = true
		radarCrossH.Position = UDim2.fromOffset(0, size * 0.5)
		radarCrossH.Size = UDim2.fromOffset(size, 1)
		radarCrossV.Position = UDim2.fromOffset(size * 0.5, 0)
		radarCrossV.Size = UDim2.fromOffset(1, size)
		radarSelf.Visible = true
		radarSelf.AnchorPoint = Vector2.new(0.5, 0.5)
		radarSelf.Position = UDim2.fromOffset(size * 0.5, size * 0.5)
		radarSelf.Size = UDim2.fromOffset(6, 6)
		return size
	end

	---------------------------------------------------------------- Self chams
	local selfParts = setmetatable({}, { __mode = "k" })

	local function releaseSelf()
		release("self")
		table.clear(selfParts)
	end

	local SELF_MATERIALS = { ForceField = Enum.Material.ForceField, Neon = Enum.Material.Neon, Glass = Enum.Material.Glass }

	local function updateSelf()
		if not V["Self Chams"] then
			if owned.self then
				releaseSelf()
			end
			return
		end

		local character = getCharacter(localPlayer)
		if not character then
			return
		end

		local material = SELF_MATERIALS[V["Self Material"] or "ForceField"] or Enum.Material.ForceField
		local colour = V["Self Colour"] or Color3.fromRGB(70, 160, 255)

		for _, part in ipairs(character:GetDescendants()) do
			if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
				own("self", part, "Material", material)
				own("self", part, "Color", colour)
				selfParts[part] = true
			end
		end
	end

	---------------------------------------------------------------- Hit sound + hit marker
	local lastShot = -math.huge
	local healthSeen = setmetatable({}, { __mode = "k" })
	local marker = {}
	for index = 1, 4 do
		marker[index] = rect(layer, 9)
	end
	local markerUntil = 0

	connectInput(userInputService.InputBegan, function(input, processed)
		if processed then
			return
		end

		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			lastShot = os.clock()
		end
	end)

	local function onHit()
		if V["Hit Sound"] then
			local id = string.match(tostring(V["Hit Sound ID"] or ""), "%d+")
			if id then
				local sound = Instance.new("Sound")
				sound.SoundId = "rbxassetid://" .. id
				sound.Volume = math.clamp(tonumber(V["Hit Sound Volume"]) or 1, 0, 3)
				pcall(function()
					soundService:PlayLocalSound(sound)
				end)
				task.delay(3, function()
					sound:Destroy()
				end)
			end
		end

		if V["Hit Marker"] then
			markerUntil = os.clock() + 0.25
		end
	end

	local function updateMarker(camera)
		local remaining = markerUntil - os.clock()
		if remaining <= 0 then
			for _, piece in ipairs(marker) do
				piece.Visible = false
			end
			return
		end

		local origin = Sharp.aimOrigin(camera)
		local colour = V["Hit Marker Colour"] or Color3.new(1, 1, 1)
		local dirs = { { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }

		for index, piece in ipairs(marker) do
			local d = dirs[index]
			line(piece, origin.X + d[1] * 5, origin.Y + d[2] * 5, origin.X + d[1] * 11, origin.Y + d[2] * 11, 2, colour)
			piece.BackgroundTransparency = 1 - remaining / 0.25
		end
	end

	---------------------------------------------------------------- Frame
	local function project(camera, position)
		local point, onScreen = camera:WorldToViewportPoint(position)
		return Vector2.new(point.X, point.Y), point.Z, onScreen
	end

	local function frame()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end

		updateCrosshair(camera)
		updateMarker(camera)

		local wantDot, wantView, wantArrows, wantRadar = V["Head Dot"], V["View Line"], V["Offscreen Arrows"], V["Radar"]
		local wantHits = V["Hit Sound"] or V["Hit Marker"]
		radar.Visible = wantRadar == true

		local radarSize = wantRadar and layoutRadar() or 0
		local viewport = camera.ViewportSize
		local centre = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
		local cameraCFrame = camera.CFrame
		local maxDistance = tonumber(V["ESP Max Distance"]) or 5000
		local seen = {}

		if wantDot or wantView or wantArrows or wantRadar or wantHits then
			local myCharacter = getCharacter(localPlayer)
			local myRoot = myCharacter and myCharacter:FindFirstChild("HumanoidRootPart")

			for _, target in ipairs(Sharp.targets()) do
				local player, character, humanoid, root = target.player, target.character, target.humanoid, target.root
				local role = Sharp.role(player, humanoid)

				-- Hit detection: a health drop on an enemy right after we fired.
				local previous = healthSeen[humanoid]
				healthSeen[humanoid] = humanoid.Health
				if wantHits and previous and humanoid.Health < previous and role ~= "Ally" and os.clock() - lastShot < 1.2 then
					onHit()
				end

				local distance = (root.Position - cameraCFrame.Position).Magnitude
				if Sharp.allowed(role) and distance <= maxDistance then
					seen[player] = true
					local entry = entryFor(player)
					local colour = Sharp.colour(role)
					local head = character:FindFirstChild("Head") or root
					local headPoint, headDepth, headOnScreen = project(camera, head.Position)

					-- Head dot.
					entry.dot.Visible = wantDot and headOnScreen and headDepth > 0
					if entry.dot.Visible then
						local radius = math.clamp(400 / math.max(distance, 1), 2, 10)
						entry.dot.AnchorPoint = Vector2.new(0.5, 0.5)
						entry.dot.Position = UDim2.fromOffset(headPoint.X, headPoint.Y)
						entry.dot.Size = UDim2.fromOffset(radius * 2, radius * 2)
						entry.dot.BackgroundColor3 = colour
					end

					-- View line.
					if wantView and headDepth > 0 then
						local length = tonumber(V["View Line Length"]) or 6
						local tip, tipDepth = project(camera, head.Position + head.CFrame.LookVector * length)
						if tipDepth > 0 then
							line(entry.viewShadow, headPoint.X, headPoint.Y, tip.X, tip.Y, 3, dark)
							line(entry.view, headPoint.X, headPoint.Y, tip.X, tip.Y, 1, colour)
						else
							entry.viewShadow.Visible = false
							entry.view.Visible = false
						end
					else
						entry.viewShadow.Visible = false
						entry.view.Visible = false
					end

					-- Off-screen arrows.
					local rootPoint, rootDepth, rootOnScreen = project(camera, root.Position)
					if wantArrows and not (rootOnScreen and rootDepth > 0) then
						local relative = cameraCFrame:PointToObjectSpace(root.Position)
						local direction = Vector2.new(relative.X, -relative.Y)
						if direction.Magnitude < 0.001 then
							direction = Vector2.new(0, 1)
						end
						direction = direction.Unit

						local radius = tonumber(V["Arrow Radius"]) or 160
						local size = tonumber(V["Arrow Size"]) or 14
						local tipPoint = centre + direction * radius
						local back = tipPoint - direction * size
						local side = Vector2.new(-direction.Y, direction.X) * size * 0.6
						line(entry.arrowA, tipPoint.X, tipPoint.Y, back.X + side.X, back.Y + side.Y, 3, colour)
						line(entry.arrowB, tipPoint.X, tipPoint.Y, back.X - side.X, back.Y - side.Y, 3, colour)

						entry.arrowText.Visible = V["Arrow Distance"] == true
						if entry.arrowText.Visible then
							local label = centre + direction * (radius - size - 10)
							entry.arrowText.Position = UDim2.fromOffset(label.X, label.Y)
							entry.arrowText.Text = math.floor(distance + 0.5) .. "m"
							entry.arrowText.TextColor3 = colour
						end
					else
						entry.arrowA.Visible = false
						entry.arrowB.Visible = false
						entry.arrowText.Visible = false
					end

					-- Radar blip.
					if wantRadar and myRoot and not (V["Radar Enemies Only"] and role == "Ally") then
						local range = tonumber(V["Radar Range"]) or 150
						local offset = cameraCFrame:VectorToObjectSpace(root.Position - myRoot.Position)
						local flat = Vector2.new(offset.X, offset.Z) / range
						if flat.Magnitude > 1 then
							flat = flat.Unit
						end

						entry.blip.Parent = radar
						entry.blip.Visible = true
						entry.blip.AnchorPoint = Vector2.new(0.5, 0.5)
						entry.blip.Position = UDim2.fromOffset(radarSize * 0.5 + flat.X * radarSize * 0.46, radarSize * 0.5 + flat.Y * radarSize * 0.46)
						entry.blip.Size = UDim2.fromOffset(6, 6)
						entry.blip.BackgroundColor3 = colour
					else
						entry.blip.Visible = false
					end
				end
			end
		end

		for player, entry in pairs(pool) do
			if not seen[player] then
				hideEntry(entry)
			end
		end
	end

	---------------------------------------------------------------- Loops (off-thread)
	local lastWarning = -math.huge

	local sharpVisualsTask = TaskManager:Connect(frame, 0, "Sharp Visuals", function(err)
		if os.clock() - lastWarning > 5 then
			lastWarning = os.clock()
			warn("[ZenithHub] Sharp visuals: " .. tostring(err))
		end
	end)

	local sharpWorldTask = TaskManager:Connect(function()
		updateWorld()
		updateSelf()
	end, 0, "Sharp World", function(err)
		if os.clock() - lastWarning > 5 then
			lastWarning = os.clock()
			warn("[ZenithHub] Sharp world: " .. tostring(err))
		end
	end)
	connectInput(playersService.PlayerRemoving, removeEntry)

	screenGui.Destroying:Connect(function()
		stopped = true
		sharpVisualsTask:Disconnect()
		sharpWorldTask:Disconnect()

		for group in pairs(owned) do
			release(group)
		end

		for name in pairs(created) do
			destroyCreated(name)
		end

		for player in pairs(pool) do
			removeEntry(player)
		end

		pcall(function()
			radar:Destroy()
		end)
	end)
end

-- MvSD combat, written against the game's own weapon scripts:
--  Gun:   Activated -> mouse.Hit -> workspace:Raycast from your HumanoidRootPart (2.5 s cooldown).
--  Knife: E -> camera ray -> FindPartOnRayWithIgnoreList -> flies at 78 studs/s; click = slash.
-- Silent Aim only answers those queries when they come from the gun or knife tool, so the game
-- itself sends the shot.
local function installMVSDCombat(screenGui)
	local V = AngelHub.values
	local Sharp = AngelHub.sharp
	local Motion, Visible = AngelHub.motion, AngelHub.visible
	local collection = game:GetService("CollectionService")
	local replicated = game:GetService("ReplicatedStorage")
	local stopped = false
	local env = (getgenv and getgenv()) or getfenv()
	local moveMouse = env.mousemoverel
	local windowActive = env.isrbxactive or env.iswindowactive

	local KNIFE_SPEED = 78 -- studs/s, from the knife's flight code
	local GUN_COOLDOWN = 2.5
	local MIN_CHANCE = 0.35 -- Auto Throw waits while it is less likely than this to hit
	local THROW_KEY = 0x45 -- E

	local function number(name, fallback)
		return tonumber(V[name]) or fallback
	end

	---FOV radius in pixels; unlimited while "FOV Range" is off.
	local function fovRadius()
		return V["FOV Range"] and number("FOV Size", 800) or math.huge
	end

	---------------------------------------------------------------- Helpers
	local function canInput()
		if userInputService:GetFocusedTextBox() then
			return false
		end
		if windowActive then
			local ok, active = pcall(windowActive)
			if ok and active == false then
				return false
			end
		end
		return true
	end

	local function myParts()
		local character = getCharacter(localPlayer)
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoid or humanoid.Health <= 0 or not root then
			return nil
		end
		return character, humanoid, root
	end

	---"Gun", "Knife" or nil for a tool (the game tags its weapons).
	local function toolKind(tool)
		if not tool then
			return nil
		end
		if collection.HasTag(collection, tool, "Gun") then
			return "Gun"
		end
		if collection.HasTag(collection, tool, "Knife") then
			return "Knife"
		end
		local name = string.lower(tool.Name)
		if string.find(name, "gun", 1, true) then
			return "Gun"
		end
		if string.find(name, "knife", 1, true) then
			return "Knife"
		end
		return nil
	end

	local function equipped()
		local character = getCharacter(localPlayer)
		local tool = character and character:FindFirstChildOfClass("Tool")
		return tool, toolKind(tool)
	end

	---------------------------------------------------------------- Targets
	local function isEnemy(target)
		if Sharp.relation(target.player) ~= "Enemy" then
			return false
		end
		return target.character:FindFirstChildOfClass("ForceField") == nil
	end

	-- Teams and enemies are worked out once per frame; every wall check of that frame reuses them.
	local enemies, passThrough = {}, {}

	local function refreshTargets()
		enemies, passThrough = {}, { getCharacter(localPlayer), workspace.CurrentCamera }
		for _, target in ipairs(Sharp.targets()) do
			if Sharp.relation(target.player) ~= "Enemy" then
				-- The weapons' own rays go through teammates and players of other duels.
				table.insert(passThrough, target.character)
			elseif target.character:FindFirstChildOfClass("ForceField") == nil then
				table.insert(enemies, target)
			end
		end
		Motion.step(enemies)
	end

	---Fresh copy: rays add what they pass through.
	local function ignoredCharacters()
		return table.clone(passThrough)
	end

	-- What each weapon ignores, copied from its script.
	local function gunPasses(part)
		if part.Transparency ~= 1 then
			return false
		end
		local maps = workspace:FindFirstChild("ActiveMaps")
		return maps ~= nil and part:IsDescendantOf(maps)
	end

	---The game looks for the invisible parts to skip inside models, tools and parts, but never inside
	---folders: an invisible wall kept in a folder does stop the knife.
	local function knifePasses(part)
		if part.Name == "KnifeThru" or part.Name == "Trigger" or part.Name == "ThrowingServerKnife" or part.Name == "ThrowingKnife" then
			return true
		end
		local rendered = workspace:FindFirstChild("RenderedObjects")
		if rendered and part:IsDescendantOf(rendered) then
			return true
		end
		if part.CanCollide ~= false or part.Transparency ~= 1 then
			return false
		end
		local parent = part.Parent
		while parent and parent ~= workspace do
			if not (parent:IsA("Model") or parent:IsA("Tool") or parent:IsA("Accoutrement") or parent:IsA("BasePart")) then
				return false
			end
			parent = parent.Parent
		end
		return true
	end

	---True when a ray from `origin` reaches `character` going at `position`. With `touch` it has to
	---land on them (a bullet); without it an empty path is enough (a knife aimed ahead of them).
	local function reaches(origin, position, character, passes, touch)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.IgnoreWater = true
		local ignore = ignoredCharacters()
		local direction = position - origin
		if touch and direction.Magnitude > 0.01 then
			direction += direction.Unit * 3
		end

		for _ = 1, 16 do
			params.FilterDescendantsInstances = ignore
			local result = workspace:Raycast(origin, direction, params)
			if not result then
				return not touch
			elseif result.Instance:IsDescendantOf(character) then
				return true
			end
			if not passes(result.Instance) then
				return false
			end
			table.insert(ignore, result.Instance)
		end

		return false
	end

	-- HumanoidRootPart is left out: it is invisible and the knife's aim code skips invisible parts.
	local BODY = { "Head", "UpperTorso", "Torso", "LowerTorso" }
	local PART_ORDER = {
		Head = BODY,
		Torso = { "UpperTorso", "Torso", "LowerTorso", "Head" },
	}
	local LIMBS = {
		"LeftUpperArm", "RightUpperArm", "Left Arm", "Right Arm",
		"LeftUpperLeg", "RightUpperLeg", "Left Leg", "Right Leg",
		"LeftLowerArm", "RightLowerArm", "LeftLowerLeg", "RightLowerLeg",
		"LeftHand", "RightHand", "LeftFoot", "RightFoot",
	}

	---Body part to aim at: the chosen one, else any part with a corner showing (see Visible.find).
	local function pickPart(camera, origin, character, mode, from, clear)
		local parts, distances = {}, {}
		for _, list in ipairs({ PART_ORDER[mode] or BODY, LIMBS }) do
			for _, name in ipairs(list) do
				local part = character:FindFirstChild(name)
				if part and part:IsA("BasePart") and part.Transparency < 1 then
					table.insert(parts, part)
					if mode == "Closest" then
						local point = camera:WorldToViewportPoint(part.Position)
						distances[part] = (Vector2.new(point.X, point.Y) - origin).Magnitude
					end
				end
			end
		end
		if mode == "Closest" then
			table.sort(parts, function(a, b)
				return distances[a] < distances[b]
			end)
		end
		if clear then
			return Visible.find(character, parts, from, clear)
		elseif parts[1] then
			Visible.reset(parts[1])
		end
		return parts[1]
	end

	---Best enemy by Target Priority inside `radius` px: { part, point, target } or nil.
	---With an unlimited radius and `anywhere`, enemies outside the screen count too.
	---`clear(part, target)` is the wall check, nil to skip it.
	local function findTarget(camera, origin, radius, mode, from, clear, anywhere)
		local priority = V["Target Priority"] or "Crosshair"
		local cameraFrame = camera.CFrame
		local scored = {}
		for _, target in ipairs(enemies) do
			local position = target.root.Position
			local point, onScreen = camera:WorldToViewportPoint(position)
			local distance
			if onScreen and point.Z > 0 then
				distance = (Vector2.new(point.X, point.Y) - origin).Magnitude
			elseif anywhere and radius == math.huge then
				-- Off screen: ranked after everything on screen, by angle from where you look.
				local look = cameraFrame.LookVector:Dot((position - cameraFrame.Position).Unit)
				distance = 1e5 + math.deg(math.acos(math.clamp(look, -1, 1)))
			end

			if distance and distance <= radius then
				local score = distance
				if priority == "Near" then
					score = (position - cameraFrame.Position).Magnitude
				elseif priority == "Health" then
					score = target.humanoid.Health + distance * 1e-6
				end
				table.insert(scored, { target = target, score = score })
			end
		end

		table.sort(scored, function(a, b)
			return a.score < b.score
		end)

		for _, entry in ipairs(scored) do
			local target = entry.target
			local part = pickPart(camera, origin, target.character, mode, from, clear and function(candidate)
				return clear(candidate, target)
			end)
			if part then
				local point = camera:WorldToViewportPoint(Visible.point(part))
				return { part = part, point = Vector2.new(point.X, point.Y), target = target }
			end
		end

		return nil
	end

	local function bindMatches(input, name)
		if type(name) ~= "string" or name == "" then
			return false
		end
		return (input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode.Name == name) or input.UserInputType.Name == name
	end

	---------------------------------------------------------------- Prediction
	---Where the weapon in hand leaves from: the gun from your root part, the knife from its handle.
	local function weaponOrigin(tool, kind, root)
		local handle = kind == "Knife" and tool:FindFirstChild("Handle")
		return handle and handle.Position or root.Position
	end

	---Where to aim at this part and the flight time. The gun is instant and your screen decides the
	---hit, so only the knife (straight, 78 studs/s) is thrown ahead.
	local function lead(kind, from, part, target)
		local position = Visible.point(part)
		local amount = number("Prediction", 100) / 100
		if kind ~= "Knife" then
			return position, 0
		end
		local predict = Motion.predictor(target)
		local aim, time = position, (position - from).Magnitude / KNIFE_SPEED
		for _ = 1, 10 do
			aim = position + predict(time) * amount
			local travel = math.min((aim - from).Magnitude / KNIFE_SPEED, 4)
			local change = math.abs(travel - time)
			time = travel
			if change < 1e-3 then
				break
			end
		end
		return aim, time
	end

	---Wall check for this weapon, or nil when it is off.
	local function wallCheck(kind, from)
		if V["Wall Check"] == false then
			return nil
		end
		return function(part, target)
			local aim = lead(kind, from, part, target)
			if kind ~= "Knife" then
				return reaches(from, aim, target.character, gunPasses, true)
			end
			-- The game pulls the knife back when your hand is inside a wall.
			local character = getCharacter(localPlayer)
			local head = character and character:FindFirstChild("Head")
			if head and not reaches(head.Position, from, target.character, knifePasses) then
				return false
			end
			-- And it needs a little room at its sides.
			local side = (aim - from):Cross(Vector3.new(0, 1, 0))
			side = side.Magnitude > 0.01 and side.Unit * 0.3 or Vector3.new(0.3, 0, 0)
			return reaches(from, aim, target.character, knifePasses)
				and reaches(from + side, aim + side, target.character, knifePasses)
				and reaches(from - side, aim - side, target.character, knifePasses)
		end
	end

	---------------------------------------------------------------- Aimbot
	local remainderX, remainderY = 0, 0

	local function aimStep(camera, origin, dt)
		if not V["Aimbot"] or not canInput() or not Sharp.isBindHeld(V["Aimbot Key Value"]) then
			return
		end
		local tool, kind = equipped()
		local _, _, root = myParts()
		if not root then
			return
		end

		local from = kind and weaponOrigin(tool, kind, root) or root.Position
		local best = findTarget(camera, origin, fovRadius(), V["Aimbot Part"], from, wallCheck(kind, from))
		if not best then
			return
		end

		local world = lead(kind, from, best.part, best.target)
		local smooth = number("Aimbot Smoothness", 1)
		local alpha = smooth <= 1 and 1 or 1 - (1 - 1 / smooth) ^ (dt * 60)

		if moveMouse then
			local point = camera:WorldToViewportPoint(world)
			local delta = (Vector2.new(point.X, point.Y) - origin) * alpha
			local x, y = delta.X + remainderX, delta.Y + remainderY
			local moveX = x >= 0 and math.floor(x) or math.ceil(x)
			local moveY = y >= 0 and math.floor(y) or math.ceil(y)
			remainderX, remainderY = x - moveX, y - moveY
			if moveX ~= 0 or moveY ~= 0 then
				pcall(moveMouse, moveX, moveY)
			end
		else
			local cframe = camera.CFrame
			camera.CFrame = cframe:Lerp(CFrame.lookAt(cframe.Position, world), alpha)
		end
	end

	---------------------------------------------------------------- Silent Aim
	local silentPart, silentPosition, silentKind, silentTime = nil, nil, nil, 0
	local thrown = nil -- { part, target, expires }: the knife we just asked for, until it leaves the hand
	local rollHit, rollAt = true, -math.huge
	local mouse = localPlayer:GetMouse()

	local hookFunction = env.hookmetamethod
	local methodName = env.getnamecallmethod
	local setMethodName = env.setnamecallmethod
	local fromExecutor = env.checkcaller
	local callingScript = env.getcallingscript
	local wrap = env.newcclosure or function(f)
		return f
	end
	AngelHub.silentAimSupported = (hookFunction and methodName and fromExecutor and callingScript) ~= nil

	---"Gun" or "Knife" when the running script belongs to that tool.
	local function callerWeapon()
		local caller = callingScript()
		if typeof(caller) ~= "Instance" then
			return nil
		end
		local tool = caller.FindFirstAncestorOfClass(caller, "Tool")
		return tool and toolKind(tool)
	end

	---One Hit Chance roll per shot (a shot asks several times within a moment).
	local function rolled()
		local now = os.clock()
		if now - rollAt > 0.3 then
			rollAt = now
			rollHit = math.random() * 100 <= number("Hit Chance", 100)
		end
		return rollHit
	end

	local function active()
		return silentPosition ~= nil and silentPart ~= nil and silentPart.Parent ~= nil and silentPart.Transparency < 1
	end

	-- Hooks are installed once per game session and reused when the menu is re-executed.
	local hookState = env.ZenithMVSDHook2
	if not hookState then
		hookState = {}
		env.ZenithMVSDHook2 = hookState
	end

	local function installHooks()
		if hookState.installed or hookState.failed or not AngelHub.silentAimSupported then
			return
		end

		-- Only mark installed once BOTH hooks are actually in. If one fails we
		-- never retry: retrying every frame would hammer the game's thread.
		local ok, err = pcall(function()
			local oldNamecall
			oldNamecall = hookFunction(game, "__namecall", wrap(function(self, ...)
				local handler = hookState.namecall
				if handler and not fromExecutor() then
					local method = methodName()
					local handlerOk, kind, value = pcall(handler, self, method, ...)
					if setMethodName then
						setMethodName(method)
					end
					if handlerOk and kind == "args" then
						return oldNamecall(self, table.unpack(value, 1, value.n))
					elseif handlerOk and kind == "results" then
						return table.unpack(value, 1, value.n)
					end
				end
				return oldNamecall(self, ...)
			end))

			local oldIndex
			oldIndex = hookFunction(game, "__index", wrap(function(self, key)
				local handler = hookState.index
				if handler and self == hookState.mouse and not fromExecutor() then
					local handlerOk, value = pcall(handler, key)
					if handlerOk and value ~= nil then
						return value
					end
				end
				return oldIndex(self, key)
			end))
		end)

		if ok then
			hookState.installed = true
		else
			hookState.failed = true
			warn("[ZenithHub] Silent Aim hooks failed, silent aim disabled: " .. tostring(err))
			if AngelHub.status then
				AngelHub.status("Silent Aim: hook install failed")
			end
		end
	end
	hookState.mouse = mouse

	hookState.namecall = function(self, method, ...)
		if method == "Raycast" then
			-- The gun's shot: a very long ray from your root part.
			local origin, direction, params = ...
			if self ~= workspace or not active() or silentKind ~= "Gun" or typeof(direction) ~= "Vector3"
				or direction.Magnitude < 1000 or callerWeapon() ~= "Gun" or not rolled() then
				return nil
			end
			return "args", table.pack(origin, (silentPosition - origin).Unit * direction.Magnitude, params)
		end

		if method == "FindPartOnRayWithIgnoreList" then
			-- The knife's "where did you aim" ray (1000 studs). Its flight rays are tiny.
			local ray = ...
			if self ~= workspace or not active() or silentKind ~= "Knife" or typeof(ray) ~= "Ray"
				or ray.Direction.Magnitude < 500 or callerWeapon() ~= "Knife" or not rolled() then
				return nil
			end
			return "results", table.pack(silentPart, silentPosition, Vector3.new(0, 1, 0), silentPart.Material)
		end

		return nil
	end

	hookState.index = function(key)
		if (key ~= "Hit" and key ~= "Target") or not active() or callerWeapon() ~= silentKind or not rolled() then
			return nil
		end
		if key == "Target" then
			return silentPart
		end
		return CFrame.new(silentPosition)
	end

	local function silentEnabled(kind)
		return (kind == "Gun" and V["Silent Aim"]) or (kind == "Knife" and V["Knife Silent Aim"]) or false
	end

	local warnedUnsupported = false

	local function silentStep(camera, origin)
		local tool, kind = equipped()
		local character, _, root = myParts()
		if not character or not silentEnabled(kind) then
			silentPart, silentPosition = nil, nil
			return nil
		end

		if not AngelHub.silentAimSupported then
			if not warnedUnsupported then
				warnedUnsupported = true
				if AngelHub.status then
					AngelHub.status("Silent Aim: not supported by this executor")
				end
			end
			return nil
		end
		installHooks()
		if hookState.failed then
			-- Hooks are not in: never aim silently, and never let auto-shoot
			-- treat a stale silent target as a real one.
			silentPart, silentPosition = nil, nil
			return nil
		end

		local from = weaponOrigin(tool, kind, root)
		local mode = V[kind == "Gun" and "Silent Aim Part" or "Knife Aim Part"]
		local best = findTarget(camera, origin, fovRadius(), mode, from, wallCheck(kind, from), true)
		if not best and kind == "Knife" and thrown and os.clock() < thrown.expires and thrown.part.Parent then
			-- They took cover during the windup: the knife leaves anyway, so still send it at them.
			silentPosition, silentTime = lead(kind, from, thrown.part, thrown.target)
			silentPart, silentKind = thrown.part, kind
			return nil
		end
		if not best then
			silentPart, silentPosition = nil, nil
			return nil
		end

		silentPosition, silentTime = lead(kind, from, best.part, best.target)
		silentPart, silentKind = best.part, kind
		return best
	end

	---------------------------------------------------------------- Weapon actions
	local function findWeapon(kind)
		local character = getCharacter(localPlayer)
		local backpack = localPlayer:FindFirstChildOfClass("Backpack")
		for _, container in ipairs({ character, backpack }) do
			for _, tool in ipairs(container and container:GetChildren() or {}) do
				if tool:IsA("Tool") and toolKind(tool) == kind then
					return tool
				end
			end
		end
		return nil
	end

	---------------------------------------------------------------- Offthread fire
	-- Tool:Activate / the E-throw run deferred on our own thread, never inline
	-- inside the aim loop or the game's input callbacks (a direct call -- or
	-- task.spawn, which resumes synchronously in this call stack -- would
	-- share the game's stack). The silent-aim snapshot is captured at request
	-- time and restored inside the deferred thread right before firing, so
	-- the game's own Activated handler still answers mouse.Hit / Raycast
	-- against the target chosen this frame. Note: deferred threads are Luau
	-- threads on the executor's scheduler, not OS threads; the point is that
	-- the firing never shares the game's call stack.
	local fireBusy = false

	---Fires the tool's Activated, exactly as a click would, wherever the cursor is.
	local function activate(tool)
		if not tool or fireBusy then
			return
		end
		local snapPart, snapPosition, snapKind, snapTime = silentPart, silentPosition, silentKind, silentTime
		fireBusy = true
		task.defer(function()
			local ok, err = pcall(function()
				if stopped or tool.Parent == nil then
					return
				end
				if snapPosition ~= nil and snapPart ~= nil then
					silentPart, silentPosition, silentKind, silentTime = snapPart, snapPosition, snapKind, snapTime
				end
				tool:Activate()
			end)
			fireBusy = false
			if not ok then
				warn("[ZenithHub] MvSD offthread fire: " .. tostring(err))
			end
		end)
	end

	---The game only throws from its own E key handler, so press E.
	local function pressThrow()
		if fireBusy then
			return
		end
		local snapPart, snapPosition, snapKind, snapTime = silentPart, silentPosition, silentKind, silentTime
		fireBusy = true
		task.defer(function()
			local ok, err = pcall(function()
				if stopped then
					return
				end
				if snapPosition ~= nil and snapPart ~= nil then
					silentPart, silentPosition, silentKind, silentTime = snapPart, snapPosition, snapKind, snapTime
				end
				if env.keypress and env.keyrelease then
					pcall(env.keypress, THROW_KEY)
					task.wait(0.05)
					pcall(env.keyrelease, THROW_KEY)
				else
					local input = game:GetService("VirtualInputManager")
					input:SendKeyEvent(true, Enum.KeyCode.E, false, game)
					input:SendKeyEvent(false, Enum.KeyCode.E, false, game)
				end
			end)
			fireBusy = false
			if not ok then
				warn("[ZenithHub] MvSD offthread throw: " .. tostring(err))
			end
		end)
	end

	---------------------------------------------------------------- Quick Shot
	local macroBusy = false
	local shots, lastShotAt = 0, -math.huge

	-- The gun announces every real shot on this event (it draws your own beam with it).
	do
		local events = replicated:FindFirstChild("BindableEvents")
		local beam = events and events:FindFirstChild("LocalBeam")
		if beam then
			connectInput(beam.Event, function(handle)
				local tool, kind = equipped()
				if kind == "Gun" and typeof(handle) == "Instance" and handle.Parent == tool then
					shots += 1
					lastShotAt = os.clock()
				end
			end)
		end
	end

	---Take out the gun, shoot once and put it away again.
	local function quickShot()
		local character, humanoid = myParts()
		local tool = character and findWeapon("Gun")
		if macroBusy or not tool or not canInput() or os.clock() - lastShotAt < GUN_COOLDOWN then
			return
		end

		macroBusy = true
		task.defer(function()
			local ok, err = pcall(function()
				if tool.Parent ~= character then
					humanoid:EquipTool(tool)
					task.wait(0.05)
				end
				if stopped or tool.Parent ~= character or humanoid.Health <= 0 then
					return
				end

				local camera = workspace.CurrentCamera
				refreshTargets()
				silentStep(camera, Sharp.aimOrigin(camera))
				local before, started = shots, os.clock()
				activate(tool)
				while shots == before and os.clock() - started < 0.3 and not stopped do
					task.wait()
				end
				task.wait(0.05)
				if not stopped and tool.Parent == character and humanoid.Health > 0 then
					humanoid:UnequipTools()
				end
			end)
			macroBusy = false
			if not ok then
				warn("[ZenithHub] MvSD quick shot: " .. tostring(err))
			end
		end)
	end

	connectInput(userInputService.InputBegan, function(input, processed)
		if stopped or AngelHub.listening or (processed and input.UserInputType == Enum.UserInputType.Keyboard) then
			return
		end
		if V["Quick Shot"] and bindMatches(input, V["Quick Shot Key Value"]) then
			quickShot()
		end
	end)

	---------------------------------------------------------------- Auto Shoot / Auto Throw
	local nextShot, nextThrow = 0, 0
	local seen = {} -- character -> { since, last }: how long each enemy has been shootable

	---Reaction time counts per enemy, and survives a couple of lost frames or a change of target.
	local function reacted(character, now)
		for other, data in pairs(seen) do
			if now - data.last > 0.15 then
				seen[other] = nil
			end
		end
		local data = seen[character] or { since = now }
		data.last = now
		seen[character] = data
		return now - data.since >= number("Reaction Time", 0) / 1000
	end

	---Enemy directly under the aim point.
	local function crosshairEnemy(camera, origin)
		local ray = camera:ViewportPointToRay(origin.X, origin.Y)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.IgnoreWater = true
		local ignore = ignoredCharacters()

		for _ = 1, 16 do
			params.FilterDescendantsInstances = ignore
			local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
			if not result then
				return nil
			end
			for _, target in ipairs(enemies) do
				if result.Instance:IsDescendantOf(target.character) then
					-- The shot leaves from your body, not from the camera: it must get there too.
					local _, _, root = myParts()
					return root and reaches(root.Position, result.Position, target.character, gunPasses, true) and target or nil
				end
			end
			if not gunPasses(result.Instance) then
				return nil
			end
			table.insert(ignore, result.Instance)
		end

		return nil
	end

	local function autoShootStep(camera, origin, silentBest)
		local tool, kind = equipped()
		local enabled = (kind == "Gun" and V["Auto Shoot"]) or (kind == "Knife" and V["Auto Throw"])
		local _, _, root = myParts()
		if not enabled or macroBusy or not root or not canInput() then
			return
		end

		local target
		if silentEnabled(kind) and AngelHub.silentAimSupported then
			target = silentBest and silentBest.target
			-- A throw costs the whole cooldown: wait while they zigzag too much for it to arrive.
			if target and kind == "Knife" and Motion.chance(target, silentTime) < MIN_CHANCE then
				target = nil
			end
		elseif kind == "Gun" then
			target = crosshairEnemy(camera, origin)
		end
		if target and kind == "Knife" and (target.root.Position - root.Position).Magnitude > number("Auto Throw Range", 80) then
			target = nil
		end

		local now = os.clock()
		if not target or not reacted(target.character, now) then
			return
		end

		if kind == "Gun" then
			if now >= nextShot and now - lastShotAt >= GUN_COOLDOWN then
				nextShot = now + 0.05
				activate(tool)
			end
		elseif now >= nextThrow then
			nextThrow = now + 0.15 -- the knife ignores the key while it cools down
			if silentBest then
				thrown = { part = silentBest.part, target = silentBest.target, expires = now + 0.3 }
			end
			pressThrow()
		end
	end

	---------------------------------------------------------------- Knife Aura
	local nextStab = 0

	local function knifeAuraStep()
		if not V["Auto Stab"] or macroBusy or not canInput() then
			return
		end

		local tool, kind = equipped()
		local character, _, root = myParts()
		if kind ~= "Knife" or not character or os.clock() < nextStab then
			return
		end

		local range = number("Stab Range", 9)
		for _, target in ipairs(Sharp.targets()) do
			if isEnemy(target) and (target.root.Position - root.Position).Magnitude <= range then
				nextStab = os.clock() + 0.25 -- the knife itself allows one slash a second
				activate(tool)
				return
			end
		end
	end

	---------------------------------------------------------------- Thrown knives
	local warning = create("TextLabel", {
		Name = "ZenithKnifeWarning",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 90),
		Size = UDim2.fromOffset(200, 28),
		BackgroundColor3 = Color3.fromRGB(150, 30, 30),
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "KNIFE INCOMING",
		Visible = false,
		ZIndex = 10,
	}, screenGui)
	addCorner(warning, 6)

	local knives = {} -- part -> { position, highlight }
	local warnUntil, nextDodge = 0, 0

	local function forgetKnife(part)
		local data = knives[part]
		knives[part] = nil
		if data and data.highlight then
			pcall(function()
				data.highlight:Destroy()
			end)
		end
	end

	local function dodge(velocity)
		local character, _, root = myParts()
		if not character or os.clock() < nextDodge then
			return
		end

		local side = Vector3.new(-velocity.Z, 0, velocity.X)
		if side.Magnitude < 0.1 then
			return
		end
		side = side.Unit * number("Dodge Distance", 5)

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character }
		if workspace:Raycast(root.Position, side, params) then
			side = -side
			if workspace:Raycast(root.Position, side, params) then
				return
			end
		end

		nextDodge = os.clock() + 0.7
		character:PivotTo(character:GetPivot() + side)
	end

	local function knifeStep(dt)
		local watching = V["Knife Warning"] or V["Auto Dodge"]
		local _, _, root = myParts()
		local present = {}

		if watching then
			for _, part in ipairs(collection:GetTagged("ThrowingKnife")) do
				if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
					local creator = part:FindFirstChild("Creator")
					local owner = creator and creator:IsA("ObjectValue") and creator.Value
					local hostile = owner and owner ~= localPlayer and Sharp.relation(owner) == "Enemy"

					if hostile then
						present[part] = true
						local data = knives[part]
						if not data then
							data = { position = part.Position }
							knives[part] = data
							if V["Knife Warning"] then
								local highlight = Instance.new("Highlight")
								highlight.FillColor = Color3.fromRGB(255, 60, 60)
								highlight.OutlineColor = Color3.new(1, 1, 1)
								highlight.Adornee = part
								highlight.Parent = screenGui
								data.highlight = highlight
							end
						elseif root and dt > 0 then
							local flight = part:FindFirstChild("VelocityVClient")
							local velocity = flight and flight.Value.Unit * KNIFE_SPEED or (part.Position - data.position) / dt
							data.position = part.Position
							local speed = velocity.Magnitude

							if speed > 5 then
								local relative = part.Position - root.Position
								local time = math.clamp(-relative:Dot(velocity) / (speed * speed), 0, 0.6)
								if time > 0 and (relative + velocity * time).Magnitude < 4 then
									if V["Knife Warning"] then
										warnUntil = os.clock() + 0.6
									end
									if V["Auto Dodge"] then
										dodge(velocity)
									end
								end
							end
						end
					end
				end
			end
		end

		for part in pairs(knives) do
			if not present[part] then
				forgetKnife(part)
			end
		end
		warning.Visible = os.clock() < warnUntil
	end

	---------------------------------------------------------------- FOV circle
	local ring = create("Frame", {
		Name = "ZenithFOV",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 9,
	}, screenGui)
	addCorner(ring, 999)
	addStroke(ring, Color3.new(1, 1, 1), 1)

	local function ringStep(origin)
		local _, kind = equipped()
		local radius = fovRadius()
		ring.Visible = V["FOV Circle"] == true and kind ~= nil and radius ~= math.huge
		if ring.Visible then
			ring.Position = UDim2.fromOffset(origin.X, origin.Y)
			ring.Size = UDim2.fromOffset(radius * 2, radius * 2)
		end
	end

	---------------------------------------------------------------- Loop
	local lastWarning = -math.huge

	local function report(label, err)
		if os.clock() - lastWarning > 5 then
			lastWarning = os.clock()
			warn("[ZenithHub] MvSD " .. label .. ": " .. tostring(err))
		end
	end

	-- Off-thread: aim and knife loops run on their own threads, not on the render/step callbacks.
	local aimTask = TaskManager:Connect(function(delta)
		local dt = math.clamp(delta, 0, 0.1)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local origin = Sharp.aimOrigin(camera)
		ringStep(origin)
		refreshTargets()
		aimStep(camera, origin, dt)
		local silentBest = silentStep(camera, origin)
		autoShootStep(camera, origin, silentBest)
	end, 0, "MVSD Aim", function(err)
		report("aim", err)
	end)

	local knifeTask = TaskManager:Connect(function(dt)
		knifeAuraStep()
		knifeStep(dt)
	end, 0, "MVSD Knife", function(err)
		report("knife", err)
	end)

	screenGui.Destroying:Connect(function()
		stopped = true
		aimTask:Disconnect()
		knifeTask:Disconnect()
		fireBusy = false
		silentPart, silentPosition = nil, nil
		hookState.namecall = nil
		hookState.index = nil
		for part in pairs(knives) do
			forgetKnife(part)
		end
		pcall(function()
			warning:Destroy()
			ring:Destroy()
		end)
	end)
end

-- Universal extras: Animation Changer, Click Teleport and FPS Boost.
local function installUniversalExtras(screenGui)
	local V = AngelHub.values
	local stopped = false

	local function status(text)
		if AngelHub.status then
			pcall(AngelHub.status, text)
		end
	end

	---------------------------------------------------------------- Animation Changer
	-- Rewrites the AnimationIds inside the character's default "Animate" script (R15) and restarts
	-- it, then puts the original ids back when turned off. Games with their own animation system
	-- (no "Animate" script) are not affected.
	-- Each pack: idle 1, idle 2, walk, run, jump, fall, climb.
	local PACKS = {
		Ninja = { 656117400, 656118341, 656121766, 656118852, 656117878, 656115606, 656114359 },
		Zombie = { 616158929, 616160636, 616168032, 616163682, 616161997, 616157476, 616156119 },
		Robot = { 616088211, 616089559, 616095330, 616091570, 616090535, 616087089, 616086039 },
		Toy = { 782841498, 782845736, 782843345, 782842708, 782847020, 782846423, 782843869 },
		Levitation = { 616006778, 616008087, 616013216, 616010382, 616008936, 616005863, 616003713 },
		Stylish = { 616136790, 616138447, 616146177, 616140816, 616139451, 616134815, 616133594 },
		Superhero = { 616111295, 616113536, 616122287, 616117076, 616115533, 616108001, 616104706 },
		Mage = { 707742142, 707855907, 707897309, 707861613, 707853694, 707829716, 707826056 },
		Cartoony = { 742637544, 742638445, 742640026, 742638842, 742637942, 742637151, 742636889 },
		Elder = { 845397899, 845400520, 845403856, 845386501, 845398858, 845396048, 845392038 },
		Astronaut = { 891621366, 891633237, 891667138, 891636393, 891627522, 891617961, 891609353 },
		Knight = { 657595757, 657568135, 657552124, 657564596, 658409194, 657600338, 658360781 },
		Pirate = { 750781874, 750782770, 750785693, 750783738, 750782230, 750780242, 750779899 },
		Vampire = { 1083445855, 1083450166, 1083473930, 1083462077, 1083455352, 1083443587, 1083439238 },
		Werewolf = { 1083195517, 1083214717, 1083178339, 1083216690, 1083218792, 1083189019, 1083182000 },
		Rthro = { 2510196951, 2510197257, 2510202577, 2510198475, 2510197830, 2510195892, 2510192778 },
		Oldschool = { 5319828216, 5319831086, 5319847204, 5319844329, 5319841935, 5319839762, 5319816685 },
	}
	-- Slot -> { value folder name, animation name } inside Animate.
	local SLOTS = {
		{ "idle", "Animation1" },
		{ "idle", "Animation2" },
		{ "walk", "WalkAnim" },
		{ "run", "RunAnim" },
		{ "jump", "JumpAnim" },
		{ "fall", "FallAnim" },
		{ "climb", "ClimbAnim" },
	}

	local originals = setmetatable({}, { __mode = "k" }) -- Animation -> original id
	local appliedKey = nil

	local function wantedIds()
		local pack = V["Animation Pack"] or "Ninja"
		if pack ~= "Custom" then
			return PACKS[pack]
		end

		local ids = {}
		for id in string.gmatch(tostring(V["Custom Animation IDs"] or ""), "%d+") do
			table.insert(ids, tonumber(id))
		end
		if #ids == 0 then
			return nil
		end
		-- Fewer than 7 ids: reuse the last one (e.g. one id for everything).
		for i = #ids + 1, #SLOTS do
			ids[i] = ids[i - 1]
		end
		return ids
	end

	local function restartAnimate(character, animate)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		pcall(function()
			animate.Disabled = true
		end)
		if animator then
			for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
				pcall(function()
					track:Stop(0)
				end)
			end
		end
		task.defer(function()
			pcall(function()
				animate.Disabled = false
			end)
		end)
	end

	local function forEachSlot(animate, callback)
		for index, slot in ipairs(SLOTS) do
			local folder = animate:FindFirstChild(slot[1])
			local animation = folder and folder:FindFirstChild(slot[2])
			if animation and animation:IsA("Animation") then
				callback(index, animation)
			end
		end
	end

	local function restoreAnimations()
		local character = getCharacter(localPlayer)
		local animate = character and character:FindFirstChild("Animate")
		if not animate then
			appliedKey = nil
			return
		end

		local changed = false
		forEachSlot(animate, function(_, animation)
			local original = originals[animation]
			if original then
				animation.AnimationId = original
				originals[animation] = nil
				changed = true
			end
		end)
		if changed then
			restartAnimate(character, animate)
		end
		appliedKey = nil
	end

	local function applyAnimations(force)
		local character = getCharacter(localPlayer)
		local animate = character and character:FindFirstChild("Animate")
		local ids = wantedIds()
		if not animate or not ids then
			return false
		end

		local key = tostring(character) .. tostring(animate) .. table.concat(ids, ",")
		if appliedKey == key and not force then
			return true
		end

		forEachSlot(animate, function(index, animation)
			if originals[animation] == nil then
				originals[animation] = animation.AnimationId
			end
			animation.AnimationId = "rbxassetid://" .. tostring(ids[index])
		end)
		restartAnimate(character, animate)
		appliedKey = key
		return true
	end

	---------------------------------------------------------------- Click Teleport
	local mouse = localPlayer:GetMouse()

	connectInput(userInputService.InputBegan, function(input, processed)
		if stopped or processed or not V["Click Teleport"] then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if not (userInputService:IsKeyDown(Enum.KeyCode.LeftControl) or userInputService:IsKeyDown(Enum.KeyCode.RightControl)) then
			return
		end

		local character = getCharacter(localPlayer)
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local hit = mouse.Hit
		if root and hit then
			pcall(function()
				character:PivotTo(CFrame.new(hit.Position + Vector3.new(0, 3, 0)) * (root.CFrame - root.CFrame.Position))
				root.AssemblyLinearVelocity = Vector3.zero
			end)
		end
	end)

	---------------------------------------------------------------- FPS Boost
	-- One switch for the performance options that don't hide anything you need to play.
	local BOOST = {
		"Remove Textures", "Disable Particles", "Disable Shadows", "Simple Materials", "Lowest Render Quality",
		"Low Detail Meshes", "Simplify Terrain", "Disable Post Effects", "Simple Lighting", "Disable Local Lights",
	}
	local oldBoost = AngelHub.setters["FPS Boost"]
	if oldBoost then
		AngelHub.setters["FPS Boost"] = function(value)
			oldBoost(value)
			for _, name in ipairs(BOOST) do
				local setter = AngelHub.setters[name]
				if setter then
					pcall(setter, value == true)
				end
			end
		end
	end

	---------------------------------------------------------------- Loop
	local elapsed, lastWarning = 0, -math.huge

	-- Off-thread: animation upkeep runs on its own thread, not on Heartbeat.
	local extrasTask = TaskManager:Connect(function(dt)
		elapsed += tonumber(dt) or 0
		if elapsed < 0.25 then
			return
		end
		elapsed = 0

		if V["Animation Changer"] then
			applyAnimations(false)
		elseif appliedKey then
			restoreAnimations()
		end
	end, 0, "Universal Extras", function(err)
		if os.clock() - lastWarning > 5 then
			lastWarning = os.clock()
			warn("[ZenithHub] Universal extras: " .. tostring(err))
		end
	end)

	screenGui.Destroying:Connect(function()
		stopped = true
		extrasTask:Disconnect()
		pcall(restoreAnimations)
	end)
end

---Run a callback safely and return its result, or nil when it fails.
local function attempt(callback, ...)
	local success, result = pcall(callback, ...)
	return success and result or nil
end

---Get the path of a config file.
local function getConfigPath(name)
	return CONFIG_FOLDER .. "/" .. name .. ".json"
end

---Get the autoload file of a kind.
local function getAutoloadPath(kind)
	if kind == "place" then
		return "ZenithHub/autoload_place_" .. game.PlaceId .. ".txt"
	end

	if kind == "game" then
		return "ZenithHub/autoload_game_" .. game.GameId .. ".txt"
	end

	return "ZenithHub/autoload_global.txt"
end

---Read the config name saved for an autoload kind.
local function readAutoload(kind)
	return attempt(function()
		local path = getAutoloadPath(kind)
		return isfile(path) and readfile(path) or nil
	end)
end

---Get the saved config names.
---@return table
local function getConfigNames()
	local names = {}

	for _, path in ipairs(attempt(listfiles, CONFIG_FOLDER) or {}) do
		local name = path:match("([^/\\]+)%.json$")

		if name then
			table.insert(names, name)
		end
	end

	table.sort(names)
	return names
end

---Update the autoload status labels.
local function updateAutoloadLabels()
	local labels = ZenithHub.configUi

	if not labels.place then
		return
	end

	labels.place.Text = "Place autoload (" .. game.PlaceId .. "): " .. (readAutoload("place") or "none")
	labels.game.Text = "Game autoload (" .. game.GameId .. "): " .. (readAutoload("game") or "none")
	labels.global.Text = "Global autoload: " .. (readAutoload("global") or "none")
end

---Reload the config list.
---@param selected string?
local function refreshList(selected)
	local list = ZenithHub.configUi.list

	if not list then
		return
	end

	list.setOptions(getConfigNames())
	list.set(selected or (table.find(list.options, list.value) and list.value) or "...")
end

---Get the config selected in the list.
---@return string?
local function getSelected()
	local list = ZenithHub.configUi.list
	return list and table.find(list.options, list.value) and list.value or nil
end

---Encode every saved setting (Color3 is stored as a tagged table).
local function encodeValues()
	local data = {}

	for name, value in pairs(AngelHub.values) do
		if AngelHub.unsaved[name] then
			continue
		end

		if typeof(value) == "Color3" then
			data[name] = {
				R = math.floor(value.R * 255 + 0.5),
				G = math.floor(value.G * 255 + 0.5),
				B = math.floor(value.B * 255 + 0.5),
				__color = true,
			}
		elseif type(value) == "boolean" or type(value) == "number" or type(value) == "string" then
			data[name] = value
		end
	end

	return httpService:JSONEncode(data)
end

---Apply decoded settings through the setters.
---@param data table
---@param safe boolean? Turn the risky modules off.
local function applyConfig(data, safe)
	if data["WallCheck"] == nil then
		data["WallCheck"] = data["Aimbot WallCheck"]
	end

	if data["Macro"] == nil then
		data["Macro"] = data["Aimbot Macro"]
	end

	local legacyAim = {
		Bullet = "Normal",
		["Normal(Bullet)"] = "Normal",
		Experimental = "Normal",
		CFrame = "Instakill",
		["Silent AIM"] = "Instakill",
		["Silent(CFrame)"] = "Instakill",
		["Silent(Cframe)"] = "Instakill",
	}

	data["Aim Method"] = legacyAim[data["Aim Method"]] or data["Aim Method"]
	data["Shoot Mode"] = legacyAim[data["Shoot Mode"]] or data["Shoot Mode"]

	if safe then
		for _, name in ipairs(UNSAFE_AUTOLOAD) do
			data[name] = false
		end
	end

	for name, value in pairs(data) do
		local setter = AngelHub.setters[name]

		if not setter or AngelHub.unsaved[name] then
			continue
		end

		if type(value) == "table" and value.__color then
			value = Color3.fromRGB(value.R, value.G, value.B)
		end

		pcall(setter, value)
	end
end

---Save every setting into a config file.
local function saveConfig(name)
	return pcall(function()
		writefile(getConfigPath(name), encodeValues())
	end)
end

---Load a config file and apply it.
local function loadConfig(name, safe)
	return pcall(function()
		applyConfig(httpService:JSONDecode(readfile(getConfigPath(name))), safe)
	end)
end

---Reset every setting to its default.
local function resetSettings()
	for name, value in pairs(AngelHub.defaults) do
		local setter = AngelHub.setters[name]

		if setter then
			pcall(setter, value)
		end
	end

	setStatus("Settings reset.")
end

---Show a message on a button for a moment.
local function flash(button, message, original)
	button.Text = message

	task.delay(1, function()
		if button.Parent then
			button.Text = original
		end
	end)
end

---Get the cleaned name typed in the name box.
local function getTypedName()
	local text = ZenithHub.configUi.name.Text:gsub("[^%w _%-]", "")
	return text:match("^%s*(.-)%s*$")
end

function ZenithHub.actions.create(button, original)
	local name = getTypedName()

	if name == "" then
		return flash(button, "Enter a name", original)
	end

	if attempt(isfile, getConfigPath(name)) then
		return flash(button, "Already exists", original)
	end

	local success = saveConfig(name)
	refreshList(success and name or nil)
	flash(button, success and "Created" or "Failed", original)
end

function ZenithHub.actions.load(button, original)
	local name = getSelected()

	if not name then
		return flash(button, "Select a config", original)
	end

	flash(button, (loadConfig(name, false)) and "Loaded" or "Failed", original)
end

function ZenithHub.actions.overwrite(button, original)
	local name = getSelected()

	if not name then
		return flash(button, "Select a config", original)
	end

	flash(button, (saveConfig(name)) and "Overwritten" or "Failed", original)
end

function ZenithHub.actions.delete(button, original)
	local name = getSelected()

	if not name then
		return flash(button, "Select a config", original)
	end

	local success = pcall(delfile, getConfigPath(name))
	refreshList()
	flash(button, success and "Deleted" or "Failed", original)
end

function ZenithHub.actions.refresh(button, original)
	refreshList()
	updateAutoloadLabels()
	flash(button, "Refreshed", original)
end

function ZenithHub.actions.unload()
	ZenithHub.detach()
end

---Create an action that saves the selected config as autoload.
local function createAutoloadAction(kind)
	return function(button, original)
		local name = getSelected()

		if not name then
			return flash(button, "Select a config", original)
		end

		local success = pcall(writefile, getAutoloadPath(kind), name)
		updateAutoloadLabels()
		flash(button, success and "Saved" or "Failed", original)
	end
end

ZenithHub.actions.autoloadPlace = createAutoloadAction("place")
ZenithHub.actions.autoloadGame = createAutoloadAction("game")
ZenithHub.actions.autoloadGlobal = createAutoloadAction("global")

---Prepare the config folders, the list and the autoload configs.
function ZenithHub.setupConfigs()
	pcall(function()
		for _, folder in ipairs({ "ZenithHub", CONFIG_FOLDER }) do
			if not isfolder(folder) then
				makefolder(folder)
			end
		end
	end)

	refreshList()
	updateAutoloadLabels()

	for _, kind in ipairs({ "global", "game", "place" }) do
		local name = readAutoload(kind)

		if name then
			loadConfig(name, true)
		end
	end
end

---Connect a signal that is cleaned up on detach.
function ZenithHub.connect(signal, callback)
	table.insert(ZenithHub.connections, signal:Connect(callback))
end

---Destroy the interface and disconnect everything.
function ZenithHub.detach()
	for _, connection in ipairs(ZenithHub.connections) do
		connection:Disconnect()
	end

	table.clear(ZenithHub.connections)

	if ZenithHub.gui then
		ZenithHub.gui:Destroy()
		ZenithHub.gui = nil
	end

	if shared.ZenithHub == ZenithHub then
		shared.ZenithHub = nil
	end
end

---Build every tab with the Source controls.
---@param searchBox TextBox
local function buildMenu(searchBox)
	-- Settings that have no control in the simple menu but that modules still read.
	local function preset(name, value)
		AngelHub.values[name] = value
		AngelHub.defaults[name] = value
	end

	-- Main tab: MvSD. Gun on the left, knife on the right. Defaults are the strongest settings.
	local mainLeft = createColumn(AngelHub.pages.Main, "left")
	local mainRight = createColumn(AngelHub.pages.Main, "right")
	AngelHub.mainLeft, AngelHub.mainRight = mainLeft, mainRight

	addSection(mainLeft, "Gun")
	addModule(mainLeft, "Silent Aim", nil, true)
	addCycle(mainLeft, "Silent Aim Part", { "Head", "Torso", "Closest" })
	addModule(mainLeft, "Auto Shoot", nil, false)
	addModule(mainLeft, "Quick Shot", nil, false)
	addKeybind(mainLeft, "Quick Shot Key", "Q")
	addNote(mainLeft, "Quick Shot = take out the gun, shoot, hide it")

	addSection(mainLeft, "Aimbot")
	addModule(mainLeft, "Aimbot", nil, true)
	addKeybind(mainLeft, "Aimbot Key", "MouseButton2")
	addCycle(mainLeft, "Aimbot Part", { "Head", "Torso", "Closest" })
	addSlider(mainLeft, "Aimbot Smoothness", 1, 30, 1, 1)

	addSection(mainLeft, "Targeting")
	addCycle(mainLeft, "Target Priority", { "Crosshair", "Near", "Health" })
	addToggle(mainLeft, "Wall Check", nil, true)
	addSlider(mainLeft, "Hit Chance", 1, 100, 100, 0)
	addSlider(mainLeft, "Reaction Time", 0, 500, 0, 0)
	addToggle(mainLeft, "FOV Range", nil, false)
	addSlider(mainLeft, "FOV Size", 10, 800, 800, 0)
	addToggle(mainLeft, "FOV Circle", nil, true)
	addNote(mainLeft, "FOV Range off = no limit, only Target Priority")

	addSection(mainRight, "Knife")
	addModule(mainRight, "Knife Silent Aim", nil, true)
	addCycle(mainRight, "Knife Aim Part", { "Torso", "Head", "Closest" })
	addSlider(mainRight, "Prediction", 0, 150, 100, 0)
	addModule(mainRight, "Auto Throw", nil, false)
	addSlider(mainRight, "Auto Throw Range", 10, 150, 80, 0)
	addNote(mainRight, "Only throws when the knife can arrive")
	addModule(mainRight, "Auto Stab", nil, false)
	addSlider(mainRight, "Stab Range", 4, 20, 9, 0)

	addSection(mainRight, "Knife Defense")
	addModule(mainRight, "Knife Warning", nil, true)
	addModule(mainRight, "Auto Dodge", nil, false)
	addSlider(mainRight, "Dodge Distance", 2, 10, 5, 0)

	-- Extra tab: movement (left), utilities (right).
	local extraLeft = createColumn(AngelHub.pages.Extra, "left")
	local extraRight = createColumn(AngelHub.pages.Extra, "right")

	addSection(extraLeft, "Movement")
	addModule(extraLeft, "Enable Speed", nil, false)
	addCycle(extraLeft, "Speed Mode", { "Velocity", "CFrame", "WalkSpeed" })
	addSlider(extraLeft, "Speed Value", 1, 250, 54, 0)
	addModule(extraLeft, "Enable Fly", nil, false)
	addSlider(extraLeft, "Fly Horizontal Speed", 1, 250, 80, 0)
	addSlider(extraLeft, "Fly Vertical Speed", 1, 250, 60, 0)
	addModule(extraLeft, "Infinite Jump", nil, false)
	addModule(extraLeft, "Custom Jump Power", nil, false)
	addSlider(extraLeft, "Jump Power", 1, 250, 50, 0)
	addButton(extraLeft, "Long Jump")
	addButton(extraLeft, "High Jump")
	addModule(extraLeft, "Noclip", nil, false)
	addModule(extraLeft, "Enable Gravity", nil, false)
	addSlider(extraLeft, "Gravity Value", -500, 500, math.clamp(workspace.Gravity, -500, 500), 1)

	preset("Speed Response", 1)
	preset("Speed Braking", 0.2)
	preset("Speed Keep Vertical", true)
	preset("Speed Wall Check", true)
	preset("Speed Burst Delay", 0.1)
	preset("Speed Auto Jump", false)
	preset("Fly Method", "Velocity")
	preset("Fly Float", "Velocity")
	preset("Fly Response Multiplier", 1)
	preset("Fly Burst Interval", 0.2)
	preset("Fly Wall Check", true)
	preset("Fly Face Camera", false)
	preset("Fly Up Key Value", "Space")
	preset("Fly Down Key Value", "LeftControl")
	preset("Infinite Jump Mode", "Normal")
	preset("Infinite Jump Power", 50)
	preset("Infinite Jump Interval", 0.1)
	preset("Jump Auto Jump", false)
	preset("High Jump Velocity", 100)
	preset("Long Jump Mode", "Velocity")
	preset("Long Jump Speed", 80)
	preset("Gravity Method", "Workspace")

	addSection(extraRight, "Fling")
	addModule(extraRight, "Anti Fling", nil, false)
	preset("Player Shield", true)
	preset("Impact Shield", true)

	addSection(extraRight, "Animation Changer")
	addModule(extraRight, "Animation Changer", nil, false)
	addCycle(extraRight, "Animation Pack", { "Ninja", "Zombie", "Robot", "Toy", "Levitation", "Stylish", "Superhero", "Mage", "Cartoony", "Elder", "Astronaut", "Knight", "Pirate", "Vampire", "Werewolf", "Rthro", "Oldschool", "Custom" })
	addText(extraRight, "Custom Animation IDs", "idle1 idle2 walk run jump fall climb", "")

	addSection(extraRight, "Teleport")
	addText(extraRight, "Teleport Player Name", "Player name")
	addButton(extraRight, "Teleport To Player")
	addModule(extraRight, "Click Teleport", nil, false)
	addNote(extraRight, "Ctrl + Click to teleport")

	addSection(extraRight, "Disguise")
	addModule(extraRight, "Disguise", nil, false)
	local disguiseUserIdHolder = addText(extraRight, "UserID", "UserID or username", "78492")
	AngelHub.disguiseUserIdBox = disguiseUserIdHolder and disguiseUserIdHolder:FindFirstChildOfClass("TextBox")

	-- Visuals tab.
	local visualsLeft = createColumn(AngelHub.pages.Visuals, "left")
	local visualsRight = createColumn(AngelHub.pages.Visuals, "right")

	addSection(visualsLeft, "Player ESP")
	addModule(visualsLeft, "Player ESP", nil, false)
	addCycle(visualsLeft, "ESP Boxes", { "Corner", "Full", "Off" })
	addToggle(visualsLeft, "Skeleton", nil, false)
	addCycle(visualsLeft, "Tracers", { "Off", "Bottom", "Centre", "Cursor" })
	addToggle(visualsLeft, "Team Check", nil, false)
	addModule(visualsLeft, "Nametags", nil, false)
	addModule(visualsLeft, "HP Players", nil, false)
	addModule(visualsLeft, "Self HP", nil, false)
	addModule(visualsLeft, "Chams", nil, false)
	addModule(visualsLeft, "Self Chams", nil, false)
	addModule(visualsLeft, "Offscreen Arrows", nil, false)
	addModule(visualsLeft, "Radar", nil, false)
	addSlider(visualsLeft, "Radar Range", 50, 500, 150, 0)

	preset("ESP Max Distance", 2000)
	preset("Box Thickness", 1)
	preset("Display Name", true)
	preset("Nametag Distance", true)
	preset("Nametag Text Size", 14)
	preset("HP Through Walls", true)
	preset("Self HP Position", "Center")
	preset("Self HP Scale", 1)
	preset("Chams Fill Transparency", 0.5)
	preset("Chams Outline Transparency", 0)
	preset("Chams Through Walls", true)
	preset("Radar Enemies Only", true)
	preset("Arrow Distance", true)

	addSection(visualsRight, "World")
	addModule(visualsRight, "Skybox Changer", nil, false)
	addText(visualsRight, "Skybox ID", "1 ID or 6 IDs (Bk Dn Ft Lf Rt Up)", "")
	addModule(visualsRight, "Fullbright", nil, false)
	addModule(visualsRight, "No Fog", nil, false)
	addModule(visualsRight, "Color Correction", nil, false)
	addModule(visualsRight, "Ambient Colour", nil, false)
	addColor(visualsRight, "Ambient Tint", Color3.fromRGB(255, 255, 255))
	addModule(visualsRight, "Time Changer", nil, false)
	addSlider(visualsRight, "Time Value", 0, 24, 14, 1)
	addModule(visualsRight, "X-Ray", nil, false)

	preset("Skybox Preset", "Custom")
	preset("Fullbright Brightness", 1)
	preset("CC Contrast", 0.1)
	preset("CC Saturation", 0.25)
	preset("XRay Transparency", 0.5)

	addSection(visualsRight, "Camera")
	addModule(visualsRight, "Custom FOV", nil, false)
	addSlider(visualsRight, "FOV Value", 20, 120, 90, 0)
	addModule(visualsRight, "Custom Zoom", nil, false)
	addSlider(visualsRight, "Zoom Max Distance", 25, 2000, 400, 0)
	addModule(visualsRight, "FreeCam", nil, false)
	addSlider(visualsRight, "FreeCam Speed", 1, 250, 50, 0)

	preset("Zoom Min Distance", 0.5)
	preset("FreeCam Sensitivity", 0.2)

	addSection(visualsRight, "Crosshair")
	addModule(visualsRight, "Custom Crosshair", nil, false)
	addCycle(visualsRight, "Crosshair Style", { "Cross", "Cross + Dot", "Dot", "Circle" })
	addColor(visualsRight, "Crosshair Colour", Color3.fromRGB(255, 255, 255))

	addSection(visualsRight, "Performance")
	addModule(visualsRight, "FPS Boost", nil, false)
	addNote(visualsRight, "Textures, particles, shadows, lights")

	-- Config tab.
	local configLeft = createColumn(AngelHub.pages.Config, "left")
	local configRight = createColumn(AngelHub.pages.Config, "right")

	addSection(configLeft, "Menu")
	addCycle(configLeft, "Menu Keybind", { "RightShift", "Insert", "RightControl", "Delete", "End" })
	addToggle(configLeft, "Keybind Panel", nil, true)
	addNote(configLeft, "Right click a module to bind a key")

	local panelSetter = AngelHub.setters["Keybind Panel"]

	AngelHub.setters["Keybind Panel"] = function(value)
		panelSetter(value)
		ZenithHub.updatePanel()
	end

	addSection(configLeft, "Configuration")
	ZenithHub.configUi.list = createDropdown(configLeft, "Config list", {}, nil, true)
	ZenithHub.configUi.list.set("...")

	local _, nameBox = createInput(configLeft, "Config name", "Enter name...", "", true)
	ZenithHub.configUi.name = nameBox

	for _, spec in ipairs({
		{ "Create config", "create" },
		{ "Load config", "load" },
		{ "Overwrite config", "overwrite" },
		{ "Set place autoload", "autoloadPlace" },
		{ "Set game autoload", "autoloadGame" },
		{ "Set global autoload", "autoloadGlobal" },
		{ "Delete config", "delete" },
		{ "Refresh config list", "refresh" },
	}) do
		local button = nil

		button = addButton(configLeft, spec[1], function()
			ZenithHub.actions[spec[2]](button, spec[1])
		end)
	end

	for _, id in ipairs({ "place", "game", "global" }) do
		local row = createRow("Frame", configLeft, id, 28, true)

		ZenithHub.configUi[id] = createLabel(row, {
			Size = UDim2.fromScale(1, 1),
			Text = "",
			Font = FONT_LIGHT,
			TextSize = 11,
			TextColor3 = Color3.fromRGB(170, 170, 170),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextWrapped = true,
		})
	end

	addSection(configRight, "Utility")
	addModule(configRight, "Anti AFK", nil, true)

	addButton(configRight, "Rejoin Server", function()
		teleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, localPlayer)
	end)

	addSection(configRight, "Interface")
	addButton(configRight, "Reset Settings", resetSettings)

	addButton(configRight, "Unload", function()
		ZenithHub.actions.unload()
	end)

	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		local query = string.lower(searchBox.Text)

		for _, element in ipairs(AngelHub.searchables) do
			element.Visible = (query == "" or string.find(string.lower(element.Name), query, 1, true) ~= nil) and not element:GetAttribute("GroupHidden")
		end

		for _, box in ipairs(AngelHub.boxes) do
			local anyVisible = query == ""

			if not anyVisible then
				for _, row in ipairs(AngelHub.boxRows[AngelHub.boxContent[box]] or {}) do
					if row.Visible then
						anyVisible = true
						break
					end
				end
			end

			box.Visible = anyVisible and not box:GetAttribute("MM2Hidden")
		end
	end)
end

---Build the interface, install the modules and hook the input.
function ZenithHub.init()
	if shared.ZenithHub and shared.ZenithHub ~= ZenithHub then
		pcall(shared.ZenithHub.detach)
	end

	if shared.AngelHubGui then
		pcall(function()
			shared.AngelHubGui:Destroy()
		end)
	end

	shared.ZenithHub = ZenithHub
	ZenithHub.logoAsset = loadAsset("ZenithHubLogo.png", LOGO_ENCODED)
	ZenithHub.iconAsset = loadAsset("ZenithHubIcon.png", ICON_ENCODED)

	local guiParent = nil

	if typeof(gethui) == "function" then
		local success, hidden = pcall(gethui)
		guiParent = success and hidden or nil
	end

	local gui = create("ScreenGui", {
		Name = "AngelHubGui",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, guiParent or localPlayer:WaitForChild("PlayerGui"))

	ZenithHub.gui = gui
	shared.AngelHubGui = gui
	shared.AngelHub = AngelHub

	gui.Destroying:Connect(function()
		for _, connection in ipairs(AngelHub.connections) do
			connection:Disconnect()
		end

		table.clear(AngelHub.connections)
	end)

	local window, titleBar, searchBox = createWindow(gui)
	local panel = createPanel(gui)

	ZenithHub.window = window
	ZenithHub.panel = panel
	AngelHub.mainWindow = window.holder
	AngelHub.status = setStatus

	local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)

	---Get the biggest scale that still fits the screen.
	local function getFitScale()
		local size = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or viewport
		return math.min(1, (size.Y - 20) / window.height, (size.X - 20) / window.width)
	end

	window.setScale(getFitScale())
	panel.setScale(1)

	window.holder.Position = UDim2.fromOffset(
		math.floor((viewport.X - window.width * window.scale) / 2),
		math.floor((viewport.Y - window.height * window.scale) / 2)
	)

	panel.holder.Position = UDim2.fromOffset(20, math.floor(viewport.Y / 2 - 60))

	if workspace.CurrentCamera then
		ZenithHub.connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
			window.setScale(math.min(window.scale, getFitScale()))
		end)
	end

	buildMenu(searchBox)
	ZenithHub.refreshPanel()

	---Start dragging a holder with the pointer.
	local function beginDrag(target)
		return function(input)
			if not isPress(input) then
				return
			end

			ZenithHub.dragOrigin = {
				holder = target.holder,
				pointer = getPointer(input),
				position = target.holder.Position,
			}
		end
	end

	titleBar.InputBegan:Connect(beginDrag(window))
	panel.body.InputBegan:Connect(beginDrag(panel))

	ZenithHub.connect(userInputService.InputBegan, function(input, processed)
		if AngelHub.listening then
			if input.UserInputType == Enum.UserInputType.Keyboard then
				return AngelHub.listening(input.KeyCode)
			end

			if input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
				return AngelHub.listening(input.UserInputType)
			end

			return
		end

		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			local dropdown = ZenithHub.openDropdown

			-- Close the open dropdown when clicking outside of it.
			if dropdown and not dropdown.isHovered() and not isInside(dropdown.row, userInputService:GetMouseLocation()) then
				dropdown.close()
			end

			return
		end

		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end

		if userInputService:GetFocusedTextBox() then
			return
		end

		if input.KeyCode.Name == AngelHub.values["Menu Keybind"] then
			ZenithHub.setVisible(not window.open)
			return
		end

		if processed then
			return
		end

		for featureName, keyCode in pairs(AngelHub.keybinds) do
			if keyCode == input.KeyCode then
				AngelHub.setters[featureName](not AngelHub.values[featureName])
			end
		end
	end)

	ZenithHub.connect(userInputService.InputChanged, function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end

		if ZenithHub.activeSlider then
			ZenithHub.activeSlider.update(input.Position.X)
		end

		local resizing = ZenithHub.resizing

		-- Resize from the grabbed side, the opposite side stays in place.
		if resizing then
			local target = resizing.target
			local delta = (userInputService:GetMouseLocation() - resizing.mouse) / target.scale
			local mode = resizing.mode
			local width, height = resizing.width, resizing.height

			if mode:find("e") then
				width = resizing.width + delta.X
			elseif mode:find("w") then
				width = resizing.width - delta.X
			end

			if mode:find("s") then
				height = resizing.height + delta.Y
			end

			width = math.clamp(width, MIN_WIDTH, MAX_WIDTH)
			height = math.clamp(height, MIN_HEIGHT, MAX_HEIGHT)
			target.setSize(width, height)

			if mode:find("w") then
				target.holder.Position = UDim2.fromOffset(
					resizing.position.X.Offset + (resizing.width - width) * target.scale,
					resizing.position.Y.Offset
				)
			end
		end

		local origin = ZenithHub.dragOrigin

		if origin then
			local delta = getPointer(input) - origin.pointer
			origin.holder.Position = UDim2.fromOffset(origin.position.X.Offset + delta.X, origin.position.Y.Offset + delta.Y)
		end
	end)

	ZenithHub.connect(userInputService.InputEnded, function(input)
		if isPress(input) then
			if ZenithHub.activeSlider then
				ZenithHub.activeSlider.grab(false)
			end

			ZenithHub.activeSlider = nil
			ZenithHub.dragOrigin = nil
			ZenithHub.resizing = nil
		end
	end)

	-- Install every module; one failure must not stop the others.
	for _, entry in ipairs({
		{ "Movement", installMovementFeatures },
		{ "AntiFling", installAntiFlingFeatures },
		{ "PlayerVisuals", installPlayerVisuals },
		{ "Chams", installChams },
		{ "BasicUtilities", installBasicUtilities },
		{ "BasicActions", installBasicActions },
		{ "FreeCam", installFreeCam },
		{ "XRay", installXRay },
		{ "FPSOptions", installFPSOptions },
		{ "Disguise", installDisguise },
		{ "ZoomThroughWalls", installZoomThroughWalls },
		{ "WorldVisuals", installSharpVisuals },
		{ "MVSDCombat", installMVSDCombat },
		{ "UniversalExtras", installUniversalExtras },
	}) do
		local success, message = pcall(entry[2], gui)

		if not success then
			warn("[ZenithHub] " .. entry[1] .. " failed to install: " .. tostring(message))
		end
	end

	ZenithHub.setupConfigs()
	ZenithHub.selectTab("Main")
	ZenithHub.setVisible(true)
end

---This is called when initialization errors.
---@param error string
local function onInitializeError(error)
	warn("Failed to initialize.")
	warn(error)
	warn(debug.traceback())
	ZenithHub.detach()
end

-- Safely initialize the script as well as handle errors.
xpcall(ZenithHub.init, onInitializeError)