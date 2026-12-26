-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Menu key, key capture and viewport changes.

return function(deps: any): any
local ScreenGui: any = deps.ScreenGui
local UserInputService: any = deps.UserInputService
local configData: any = deps.configData
local notify: any = deps.notify
local queueConfigSave: any = deps.queueConfigSave
local setKeySlotCapture: any = deps.setKeySlotCapture
local state: any = deps.state
local trackUiConnection: any = deps.trackUiConnection

do
local function initializeWindowInput(): ()

local function reflowForViewport(force: boolean?): ()
    task.defer(function(): ()
        if not ScreenGui.Parent then
            return
        end
        if not state.refreshLayout(force) then return end
        if state.floatingUi and state.floatingUi.reclamp then
            state.floatingUi.reclamp()
        end
    end)
end

local viewportConnection: RBXScriptConnection? = nil
local function bindViewport(): ()
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end
    local camera: Camera? = workspace.CurrentCamera
    if not camera then
        return
    end
    viewportConnection = trackUiConnection(
        camera:GetPropertyChangedSignal("ViewportSize"):Connect(function(): ()
            reflowForViewport(false)
        end)
    )
end

bindViewport()

trackUiConnection(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(
    function(): ()
        bindViewport()
        reflowForViewport(true)
    end
))

state.globalInputBeganConnection = UserInputService.InputBegan:Connect(function(input)
    if state.keyCaptureCallback then
        if input.UserInputType == Enum.UserInputType.Keyboard
            and input.KeyCode ~= Enum.KeyCode.Unknown then
            if input.KeyCode == Enum.KeyCode.Escape then
                if state.keyCaptureCancel then
                    state.keyCaptureCancel()
                end
                return
            end
            local callback = state.keyCaptureCallback
            callback(input.KeyCode)
            task.defer(function(): ()
                if state.keyCaptureCallback == callback then
                    state.keyCaptureCallback = nil
                end
            end)
        end
        return
    end

    if state.waitingForKey then
        if input.UserInputType == Enum.UserInputType.Keyboard
            and input.KeyCode ~= Enum.KeyCode.Unknown then
            if input.KeyCode == Enum.KeyCode.Escape then
                state.waitingForKey = false
                if state.keybindButton then
                    state.keybindButton.Text = state.keyDisplayName(state.toggleKey.Name)
                    setKeySlotCapture(state.keybindButton, false)
                end
                return
            end
            state.toggleKey = input.KeyCode
            if state.keybindButton then
                state.keybindButton.Text = state.keyDisplayName(input.KeyCode.Name)
                setKeySlotCapture(state.keybindButton, false)
            end
            configData.ui.toggleKey = input.KeyCode.Name
            queueConfigSave()
            notify("Menu key: " .. input.KeyCode.Name)
            task.defer(function(): ()
                state.waitingForKey = false
            end)
        end
        return
    end

    if UserInputService:GetFocusedTextBox() then
        return
    end

    if input.UserInputType == Enum.UserInputType.Keyboard
        and input.KeyCode == state.toggleKey then
        state.openMenuSurface()
    end
end)
end
initializeWindowInput()

task.defer(function(): ()
    state.refreshLayout(true)
end)
end

return nil
end
