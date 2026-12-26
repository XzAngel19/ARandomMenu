-- Shared math, network latency and the gun's origin.
-- Built by base.lua.
local Module = {
    Name = "AimMath",
    Initialized = false,
}

local function buildPart(deps: any): any
local mm2Settings: any = deps.mm2Settings

-- Pure prediction helpers: shared by Shoot/Knife and exercised without Roblox.
local predictionMath = {}
function predictionMath.finite(value: any): boolean
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function predictionMath.interceptTime(offset: Vector3, velocity: Vector3, speed: number): number?
    if not predictionMath.finite(speed) or speed <= 1 then return nil end
    local a: number = velocity:Dot(velocity) - speed * speed
    local b: number = 2 * offset:Dot(velocity)
    local c: number = offset:Dot(offset)
    if not predictionMath.finite(a) or not predictionMath.finite(b)
        or not predictionMath.finite(c) then return nil end
    if c < 1e-8 then return 0 end
    local time: number? = nil
    if math.abs(a) < 1e-6 then
        if b < -1e-6 then time = -c / b end
    else
        local discriminant: number = b * b - 4 * a * c
        if discriminant >= 0 then
            local root: number = math.sqrt(discriminant)
            local first: number = (-b - root) / (2 * a)
            local second: number = (-b + root) / (2 * a)
            if first >= 0 then time = first end
            if second >= 0 and (not time or second < time) then time = second end
        end
    end
    -- A long/unsolvable trajectory is not a reliable shot; do not clamp it
    -- into a fictitious intercept. Covers the configured 400-stud knife range.
    return time and predictionMath.finite(time) and time <= 5 and time or nil
end

local lastLatencyReadAt: number = -math.huge

-- v190: `Stats.Network.ServerStatsItem["Data Ping"]:GetValue()` is a
-- Plugin-security method. Delta (and any executor that runs without the
-- Plugin capability) answers it with "The current thread cannot call
-- 'GetValue' (lacking capability Plugin)". The call ran on threads the game
-- owns -- the 1 Hz overlay sample and, worse, the namecall hook that sits
-- between the player's mouse click and the gun's native FireServer -- so the
-- console filled with that error in a loop and the native shot died inside
-- the hook. The read is gone: latency comes from `Player:GetNetworkPing`,
-- every read stays inside pcall, and Prediction falls back to the echo it
-- measures itself (`core.getEstimatedLatency` + acceptance prior).
-- Reading Data Ping from older sessions is history, not a live source:
-- GetNetworkPing read 314/342 ms on shots whose echo came back in 152/164 ms,
-- so over-leading stays the failure mode the median and the lead correction
-- are there to bound.
local function readLatencyReadings(): (number?, number?)
    local engine: number? = nil
    pcall(function(): ()
        local direct: any = (LocalPlayer :: any).GetNetworkPing
        if type(direct) ~= "function" then return end
        local okDirect: boolean, seconds: any = pcall(direct, LocalPlayer)
        if okDirect and predictionMath.finite(seconds)
            and (seconds :: number) > 0.001 and (seconds :: number) <= 2 then
            engine = seconds :: number
        end
    end)
    -- Second slot kept so the predictor's "prefer the calibration source"
    -- branch still has a shape to fall back from; nothing restricts-free
    -- exposes Data Ping, so it is always nil today.
    return engine, nil
end

local function getEstimatedLatency(): number
    local now: number = os.clock()
    if now - lastLatencyReadAt < 0.1 then
        return math.clamp(mm2Settings.predictionRtt, 0.02, 0.6)
    end
    local elapsed: number = now - lastLatencyReadAt
    lastLatencyReadAt = now
    local measuredRtt: number = mm2Settings.predictionRtt
    pcall(function(): ()
        local engine: number?, data: number? = readLatencyReadings()
        local lower: number? = nil
        if engine and data then
            lower = math.min(engine, data)
        else
            lower = engine or data
        end
        if lower then
            measuredRtt = lower
        end
    end)
    -- Time-based smoothing: sampling frequency must not change the RTT.
    -- The upper bound covers the 400-500 ms sessions in TestingStuff; the
    -- old 0.3 cap silently under-led every high-ping shot by 200+ ms.
    local alpha: number = 1 - math.exp(-math.min(elapsed, 1) / 0.5)
    mm2Settings.predictionRtt += (measuredRtt - mm2Settings.predictionRtt) * alpha

    return math.clamp(
        mm2Settings.predictionRtt,
        0.02,
        0.6
    )
end

local function getGunOriginCFrame(character: Model, gun: Tool?): CFrame?
    local root: BasePart? = character:FindFirstChild("HumanoidRootPart") :: BasePart?
    local attachment: Attachment? = root
        and root:FindFirstChild("GunRaycastAttachment")
        :: Attachment?
    if attachment and attachment:IsA("Attachment") then
        return attachment.WorldCFrame
    end

    if gun then
        for _, partName: string in ipairs({"Muzzle", "Handle"}) do
            local part: Instance? = gun:FindFirstChild(partName)
            if part and part:IsA("BasePart") then
                return part.CFrame
            end
        end
    end
    for _, partName: string in ipairs({"RightHand", "Right Arm", "Head"}) do
        local part: Instance? = character:FindFirstChild(partName)
        if part and part:IsA("BasePart") then
            return part.CFrame
        end
    end
    local camera: Camera? = workspace.CurrentCamera
    if camera and root then
        return CFrame.new(root.Position + Vector3.new(0, 1.5, 0))
            * (camera.CFrame - camera.CFrame.Position)
    end
    return root and root.CFrame or nil
end

return {
    predictionMath = predictionMath,
    readLatencyReadings = readLatencyReadings,
    getEstimatedLatency = getEstimatedLatency,
    getGunOriginCFrame = getGunOriginCFrame,
}
end

function Module.init(_runtime: any): any
    state.mm2Parts = state.mm2Parts or {}
    state.mm2Parts.AimMath = buildPart
    Module.Initialized = true
    return Module
end

function Module.destroy(): ()
    if state.mm2Parts then
        state.mm2Parts.AimMath = nil
    end
    Module.Initialized = false
end

return Module
