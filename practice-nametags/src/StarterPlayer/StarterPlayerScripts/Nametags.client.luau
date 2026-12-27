--!strict
-- Nametags for a game you own: readable names, team colour, health bar,
-- distance fade and real occlusion (it does NOT reveal characters through
-- walls). Everything is local; the server only publishes plain attributes.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CONFIG = {
	maxDistance = 140,
	fadeFrom = 0.55, -- fraction of maxDistance where the fade starts
	studsOffset = Vector3.new(0, 1.6, 0),
	tagSize = Vector2.new(190, 46),
	accentHeight = 2,
	nameFont = Enum.Font.GothamBold,
	nameSize = 17,
	nameColor = Color3.fromRGB(240, 240, 240),
	strokeColor = Color3.fromRGB(0, 0, 0),
	showHealth = true,
	healthSize = Vector2.new(120, 4),
	occlusionHz = 12,
	occlusionBudget = 6, -- raycasts per frame, spread over all tags
	lerpPerSecond = 14,
	hideLocalPlayer = true,
}

local localPlayer = Players.LocalPlayer
local tags: { [Player]: any } = {}
local roster: { Player } = {}
local cursor = 1
local accumRender = 0
local accumOcclusion = 0

local function teamColorOf(player: Player): Color3
	local value = player:GetAttribute("TeamColor")
	if typeof(value) == "Color3" then
		return value
	end
	local team = player.Team
	if team and team.TeamColor then
		return team.TeamColor.Color
	end
	return CONFIG.nameColor
end

local function displayNameOf(player: Player): string
	local described = player:GetAttribute("DisplayName")
	if typeof(described) == "string" and #described > 0 then
		return described
	end
	return player.DisplayName
end

local function buildTag(player: Player, character: Model): any
	local head = character:FindFirstChild("Head")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not head or not head:IsA("BasePart") or not humanoid then
		return nil
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "Nametag"
	gui.Adornee = head
	gui.Size = UDim2.fromOffset(CONFIG.tagSize.X, CONFIG.tagSize.Y)
	gui.StudsOffsetWorldSpace = CONFIG.studsOffset
	gui.MaxDistance = CONFIG.maxDistance * 1.05
	gui.AlwaysOnTop = false -- keeps the tag behind geometry instead of through it
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local accent = Instance.new("Frame")
	accent.Name = "Accent"
	accent.AnchorPoint = Vector2.new(0.5, 1)
	accent.Position = UDim2.new(0.5, 0, 1, -2)
	accent.Size = UDim2.new(0, 64, 0, CONFIG.accentHeight)
	accent.BackgroundColor3 = teamColorOf(player)
	accent.BorderSizePixel = 0
	accent.Parent = gui

	local healthBack = Instance.new("Frame")
	healthBack.Name = "HealthBack"
	healthBack.AnchorPoint = Vector2.new(0.5, 1)
	healthBack.Position = UDim2.new(0.5, 0, 1, -6)
	healthBack.Size = UDim2.new(0, CONFIG.healthSize.X, 0, CONFIG.healthSize.Y)
	healthBack.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
	healthBack.BackgroundTransparency = 0.35
	healthBack.BorderSizePixel = 0
	healthBack.Visible = CONFIG.showHealth
	healthBack.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = healthBack

	local healthFill = Instance.new("Frame")
	healthFill.Name = "HealthFill"
	healthFill.Size = UDim2.fromScale(1, 1)
	healthFill.BackgroundColor3 = Color3.fromRGB(90, 220, 130)
	healthFill.BorderSizePixel = 0
	healthFill.Parent = healthBack

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = healthFill

	local label = Instance.new("TextLabel")
	label.Name = "Name"
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 1, -10)
	label.Size = UDim2.fromOffset(CONFIG.tagSize.X, CONFIG.nameSize + 6)
	label.BackgroundTransparency = 1
	label.Font = CONFIG.nameFont
	label.TextSize = CONFIG.nameSize
	label.TextColor3 = CONFIG.nameColor
	label.TextStrokeColor3 = CONFIG.strokeColor
	label.TextStrokeTransparency = 0.35
	label.TextScaled = false
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = displayNameOf(player)
	label.Parent = gui

	gui.Parent = character

	return {
		player = player,
		character = character,
		gui = gui,
		label = label,
		accent = accent,
		healthBack = healthBack,
		healthFill = healthFill,
		humanoid = humanoid,
		head = head,
		alpha = 0, -- 0 = hidden, 1 = fully visible
		targetAlpha = 0,
		lastOccluded = false,
	}
end

local function destroyTag(player: Player)
	local tag = tags[player]
	if not tag then
		return
	end
	tags[player] = nil
	if tag.gui then
		tag.gui:Destroy()
	end
end

local function refreshRoster()
	table.clear(roster)
	for _, player in ipairs(Players:GetPlayers()) do
		if not (CONFIG.hideLocalPlayer and player == localPlayer) then
			table.insert(roster, player)
		end
	end
	if cursor > #roster then
		cursor = 1
	end
end

local function attach(player: Player)
	local character = player.Character
	if not character then
		return
	end
	destroyTag(player)
	tags[player] = buildTag(player, character)
end

-- One raycast answers one question: is there solid geometry between the
-- camera and the head? Only world geometry counts, so both the local
-- character and the target are filtered out.
local function isVisible(tag: any): boolean
	local camera = Workspace.CurrentCamera
	if not camera then
		return false
	end
	local origin = camera.CFrame.Position
	local destination = tag.head.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { tag.character, localPlayer.Character }
	params.IgnoreWater = true
	local hit = Workspace:Raycast(origin, destination - origin, params)
	return hit == nil
end

local function updateDistanceFade(tag: any, distance: number)
	local fadeStart = CONFIG.maxDistance * CONFIG.fadeFrom
	local factor: number
	if distance <= fadeStart then
		factor = 1
	elseif distance >= CONFIG.maxDistance then
		factor = 0
	else
		factor = 1 - (distance - fadeStart) / (CONFIG.maxDistance - fadeStart)
	end
	tag.targetAlpha = math.clamp(factor, 0, 1)
end

local function applyAlpha(tag: any, dt: number)
	local speed = CONFIG.lerpPerSecond
	tag.alpha += (tag.targetAlpha - tag.alpha) * math.clamp(dt * speed, 0, 1)
	local a = tag.alpha
	if a <= 0.02 then
		tag.gui.Enabled = false
		return
	end
	tag.gui.Enabled = true
	tag.label.TextTransparency = 1 - a
	tag.label.TextStrokeTransparency = 1 - a * 0.65
	tag.accent.BackgroundTransparency = 1 - a
	local visible = CONFIG.showHealth and a > 0.15
	tag.healthBack.Visible = visible
	if visible then
		tag.healthBack.BackgroundTransparency = 1 - a * 0.65
		tag.healthFill.BackgroundTransparency = 1 - a
	end
end

local function updateHealth(tag: any)
	local humanoid = tag.humanoid
	if not humanoid or humanoid.Health <= 0 then
		tag.healthFill.Size = UDim2.fromScale(0, 1)
		return
	end
	local maxHealth = math.max(humanoid.MaxHealth, 1)
	local ratio = math.clamp(humanoid.Health / maxHealth, 0, 1)
	tag.healthFill.Size = UDim2.fromScale(ratio, 1)
	tag.healthFill.BackgroundColor3 = Color3.fromRGB(90, 220, 130):Lerp(Color3.fromRGB(230, 80, 80), 1 - ratio)
end

local function onRender(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera or #roster == 0 then
		return
	end
	local cameraPosition = camera.CFrame.Position

	accumRender += dt
	if accumRender >= 1 / 20 then
		accumRender = 0
		for _, player in ipairs(roster) do
			local tag = tags[player]
			if tag then
				local character = player.Character
				if not character or tag.character ~= character or not tag.head.Parent then
					destroyTag(player)
				else
					local distance = (tag.head.Position - cameraPosition).Magnitude
					updateDistanceFade(tag, distance)
					updateHealth(tag)
					if tag.label.Text ~= displayNameOf(player) then
						tag.label.Text = displayNameOf(player)
					end
					if tag.accent.BackgroundColor3 ~= teamColorOf(player) then
						tag.accent.BackgroundColor3 = teamColorOf(player)
					end
				end
			end
		end
	end

	accumOcclusion += dt
	local occlusionStep = 1 / CONFIG.occlusionHz
	if accumOcclusion >= occlusionStep then
		accumOcclusion = 0
		for _ = 1, math.min(CONFIG.occlusionBudget, #roster) do
			if #roster == 0 then
				break
			end
			cursor = (cursor % #roster) + 1
			local tag = tags[roster[cursor]]
			if tag and tag.targetAlpha > 0 then
				tag.lastOccluded = not isVisible(tag)
			end
		end
	end

	for _, player in ipairs(roster) do
		local tag = tags[player]
		if tag then
			if tag.lastOccluded then
				tag.targetAlpha = math.min(tag.targetAlpha, 0.08) -- ghost, not a wallhack
			end
			applyAlpha(tag, dt)
		end
	end
end

local function onCharacter(player: Player, character: Model)
	if CONFIG.hideLocalPlayer and player == localPlayer then
		return
	end
	character:WaitForChild("Humanoid", 6)
	character:WaitForChild("Head", 6)
	if player.Character == character then
		attach(player)
	end
end

local function onPlayerAdded(player: Player)
	refreshRoster()
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	player.CharacterRemoving:Connect(function()
		destroyTag(player)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
end

local function start()
	refreshRoster()
	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		destroyTag(player)
		refreshRoster()
	end)
	RunService.RenderStepped:Connect(onRender)
end

start()
