--!strict
-- Studio-only stress rig: a handful of dummies that run, jump, stop and turn,
-- plus optional naming, so the nametags can be judged on real motion.
-- Guarded so it never runs in a live server.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

if not RunService:IsStudio() then
	return
end

local COUNT = 12
local ARENA = Vector3.new(0, 4, 0)
local RADIUS = 60
local DUMMY_COLORS = {
	Color3.fromRGB(230, 90, 90),
	Color3.fromRGB(90, 160, 230),
	Color3.fromRGB(120, 210, 130),
	Color3.fromRGB(235, 200, 90),
}

local folder = Instance.new("Folder")
folder.Name = "NametagTestDummies"
folder.Parent = Workspace

local function makeDummy(index: number): Model
	local model = Instance.new("Model")
	model.Name = string.format("Dummy%02d", index)

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.CanCollide = false
	root.Parent = model

	local torso = Instance.new("Part")
	torso.Name = "UpperTorso"
	torso.Size = Vector3.new(2, 2, 1)
	torso.Color = DUMMY_COLORS[(index - 1) % #DUMMY_COLORS + 1]
	torso.Position = ARENA + Vector3.new(math.cos(index) * RADIUS, 0, math.sin(index) * RADIUS)
	torso.Parent = model

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(1, 1, 1)
	head.Color = torso.Color
	head.Position = torso.Position + Vector3.new(0, 1.5, 0)
	head.Parent = model

	local humanoid = Instance.new("Humanoid")
	humanoid.DisplayName = string.format("BOT %02d", index)
	humanoid.MaxHealth = 100
	humanoid.Health = 100
	humanoid.WalkSpeed = 17
	humanoid.Parent = model

	local weldRoot = Instance.new("WeldConstraint")
	weldRoot.Part0 = root
	weldRoot.Part1 = torso
	weldRoot.Parent = root

	local weldHead = Instance.new("WeldConstraint")
	weldHead.Part0 = torso
	weldHead.Part1 = head
	weldHead.Parent = head

	model.PrimaryPart = root
	model.Parent = folder
	return model
end

local dummies = {}
for index = 1, COUNT do
	local model = makeDummy(index)
	table.insert(dummies, {
		model = model,
		root = model.PrimaryPart,
		humanoid = model:FindFirstChildOfClass("Humanoid"),
		angle = (index / COUNT) * math.pi * 2,
		phase = index * 0.7,
		speed = 10 + (index % 4) * 4,
		dir = 1,
		jumpAt = 1.5 + (index % 3),
	})
end

local clock = 0
RunService.Heartbeat:Connect(function(dt)
	clock += dt
	for _, dummy in ipairs(dummies) do
		local root = dummy.root :: BasePart
		local humanoid = dummy.humanoid :: Humanoid
		-- change direction and speed every ~2 s, jump on a short cycle
		if math.sin(clock * 0.5 + dummy.phase) > 0.9 then
			dummy.dir = -dummy.dir
		end
		dummy.angle += dt * (dummy.speed / RADIUS) * dummy.dir
		local target = ARENA + Vector3.new(math.cos(dummy.angle) * RADIUS, 0, math.sin(dummy.angle) * RADIUS)
		root.CFrame = CFrame.lookAt(Vector3.new(target.X, root.Position.Y, target.Z), target + Vector3.new(0, 0, 1))
		if humanoid.FloorMaterial ~= Enum.Material.Air and (clock % dummy.jumpAt) < dt then
			humanoid.Jump = true
		end
	end
end)
