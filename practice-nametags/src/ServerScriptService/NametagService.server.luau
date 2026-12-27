--!strict
-- Server side of the nametags: it publishes plain data, never GUIs.
-- Keeping display data on attributes means the client cannot spoof a name,
-- and a chat/nametag mismatch never happens.

local Players = game:GetService("Players")

local DEFAULT_COLOR = Color3.fromRGB(235, 235, 235)

local function publish(player: Player)
	player:SetAttribute("DisplayName", player.DisplayName)
	if player.Team then
		player:SetAttribute("TeamColor", player.Team.TeamColor.Color)
	else
		player:SetAttribute("TeamColor", DEFAULT_COLOR)
	end
end

local function onPlayerAdded(player: Player)
	publish(player)
	player.CharacterAdded:Connect(function()
		publish(player)
	end)
	player:GetPropertyChangedSignal("Team"):Connect(function()
		publish(player)
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

-- Optional: keep the tag honest if a display name is moderated or changed.
Players.PlayerRemoving:Connect(function(player)
	player:SetAttribute("DisplayName", nil)
	player:SetAttribute("TeamColor", nil)
end)
