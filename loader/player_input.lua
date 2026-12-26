-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Movement vector, jump requests and pointer ray for the modules.

return function(deps: any): any
local LocalPlayer: any = deps.LocalPlayer
local UserInputService: any = deps.UserInputService
local getCharacterParts: any = deps.getCharacterParts
local state: any = deps.state
local trackUiConnection: any = deps.trackUiConnection

do

local cachedControls: any = nil
local controlsFetchedAt: number = -math.huge

local function getControls(): any
    if cachedControls ~= nil or os.clock() - controlsFetchedAt < 2 then
        return cachedControls
    end
    controlsFetchedAt = os.clock()
    local ok: boolean, controls: any = pcall(function(): any
        local scripts: Instance? = LocalPlayer:FindFirstChildOfClass("PlayerScripts")
        local playerModule: Instance? = scripts and scripts:FindFirstChild("PlayerModule")
        if not playerModule then
            return nil
        end
        return (state.requireModule(playerModule) :: any):GetControls()
    end)
    if ok and type(controls) == "table" then
        cachedControls = controls
    end
    return cachedControls
end

state.getMoveInput = function(): (number, number)
    local controls: any = getControls()
    if controls then
        local ok: boolean, move: any = pcall(controls.GetMoveVector, controls)
        if ok and typeof(move) == "Vector3" and move.Magnitude > 0.001 then

            return -move.Z, move.X
        end
    end

    local _, humanoid: Humanoid? = getCharacterParts()
    if humanoid and humanoid.MoveDirection.Magnitude > 0.001 then
        local camera: Camera? = workspace.CurrentCamera
        if camera then
            local forward: Vector3 = camera.CFrame.LookVector
            local right: Vector3 = camera.CFrame.RightVector
            local flatForward: Vector3 = Vector3.new(forward.X, 0, forward.Z)
            local flatRight: Vector3 = Vector3.new(right.X, 0, right.Z)
            if flatForward.Magnitude > 0.001 and flatRight.Magnitude > 0.001 then
                local direction: Vector3 = humanoid.MoveDirection
                return direction:Dot(flatForward.Unit), direction:Dot(flatRight.Unit)
            end
        end
    end

    local forwardScalar: number = 0
    local rightScalar: number = 0
    if UserInputService.KeyboardEnabled then
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then
            forwardScalar += 1
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then
            forwardScalar -= 1
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then
            rightScalar += 1
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then
            rightScalar -= 1
        end
    end
    return forwardScalar, rightScalar
end

local lastJumpRequestAt: number = -math.huge
trackUiConnection(UserInputService.JumpRequest:Connect(function(): ()
    lastJumpRequestAt = os.clock()
end))

state.onJumpRequest = function(callback: () -> ()): RBXScriptConnection
    return UserInputService.JumpRequest:Connect(function(): ()
        if state.keyCaptureCallback
            or state.waitingForKey
            or UserInputService:GetFocusedTextBox() then
            return
        end
        callback()
    end)
end

state.isJumpHeld = function(): boolean
    if UserInputService:GetFocusedTextBox() then
        return false
    end
    if UserInputService.KeyboardEnabled
        and UserInputService:IsKeyDown(Enum.KeyCode.Space) then
        return true
    end
    if UserInputService.GamepadEnabled
        and UserInputService:IsKeyDown(Enum.KeyCode.ButtonA) then
        return true
    end
    local _, humanoid: Humanoid? = getCharacterParts()
    if humanoid and humanoid.Jump then
        return true
    end

    return os.clock() - lastJumpRequestAt < 0.2
end

state.getAimRay = function(): Ray?
    local camera: Camera? = workspace.CurrentCamera
    if not camera then
        return nil
    end
    local pointer: Vector2
    if UserInputService.MouseEnabled then
        pointer = UserInputService:GetMouseLocation()
    else
        pointer = camera.ViewportSize / 2
    end
    return camera:ViewportPointToRay(pointer.X, pointer.Y)
end
end

return nil
end
