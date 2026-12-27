--!nocheck
-- ───────────────────────────────────────────────────────────────────────────
-- Lead prediction.
--
-- Reads only what the client already replicates: where each body was, frame by
-- frame. From that it estimates velocity, solves the intercept for a given
-- projectile speed and shows the point the body will occupy when the projectile
-- arrives. Nothing else: no network, no remotes, no game-specific knowledge, no
-- framework, no external module.
--
--   local lead = loadstring(...)()   -- or just paste it in the executor
--   lead.setEnabled(true)
-- ───────────────────────────────────────────────────────────────────────────

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer

local config = {
	enabled = false,
	part = "Root", -- "Root" | "Head"
	path = "Hitscan", -- "Hitscan" (instant ray, lead = network) | "Projectile"
	speed = 300, -- studs per second, only used by "Projectile"
	range = 250,
	history = 0.35, -- seconds of samples used for the velocity fit
	extraLead = 0, -- manual lead in milliseconds
	horizonGain = 0.75, -- how much of the network round trip to lead (measured: RTT overshoots)
	ballistic = true, -- drop the aim point while the target is airborne
	marker = true,
	trace = true,
}

local MAX_SAMPLES = 40
local tracks = setmetatable({}, {__mode = "k"})
-- Time accumulated from the frame deltas instead of the wall clock: it always
-- advances, it never jumps and it cannot be fooled by a coarse clock.
local now = 0

-- ── sampling ───────────────────────────────────────────────────────────────

local function bodyOf(player)
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local name = config.part == "Head" and "Head" or "HumanoidRootPart"
	local part = character:FindFirstChild(name)
	if not part then
		part = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or character:FindFirstChild("Head")
	end
	if part and part:IsA("BasePart") then
		return part, character
	end
	return nil
end

local function pushSample(player, part, at)
	local track = tracks[player]
	if not track then
		track = {samples = {}}
		tracks[player] = track
	end
	local samples = track.samples
	samples[#samples + 1] = {t = at, p = part.Position}
	while #samples > MAX_SAMPLES or (samples[1] and at - samples[1].t > config.history) do
		table.remove(samples, 1)
	end
end

local function sampleAll(deltaTime)
	now += math.max(0, deltaTime or 0)
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= localPlayer then
			local part = bodyOf(player)
			if part then
				pushSample(player, part, now)
			else
				tracks[player] = nil
			end
		end
	end
end

-- ── velocity ───────────────────────────────────────────────────────────────

---Least squares slope of position over time; falls back to the replicated
---velocity when the samples are too few or too still to mean anything.
local function velocityOf(player, part)
	local track = tracks[player]
	local measured = Vector3.zero
	if track and #track.samples >= 3 then
		local newest = track.samples[#track.samples].t
		local count, sumT, sumTT, sumP, sumTP = 0, 0, 0, Vector3.zero, Vector3.zero
		for _, sample in ipairs(track.samples) do
			local dt = sample.t - newest
			count += 1
			sumT += dt
			sumTT += dt * dt
			sumP += sample.p
			sumTP += sample.p * dt
		end
		local denominator = count * sumTT - sumT * sumT
		if math.abs(denominator) > 1e-4 then
			measured = (sumTP * count - sumP * sumT) / denominator
		end
	end
	local replicated = part.AssemblyLinearVelocity
	if measured.Magnitude < 0.5 and replicated.Magnitude > 0.5 then
		return replicated
	end
	if measured.Magnitude > 100 then
		return replicated
	end
	return measured
end

-- ── intercept ──────────────────────────────────────────────────────────────

---Time at which a projectile leaving `origin` at `speed` meets a body that
---starts at `position` and keeps `velocity`. Solves |p + v t - o| = s t.
local function interceptTime(origin, speed, position, velocity)
	if speed <= 1 then
		return nil
	end
	local offset = position - origin
	local a = velocity:Dot(velocity) - speed * speed
	local b = 2 * offset:Dot(velocity)
	local c = offset:Dot(offset)
	if c < 1e-6 then
		return 0
	end
	if math.abs(a) < 1e-6 then
		if b < -1e-6 then
			local t = -c / b
			return t >= 0 and t or nil
		end
		return nil
	end
	local discriminant = b * b - 4 * a * c
	if discriminant < 0 then
		return nil
	end
	local root = math.sqrt(discriminant)
	local first, second = (-b - root) / (2 * a), (-b + root) / (2 * a)
	local best
	if first >= 0 then
		best = first
	end
	if second >= 0 and (not best or second < best) then
		best = second
	end
	if best and best <= 3 then
		return best
	end
	return nil
end

local function ping()
	local ok, value = pcall(function()
		return localPlayer:GetNetworkPing()
	end)
	if ok and type(value) == "number" and value > 0 then
		return value
	end
	return nil
end

---Hitscan: the ray is instant, so the only lead is the round trip the server
---takes to process it. Clamped like any sane implementation would.
local function networkHorizon()
	local travel = math.clamp(ping() or 0.08, 0.02, 0.3)
	travel += math.max(0, config.extraLead) / 1000
	return travel
end

---Where and when to meet the body, from `origin`.
local function isAirborne(player)
	local character = player and player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return false
	end
	local ok, floor = pcall(function()
		return humanoid.FloorMaterial
	end)
	if not ok or floor == nil then
		return false
	end
	return floor == Enum.Material.Air
end

local function gravityDrop(travel)
	local gravity = 196.2
	local ok, value = pcall(function()
		return workspace.Gravity
	end)
	if ok and typeof(value) == "number" and value > 0 then
		gravity = value
	end
	return Vector3.new(0, -0.5 * gravity * travel * travel, 0)
end

local function leadPoint(origin, player, part)
	local velocity = velocityOf(player, part)
	if config.path == "Hitscan" then
		local travel = networkHorizon() * config.horizonGain
		local point = part.Position + velocity * travel
		if config.ballistic and isAirborne(player) then
			point += gravityDrop(travel)
		end
		return point, travel, velocity
	end
	local travel = interceptTime(origin, config.speed, part.Position, velocity) or 0
	travel += math.max(0, config.extraLead) / 1000
	return part.Position + velocity * travel, travel, velocity
end

-- ── menu ───────────────────────────────────────────────────────────────────

local palette = {
	panel = Color3.fromRGB(22, 23, 28),
	bar = Color3.fromRGB(30, 32, 38),
	text = Color3.fromRGB(228, 230, 236),
	dim = Color3.fromRGB(138, 142, 154),
	accent = Color3.fromRGB(120, 205, 255),
	idle = Color3.fromRGB(52, 56, 64),
}

local function make(class, properties, parent)
	local object = Instance.new(class)
	for key, value in pairs(properties or {}) do
		object[key] = value
	end
	if parent then
		object.Parent = parent
	end
	return object
end

local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui") or localPlayer:WaitForChild("PlayerGui")
local gui = make("ScreenGui", {
	Name = "LeadUI",
	ResetOnSpawn = false,
	DisplayOrder = 20,
	IgnoreGuiInset = true,
}, playerGui)

local panel = make("Frame", {
	Name = "Panel",
	Position = UDim2.new(0, 24, 0, 140),
	Size = UDim2.new(0, 214, 0, 220),
	BackgroundColor3 = palette.panel,
	BackgroundTransparency = 0.05,
	BorderSizePixel = 0,
	Active = true,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, panel)
make("UIStroke", {Color = Color3.fromRGB(50, 54, 64), Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, panel)

local bar = make("Frame", {
	Name = "Bar",
	Size = UDim2.new(1, 0, 0, 26),
	BackgroundColor3 = palette.bar,
	BorderSizePixel = 0,
}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, bar)
make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 10, 0, 0),
	Size = UDim2.new(1, -20, 1, 0),
	Font = Enum.Font.GothamMedium,
	Text = "Lead",
	TextSize = 13,
	TextColor3 = palette.text,
	TextXAlignment = Enum.TextXAlignment.Left,
}, bar)

local function row(order, text, onClick)
	local button = make("TextButton", {
		BackgroundColor3 = palette.idle,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 10, 0, 32 + order * 24),
		Size = UDim2.new(1, -20, 0, 20),
		AutoButtonColor = false,
		Font = Enum.Font.Gotham,
		Text = text,
		TextSize = 12,
		TextColor3 = palette.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
	make("UICorner", {CornerRadius = UDim.new(0, 5)}, button)
	make("UIPadding", {PaddingLeft = UDim.new(0, 8)}, button)
	button.MouseButton1Click:Connect(function()
		onClick(button)
	end)
	return button
end

local info = make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 10, 1, -46),
	Size = UDim2.new(1, -20, 0, 40),
	Font = Enum.Font.Gotham,
	Text = "",
	TextSize = 11,
	TextColor3 = palette.dim,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextWrapped = true,
}, panel)

local function paint(button, active)
	button.BackgroundColor3 = active and palette.accent or palette.idle
	button.TextColor3 = active and Color3.fromRGB(12, 14, 18) or palette.text
end

local next = function(list, current)
	for index, value in ipairs(list) do
		if current == value then
			return list[(index % #list) + 1]
		end
	end
	return list[1]
end

local toggleRow = row(0, "Predict: OFF", function(button)
	config.enabled = not config.enabled
	button.Text = "Predict: " .. (config.enabled and "ON" or "OFF")
	paint(button, config.enabled)
end)
local markRow = row(1, "Mark: ON", function(button)
	config.marker = not config.marker
	button.Text = "Mark: " .. (config.marker and "ON" or "OFF")
	paint(button, config.marker)
end)
local traceRow = row(2, "Line: ON", function(button)
	config.trace = not config.trace
	button.Text = "Line: " .. (config.trace and "ON" or "OFF")
	paint(button, config.trace)
end)
local partRow = row(3, "Body: Root", function(button)
	config.part = config.part == "Root" and "Head" or "Root"
	button.Text = "Body: " .. config.part
end)
local pathRow = row(4, "Path: Hitscan", function(button)
	config.path = config.path == "Hitscan" and "Projectile" or "Hitscan"
	button.Text = "Path: " .. config.path
	paint(button, config.path == "Projectile")
end)
local speedRow = row(5, "Speed: 300", function(button)
	config.speed = next({150, 300, 600, 1200, 2500}, config.speed)
	button.Text = "Speed: " .. tostring(config.speed)
end)
local rangeRow = row(6, "Range: 250", function(button)
	config.range = next({50, 100, 250, 500, 1000}, config.range)
	button.Text = "Range: " .. tostring(config.range)
end)
local extraRow = row(7, "Extra: 0 ms", function(button)
	config.extraLead = next({0, 25, 50, 75, 100, 150}, config.extraLead)
	button.Text = "Extra: " .. tostring(config.extraLead) .. " ms"
end)

paint(markRow, true)
paint(traceRow, true)
paint(toggleRow, false)
paint(partRow, false)
paint(speedRow, false)
paint(rangeRow, false)
paint(extraRow, false)

-- drag
local dragging, dragStart, startPosition = false, nil, nil
bar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPosition = panel.Position
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if not dragging or not dragStart then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local delta = input.Position - dragStart
	panel.Position = UDim2.new(
		startPosition.X.Scale,
		startPosition.X.Offset + delta.X,
		startPosition.Y.Scale,
		startPosition.Y.Offset + delta.Y
	)
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)

-- ── drawing ────────────────────────────────────────────────────────────────

local marker = make("Part", {
	Name = "LeadMarker",
	Shape = Enum.PartType.Ball,
	Size = Vector3.new(0.5, 0.5, 0.5),
	Anchored = true,
	CanCollide = false,
	CanQuery = false,
	CanTouch = false,
	CastShadow = false,
	Material = Enum.Material.Neon,
	Color = palette.accent,
	Transparency = 0.25,
})

local line = make("Part", {
	Name = "LeadLine",
	Size = Vector3.new(0.05, 0.05, 1),
	Anchored = true,
	CanCollide = false,
	CanQuery = false,
	CanTouch = false,
	CastShadow = false,
	Material = Enum.Material.Neon,
	Color = palette.accent,
	Transparency = 0.6,
})

local function clearDrawing()
	if marker.Parent then
		marker.Parent = nil
	end
	if line.Parent then
		line.Parent = nil
	end
end

local function draw(origin, point)
	if config.marker then
		marker.CFrame = CFrame.new(point)
		marker.Parent = workspace
	end
	if config.trace and config.marker then
		local delta = point - origin
		if delta.Magnitude > 0.05 then
			line.Size = Vector3.new(0.05, 0.05, delta.Magnitude)
			line.CFrame = CFrame.lookAt(origin + delta / 2, point)
			line.Parent = workspace
			return
		end
	end
	if line.Parent then
		line.Parent = nil
	end
end

local function originOf()
	local character = localPlayer.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	if part and part:IsA("BasePart") then
		return part.Position
	end
	return nil
end

local function nearest(origin)
	local best, distance = nil, nil
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= localPlayer then
			local part = bodyOf(player)
			if part then
				local distanceTo = (part.Position - origin).Magnitude
				if distanceTo <= config.range and (not distance or distanceTo < distance) then
					best, distance = player, distanceTo
				end
			end
		end
	end
	return best, distance
end

local function step()
	if not config.enabled then
		clearDrawing()
		info.Text = "off"
		return
	end
	local origin = originOf()
	if not origin then
		clearDrawing()
		info.Text = "no body"
		return
	end
	local target, distance = nearest(origin)
	if not target then
		clearDrawing()
		info.Text = "no body within " .. tostring(config.range) .. " studs"
		return
	end
	local part = bodyOf(target)
	if not part then
		clearDrawing()
		return
	end
	local point, travel, velocity = leadPoint(origin, target, part)
	draw(origin, point)
	local rtt = ping()
	info.Text = string.format(
		"%s · %d studs · %s · lead %d ms\n%.1f studs/s%s",
		tostring(target.Name),
		math.floor(distance or 0),
		config.path,
		math.floor(travel * 1000 + 0.5),
		velocity.Magnitude,
		rtt and string.format(" · ping %d ms", math.floor(rtt * 1000 + 0.5)) or ""
	)
end

RunService.Heartbeat:Connect(function(deltaTime)
	sampleAll(deltaTime)
end)
RunService.RenderStepped:Connect(function()
	local ok, err = pcall(step)
	if not ok then
		warn("lead: " .. tostring(err))
	end
end)

gui.Destroying:Connect(function()
	clearDrawing()
	pcall(function()
		marker:Destroy()
	end)
	pcall(function()
		line:Destroy()
	end)
end)

local Lead = {
	config = config,
	gui = gui,
	setEnabled = function(value)
		config.enabled = value == true
		toggleRow.Text = "Predict: " .. (config.enabled and "ON" or "OFF")
		paint(toggleRow, config.enabled)
	end,
	velocityOf = velocityOf,
	interceptTime = interceptTime,
	leadPoint = leadPoint,
}

return Lead
