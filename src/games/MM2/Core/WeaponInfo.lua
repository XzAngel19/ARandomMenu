-- Who holds which weapon, who is alive, and what stands between two points.
-- Built by base.lua.
local Module = {
    Name = "WeaponInfo",
    Initialized = false,
}

local function buildPart(): any
-- Match the recovered client's cursor filters, not an assertion about server rules.
-- Returns (clear, blocker). `blocker` describes the part that stopped the ray
-- (or the last transparent part that was skipped) so the caller can record what
-- the server disagreed about instead of guessing.
local function isWeaponPathClear(origin: Vector3, endpoint: Vector3, target: Model?, strict: boolean?, options: {ignoreTarget: boolean?, requireTarget: boolean?}?): (boolean, any?)
    local direction: Vector3 = endpoint - origin
    if direction.Magnitude < 0.05 then return true, nil end
    local excluded: {Instance} = {}
    if LocalPlayer.Character then table.insert(excluded, LocalPlayer.Character) end
    -- Projectile endpoints are future poses: the target's present body must
    -- not hide a wall farther along the predicted segment. Hitscan is unchanged.
    if options and options.ignoreTarget and target then table.insert(excluded, target) end
    for _, object: Instance in ipairs(CollectionService:GetTagged("WeaponPassthrough")) do
        table.insert(excluded, object)
    end
    local params: RaycastParams = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.IgnoreWater = true
    for _ = 1, 32 do
        params.FilterDescendantsInstances = excluded
        local hit: RaycastResult? = workspace:Raycast(origin, direction, params)
        if not hit then return not (options and options.requireTarget == true), nil end
        if target and hit.Instance:IsDescendantOf(target) then return true, nil end
        -- The gun uses the game's rule verbatim: every fully transparent part
        -- is skipped. With strict (knife, and the second gun pass) only
        -- transparent parts that cannot collide are skipped; an invisible
        -- solid barrier stops the ray.
        local part: Instance = hit.Instance
        local info: any = {
            name = nil,
            className = nil,
            transparency = nil,
            canCollide = nil,
            distance = nil,
            skipped = false,
        }
        pcall(function(): ()
            info.name = string.sub(part:GetFullName(), 1, 160)
            info.className = part.ClassName
            local hitPosition: any = (hit :: any).Position
            if hitPosition then
                info.distance = (hitPosition - origin).Magnitude
            end
        end)
        if part:IsA("BasePart") then
            info.transparency = part.Transparency
            info.canCollide = part.CanCollide
        end
        if part:IsA("BasePart") and part.Transparency == 1
            and (not strict or part.CanCollide == false) then
            info.skipped = true
            table.insert(excluded, part)
        else
            return false, info
        end
    end
    return false, { name = "raycast budget", skipped = false } -- conservative
end

-- What the ray meets when nothing is skipped. Recorded on every allowed
-- shot, not only on refusals: five shots of the v61 session passed every check
-- and still stopped 24-56 studs short of the aim, and without this there is no
-- way to tell whether transparent geometry was in the way.
local function describeRayHit(origin: Vector3, endpoint: Vector3, target: Model?): any
    local direction: Vector3 = endpoint - origin
    if direction.Magnitude < 0.05 then
        return nil
    end
    local excluded: {Instance} = {}
    if LocalPlayer.Character then
        table.insert(excluded, LocalPlayer.Character)
    end
    for _, object: Instance in ipairs(CollectionService:GetTagged("WeaponPassthrough")) do
        table.insert(excluded, object)
    end
    local params: RaycastParams = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.IgnoreWater = true
    params.FilterDescendantsInstances = excluded
    local hit: RaycastResult? = workspace:Raycast(origin, direction, params)
    if not hit then
        return nil
    end
    local part: Instance = hit.Instance
    local info: any = {
        onTarget = target ~= nil and part:IsDescendantOf(target),
    }
    pcall(function(): ()
        info.name = string.sub(part:GetFullName(), 1, 160)
        info.className = part.ClassName
        local position: any = (hit :: any).Position
        if position then
            info.distance = (position - origin).Magnitude
        end
    end)
    if part:IsA("BasePart") then
        info.transparency = part.Transparency
        info.canCollide = part.CanCollide
    end
    return info
end

local function getWeaponFromContainer(
    container: Instance?,
    weaponName: string,
    weaponTag: string
): Tool?
    if not container then
        return nil
    end

    for _, child: Instance in ipairs(container:GetChildren()) do
        if child:IsA("Tool") then
            if CollectionService:HasTag(child, weaponTag) then
                return child
            end

            if weaponName == "Gun" then
                if child.Name == "Gun" then
                    return child
                end
                if child.Name ~= "FakeGun" then
                    local shootRemote: Instance? = child:FindFirstChild("Shoot")
                    if shootRemote and shootRemote:IsA("RemoteEvent") then
                        return child
                    end
                end
            elseif weaponName == "Knife" then
                if child.Name == "Knife" then
                    return child
                end
                local slashRemote: Instance? = child:FindFirstChild("Slash")
                local stabRemote: Instance? = child:FindFirstChild("Stab")
                if (slashRemote and slashRemote:IsA("RemoteEvent"))
                    or (stabRemote and stabRemote:IsA("RemoteEvent")) then
                    return child
                end
                local events: Instance? = child:FindFirstChild("Events")
                local knifeThrown: Instance? = events
                    and events:FindFirstChild("KnifeThrown")
                local knifeStabbed: Instance? = events
                    and events:FindFirstChild("KnifeStabbed")
                if knifeThrown and knifeThrown:IsA("RemoteEvent")
                    and knifeStabbed and knifeStabbed:IsA("RemoteEvent") then
                    return child
                end
            end
        end
    end
    return nil
end

local function getPlayerWeapon(
    player: Player,
    weaponName: string,
    equippedOnly: boolean?
): Tool?
    local tag: string = "Weapon_" .. weaponName
    local equipped: Tool? = getWeaponFromContainer(player.Character, weaponName, tag)
    if equipped or equippedOnly then
        return equipped
    end
    return getWeaponFromContainer(
        player:FindFirstChildOfClass("Backpack"),
        weaponName,
        tag
    )
end

-- v158: `Health > 0` alone called a corpse alive. MM2 keeps the body around
-- after the kill (only the server stops treating it as a player), and the
-- client can read Health > 0 while the Humanoid is already Dead/Physics. Every
-- targeting module asked this function, so the knife kept predicting the
-- ragdoll on the floor as if it were going to run. Health is still the first
-- gate; the humanoid state and the Dead attribute catch the rag.
local function isPlayerAlive(player: Player): boolean
    local character: Model? = player.Character
    if not character then
        return false
    end
    local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
        :: Humanoid?
    if not humanoid or humanoid.Health <= 0 then
        return false
    end
    local okDeadAttribute: boolean, deadAttribute: any =
        pcall(function(): any
            return character:GetAttribute("Dead")
        end)
    if okDeadAttribute and deadAttribute == true then
        return false
    end
    local okState: boolean, currentState: any = pcall(function(): any
        return humanoid:GetState()
    end)
    if okState and currentState ~= nil then
        -- Looked up inside a pcall: some harness Enum tables do not name these
        -- states, and a missing member must not turn into a false corpse.
        local deadState: any = nil
        local physicsState: any = nil
        pcall(function(): ()
            deadState = Enum.HumanoidStateType.Dead
            physicsState = Enum.HumanoidStateType.Physics
        end)
        if currentState == deadState or currentState == physicsState then
            return false
        end
    end
    return true
end

-- Calls `onTool` the moment a tool with one of these names reaches the player's
-- own character or Backpack, also after a respawn. Returns the function that
-- stops it. Shared by AutoShoot and AutoWin.
local function watchOwnTools(names: {string}, onTool: () -> ()): () -> ()
    local connections: {RBXScriptConnection} = {}
    local function watchContainer(container: Instance?): ()
        if not container
            or (type((container :: any).ChildAdded) ~= "table"
                and typeof((container :: any).ChildAdded) ~= "RBXScriptSignal") then
            return
        end
        pcall(function(): ()
            table.insert(connections, (container :: any).ChildAdded:Connect(function(child: Instance): ()
                if child and table.find(names, child.Name) then
                    onTool()
                end
            end))
        end)
    end
    if LocalPlayer then
        watchContainer(LocalPlayer.Character)
        watchContainer(LocalPlayer:FindFirstChildOfClass("Backpack"))
        pcall(function(): ()
            if LocalPlayer.CharacterAdded then
                table.insert(connections, LocalPlayer.CharacterAdded:Connect(function(newChar: Model): ()
                    watchContainer(newChar)
                    watchContainer(LocalPlayer:FindFirstChildOfClass("Backpack"))
                end))
            end
            if LocalPlayer.ChildAdded then
                table.insert(connections, LocalPlayer.ChildAdded:Connect(function(child: Instance): ()
                    if child and child:IsA("Backpack") then
                        watchContainer(child)
                    end
                end))
            end
        end)
    end
    return function(): ()
        for _, connection: RBXScriptConnection in ipairs(connections) do
            pcall(function(): ()
                connection:Disconnect()
            end)
        end
        table.clear(connections)
    end
end

return {
    isWeaponPathClear = isWeaponPathClear,
    describeRayHit = describeRayHit,
    getPlayerWeapon = getPlayerWeapon,
    isPlayerAlive = isPlayerAlive,
    watchOwnTools = watchOwnTools,
}
end

function Module.init(_runtime: any): any
    state.mm2Parts = state.mm2Parts or {}
    state.mm2Parts.WeaponInfo = buildPart
    Module.Initialized = true
    return Module
end

function Module.destroy(): ()
    if state.mm2Parts then
        state.mm2Parts.WeaponInfo = nil
    end
    Module.Initialized = false
end

return Module
