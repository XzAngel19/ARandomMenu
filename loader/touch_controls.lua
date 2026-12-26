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
