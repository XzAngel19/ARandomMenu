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
