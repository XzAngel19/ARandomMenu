-- The optional shot and knife recorder: it asks first, and writes only after a yes.
-- Built by base.lua.
local Module = {
    Name = "Calibration",
    Initialized = false,
}

local function buildPart(deps: any): any
local mm2Settings: any = deps.mm2Settings
local isProtectedTarget: any = deps.isProtectedTarget
local getPlayerWeapon: any = deps.getPlayerWeapon
local isPlayerAlive: any = deps.isPlayerAlive
local getPlayerRole: any = deps.getPlayerRole
local findMurderer: any = deps.findMurderer
local predictionMath: any = deps.predictionMath
local readLatencyReadings: any = deps.readLatencyReadings

local host: any = getfenv()
local trajectoryLogPrefix: string = "[" .. tostring(host.PRODUCT.logPrefix)
    .. ":MM2:Trajectory]"

local function createTrajectoryCalibration(): any
    type TrajectoryPoint = {
        dt: number,
        serverTime: number,
        pingMs: number,
        position: {number},
        velocity: {number},
        moveDirection: {number},
        humanoidState: string,
        grounded: boolean,
        jumping: boolean,
    }
    -- The movement window that ended at the shot. `dt` is negative (seconds
    -- before the shot), unlike TrajectoryPoint's non-negative `dt`, so an
    -- alternative predictor can be replayed from the same inputs offline.
    type HistoryPoint = {
        dt: number,
        position: {number},
        velocity: {number},
        humanoidState: string,
        grounded: boolean,
        -- The replicated control input. It leads the velocity on a turn, so
        -- recording it lets an offline replay test an input-based turn instead
        -- of needing another session.
        moveDirection: {number}?,
        -- Offset from the root to the part the aim fell on. The v64 misses
        -- passed 0.2-0.3 studs below the root, which is under the torso: a
        -- replay needs this to test aiming at the torso instead of the root.
        aimOffset: {number}?,
    }
    type RunningStats = {
        count: number,
        mean: number,
        m2: number,
        minimum: number,
        maximum: number,
    }
    type PendingGun = {
        shotId: string?,
        source: string?,
        attemptCounted: boolean?,
        tool: Tool,
        activatedAt: number,
        origin: Vector3?,
        requestedAim: Vector3?,
        pingMs: number,
        targetUserId: number?,
        targetName: string?,
        targetTrajectory: {TrajectoryPoint},
        targetHistory: {HistoryPoint},
        lastTrajectorySampleAt: number,
        confirmedAt: number?,
        latencyMs: number?,
        confirmedEndpoint: Vector3?,
        confirmedHitTarget: boolean?,
        missReason: string?,
        -- Everything below exists so a saved session can answer "did the shot
        -- land, where, and when" without a second session: the server-clock
        -- round trip, the part that was actually hit and its size, and the
        -- target's health before and after.
        serverActivatedAt: number?,
        serverConfirmedAt: number?,
        shotMode: string?,
        silentSpawn: string?,
        confirmedServerOrigin: Vector3?,
        confirmedHitPart: string?,
        confirmedHitPartPosition: Vector3?,
        confirmedHitPartSize: Vector3?,
        rootAtConfirmation: {[string]: any}?,
        lastSeenPosition: Vector3?,
        targetHealthAtAim: number?,
        targetHealthAtConfirmation: number?,
        targetHealthAfter: number?,
        targetHealthLatest: number?,
        targetHealthDropAt: number?,
        targetHealthDropServerTime: number?,
        targetDiedAt: number?,
        targetDiedServerTime: number?,
        healthConnection: RBXScriptConnection?,
        samplingStoppedAt: number?,
        samplingStoppedReason: string?,
        trajectoryCapped: boolean?,
        rttEngineAtConfirmation: number?,
        rttDataAtConfirmation: number?,
    }
    type PendingKnife = {
        shotId: string?,
        attemptCounted: boolean?,
        tool: Tool,
        activatedAt: number,
        origin: Vector3?,
        requestedAim: Vector3?,
        -- v179: the predicted ROOT (no torso offset) and the velocity the
        -- predictor used, so the closest blade pass can be scored as a lead
        -- error instead of a raw distance.
        requestedRoot: Vector3?,
        aimVelocity: Vector3?,
        aimLeadSeconds: number?,
        pingMs: number,
        targetUserId: number?,
        targetName: string?,
        targetTrajectory: {TrajectoryPoint},
        targetHistory: {HistoryPoint},
        lastTrajectorySampleAt: number,
        serverActivatedAt: number?,
        samplingStoppedAt: number?,
        samplingStoppedReason: string?,
        trajectoryCapped: boolean?,
        lastSeenPosition: Vector3?,
        targetHealthAtAim: number?,
        targetHealthAfter: number?,
        targetHealthLatest: number?,
        healthConnection: RBXScriptConnection?,
    }
    type KnifeTrack = {
        shotId: string?,
        attemptCounted: boolean?,
        startedAt: number,
        previousAt: number?,
        previousPosition: Vector3?,
        speeds: {number},
        rawSpeed: number?,
        spawnDelayMs: number,
        pingMs: number,
        targetUserId: number?,
        targetName: string?,
        requestedAim: Vector3?,
        requestedRoot: Vector3?,
        aimVelocity: Vector3?,
        aimLeadSeconds: number?,
        activatedAt: number?,
        -- Captured at the closest pass: where the body really was and which
        -- way it was moving. That pair is what turns a miss distance into a
        -- signed lead error.
        approachRoot: Vector3?,
        approachVelocity: Vector3?,
        approachAt: number?,
        targetTrajectory: {TrajectoryPoint},
        targetHistory: {HistoryPoint},
        lastTrajectorySampleAt: number,
        destroyConnection: RBXScriptConnection?,
        -- v139.2: how close the blade actually passed to the target. Until
        -- now the knife only reported "a projectile with a valid speed was
        -- observed", so an auto throw that landed 6 studs behind was
        -- indistinguishable from one through the chest.
        closestApproach: number?,
        closestApproachAt: number?,
        bodyRadius: number?,
    }
    type CalibrationEvent = {
        shotId: string?,
        settings: any?,
        phase: string?,
        sessionId: string?,
        buildStamp: string?,
        kind: string,
        serverTime: number,
        pingMs: number,
        latencyMs: number?,
        distance: number?,
        speed: number?,
        rawSpeed: number?,
        samples: number?,
        reason: string?,
        targetUserId: number?,
        targetName: string?,
        targetState: string?,
        targetJumped: boolean?,
        targetTrajectory: {TrajectoryPoint}?,
        targetHistory: {HistoryPoint}?,
        observedDisplacement: {number}?,
        constantVelocityResidual: {number}?,
        horizontalLeadSeconds: number?,
        verticalLeadSeconds: number?,
        endpoint: {number}?,
        origin: {number}?,
        observedTargetPosition: {number}?,
        endpointToObservedTarget: number?,
        shotRange: number?,
        hitPartPath: string?,
        evidence: string?,
        targetPositionScope: string?,
        hitTarget: boolean?,
        pingBucket: string?,
        bestMotionModel: string?,
        motionModelErrors: {[string]: number}?,
        evaluationSeconds: number?,
        blockedName: string?,
        blockedTransparency: number?,
        blockedCanCollide: boolean?,
        blockedSkipped: boolean?,
        blockedDistance: number?,
        rttEngine: number?,
        rttData: number?,
        occluder: any?,
    }
    type Estimates = {
        gunAcceptanceMs: number?,
        knifeSpeed: number?,
        confirmedShots: number,
        confirmedThrows: number,
        liveGunAcceptanceMs: number?,
        liveGunSamples: number,
        maxStabDistance: number?,
        knifeSpawnDelayMs: number?,
        confirmedSpawnDelays: number,
        -- Direct endpoint error of our own predicted point, in studs,
        -- measured against where the target really was at the scoring
        -- instant. This is the number the accuracy question needs; it
        -- used to require an offline replay of aim + trajectory.
        predictionErrorSamples: number,
        predictionErrorMedianStuds: number?,
        predictionErrorMeanStuds: number?,
    }
    type Controller = {
        prepare: (self: Controller) -> (),
        start: (self: Controller) -> (),
        save: (self: Controller, reason: string?) -> boolean,
        reset: (self: Controller) -> (),
        destroy: (self: Controller) -> (),
        status: (self: Controller) -> string,
        getEstimates: (self: Controller) -> Estimates,
        noteAuthoredShot: (self: Controller, info: any) -> (),
        noteTracerData: (self: Controller, info: any) -> (),
        -- v180: nothing is written to the executor workspace until the player
        -- answers the calibration prompt with Yes.
        getConsent: (self: Controller) -> boolean?,
        setConsent: (self: Controller, value: boolean?) -> boolean,
    }

    local OUTPUT_ROOT: string = host.PRODUCT.storageFolder
    local OUTPUT_FOLDER: string = OUTPUT_ROOT .. "/Telemetry"
    local OUTPUT_PATH: string = OUTPUT_FOLDER
        .. "/MM2_Trajectory_Calibration.json"
    local MAX_EVENTS: number = 2400
    local MAX_PENDING_AGE: number = 2.5
    -- 30 Hz could not resolve a 0.02 s horizon, and the offline question is
    -- exactly how the target moved in the last tens of milliseconds.
    local TRAJECTORY_SAMPLE_HZ: number = 60
    -- 2.5 s of pending life at 60 Hz needs 150; the margin covers a slow
    -- frame without silently truncating the tail.
    local MAX_TRAJECTORY_POINTS: number = 200
    local environment: {[string]: any} = getfenv() :: any
    local playerMouse: Mouse = LocalPlayer:GetMouse()
    local runtime: any = {
        active = false,
        observationGeneration = 0,
        snapshotInProgress = false,
        resaveRequested = false,
        lastSnapshotBytes = nil :: string?,
        recoverySequence = 0,
        historyLoaded = false,
        dirty = false,
        revision = 0,
        saveScheduled = false,
        startedAt = os.clock(),
        startedAtUnix = os.time(),
        sessionId = HttpService:GenerateGUID(false),
        buildStamp = tostring(host.SOURCE_STAMP or "unknown"),
        shotSequence = 0,
        historyBackup = nil :: string?,
        pendingHistoryBackup = nil :: string?,
        historyExpectedAbsent = false,
        persistenceBlocked = false,
        rawKnifeActivations = 0,
        unmatchedGunSignals = 0,
        sessionStabAttempts = 0,
        sessionGunAttempts = 0,
        sessionGunConfirmed = 0,
        sessionGunHitTarget = 0,
        sessionGunKills = 0,
        sessionGunMisses = 0,
        missReasons = {} :: {[string]: number},
        sessionKnifeAttempts = 0,
        sessionKnifeConfirmed = 0,
        sessionKnifeObserved = 0,
        pendingGuns = {} :: {PendingGun},
        lastBlockedAt = 0,
        -- Learned lead buckets read from the previous session, applied as soon
        -- as the predictor exists (load order between base.lua and Prediction
        -- is not fixed).
        leadSeeds = nil :: any,
        leadSeedsApplied = false,
        evictedEvents = 0, -- no event is deliberately evicted
        archivedEvents = 0,
        archiveFiles = {},
        archiveSequence = 0,
        archiveInProgress = false,
        pendingKnives = {} :: {PendingKnife},
        tracks = {} :: {[Instance]: KnifeTrack},
        observedTools = setmetatable({}, {__mode = "k"}) :: {[Tool]: boolean},
        connections = {} :: {RBXScriptConnection},
        events = {} :: {CalibrationEvent},
        freshGunLatency = {} :: {{at: number, ms: number}},
        gunAcceptance = nil :: RunningStats?,
        knifeSpeed = nil :: RunningStats?,
        knifeSpawnDelay = nil :: RunningStats?,
        motionBuckets = {} :: {[string]: any},
        trajectorySampler = nil :: any,
    }
    local controller: Controller
    local saveSnapshot: (reason: string) -> boolean
    local archiveEvents: () -> boolean
    local compactPending: (queue: {any}, now: number) -> ()
    local finalizeGunCapture: (pending: PendingGun) -> ()

    -- v180: the measured acceptance stays a reported statistic
    -- (`aggregate.gunAcceptanceMs`, `estimator.gunAcceptanceMs`) but it is no
    -- longer pushed into the predictor. With the pre-v179 prediction restored,
    -- the horizon is the ping until a live echo exists, exactly as before.

    local function nextShotId(): string
        runtime.shotSequence += 1
        return runtime.sessionId .. ":" .. tostring(runtime.shotSequence)
    end
    local function emitShot(eventType: string, info: any): ()
        info.sessionId = runtime.sessionId
        info.buildStamp = runtime.buildStamp
        if type(state.emitGameBridgeEvent) == "function" then
            state.emitGameBridgeEvent(eventType, info)
        end
    end

    local function newStats(): RunningStats
        return {
            count = 0,
            mean = 0,
            m2 = 0,
            minimum = math.huge,
            maximum = -math.huge,
        }
    end

    runtime.gunAcceptance = newStats()
    runtime.knifeSpeed = newStats()
    runtime.knifeSpawnDelay = newStats()

    local function finite(value: number): boolean
        return value == value and value > -math.huge and value < math.huge
    end

    local function applyStatsPayload(
        stats: RunningStats,
        payload: {[string]: number}
    ): ()
        stats.count = tonumber(payload.count) or 0
        stats.mean = tonumber(payload.mean) or 0
        stats.m2 = tonumber(payload.m2) or 0
        stats.minimum = stats.count > 0
            and (tonumber(payload.minimum) or 0)
            or math.huge
        stats.maximum = stats.count > 0
            and (tonumber(payload.maximum) or 0)
            or -math.huge
    end

    local function restoreMotionBucket(bucket: any): any
        local count: number = tonumber(bucket.count) or 0
        local residual: any = bucket.meanConstantVelocityResidual or {}
        local errors: any = bucket.meanModelError or {}
        return {
            count = count,
            durationSum = bucket.durationSum or (bucket.meanDurationSeconds or 0) * count,
            horizontalLeadCount = bucket.horizontalLeadCount or (bucket.meanHorizontalLeadSeconds and count or 0),
            horizontalLeadSum = bucket.horizontalLeadSum or (bucket.meanHorizontalLeadSeconds or 0) * count,
            verticalLeadCount = bucket.verticalLeadCount or (bucket.meanVerticalLeadSeconds and count or 0),
            verticalLeadSum = bucket.verticalLeadSum or (bucket.meanVerticalLeadSeconds or 0) * count,
            residualXSum = bucket.residualXSum or (residual[1] or 0) * count,
            residualYSum = bucket.residualYSum or (residual[2] or 0) * count,
            residualZSum = bucket.residualZSum or (residual[3] or 0) * count,
            constantVelocityErrorSum = bucket.constantVelocityErrorSum or (errors.constantVelocity or 0) * count,
            observedAccelerationErrorSum = bucket.observedAccelerationErrorSum or (errors.observedAcceleration or 0) * count,
            airborneBallisticErrorSum = bucket.airborneBallisticErrorSum or (errors.airborneBallistic or 0) * count,
        }
    end

    -- Push the buckets measured in earlier sessions into the predictor. Safe to
    -- call before the predictor exists: it simply reports "not applied yet".
    local function applyLearnedSeeds(): boolean
        if runtime.leadSeedsApplied then
            return true
        end
        local seeds: any = runtime.leadSeeds
        if type(seeds) ~= "table" then
            return false
        end
        local prediction: any = state.mm2Prediction
        if not prediction or type(prediction.seedLeadError) ~= "function" then
            return false
        end
        for mode: string, entry: any in pairs(seeds) do
            if type(entry) == "table" and predictionMath.finite(entry.median) then
                pcall(prediction.seedLeadError, mode, entry.median, entry.samples)
            end
        end
        runtime.leadSeedsApplied = true
        return true
    end

    local function loadSavedHistory(): ()
        if type(environment.readfile) ~= "function" then
            runtime.persistenceBlocked = true
            return
        end
        local okRead: boolean, raw: any = pcall(environment.readfile, OUTPUT_PATH)
        if not okRead or type(raw) ~= "string" then
            local okExists, exists = pcall(function() return environment.isfile(OUTPUT_PATH) end)
            runtime.persistenceBlocked = not (okExists and exists == false)
            runtime.historyExpectedAbsent = not runtime.persistenceBlocked
            return
        end
        -- Importing the old data is read-only. Even an empty existing file is
        -- protected: the first authorised save verifies and backs up its bytes.
        runtime.pendingHistoryBackup = raw
        if #raw == 0 then return end
        local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
        if not ok or type(decoded) ~= "table" then return end
        -- Only plausible statistical estimates are portable. Counts such as
        -- 10^57, old events and old motion buckets never become session data.
        local aggregate: any = type(decoded.aggregate) == "table" and decoded.aggregate or {}
        local function importStats(stats: RunningStats, payload: any, low: number, high: number): ()
            if type(payload) ~= "table" then return end
            for _, key in ipairs({"count", "mean", "m2", "minimum", "maximum"}) do
                if not predictionMath.finite(payload[key]) then return end
            end
            if payload.count < 1 or payload.count > 1000000 or payload.count % 1 ~= 0
                or payload.m2 < 0 or payload.m2 > payload.count * (high - low) ^ 2
                or payload.minimum < low or payload.maximum > high
                or payload.mean < payload.minimum or payload.mean > payload.maximum then return end
            applyStatsPayload(stats, payload)
        end
        importStats(runtime.gunAcceptance, aggregate.gunAcceptanceMs, 0, 2500)
        importStats(runtime.knifeSpeed, aggregate.knifeSpeedStudsPerSecond, 24, 300)
        importStats(runtime.knifeSpawnDelay, aggregate.knifeSpawnDelayMs, 0, 5000)
        -- What the predictor already learned (lead error per aim mode) has to
        -- survive too: without this every session restarted at zero correction
        -- and no number of matches could ever converge.
        local learned: any = type(decoded.predictor) == "table" and decoded.predictor or {}
        local learnedBuckets: any = type(learned.leadErrors) == "table" and learned.leadErrors or nil
        if learnedBuckets then
            runtime.leadSeeds = learnedBuckets
            runtime.leadSeedsApplied = false
            applyLearnedSeeds()
        end
        -- The imported history is a measurement too; the live samples that
        -- follow refine it.
    end

    local function vectorArray(value: Vector3): {number}
        return {value.X, value.Y, value.Z}
    end

    local function pingBucketKey(pingMs: number): string
        if pingMs > 250 then
            return "250+"
        end
        local lower: number = math.clamp(math.floor(pingMs / 5) * 5, 0, 245)
        return string.format("%03d-%03d", lower, lower + 5)
    end

    local function getTargetRoot(player: Player?): BasePart?
        return player
            and player.Character
            and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
    end

    local function getTargetHumanoid(player: Player?): Humanoid?
        return player
            and player.Character
            and player.Character:FindFirstChildOfClass("Humanoid") :: Humanoid?
    end

    local function captureTrajectoryPoint(
        player: Player,
        activatedAt: number,
        pingMs: number
    ): TrajectoryPoint?
        local root: BasePart? = getTargetRoot(player)
        local humanoid: Humanoid? = getTargetHumanoid(player)
        if not root or not humanoid or humanoid.Health <= 0 then
            return nil
        end
        local stateName: string = humanoid:GetState().Name
        local grounded: boolean = humanoid.FloorMaterial ~= Enum.Material.Air
        local jumping: boolean = stateName == "Jumping"
            or stateName == "Freefall"
            or not grounded
        return {
            dt = os.clock() - activatedAt,
            serverTime = workspace:GetServerTimeNow(),
            pingMs = pingMs,
            position = vectorArray(root.Position),
            velocity = vectorArray(root.AssemblyLinearVelocity),
            moveDirection = vectorArray(humanoid.MoveDirection),
            humanoidState = stateName,
            grounded = grounded,
            jumping = jumping,
        }
    end

    -- Record client-visible health separately from ray/projectile evidence.
    -- A decrease may have another cause; a heal is not a damage event.
    local function watchPendingHealth(pending: any, target: Player?): ()
        pending.targetHealthAtAim = nil
        pending.targetHealthAfter = nil
        pending.targetHealthLatest = nil
        pending.targetHealthDropAt = nil
        pending.targetDiedAt = nil
        local character: Model? = target and target.Character
        local humanoid: Humanoid? = character
            and character:FindFirstChildOfClass("Humanoid")
        if not humanoid then
            return
        end
        pending.targetHealthAtAim = humanoid.Health
        pending.targetHealthLatest = humanoid.Health
        if pending.healthConnection then
            pending.healthConnection:Disconnect()
            pending.healthConnection = nil
        end
        pending.healthConnection = humanoid.HealthChanged:Connect(
            function(health: number): ()
                if not predictionMath.finite(health) then
                    return
                end
                local previous: number? = pending.targetHealthLatest
                pending.targetHealthLatest = health
                if previous ~= nil and health < previous
                    and (pending.targetHealthAfter == nil or health < pending.targetHealthAfter) then
                    pending.targetHealthAfter = health
                    if pending.targetHealthDropAt == nil then
                        pending.targetHealthDropAt = os.clock()
                        pending.targetHealthDropServerTime =
                            workspace:GetServerTimeNow()
                    end
                    if health <= 0 and pending.targetDiedAt == nil then
                        pending.targetDiedAt = os.clock()
                        pending.targetDiedServerTime =
                            workspace:GetServerTimeNow()
                    end
                end
            end
        )
    end

    local function findKnifeAnalysisTarget(aimPosition: Vector3?): Player?
        local selected: Player? = nil
        local selectedScore: number = math.huge
        for _, player: Player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer
                and isPlayerAlive(player)
                and getPlayerRole(player) ~= "Murderer"
                and not isProtectedTarget(player) then
                local root: BasePart? = getTargetRoot(player)
                if root then
                    local score: number = aimPosition
                            and (root.Position - aimPosition).Magnitude
                        or (root.Position - (LocalPlayer.Character
                                and LocalPlayer.Character:GetPivot().Position
                            or Vector3.zero)).Magnitude
                    if score < selectedScore then
                        selected = player
                        selectedScore = score
                    end
                end
            end
        end
        return selected
    end

    local function getRequestedAim(): Vector3?
        local aim: Vector3? = nil
        pcall(function(): ()
            aim = playerMouse.Hit.Position
        end)
        return aim
    end

    local function samplePendingTrajectories(): ()
        local now: number = os.clock()
        local function sampleQueue(queue: {any}): ()
            for _, pending: any in ipairs(queue) do
                if pending.targetUserId
                    and now - pending.lastTrajectorySampleAt
                        >= 1 / TRAJECTORY_SAMPLE_HZ then
                    local target: Player? = Players:GetPlayerByUserId(
                        pending.targetUserId
                    )
                    local point: TrajectoryPoint? = target
                        and captureTrajectoryPoint(
                            target,
                            pending.activatedAt,
                            pending.pingMs
                        )
                        or nil
                    if point then
                        if #pending.targetTrajectory < MAX_TRAJECTORY_POINTS then
                            table.insert(pending.targetTrajectory, point)
                        else
                            pending.trajectoryCapped = true
                        end
                    elseif pending.samplingStoppedAt == nil then
                        -- The only two ways this is nil: the character is gone
                        -- or the humanoid is dead. Either way it is the reason
                        -- a saved trajectory ends early, so it gets written
                        -- down instead of being guessed at later.
                        pending.samplingStoppedAt = now
                        pending.samplingStoppedReason = target
                                and "target-dead-or-missing"
                            or "target-left"
                    end
                    if target then
                        local root: BasePart? = getTargetRoot(target)
                        if root then
                            pending.lastSeenPosition = root.Position
                        end
                    end
                    pending.lastTrajectorySampleAt = now
                end
            end
        end
        sampleQueue(runtime.pendingGuns)
        sampleQueue(runtime.pendingKnives)
        for index: number = #runtime.pendingGuns, 1, -1 do
            local pending: PendingGun = runtime.pendingGuns[index]
            if pending.confirmedAt and now - pending.confirmedAt >= 0.5 then
                table.remove(runtime.pendingGuns, index)
                finalizeGunCapture(pending)
            end
        end
        if #runtime.pendingGuns == 0 and #runtime.pendingKnives == 0
            and runtime.trajectorySampler then
            runtime.trajectorySampler:Disconnect()
            runtime.trajectorySampler = nil
        end
    end

    local function ensureTrajectorySampler(): ()
        if runtime.trajectorySampler then
            return
        end
        runtime.trajectorySampler = TaskManager:Connect(function(
            _deltaTime: number
        ): ()
            compactPending(runtime.pendingGuns, os.clock())
            compactPending(runtime.pendingKnives, os.clock())
            samplePendingTrajectories()
        end, nil, "MM2 shot sampler")
    end

    local function addSample(stats: RunningStats, value: number): ()
        if not finite(value) then
            return
        end
        stats.count += 1
        local delta: number = value - stats.mean
        stats.mean += delta / stats.count
        stats.m2 += delta * (value - stats.mean)
        stats.minimum = math.min(stats.minimum, value)
        stats.maximum = math.max(stats.maximum, value)
    end

    local function statsPayload(stats: RunningStats): {[string]: number}
        return {
            count = stats.count,
            mean = stats.mean,
            m2 = stats.m2,
            minimum = stats.count > 0 and stats.minimum or 0,
            maximum = stats.count > 0 and stats.maximum or 0,
        }
    end

    -- Telemetry only. Same source as the predictor (v190): Data Ping needs the
    -- Plugin capability and a restricted call on this thread is exactly what
    -- broke the gun, so this reads the engine value and nothing else.
    local function getPingMilliseconds(): number
        local pingMs: number = 0
        pcall(function(): ()
            local player: any = LocalPlayer
            local direct: any = player and player.GetNetworkPing
            if type(direct) ~= "function" then return end
            local ok: boolean, seconds: any = pcall(direct, player)
            if ok and finite(seconds) and (seconds :: number) > 0 then
                pingMs = (seconds :: number) * 1000
            end
        end)
        return math.max(0, pingMs)
    end

    local function worldPosition(value: any): Vector3?
        if typeof(value) == "Vector3" then
            return value
        elseif typeof(value) == "CFrame" then
            return value.Position
        elseif typeof(value) == "Instance" then
            if value:IsA("Attachment") then
                return value.WorldPosition
            elseif value:IsA("BasePart") then
                return value.Position
            elseif value:IsA("Model") then
                return value:GetPivot().Position
            end
        end
        return nil
    end

    local function projectilePosition(projectile: Instance): Vector3?
        local visual: Instance? = projectile:FindFirstChild("KnifeVisual", true)
        if visual and visual:IsA("BasePart") then
            return visual.Position
        end
        local blade: Instance? = projectile:FindFirstChild("BladePosition", true)
        local bladePosition: Vector3? = worldPosition(blade)
        if bladePosition then
            return bladePosition
        end
        return worldPosition(projectile)
    end

    local function toolOrigin(tool: Tool): Vector3?
        local handle: Instance? = tool:FindFirstChild("Handle")
        return worldPosition(handle)
    end

    local function appendEvent(record: CalibrationEvent): ()
        record.sessionId = runtime.sessionId
        record.buildStamp = runtime.buildStamp
        -- No destructive eviction: batches are archived after a verified
        -- snapshot, and stay in memory if archive IO fails.
        table.insert(runtime.events, record)
        runtime.revision += 1
        runtime.dirty = true
        -- Unconsented sessions never schedule a write. An absent config is
        -- also unanswered, not implicit permission.
        local states: any = type(configData) == "table" and configData.states or nil
        if not states or states["MM2.Calibration.Consent"] ~= true then
            return
        end
        if runtime.saveScheduled then
            return
        end
        runtime.saveScheduled = true
        task.delay(10, function(): ()
            runtime.saveScheduled = false
            if runtime.active and runtime.dirty then
                if #runtime.events >= MAX_EVENTS then
                    if saveSnapshot("before-archive") and archiveEvents() then
                        saveSnapshot("after-archive")
                    end
                else
                    saveSnapshot("autosave")
                end
            end
        end)
    end

    -- Pre-shot movement window, straight from the predictor's ring buffer.
    -- Without it a second predictor can only be scored on the shot it took;
    -- with it the same slot can be replayed from the inputs.
    local function captureTargetHistory(
        player: Player?,
        now: number
    ): {HistoryPoint}
        local points: {HistoryPoint} = {}
        if not player or not state.mm2Prediction
            or type(state.mm2Prediction.getHistory) ~= "function" then
            return points
        end
        local ok: boolean, history: any, age: any = pcall(
            state.mm2Prediction.getHistory,
            player,
            0.6
        )
        if not ok or type(history) ~= "table" then
            return points
        end
        -- `at` is relative to the newest predictor sample and `age` is how old
        -- that sample was at the shot. Clocks in the two modules do not share
        -- an epoch, so the subtraction happens on the predictor's side only.
        local sampleAge: number = predictionMath.finite(age) and age or 0
        -- v139.4: the cap used to `break` while walking oldest -> newest, so a
        -- 0.6 s window sampled above 60 FPS threw away the NEWEST samples --
        -- exactly the ones the scoring interpolates from, and the ones a replay
        -- needs to know where the target was at the shot. The window is
        -- decimated instead: the span survives, and both ends are kept.
        local HISTORY_LIMIT: number = 36
        local samples: {any} = {}
        for _, sample: any in ipairs(history) do
            local position: any = sample.position
            local velocity: any = sample.velocity
            if typeof(position) == "Vector3" and typeof(velocity) == "Vector3" then
                table.insert(samples, sample)
            end
        end
        local stride: number = 1
        if #samples > HISTORY_LIMIT then
            stride = math.ceil(#samples / (HISTORY_LIMIT - 1))
        end
        for index, sample: any in ipairs(samples) do
            local isLast: boolean = index == #samples
            if isLast or (index - 1) % stride == 0 then
                local position: any = sample.position
                local velocity: any = sample.velocity
                local move: any = sample.moveDirection
                local offset: any = sample.aimOffset
                table.insert(points, {
                    dt = (sample.at or 0) - sampleAge,
                    position = {position.X, position.Y, position.Z},
                    velocity = {velocity.X, velocity.Y, velocity.Z},
                    humanoidState = tostring(sample.state or "Running"),
                    grounded = sample.grounded == true,
                    moveDirection = typeof(move) == "Vector3"
                            and {move.X, move.Y, move.Z}
                        or nil,
                    aimOffset = typeof(offset) == "Vector3"
                            and {offset.X, offset.Y, offset.Z}
                        or nil,
                })
            end
        end
        return points
    end

    local function trackConnection(connection: RBXScriptConnection): ()
        table.insert(runtime.connections, connection)
    end

    compactPending = function(queue: {any}, now: number): ()
        local function drop(index: number): ()
            local entry: any = queue[index]
            if entry and entry.healthConnection then
                pcall(function(): ()
                    (entry.healthConnection :: RBXScriptConnection):Disconnect()
                end)
                entry.healthConnection = nil
            end
            table.remove(queue, index)
        end
        while #queue > 0 and now - queue[1].activatedAt > MAX_PENDING_AGE do
            drop(1)
        end
        while #queue > 12 do
            drop(1)
        end
    end

    local function vectorFromArray(value: {number}): Vector3
        return Vector3.new(value[1] or 0, value[2] or 0, value[3] or 0)
    end

    local function analyzeTargetTrajectory(
        trajectory: {TrajectoryPoint},
        pingMs: number,
        eventKind: string,
        evaluationSeconds: number?
    ): {[string]: any}
        if #trajectory < 2 then
            return {
                pingBucket = pingBucketKey(pingMs),
                sampleCount = #trajectory,
            }
        end
        local first: TrajectoryPoint = trajectory[1]
        local last: TrajectoryPoint = trajectory[#trajectory]
        if evaluationSeconds then
            local desiredDt: number = first.dt + evaluationSeconds
            local closestDistance: number = math.huge
            for _, point: TrajectoryPoint in ipairs(trajectory) do
                local distance: number = math.abs(point.dt - desiredDt)
                if distance < closestDistance then
                    last = point
                    closestDistance = distance
                end
            end
        end
        local initialPosition: Vector3 = vectorFromArray(first.position)
        local finalPosition: Vector3 = vectorFromArray(last.position)
        local initialVelocity: Vector3 = vectorFromArray(first.velocity)
        local duration: number = math.max(0.0001, last.dt - first.dt)
        local displacement: Vector3 = finalPosition - initialPosition
        local residual: Vector3 = displacement - initialVelocity * duration
        local constantVelocityPrediction: Vector3 = initialPosition
            + initialVelocity * duration
        local observedAcceleration: Vector3 = Vector3.zero
        if #trajectory >= 3 then
            local second: TrajectoryPoint = trajectory[2]
            local accelerationDelta: number = math.max(
                1 / 240,
                second.dt - first.dt
            )
            observedAcceleration = (
                vectorFromArray(second.velocity) - initialVelocity
            ) / accelerationDelta
            if observedAcceleration.Magnitude > 500 then
                observedAcceleration = observedAcceleration.Unit * 500
            end
        end
        local accelerationPrediction: Vector3 = initialPosition
            + initialVelocity * duration
            + observedAcceleration * (0.5 * duration * duration)
        local ballisticPrediction: Vector3 = initialPosition
            + initialVelocity * duration
            + Vector3.new(0, -workspace.Gravity, 0)
                * (0.5 * duration * duration)
        local modelErrors: {[string]: number} = {
            constantVelocity = (constantVelocityPrediction - finalPosition).Magnitude,
            observedAcceleration = (accelerationPrediction - finalPosition).Magnitude,
            airborneBallistic = (ballisticPrediction - finalPosition).Magnitude,
        }
        local bestMotionModel: string = "constantVelocity"
        local bestMotionError: number = modelErrors.constantVelocity
        for modelName: string, modelError: number in pairs(modelErrors) do
            if modelError < bestMotionError then
                bestMotionModel = modelName
                bestMotionError = modelError
            end
        end
        local horizontalVelocity: Vector3 = Vector3.new(
            initialVelocity.X,
            0,
            initialVelocity.Z
        )
        local horizontalDisplacement: Vector3 = Vector3.new(
            displacement.X,
            0,
            displacement.Z
        )
        local horizontalLead: number? = nil
        if horizontalVelocity.Magnitude > 0.75 then
            horizontalLead = math.clamp(
                horizontalDisplacement:Dot(horizontalVelocity)
                    / horizontalVelocity:Dot(horizontalVelocity),
                -0.15,
                0.6
            )
        end
        local verticalLead: number? = nil
        if math.abs(initialVelocity.Y) > 0.75 then
            verticalLead = math.clamp(
                displacement.Y / initialVelocity.Y,
                -0.15,
                0.6
            )
        end
        local jumped: boolean = false
        for _, point: TrajectoryPoint in ipairs(trajectory) do
            if point.jumping then
                jumped = true
                break
            end
        end
        local stateName: string = jumped and "Airborne" or "Grounded"
        local bucketKey: string = eventKind
            .. ":"
            .. pingBucketKey(pingMs)
            .. ":"
            .. stateName
        local bucket: any = runtime.motionBuckets[bucketKey]
        if type(bucket) ~= "table" then
            bucket = {
                count = 0,
                horizontalLeadSum = 0,
                horizontalLeadCount = 0,
                verticalLeadSum = 0,
                verticalLeadCount = 0,
                residualXSum = 0,
                residualYSum = 0,
                residualZSum = 0,
                durationSum = 0,
                constantVelocityErrorSum = 0,
                observedAccelerationErrorSum = 0,
                airborneBallisticErrorSum = 0,
            }
            runtime.motionBuckets[bucketKey] = bucket
        end
        bucket.count += 1
        bucket.durationSum += duration
        bucket.residualXSum += residual.X
        bucket.residualYSum += residual.Y
        bucket.residualZSum += residual.Z
        bucket.constantVelocityErrorSum += modelErrors.constantVelocity
        bucket.observedAccelerationErrorSum += modelErrors.observedAcceleration
        bucket.airborneBallisticErrorSum += modelErrors.airborneBallistic
        if horizontalLead then
            bucket.horizontalLeadSum += horizontalLead
            bucket.horizontalLeadCount += 1
        end
        if verticalLead then
            bucket.verticalLeadSum += verticalLead
            bucket.verticalLeadCount += 1
        end
        return {
            pingBucket = pingBucketKey(pingMs),
            sampleCount = #trajectory,
            initialState = first.humanoidState,
            finalState = last.humanoidState,
            jumped = jumped,
            durationSeconds = duration,
            evaluationSeconds = evaluationSeconds or duration,
            displacement = vectorArray(displacement),
            constantVelocityResidual = vectorArray(residual),
            horizontalLeadSeconds = horizontalLead,
            verticalLeadSeconds = verticalLead,
            bestMotionModel = bestMotionModel,
            motionModelErrors = modelErrors,
        }
    end

    local function motionModelPayload(buckets: {[string]: any}): {[string]: any}
        local payload: {[string]: any} = {}
        for key: string, bucket: any in pairs(buckets) do
            if type(bucket) == "table" then
                local count: number = math.max(1, tonumber(bucket.count) or 1)
                local horizontalCount: number = math.max(
                    1,
                    tonumber(bucket.horizontalLeadCount) or 0
                )
                local verticalCount: number = math.max(
                    1,
                    tonumber(bucket.verticalLeadCount) or 0
                )

                local meanDuration: number = tonumber(bucket.meanDurationSeconds)
                    or (bucket.durationSum and (bucket.durationSum / count))
                    or 0

                local meanHorizLead: number? = nil
                if bucket.horizontalLeadSum and horizontalCount > 0 then
                    meanHorizLead = bucket.horizontalLeadSum / horizontalCount
                elseif bucket.meanHorizontalLeadSeconds then
                    meanHorizLead = bucket.meanHorizontalLeadSeconds
                end

                local meanVertLead: number? = nil
                if bucket.verticalLeadSum and verticalCount > 0 then
                    meanVertLead = bucket.verticalLeadSum / verticalCount
                elseif bucket.meanVerticalLeadSeconds then
                    meanVertLead = bucket.meanVerticalLeadSeconds
                end

                local meanResidual: {number}
                if type(bucket.meanConstantVelocityResidual) == "table" then
                    meanResidual = bucket.meanConstantVelocityResidual
                else
                    meanResidual = {
                        (tonumber(bucket.residualXSum) or 0) / count,
                        (tonumber(bucket.residualYSum) or 0) / count,
                        (tonumber(bucket.residualZSum) or 0) / count,
                    }
                end

                local meanModelErr: {[string]: number}
                if type(bucket.meanModelError) == "table" then
                    meanModelErr = bucket.meanModelError
                else
                    meanModelErr = {
                        constantVelocity = (tonumber(bucket.constantVelocityErrorSum) or 0) / count,
                        observedAcceleration = (tonumber(bucket.observedAccelerationErrorSum) or 0) / count,
                        airborneBallistic = (tonumber(bucket.airborneBallisticErrorSum) or 0) / count,
                    }
                end

                payload[key] = {
                    durationSum = bucket.durationSum,
                    horizontalLeadSum = bucket.horizontalLeadSum,
                    horizontalLeadCount = bucket.horizontalLeadCount,
                    verticalLeadSum = bucket.verticalLeadSum,
                    verticalLeadCount = bucket.verticalLeadCount,
                    residualXSum = bucket.residualXSum,
                    residualYSum = bucket.residualYSum,
                    residualZSum = bucket.residualZSum,
                    constantVelocityErrorSum = bucket.constantVelocityErrorSum,
                    observedAccelerationErrorSum = bucket.observedAccelerationErrorSum,
                    airborneBallisticErrorSum = bucket.airborneBallisticErrorSum,
                    count = tonumber(bucket.count) or 0,
                    meanDurationSeconds = meanDuration,
                    meanHorizontalLeadSeconds = meanHorizLead,
                    meanVerticalLeadSeconds = meanVertLead,
                    meanConstantVelocityResidual = meanResidual,
                    meanModelError = meanModelErr,
                }
            end
        end
        return payload
    end

    local function median(values: {number}): number?
        if #values == 0 then
            return nil
        end
        local sorted: {number} = table.clone(values)
        table.sort(sorted)
        local middle: number = math.floor((#sorted + 1) / 2)
        if #sorted % 2 == 1 then
            return sorted[middle]
        end
        return (sorted[middle] + sorted[middle + 1]) * 0.5
    end

    local estimatesCache: Estimates? = nil
    local estimatesAt: number = -math.huge
    local function endpointErrorStats(): (number, number?, number?)
        local values: {number} = {}
        for _, ev in ipairs(runtime.events) do
            if ev.kind == "gun"
                and predictionMath.finite(ev.endpointErrorStuds) then
                table.insert(values, ev.endpointErrorStuds)
            end
        end
        local mean: number? = nil
        if #values > 0 then
            local total: number = 0
            for _, value in ipairs(values) do
                total += value
            end
            mean = total / #values
        end
        return #values, median(values), mean
    end

    local function estimates(): Estimates
        local now: number = os.clock()
        if estimatesCache and now - estimatesAt < 0.25 then return estimatesCache end
        local fresh: {number} = {}
        for _, sample in ipairs(runtime.freshGunLatency) do
            if now - sample.at <= 60 then table.insert(fresh, sample.ms) end
        end
        local gunStats: RunningStats = runtime.gunAcceptance
        local speedStats: RunningStats = runtime.knifeSpeed
        local spawnDelayStats: RunningStats = runtime.knifeSpawnDelay
        local maxStab: number? = nil
        for _, ev in ipairs(runtime.events) do
            if ev.kind == "stab" and ev.hitTarget == true
                and predictionMath.finite(ev.distance) then
                if not maxStab or ev.distance > maxStab then
                    maxStab = ev.distance
                end
            end
        end
        local errCount: number, errMedian: number?, errMean: number? =
            endpointErrorStats()
        estimatesCache = {
            predictionErrorSamples = errCount,
            predictionErrorMedianStuds = errMedian,
            predictionErrorMeanStuds = errMean,
            gunAcceptanceMs = gunStats.count > 0 and gunStats.mean or nil,
            knifeSpeed = speedStats.count > 0 and speedStats.mean or nil,
            confirmedShots = gunStats.count,
            confirmedThrows = speedStats.count,
            maxStabDistance = maxStab,
            liveGunAcceptanceMs = #fresh >= 6 and median(fresh) or nil,
            liveGunSamples = #fresh,
            knifeSpawnDelayMs = spawnDelayStats.count > 0
                and spawnDelayStats.mean
                or nil,
            confirmedSpawnDelays = spawnDelayStats.count,
        }
        estimatesAt = now
        return estimatesCache :: Estimates
    end

    -- Keep the exact encoded observations in a fresh file only when the main
    -- write is known/possibly corrupt. This is exceptional IO, not an extra
    -- full snapshot every autosave. Never overwrite another recovery file.
    local function preserveFailedSnapshot(encoded: string, generation: number, sessionId: string): ()
        local states: any = type(configData) == "table" and configData.states or nil
        if not states or states["MM2.Calibration.Consent"] ~= true or not runtime.active
            or runtime.observationGeneration ~= generation
            or type(environment.isfile) ~= "function" or type(environment.readfile) ~= "function"
            or type(environment.writefile) ~= "function"
            or (type(state.ownsRuntimeData) == "function" and not state.ownsRuntimeData()) then return end
        for _attempt: number = 1, 32 do
            runtime.recoverySequence += 1
            local path: string = OUTPUT_PATH .. ".recovery-" .. sessionId
                .. "-" .. tostring(runtime.recoverySequence) .. ".json"
            local okExists: boolean, exists: any = pcall(environment.isfile, path)
            if not okExists or type(exists) ~= "boolean" then break end
            if not exists then
                if states["MM2.Calibration.Consent"] ~= true or not runtime.active
                    or runtime.observationGeneration ~= generation
                    or (type(state.ownsRuntimeData) == "function" and not state.ownsRuntimeData()) then return end
                local okWrite: boolean = pcall(environment.writefile, path, encoded)
                local okRead: boolean, recovered: any = pcall(environment.readfile, path)
                if okWrite and okRead and recovered == encoded then
                    warn(trajectoryLogPrefix .. " Verified recovery snapshot: " .. path)
                else
                    warn(trajectoryLogPrefix .. " Recovery write could not be verified; data remains in memory.")
                end
                return
            end
        end
        warn(trajectoryLogPrefix .. " Could not reserve a recovery path; data remains in memory.")
    end

    local function writeSnapshot(reason: string): boolean
        local generation: number = runtime.observationGeneration
        local snapshotSessionId: string = runtime.sessionId
        -- Without an explicit Yes the recorder is inactive and does not write
        -- telemetry. A No also preserves files from earlier sessions.
        local consentStates: any = type(configData) == "table" and configData.states or nil
        if not consentStates or consentStates["MM2.Calibration.Consent"] ~= true then
            return false
        end
        if runtime.persistenceBlocked
            or (type(state.ownsRuntimeData) == "function" and not state.ownsRuntimeData()) then
            return false
        end
        if type(environment.writefile) ~= "function" then
            warn(trajectoryLogPrefix .. " writefile is unavailable; data was not saved.")
            return false
        end
        local prior: any = runtime.pendingHistoryBackup
        if type(prior) == "string" then
            -- A different writer may have changed the file while the consent
            -- dialog was open. Never replace bytes we did not import/back up.
            local okCurrent, current = pcall(environment.readfile, OUTPUT_PATH)
            if not okCurrent or current ~= prior then
                runtime.persistenceBlocked = true
                warn(trajectoryLogPrefix .. " History changed before consent; it will not be overwritten.")
                return false
            end
            if not runtime.historyBackup then
                local backup: string = OUTPUT_PATH .. ".before-" .. runtime.sessionId .. ".json"
                local okExists: boolean, exists: any = pcall(environment.isfile, backup)
                if not okExists or exists ~= false then
                    runtime.persistenceBlocked = true
                    warn(trajectoryLogPrefix .. " Backup path is occupied or unavailable; existing files are untouched.")
                    return false
                end
                if consentStates["MM2.Calibration.Consent"] ~= true or not runtime.active
                    or runtime.observationGeneration ~= generation
                    or (type(state.ownsRuntimeData) == "function" and not state.ownsRuntimeData()) then return false end
                local okBackup: boolean = pcall(environment.writefile, backup, prior)
                local okVerify, backedUp = pcall(environment.readfile, backup)
                if not okBackup or not okVerify or backedUp ~= prior then
                    runtime.persistenceBlocked = true
                    warn(trajectoryLogPrefix .. " History backup failed; existing file will not be overwritten.")
                    return false
                end
                runtime.historyBackup = backup
            end
        end

        -- History is loaded once. Re-merging the on-disk totals at each save
        -- used to double counters/buckets and read/decode a large JSON per shot.
        local savedRevision: number = runtime.revision
        local mergedGun = statsPayload(runtime.gunAcceptance)
        local mergedKnife = statsPayload(runtime.knifeSpeed)
        local mergedDelay = statsPayload(runtime.knifeSpawnDelay)
        local payload: {[string]: any} = {
            schema = 4,
            kind = "mm2-trajectory-analytics",
            buildStamp = runtime.buildStamp,
            sessionId = runtime.sessionId,
            historyBackup = runtime.historyBackup,
            settings = {
                silentSpawn = mm2Settings.silentSpawn,
                silentAim = mm2Settings.silentAim,
                silentSweep = mm2Settings.silentSweep,
                wallCheck = mm2Settings.shootWallCheck,
                autoLead = state.mm2Prediction
                    and state.mm2Prediction.settings.autoLead
                    or true,
                leadOffsetSeconds = state.mm2Prediction
                    and state.mm2Prediction.settings.extraLead
                    or 0,
                replicationInterpolationSeconds = state.mm2Prediction
                    and state.mm2Prediction.settings.interpolation
                    or nil,
            },
            placeId = game.PlaceId,
            savedAt = DateTime.now():ToIsoDate(),
            reason = reason,
            aggregateScope = "validated-history-plus-this-session; not a hit-rate denominator",
            aggregate = {
                gunAcceptanceMs = mergedGun,
                knifeSpeedStudsPerSecond = mergedKnife,
                knifeSpawnDelayMs = mergedDelay,
            },
            -- The learned model, portable across sessions and machines. Same
            -- shape the import path reads above.
            predictor = (function(): {[string]: any}
                local out: {[string]: any} = {}
                local predictorState: any = state.mm2Prediction
                if predictorState and type(predictorState.exportLeadState) == "function" then
                    local ok: boolean, value: any = pcall(predictorState.exportLeadState)
                    if ok and type(value) == "table" then
                        out.leadErrors = value
                    end
                end
                if predictorState and type(predictorState.getLeadSamples) == "function" then
                    local ok: boolean, guns: any = pcall(predictorState.getLeadSamples, "gun")
                    local okKnife: boolean, knives: any = pcall(predictorState.getLeadSamples, "knife")
                    out.samples = {
                        gun = ok and guns or nil,
                        knife = okKnife and knives or nil,
                    }
                end
                out.readyFor = "3+ recent samples activate a correction; each mode retains up to 8 (not proof of convergence)"
                return out
            end)(),
            estimator = {
                gunAcceptanceMs = mergedGun.count > 0 and mergedGun.mean or nil,
                knifeSpeed = mergedKnife.count > 0 and mergedKnife.mean or nil,
                confirmedShots = mergedGun.count,
                confirmedThrows = mergedKnife.count,
            },
            analytics = {
                bucketSpec = {
                    metric = "Data Ping",
                    widthMs = 5,
                    minimumMs = 0,
                    maximumMs = 250,
                    states = {"Grounded", "Airborne"},
                },
                motionModel = motionModelPayload(runtime.motionBuckets),
            },
            session = {
                startedAt = runtime.startedAtUnix,
                countersScope = "this-session-only",
                gunConfirmationMeaning = "matched GunFired signal; hitTarget means the ray reached the target, died means the humanoid reached 0 health",
                evictedEvents = runtime.evictedEvents,
                archivedEvents = runtime.archivedEvents,
                archiveFiles = runtime.archiveFiles,
                eventScope = "events in this snapshot plus the listed verified session archive files",
                healthMeaning = "client-observed Humanoid.Health; healthDropServerTime is GetServerTimeNow at the drop",
                knifeConfirmationMeaning = "own linked projectile with valid speed; not an impact",
                knifeObservedMeaning = "all ThrowingKnife projectiles visible to this client, not all server events",
                knifeObserved = runtime.sessionKnifeObserved,
                rawKnifeActivations = runtime.rawKnifeActivations,
                unmatchedGunSignals = runtime.unmatchedGunSignals,
                stabAttempts = runtime.sessionStabAttempts,
                elapsedSeconds = os.clock() - runtime.startedAt,
                predictionError = (function(): {[string]: any}
                    local ok: boolean, n: any, med: any, mean: any =
                        pcall(endpointErrorStats)
                    return {
                        samples = ok and n or 0,
                        medianStuds = ok and med or nil,
                        meanStuds = ok and mean or nil,
                        -- v139.4: say what it is. The reference is the torso
                        -- point the aim used, interpolated between the newest
                        -- pre-shot sample and the root at confirmation, so this
                        -- is the client's best estimate of the miss distance --
                        -- not a server-side measurement.
                        scope = "own predicted point vs the torso point at the scoring instant (interpolated from the newest pre-shot sample and the root at confirmation); an estimate, not a server measurement",
                    }
                end)(),
                gunByModeScope = "events in the current segment only",
                gunByMode = (function(): {[string]: any}
                    local modes: {[string]: any} = {}
                    if type(runtime.events) == "table" then
                        for _, ev in ipairs(runtime.events) do
                            if ev.kind == "gun" then
                                if ev.phase == "authored" then
                                    local mode: string = type(ev.settings) == "table"
                                            and tostring(ev.settings.mode or "?")
                                        or "?"
                                    local row: any = modes[mode]
                                        or {attempts = 0, confirmed = 0, hits = 0, kills = 0}
                                    row.attempts += 1
                                    modes[mode] = row
                                elseif ev.phase == "confirmation" then
                                    local mode: string =
                                        tostring(ev.shotMode or "?")
                                    local row: any = modes[mode]
                                        or {attempts = 0, confirmed = 0, hits = 0, kills = 0}
                                    row.confirmed += 1
                                    if ev.hitTarget then row.hits += 1 end
                                    if ev.died then row.kills += 1 end
                                    modes[mode] = row
                                end
                            end
                        end
                    end
                    return modes
                end)(),
                gunAttempts = runtime.sessionGunAttempts,
                gunConfirmed = runtime.sessionGunConfirmed,
                gunHitTarget = runtime.sessionGunHitTarget,
                gunKills = runtime.sessionGunKills,
                -- v139.2: hits are only half the story; this splits the rest
                -- into "the ray carried into another player" and "the ray
                -- stopped on the map".
                gunMisses = runtime.sessionGunMisses or 0,
                gunMissReasons = runtime.missReasons or {},
                knifeAttempts = runtime.sessionKnifeAttempts,
                knifeConfirmed = runtime.sessionKnifeConfirmed,
                events = runtime.events,
            },
        }
        local encodedOk: boolean, encoded: any = pcall(
            HttpService.JSONEncode,
            HttpService,
            payload
        )
        if not encodedOk or type(encoded) ~= "string" then
            warn(trajectoryLogPrefix .. " JSONEncode failed: " .. tostring(encoded))
            return false
        end
        if type(environment.makefolder) == "function" then
            pcall(environment.makefolder, OUTPUT_ROOT)
            pcall(environment.makefolder, OUTPUT_FOLDER)
        end
        if consentStates["MM2.Calibration.Consent"] ~= true or not runtime.active
            or runtime.observationGeneration ~= generation
            or (type(state.ownsRuntimeData) == "function" and not state.ownsRuntimeData()) then
            return false
        end
        -- Recheck immediately before the main write. Backup, encoding and
        -- folder IO may all yield; another writer could have changed or created
        -- the file since the earlier check. Executor IO is not atomic, but this
        -- avoids knowingly replacing bytes we did not import or write.
        local expected: string? = if type(prior) == "string" then prior else runtime.lastSnapshotBytes
        if type(expected) == "string" then
            local okCurrent: boolean, current: any = pcall(environment.readfile, OUTPUT_PATH)
            if not okCurrent or current ~= expected then
                runtime.persistenceBlocked = true
                warn(trajectoryLogPrefix .. " History changed while saving; it will not be overwritten.")
                return false
            end
        elseif runtime.historyExpectedAbsent then
            local okExists: boolean, exists: any = pcall(environment.isfile, OUTPUT_PATH)
            if not okExists or exists ~= false then
                runtime.persistenceBlocked = true
                warn(trajectoryLogPrefix .. " History appeared before saving; it will not be overwritten.")
                return false
            end
        end
        if consentStates["MM2.Calibration.Consent"] ~= true or not runtime.active
            or runtime.observationGeneration ~= generation
            or (type(state.ownsRuntimeData) == "function" and not state.ownsRuntimeData()) then
            return false
        end
        local writeOk: boolean, writeError: any = pcall(
            environment.writefile,
            OUTPUT_PATH,
            encoded
        )
        if not writeOk then
            warn(trajectoryLogPrefix .. " writefile failed: " .. tostring(writeError))
            -- Some executors throw *after* truncating the target. A clean
            -- failure may be retried; unknown/changed bytes must be protected.
            local changed: boolean
            if type(expected) == "string" then
                local okCurrent: boolean, current: any = pcall(environment.readfile, OUTPUT_PATH)
                changed = not okCurrent or current ~= expected
            else
                local okExists: boolean, exists: any = pcall(environment.isfile, OUTPUT_PATH)
                changed = not okExists or exists ~= false
            end
            if changed then
                runtime.persistenceBlocked = true
                preserveFailedSnapshot(encoded, generation, snapshotSessionId)
            end
            return false
        end
        -- Some executors return success after a truncated write. Retain the
        -- prior verified backup and buffered observations instead of reporting
        -- that corrupt bytes were saved or clearing the dirty flag.
        local okRead: boolean, written: any = pcall(environment.readfile, OUTPUT_PATH)
        if not okRead or written ~= encoded then
            runtime.persistenceBlocked = true
            warn(trajectoryLogPrefix .. " Snapshot readback failed; the previous verified backup is kept.")
            preserveFailedSnapshot(encoded, generation, snapshotSessionId)
            return false
        end
        -- This exact write began while consent was valid. Even if No arrived
        -- while it yielded, remember its verified bytes as our own so a later
        -- Yes does not misidentify them as an external writer. This does not
        -- start any new write after No.
        runtime.lastSnapshotBytes = encoded
        runtime.pendingHistoryBackup = nil
        runtime.historyExpectedAbsent = false
        if consentStates["MM2.Calibration.Consent"] ~= true or not runtime.active
            or runtime.observationGeneration ~= generation
            or (type(state.ownsRuntimeData) == "function" and not state.ownsRuntimeData()) then
            return true
        end
        -- A yielding executor write must not clear events recorded meanwhile.
        runtime.dirty = runtime.revision ~= savedRevision
        print(
            trajectoryLogPrefix .. " Saved "
                .. OUTPUT_PATH
                .. " ("
                .. tostring(#encoded)
                .. " bytes)"
        )
        return true
    end

    saveSnapshot = function(reason: string): boolean
        -- Executor file functions may yield. Serialize snapshots so an older
        -- writer cannot finish after a newer one and roll the file backwards.
        if runtime.snapshotInProgress then
            runtime.resaveRequested = true
            return false
        end
        runtime.snapshotInProgress = true
        local ok: boolean, saved: any = pcall(writeSnapshot, reason)
        runtime.snapshotInProgress = false
        local resave: boolean = runtime.resaveRequested
        runtime.resaveRequested = false
        if not ok then warn(trajectoryLogPrefix .. " Snapshot error: " .. tostring(saved)) end
        if resave and runtime.active and runtime.dirty and not runtime.persistenceBlocked then
            task.defer(function(): ()
                if runtime.active and runtime.dirty then saveSnapshot("coalesced") end
            end)
        end
        return ok and saved == true
    end

    archiveEvents = function(): boolean
        local states: any = type(configData) == "table" and configData.states or nil
        if not runtime.active or not states or states["MM2.Calibration.Consent"] ~= true
            or runtime.persistenceBlocked or runtime.archiveInProgress
            or type(environment.writefile) ~= "function"
            or type(environment.readfile) ~= "function"
            or (type(state.ownsRuntimeData) == "function" and not state.ownsRuntimeData()) then
            return false
        end
        runtime.archiveInProgress = true
        local generation: number = runtime.observationGeneration
        local archiveSessionId: string = runtime.sessionId
        local captured: {any} = table.clone(runtime.events)
        local count: number = #captured
        local path: string? = nil
        -- A failed/partial write can leave a file behind. Never overwrite it,
        -- but try a new name on this or the next save so it cannot permanently
        -- stall archiving an otherwise recoverable session.
        for _attempt: number = 1, 64 do
            runtime.archiveSequence += 1
            local candidate: string = OUTPUT_FOLDER .. "/MM2_Trajectory_" .. runtime.sessionId
                .. "_part_" .. tostring(runtime.archiveSequence) .. ".json"
            local okExists: boolean, exists: any = false, nil
            if type(environment.isfile) == "function" then
                okExists, exists = pcall(environment.isfile, candidate)
            end
            if not okExists or type(exists) ~= "boolean" then break end
            if not exists then path = candidate; break end
        end
        if not path then
            runtime.archiveInProgress = false
            warn(trajectoryLogPrefix .. " Cannot verify a fresh archive path; events remain in memory.")
            return false
        end
        local encodedOk: boolean, encoded: any = pcall(HttpService.JSONEncode, HttpService, {
            schema = 4, kind = "mm2-trajectory-event-archive", sessionId = runtime.sessionId,
            buildStamp = runtime.buildStamp, events = captured,
        })
        if not encodedOk or type(encoded) ~= "string" then
            runtime.archiveInProgress = false
            warn(trajectoryLogPrefix .. " Archive encode failed; events remain in memory.")
            return false
        end
        -- Any lookup/encode can yield in an executor. Do not start an archive
        -- after No or a reset/restart, even if the operation began earlier.
        if not runtime.active or states["MM2.Calibration.Consent"] ~= true
            or runtime.observationGeneration ~= generation or runtime.sessionId ~= archiveSessionId
            or (type(state.ownsRuntimeData) == "function" and not state.ownsRuntimeData()) then
            runtime.archiveInProgress = false
            return false
        end
        -- A yielding write can overlap No/unload; do not discard the live
        -- buffer unless this exact archive is verified and consent still holds.
        local okWrite: boolean = pcall(environment.writefile, path, encoded)
        local okRead: boolean, verified: any = pcall(environment.readfile, path)
        if not okWrite or not okRead or verified ~= encoded
            or not runtime.active or states["MM2.Calibration.Consent"] ~= true
            or runtime.observationGeneration ~= generation or runtime.sessionId ~= archiveSessionId
            or (type(state.ownsRuntimeData) == "function" and not state.ownsRuntimeData()) then
            runtime.archiveInProgress = false
            warn(trajectoryLogPrefix .. " Archive could not be verified; events remain in memory.")
            return false
        end
        local remaining: {any} = {}
        for index: number = count + 1, #runtime.events do
            table.insert(remaining, runtime.events[index])
        end
        runtime.events = remaining
        runtime.archivedEvents += count
        table.insert(runtime.archiveFiles, path)
        runtime.revision += 1
        runtime.dirty = true
        runtime.archiveInProgress = false
        return true
    end

    local function normalizeGun(value: any): Tool?
        if typeof(value) ~= "Instance" then
            return nil
        end
        if value:IsA("Tool") then
            return value
        end
        return value:FindFirstAncestorOfClass("Tool")
    end

    -- Where the target really was when the server scored the shot, compared
    -- with the point we aimed at, projected on the target's own horizontal
    -- velocity. That projection is the lead error in seconds: positive means
    -- the target was ahead of our aim (we under-led), negative means we led too
    -- far. The server scores roughly one way into the measured round trip, so
    -- the target's root is interpolated between the newest pre-shot sample and
    -- the root captured at confirmation.
    local function measureLeadErrorSeconds(pending: PendingGun): number?
        local history: {HistoryPoint} = pending.targetHistory or {}
        local newest: HistoryPoint? = history[#history]
        local aim: Vector3? = pending.requestedAim
        local latencyMs: any = pending.latencyMs
        local confirmation: any = pending.rootAtConfirmation
        if not newest or not aim or not confirmation then
            return nil
        end
        if not predictionMath.finite(latencyMs) or latencyMs <= 0
            or latencyMs > 1200 then
            return nil
        end
        if not predictionMath.finite(pending.activatedAt) then
            return nil
        end
        local beforeAt: number = pending.activatedAt + (newest.dt or 0)
        local afterAt: number = pending.confirmedAt
                and pending.confirmedAt
            or (pending.activatedAt + latencyMs / 1000)
        if not predictionMath.finite(afterAt) or afterAt <= beforeAt then
            return nil
        end
        -- Score where the server actually scores. The saved sessions
        -- separate hits from misses at the CONFIRMATION instant (a
        -- full round trip after firing), not half-way: scoring at
        -- activatedAt + latency/2 measured the aim ~55 ms AHEAD and
        -- taught the feedback loop a capped -60 ms correction, which
        -- then fought the (correct) full-transport lead on every
        -- shot -- the recorded cause of the chronic under-lead.
        local scoringAt: number = pending.activatedAt + latencyMs / 1000
        local alpha: number = math.clamp(
            (scoringAt - beforeAt) / (afterAt - beforeAt),
            0,
            1
        )
        local p0: {number}? = newest.position
        local p1: {number}? = confirmation.position
        if type(p0) ~= "table" or type(p1) ~= "table"
            or #p0 < 3 or #p1 < 3 then
            return nil
        end
        local rootX: number = p0[1] + (p1[1] - p0[1]) * alpha
        local rootY: number = p0[2] + (p1[2] - p0[2]) * alpha
        local rootZ: number = p0[3] + (p1[3] - p0[3]) * alpha
        local offset: {number}? = newest.aimOffset
        if type(offset) == "table" and #offset >= 3 then
            rootX += offset[1]
            rootY += offset[2]
            rootZ += offset[3]
        end
        local velocity: {number}? = newest.velocity
        if type(velocity) ~= "table" or #velocity < 3 then
            return nil
        end
        local vx: number = velocity[1]
        local vz: number = velocity[3]
        local speed: number = math.sqrt(vx * vx + vz * vz)
        -- A target that is not walking has no lead to correct; its aim error is
        -- noise around a stationary body.
        if speed < 3 then
            return nil
        end
        local along: number = ((rootX - aim.X) * vx + (rootZ - aim.Z) * vz) / speed
        -- Anything past this is not a lead error: a respawn, a teleport or the
        -- aim landing on a different player.
        if math.abs(along) > 6 then
            return nil
        end
        return along / speed
    end

    -- Same scoring-instant interpolation as measureLeadErrorSeconds,
    -- but the full 3D distance between the point we aimed at and where
    -- the target's aim point really was -- the direct endpoint error.
    -- No speed gate: a stationary target's error is real information
    -- here (it isolates geometry/origin problems from lead problems).
    local function measureEndpointErrorStuds(pending: PendingGun): number?
        local history: {HistoryPoint} = pending.targetHistory or {}
        local newest: HistoryPoint? = history[#history]
        local aim: Vector3? = pending.requestedAim
        local latencyMs: any = pending.latencyMs
        local confirmation: any = pending.rootAtConfirmation
        if not newest or not aim or not confirmation then
            return nil
        end
        if not predictionMath.finite(latencyMs) or latencyMs <= 0
            or latencyMs > 1200 then
            return nil
        end
        if not predictionMath.finite(pending.activatedAt) then
            return nil
        end
        local beforeAt: number = pending.activatedAt + (newest.dt or 0)
        local afterAt: number = pending.confirmedAt
                and pending.confirmedAt
            or (pending.activatedAt + latencyMs / 1000)
        if not predictionMath.finite(afterAt) or afterAt <= beforeAt then
            return nil
        end
        local scoringAt: number = pending.activatedAt + latencyMs / 1000
        local alpha: number = math.clamp(
            (scoringAt - beforeAt) / (afterAt - beforeAt),
            0,
            1
        )
        local p0: {number}? = newest.position
        local p1: {number}? = confirmation.position
        if type(p0) ~= "table" or type(p1) ~= "table"
            or #p0 < 3 or #p1 < 3 then
            return nil
        end
        local rootX: number = p0[1] + (p1[1] - p0[1]) * alpha
        local rootY: number = p0[2] + (p1[2] - p0[2]) * alpha
        local rootZ: number = p0[3] + (p1[3] - p0[3]) * alpha
        local offset: {number}? = newest.aimOffset
        if type(offset) == "table" and #offset >= 3 then
            rootX += offset[1]
            rootY += offset[2]
            rootZ += offset[3]
        end
        local dx: number = rootX - aim.X
        local dy: number = rootY - aim.Y
        local dz: number = rootZ - aim.Z
        local distance: number = math.sqrt(dx * dx + dy * dy + dz * dz)
        if not predictionMath.finite(distance) or distance > 30 then
            return nil
        end
        return distance
    end

    finalizeGunCapture = function(pending: PendingGun): ()
        if pending.targetDiedAt then
            runtime.sessionGunKills += 1
        end
        if pending.healthConnection then
            pcall(function(): ()
                (pending.healthConnection :: RBXScriptConnection):Disconnect()
            end)
            pending.healthConnection = nil
        end
        -- The echo lives here on purpose. The shot-feedback handler that used
        -- to feed it depends on a connection made when the feature toggles;
        -- the v61 log shows it never fired (echoDelay nil on all 13 shots
        -- despite 9 confirmations). This handler is the one that produced
        -- those 9 confirmations, so it is the reliable place to measure.
        if state.mm2Prediction and type(state.mm2Prediction.noteEcho) == "function"
            and predictionMath.finite(pending.latencyMs)
            and predictionMath.finite(pending.activatedAt) then
            state.mm2Prediction.noteEcho(
                pending.activatedAt,
                pending.activatedAt + pending.latencyMs / 1000
            )
        end
        -- Feed the measured lead error back into the predictor before the
        -- record is written, so the event can show what the next shot used.
        -- v161: the feedback is filed per aim mode. Bullet (native gun ray)
        -- and CFrame (explicit origin+endpoint) are authored differently and
        -- nothing proves the server scores both with the same rewind, so a
        -- bias measured on one must not steer the other.
        local leadError: number? = measureLeadErrorSeconds(pending)
        if leadError and state.mm2Prediction
            and type(state.mm2Prediction.noteLeadError) == "function" then
            pcall(state.mm2Prediction.noteLeadError, leadError, pending.shotMode)
        end
        local leadCorrection: number? = nil
        local leadCorrectionTarget: number? = nil
        local leadFeedbackSamples: number? = nil
        if state.mm2Prediction then
            if type(state.mm2Prediction.getLeadCorrection) == "function" then
                local ok: boolean, value: any = pcall(
                    state.mm2Prediction.getLeadCorrection,
                    pending.shotMode
                )
                if ok and predictionMath.finite(value) then
                    leadCorrection = value
                end
            end
            if type(state.mm2Prediction.getLeadCorrectionTarget) == "function" then
                local ok: boolean, value: any = pcall(
                    state.mm2Prediction.getLeadCorrectionTarget,
                    pending.shotMode
                )
                if ok and predictionMath.finite(value) then
                    leadCorrectionTarget = value
                end
            end
            if type(state.mm2Prediction.getLeadSamples) == "function" then
                local ok: boolean, value: any = pcall(
                    state.mm2Prediction.getLeadSamples,
                    pending.shotMode
                )
                if ok and type(value) == "number" then
                    leadFeedbackSamples = value
                end
            end
        end
        local endpointError: number? = measureEndpointErrorStuds(pending)
        local analysis: {[string]: any} = analyzeTargetTrajectory(
            pending.targetTrajectory,
            pending.pingMs,
            "gun",
            (pending.latencyMs or 0) / 1000
        )
        appendEvent({
            shotId = pending.shotId,
            phase = "confirmation",
            kind = "gun",
            serverTime = workspace:GetServerTimeNow(),
            clock = os.clock(),
            pingMs = pending.pingMs,
            latencyMs = pending.latencyMs,
            targetUserId = pending.targetUserId,
            targetName = pending.targetName,
            targetState = analysis.initialState,
            targetJumped = analysis.jumped,
            targetTrajectory = pending.targetTrajectory,
            targetHistory = #(pending.targetHistory or {}) > 0
                    and pending.targetHistory
                or nil,
            observedDisplacement = analysis.displacement,
            constantVelocityResidual = analysis.constantVelocityResidual,
            horizontalLeadSeconds = analysis.horizontalLeadSeconds,
            verticalLeadSeconds = analysis.verticalLeadSeconds,
            endpoint = pending.confirmedEndpoint
                    and vectorArray(pending.confirmedEndpoint)
                or nil,
            hitTarget = pending.confirmedHitTarget,
            shotMode = pending.shotMode,
            silentSpawn = pending.silentSpawn,
            -- Server-clock round trip: activation to GunFired, both stamped
            -- with GetServerTimeNow. Independent of GetNetworkPing and of the
            -- engine's Data Ping, so it settles which of them the lead needs.
            serverEchoMs = (pending.serverConfirmedAt
                    and pending.serverActivatedAt)
                    and (pending.serverConfirmedAt - pending.serverActivatedAt)
                        * 1000
                or nil,
            -- Anchor for the server-clock axis: every trajectory point carries
            -- its own serverTime, so serverDt = point.serverTime - this.
            serverActivatedAt = pending.serverActivatedAt,
            serverConfirmedAt = pending.serverConfirmedAt,
            serverOrigin = pending.confirmedServerOrigin
                    and vectorArray(pending.confirmedServerOrigin)
                or nil,
            aimOffsetAtFire = (function(): {number}?
                local history: {HistoryPoint} = pending.targetHistory or {}
                local newest: HistoryPoint? = history[#history]
                return newest and newest.aimOffset or nil
            end)(),
            -- Signed lead error measured from this very confirmation, and the
            -- bounded correction the next shot will apply. Both are written in
            -- seconds so a saved session can be replayed and audited without
            -- rerunning the shot. v161 adds what the median asks for before
            -- the slew limit and how many confirmations back it, so a session
            -- can show whether the loop is moving and how fast.
            leadErrorSeconds = leadError,
            leadCorrectionSeconds = leadCorrection,
            leadCorrectionTargetSeconds = leadCorrectionTarget,
            leadFeedbackSamples = leadFeedbackSamples,
            aimMode = pending.shotMode,
            endpointErrorStuds = endpointError,
            trajectoryPoints = #pending.targetTrajectory,
            trajectorySpanSeconds = (
                    #pending.targetTrajectory > 1
                    and (pending.targetTrajectory[#pending.targetTrajectory].dt
                        - pending.targetTrajectory[1].dt)
                )
                or 0,
            trajectoryCapped = pending.trajectoryCapped == true,
            samplingStoppedReason = pending.samplingStoppedReason,
            samplingStoppedAt = pending.samplingStoppedAt,
            rttEngineAtConfirmation = pending.rttEngineAtConfirmation,
            rttDataAtConfirmation = pending.rttDataAtConfirmation,
            aim = pending.requestedAim and vectorArray(pending.requestedAim) or nil,
            origin = pending.origin and vectorArray(pending.origin) or nil,
            hitPart = pending.confirmedHitPart,
            hitPartPosition = pending.confirmedHitPartPosition
                    and vectorArray(pending.confirmedHitPartPosition)
                or nil,
            hitPartSize = pending.confirmedHitPartSize
                    and vectorArray(pending.confirmedHitPartSize)
                or nil,
            rootAtConfirmation = pending.rootAtConfirmation,
            lastSeenPosition = pending.lastSeenPosition
                    and vectorArray(pending.lastSeenPosition)
                or nil,
            healthAtAim = pending.targetHealthAtAim,
            healthAtConfirmation = pending.targetHealthAtConfirmation,
            healthAfter = pending.targetHealthAfter,
            healthLatest = pending.targetHealthLatest,
            healthEvidenceScope = "client-observed health; not proof this shot caused a change",
            healthDropAt = pending.targetHealthDropAt,
            healthDropServerTime = pending.targetHealthDropServerTime,
            diedAt = pending.targetDiedAt,
            diedServerTime = pending.targetDiedServerTime,
            died = pending.targetDiedAt ~= nil,
            pingBucket = analysis.pingBucket,
            bestMotionModel = analysis.bestMotionModel,
            motionModelErrors = analysis.motionModelErrors,
            evaluationSeconds = analysis.evaluationSeconds,
            -- Why this shot did or did not score, decided from the hit part's
            -- own owner: "hit", "other-player", "geometry" or "no-hit-part".
            missReason = missReason,
        })
    end

    local function handleGunFired(
        eventGun: any,
        eventOriginValue: any,
        endpointValue: any,
        hitPartValue: any
    ): ()
        if not runtime.active then
            return
        end
        local now: number = os.clock()
        compactPending(runtime.pendingGuns, now)
        local eventTool: Tool? = normalizeGun(eventGun)
        local eventOrigin: Vector3? = worldPosition(eventOriginValue)
        -- Match the OLDEST unconfirmed attempt whose tool and origin geometry
        -- agree with the signal. Iterating newest-first let a signal confirm
        -- a younger shot and feed a wrong latency into the adaptive horizon.
        local selectedIndex: number? = nil
        local fallbackIndex: number? = nil
        for index: number = 1, #runtime.pendingGuns do
            local pending: PendingGun = runtime.pendingGuns[index]
            if not pending.confirmedAt then
                local toolMatches: boolean = eventTool ~= nil
                    and eventTool == pending.tool
                local originMatches: boolean = eventOrigin ~= nil
                    and pending.origin ~= nil
                    and (eventOrigin - pending.origin).Magnitude <= 8
                if toolMatches and originMatches then
                    selectedIndex = index
                    break
                end
                if fallbackIndex == nil then
                    if toolMatches
                        and (eventOrigin == nil or pending.origin == nil) then
                        fallbackIndex = index
                    elseif eventTool == nil and originMatches then
                        fallbackIndex = index
                    end
                end
            end
        end
        if not selectedIndex then
            selectedIndex = fallbackIndex
        end
        if not selectedIndex then
            local character: Model? = LocalPlayer.Character
            local root: BasePart? = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
            local isLocalShooter: boolean = false
            if eventTool and eventTool.Parent == character then
                isLocalShooter = true
            elseif root and eventOrigin and (eventOrigin - root.Position).Magnitude <= 20 then
                isLocalShooter = true
            end
            if isLocalShooter then
                runtime.unmatchedGunSignals += 1
                appendEvent({kind = "gun", phase = "unmatched-signal",
                    serverTime = workspace:GetServerTimeNow(), pingMs = getPingMilliseconds()})
            end
            return
        end
        local pending: PendingGun = runtime.pendingGuns[selectedIndex]
        local latencyMs: number = math.max(0, (now - pending.activatedAt) * 1000)
        local target: Player? = pending.targetUserId
            and Players:GetPlayerByUserId(pending.targetUserId)
            or nil
        if target then
            local finalPoint: TrajectoryPoint? = captureTrajectoryPoint(
                target,
                pending.activatedAt,
                pending.pingMs
            )
            if finalPoint then
                table.insert(pending.targetTrajectory, finalPoint)
            end
        end
        local endpoint: Vector3? = worldPosition(endpointValue)
        local targetCharacter: Model? = target and target.Character
        local hitTarget: boolean = typeof(hitPartValue) == "Instance"
            and targetCharacter ~= nil
            and hitPartValue:IsDescendantOf(targetCharacter)
        -- Recorded at the moment the signal arrives, on the server clock, so
        -- the round trip can be measured without either engine estimate.
        pending.serverConfirmedAt = workspace:GetServerTimeNow()
        pending.confirmedServerOrigin = eventOrigin
        local engineNow: number?, dataNow: number? = readLatencyReadings()
        pending.rttEngineAtConfirmation = engineNow
        pending.rttDataAtConfirmation = dataNow
        if typeof(hitPartValue) == "Instance" then
            pcall(function(): ()
                pending.confirmedHitPart = string.sub(hitPartValue.Name, 1, 80)
                if hitPartValue:IsA("BasePart") then
                    pending.confirmedHitPartPosition = hitPartValue.Position
                    pending.confirmedHitPartSize = hitPartValue.Size
                end
            end)
        end
        if target then
            local root: BasePart? = getTargetRoot(target)
            local humanoid: Humanoid? = getTargetHumanoid(target)
            if root then
                local stateName: string? = nil
                if humanoid then
                    pcall(function(): ()
                        stateName = humanoid:GetState().Name
                    end)
                end
                pending.rootAtConfirmation = {
                    position = vectorArray(root.Position),
                    velocity = vectorArray(root.AssemblyLinearVelocity),
                    state = stateName,
                }
            end
            if humanoid then
                pending.targetHealthAtConfirmation = humanoid.Health
            end
        end
        if latencyMs >= 30 and latencyMs <= 450 then
            table.insert(runtime.freshGunLatency, {at = now, ms = latencyMs})
            if #runtime.freshGunLatency > 24 then table.remove(runtime.freshGunLatency, 1) end
            estimatesAt = -math.huge
        end
        addSample(runtime.gunAcceptance, latencyMs)
        runtime.sessionGunConfirmed += 1
        if hitTarget then
            runtime.sessionGunHitTarget += 1
        end
        -- v139.2: name the miss. The v139.1 session could only say "5 of 10
        -- confirmed shots hit"; the saved hit parts show the rest were not
        -- prediction errors at all: two landed on another player's
        -- HumanoidRootPart (the ray kept going past the murderer) and three
        -- stopped on map geometry behind the aim. Without this label the next
        -- session repeats the same archaeology.
        local missReason: string? = nil
        if hitTarget then
            missReason = "hit"
        elseif typeof(hitPartValue) == "Instance" then
            local otherOwner: any = nil
            pcall(function(): ()
                otherOwner = Players:GetPlayerFromCharacter(
                    hitPartValue:FindFirstAncestorOfClass("Model")
                )
            end)
            if otherOwner and otherOwner ~= target then
                missReason = "other-player"
            else
                missReason = "geometry"
            end
        else
            missReason = "no-hit-part"
        end
        pending.missReason = missReason
        if missReason ~= "hit" then
            runtime.sessionGunMisses = (runtime.sessionGunMisses or 0) + 1
            runtime.missReasons = runtime.missReasons or {}
            runtime.missReasons[missReason] =
                (runtime.missReasons[missReason] or 0) + 1
        end
        pending.confirmedAt = now
        pending.latencyMs = latencyMs
        pending.confirmedEndpoint = endpoint
        pending.confirmedHitTarget = hitTarget
        emitShot("shotConfirmation", {
            shotId = pending.shotId, kind = "gun", hitTarget = hitTarget,
            targetName = pending.targetName, latencyMs = latencyMs,
            endpoint = endpoint, evidence = "GunFired.hitPart",
        })
        ensureTrajectorySampler()
    end

    -- A body moving slower than this has no stable direction to project on,
    -- and a closest pass farther from the predicted root than this is another
    -- failure mode (wall, wrong body, teleport), not a lead error.
    local KNIFE_FEEDBACK_MIN_SPEED: number = 2.0
    local KNIFE_FEEDBACK_MAX_MISS_STUDS: number = 6.0
    local KNIFE_FEEDBACK_SAMPLE_LIMIT: number = 0.15

    -- The blade's own confirmation: where the body really was at the closest
    -- pass, projected on the velocity the throw was aimed with. Positive means
    -- the body was ahead of the aim (we under-led). This is the same quantity
    -- and the same sign convention the gun feedback uses, so the shared
    -- predictor can learn from knives with noteLeadError(seconds, "knife").
    local function knifeLeadErrorSeconds(track: KnifeTrack): number?
        local aimRoot: Vector3? = track.requestedRoot
        local approach: Vector3? = track.approachRoot
        if not aimRoot or not approach then
            return nil
        end
        local reference: Vector3? = track.aimVelocity
        if not reference then
            reference = track.approachVelocity
        end
        if not reference then
            return nil
        end
        local horizontal: Vector3 = Vector3.new(reference.X, 0, reference.Z)
        local speed: number = horizontal.Magnitude
        if speed < KNIFE_FEEDBACK_MIN_SPEED then
            return nil
        end
        local offset: Vector3 = approach - aimRoot
        local flat: Vector3 = Vector3.new(offset.X, 0, offset.Z)
        if flat.Magnitude > KNIFE_FEEDBACK_MAX_MISS_STUDS then
            return nil
        end
        local seconds: number = flat:Dot(horizontal) / (speed * speed)
        if not predictionMath.finite(seconds)
            or math.abs(seconds) > KNIFE_FEEDBACK_SAMPLE_LIMIT then
            return nil
        end
        return seconds
    end

    local finishKnifeTrack: (projectile: Instance, reason: string) -> ()
    local function stopKnifeSamplerIfIdle(): ()
        if next(runtime.tracks) == nil then
            disconnectFeatureConnection("MM2KnifeSampler")
        end
    end

    finishKnifeTrack = function(projectile: Instance, reason: string): ()
        local track: any = runtime.tracks[projectile]
        if not track then return end
        runtime.tracks[projectile] = nil
        if track.destroyConnection then track.destroyConnection:Disconnect() end
        local pending: any = track.pending
        if pending and pending.healthConnection then
            pending.healthConnection:Disconnect()
            pending.healthConnection = nil
        end
        local measuredSpeed: number? = median(track.speeds)
        local resolvedSpeed: number? = track.rawSpeed
        if not resolvedSpeed or resolvedSpeed < 24 or resolvedSpeed > 300 then
            resolvedSpeed = measuredSpeed
        end
        local validSpeed: boolean = resolvedSpeed ~= nil
            and resolvedSpeed >= 24 and resolvedSpeed <= 300
        local leadErrorSeconds: number? = track.localOwner and knifeLeadErrorSeconds(track) or nil
        if leadErrorSeconds and type(state.mm2Prediction) == "table"
            and type(state.mm2Prediction.noteLeadError) == "function" then
            pcall(state.mm2Prediction.noteLeadError, leadErrorSeconds, "knife")
        end
        if track.localOwner and validSpeed then
            addSample(runtime.knifeSpeed, resolvedSpeed :: number)
            runtime.sessionKnifeConfirmed += 1
        end
        local analysis: {[string]: any} = analyzeTargetTrajectory(
            track.targetTrajectory, track.pingMs, "knife", nil
        )
        -- Record even if there is no handle, valid speed, target or impact:
        -- missing information is not a reason to silently lose the throw.
        appendEvent({
            shotId = track.shotId,
            projectileId = track.projectileId,
            phase = "projectile-observed",
            kind = "knife",
            serverTime = workspace:GetServerTimeNow(),
            pingMs = track.pingMs,
            latencyMs = track.spawnDelayMs,
            speed = validSpeed and resolvedSpeed or nil,
            rawSpeed = track.rawSpeed,
            samples = #track.speeds,
            reason = reason,
            ownerName = track.ownerName,
            ownerUserId = track.ownerUserId,
            localOwner = track.localOwner,
            source = track.source,
            direction = track.direction,
            projectileTrajectory = track.projectileTrajectory,
            projectileSamplingSeconds = os.clock() - track.startedAt,
            targetUserId = track.targetUserId,
            targetName = track.targetName,
            targetState = analysis.initialState,
            targetJumped = analysis.jumped,
            targetTrajectory = track.targetTrajectory,
            targetHistory = #track.targetHistory > 0 and track.targetHistory or nil,
            observedDisplacement = analysis.displacement,
            constantVelocityResidual = analysis.constantVelocityResidual,
            horizontalLeadSeconds = analysis.horizontalLeadSeconds,
            verticalLeadSeconds = analysis.verticalLeadSeconds,
            pingBucket = analysis.pingBucket,
            bestMotionModel = analysis.bestMotionModel,
            motionModelErrors = analysis.motionModelErrors,
            evaluationSeconds = analysis.evaluationSeconds,
            closestApproachStuds = track.closestApproach,
            closestApproachAtMs = track.closestApproachAt,
            bodyRadiusStuds = track.bodyRadius,
            leadErrorSeconds = leadErrorSeconds,
            predictedRoot = track.requestedRoot and vectorArray(track.requestedRoot) or nil,
            approachRoot = track.approachRoot and vectorArray(track.approachRoot) or nil,
            approachAtMs = track.approachAt,
            aimLeadSeconds = track.aimLeadSeconds,
            targetHealthAtAim = pending and pending.targetHealthAtAim or nil,
            targetHealthAfter = pending and pending.targetHealthAfter or nil,
            targetHealthLatest = pending and pending.targetHealthLatest or nil,
            healthEvidenceScope = "client-observed health; not proof this projectile caused a change",
            passedThroughBody = track.closestApproach ~= nil and track.bodyRadius ~= nil
                and track.closestApproach <= track.bodyRadius or nil,
            geometryScope = "client-estimated closest approach, not server-confirmed impact",
        })
        stopKnifeSamplerIfIdle()
    end

    local function ensureKnifeSampler(): ()
        if featureConnections.MM2KnifeSampler then
            return
        end
        featureConnections.MM2KnifeSampler = TaskManager:Connect(function(
            _deltaTime: number
        ): ()
            local now: number = os.clock()
            local completed: {Instance} = {}
            for projectile: Instance, track: any in pairs(runtime.tracks) do
                if not projectile.Parent or now - track.startedAt >= 5 then
                    table.insert(completed, projectile)
                    continue
                end
                local position: Vector3? = projectilePosition(projectile)
                if position and track.previousPosition and track.previousAt then
                    local sampleDelta: number = now - track.previousAt
                    local displacement: number = (position - track.previousPosition).Magnitude
                    if sampleDelta >= 1 / 240 and displacement >= 0.01 then
                        local speed: number = displacement / sampleDelta
                        if speed >= 24 and speed <= 300 then
                            table.insert(track.speeds, speed)
                        end
                    end
                end
                if position then
                    track.previousPosition = position
                    track.previousAt = now
                    if now - track.lastProjectileSampleAt >= 1 / 30
                        and #track.projectileTrajectory < 160 then
                        table.insert(track.projectileTrajectory, {
                            dt = now - track.startedAt, position = vectorArray(position),
                        })
                        track.lastProjectileSampleAt = now
                    end
                    if track.targetUserId then
                        local target: Player? = Players:GetPlayerByUserId(
                            track.targetUserId
                        )
                        local body: BasePart? = target
                            and getTargetRoot(target)
                            or nil
                        if body then
                            local distance: number =
                                (position - body.Position).Magnitude
                            if not track.closestApproach
                                or distance < track.closestApproach then
                                track.closestApproach = distance
                                track.closestApproachAt =
                                    (now - track.startedAt) * 1000
                                -- v179: the pair that scores the throw. Until
                                -- now the knife only recorded HOW FAR the
                                -- blade passed; without the body position and
                                -- velocity there was no way to say WHICH WAY.
                                track.approachRoot = body.Position
                                track.approachVelocity =
                                    body.AssemblyLinearVelocity
                                track.approachAt =
                                    (now - track.startedAt) * 1000
                                -- Half-diagonal of the torso the blade has to
                                -- cross: a distance under it is a touch.
                                local size: Vector3 = body.Size
                                track.bodyRadius = 0.5 * math.max(
                                    size.X,
                                    math.max(size.Y, size.Z)
                                )
                            end
                        end
                    end
                end
                if track.targetUserId
                    and now - track.lastTrajectorySampleAt >= 1 / 30 then
                    local target: Player? = Players:GetPlayerByUserId(
                        track.targetUserId
                    )
                    local point: TrajectoryPoint? = target
                        and captureTrajectoryPoint(
                            target,
                            track.startedAt - track.spawnDelayMs / 1000,
                            track.pingMs
                        )
                        or nil
                    if point and #track.targetTrajectory < 120 then
                        table.insert(track.targetTrajectory, point)
                    end
                    track.lastTrajectorySampleAt = now
                end
            end
            for _, projectile: Instance in ipairs(completed) do
                finishKnifeTrack(projectile, "sample-window-complete")
            end
            -- v160: this task used to live for the whole session after the
            -- first knife, measuring an empty table 60 times a second. It is
            -- cheap per frame, but a permanent connection nothing can turn off
            -- is exactly the kind of cost that adds up. It retires when the
            -- last blade is gone and ensureKnifeSampler re-arms it on the next
            -- throw.
            if next(runtime.tracks) == nil then
                disconnectFeatureConnection("MM2KnifeSampler")
            end
        end, nil, "MM2 knife sampler")
    end

    local function resolveKnifeProjectile(projectile: Instance): ()
        if not runtime.active or runtime.tracks[projectile] then return end
        local sessionId: string = runtime.sessionId
        local now: number = os.clock()
        local projectileId: string = nextShotId()
        local position: Vector3? = projectilePosition(projectile)
        local rawSpeed: number? = nil
        local direction: any = nil
        pcall(function(): ()
            rawSpeed = tonumber(projectile:GetAttribute("ThrowSpeed"))
            direction = projectile:GetAttribute("Direction")
        end)
        if rawSpeed and not finite(rawSpeed) then rawSpeed = nil end
        local directionArray: any = nil
        if typeof(direction) == "Vector3" and finite(direction.X)
            and finite(direction.Y) and finite(direction.Z) then
            directionArray = vectorArray(direction)
        end
        local track: any = {
            shotId = projectileId,
            projectileId = projectileId,
            startedAt = now,
            previousAt = now,
            previousPosition = position,
            lastProjectileSampleAt = now,
            projectileTrajectory = position and {{dt = 0, position = vectorArray(position)}} or {},
            speeds = {},
            rawSpeed = rawSpeed,
            direction = directionArray,
            spawnDelayMs = 0,
            pingMs = getPingMilliseconds(),
            targetTrajectory = {},
            targetHistory = {},
            lastTrajectorySampleAt = now,
        }
        runtime.sessionKnifeObserved += 1
        runtime.tracks[projectile] = track
        appendEvent({kind = "knife", phase = "projectile-spawn", shotId = projectileId,
            projectileId = projectileId, serverTime = workspace:GetServerTimeNow(),
            pingMs = track.pingMs, origin = position and vectorArray(position) or nil,
            direction = directionArray, rawSpeed = rawSpeed,
            evidence = "client-observed ThrowingKnife tag"})
        track.destroyConnection = projectile.Destroying:Connect(function(): ()
            finishKnifeTrack(projectile, "destroyed")
        end)
        ensureKnifeSampler()
        -- HandleLink may replicate late. Sampling begins immediately, even for
        -- another player or a projectile whose link never arrives.
        task.spawn(function(): ()
            local linkedHandle: Instance? = nil
            for _attempt: number = 1, 20 do
                if not runtime.active or runtime.sessionId ~= sessionId
                    or runtime.tracks[projectile] ~= track or not projectile.Parent then return end
                local link: Instance? = projectile:FindFirstChild("HandleLink", true)
                if link and link:IsA("ObjectValue") and link.Value then
                    linkedHandle = link.Value
                    break
                end
                task.wait(0.05)
            end
            if not linkedHandle or runtime.tracks[projectile] ~= track then return end
            local owner: Player? = nil
            local linkedTool: Tool? = nil
            pcall(function(): ()
                linkedTool = linkedHandle:FindFirstAncestorOfClass("Tool") :: Tool?
                local character: Model? = linkedHandle:FindFirstAncestorOfClass("Model") :: Model?
                if character then owner = Players:GetPlayerFromCharacter(character) end
            end)
            track.ownerName = owner and owner.Name or nil
            track.ownerUserId = owner and owner.UserId or nil
            track.localOwner = owner == LocalPlayer
                or (linkedTool ~= nil and runtime.observedTools[linkedTool] == true)
            compactPending(runtime.pendingKnives, os.clock())
            local selectedIndex: number? = nil
            local fallbackIndex: number? = nil
            for index: number = 1, #runtime.pendingKnives do
                local pending: PendingKnife = runtime.pendingKnives[index]
                local tool: Tool? = pending.tool
                if tool then
                    local handle: Instance? = tool:FindFirstChild("Handle")
                    if linkedHandle == handle or linkedHandle:IsDescendantOf(tool) then
                        if pending.attemptCounted then selectedIndex = index; break end
                        fallbackIndex = fallbackIndex or index
                    end
                end
            end
            selectedIndex = selectedIndex or fallbackIndex
            if selectedIndex then
                local pending: any = table.remove(runtime.pendingKnives, selectedIndex)
                track.pending = pending
                track.shotId = pending.shotId
                track.localOwner = true
                track.ownerName = LocalPlayer.Name
                track.ownerUserId = LocalPlayer.UserId
                track.source = pending.source
                track.spawnDelayMs = math.max(0, (now - pending.activatedAt) * 1000)
                track.pingMs = pending.pingMs
                track.targetUserId = pending.targetUserId
                track.targetName = pending.targetName
                track.requestedAim = pending.requestedAim
                track.requestedRoot = pending.requestedRoot
                track.aimVelocity = pending.aimVelocity
                track.aimLeadSeconds = pending.aimLeadSeconds
                track.activatedAt = pending.activatedAt
                track.targetTrajectory = pending.targetTrajectory
                track.targetHistory = pending.targetHistory or {}
                addSample(runtime.knifeSpawnDelay, track.spawnDelayMs)
                if not pending.attemptCounted then
                    runtime.sessionKnifeAttempts += 1
                    emitShot("authoringShot", {shotId = pending.shotId, kind = "knife",
                        toolName = pending.tool.Name, originPos = pending.origin,
                        aimPos = pending.requestedAim, targetName = pending.targetName,
                        eventSource = "observed-projectile"})
                end
                emitShot("shotConfirmation", {shotId = pending.shotId, kind = "knife",
                    evidence = "projectile-observed", targetName = pending.targetName})
            end
            appendEvent({kind = "knife", phase = "projectile-linked", shotId = track.shotId,
                projectileId = projectileId, serverTime = workspace:GetServerTimeNow(),
                pingMs = track.pingMs, ownerName = track.ownerName,
                ownerUserId = track.ownerUserId, localOwner = track.localOwner,
                targetName = track.targetName, source = track.source})
        end)
    end

    local function isGun(tool: Tool): boolean
        return tool.Name == "Gun"
            or CollectionService:HasTag(tool, "Weapon_Gun")
            or tool:FindFirstChild("Shoot") ~= nil
    end

    local function isKnife(tool: Tool): boolean
        return tool.Name == "Knife"
            or CollectionService:HasTag(tool, "Weapon_Knife")
            or (tool:FindFirstChild("Events") ~= nil
                and tool.Events:FindFirstChild("KnifeThrown") ~= nil)
    end

    -- One constructor for every pending shot. The activation observer and the
    -- authored-shot path used to build this table separately, and on
    -- 2026-10-18 the authored copy was missing the health watcher and the
    -- server-clock pair: 13 confirmations, healthAtAim nil on all of them and
    -- no serverEchoMs. Duplicating the record was the bug; there is one now.
    local function beginPendingShot(kind: string, entry: any, target: Player?): any
        local now: number = entry.activatedAt or os.clock()
        entry.activatedAt = now
        entry.serverActivatedAt = workspace:GetServerTimeNow()
        entry.targetUserId = target and target.UserId or entry.targetUserId
        entry.targetName = target and target.Name or entry.targetName
        if entry.targetTrajectory == nil then
            entry.targetTrajectory = {}
            if target then
                local point: TrajectoryPoint? = captureTrajectoryPoint(
                    target,
                    now,
                    entry.pingMs or 0
                )
                if point then
                    table.insert(entry.targetTrajectory, point)
                end
            end
        end
        if entry.targetHistory == nil then
            entry.targetHistory = captureTargetHistory(target, now)
        end
        entry.lastTrajectorySampleAt = entry.lastTrajectorySampleAt or now
        watchPendingHealth(entry, target)
        local queue: {any} = kind == "gun"
                and runtime.pendingGuns
            or runtime.pendingKnives
        table.insert(queue, entry)
        compactPending(queue, now)
        ensureTrajectorySampler()
        return entry
    end

    local function observeTool(tool: Tool): ()
        if runtime.observedTools[tool] then
            return
        end
        local gun: boolean = isGun(tool)
        local knife: boolean = isKnife(tool)
        if not gun and not knife then
            return
        end
        runtime.observedTools[tool] = true
        trackConnection(tool.Activated:Connect(function(): ()
            if not runtime.active then
                return
            end
            local now: number = os.clock()
            local requestedAim: Vector3? = getRequestedAim()
            local pingMs: number = getPingMilliseconds()
            local target: Player? = gun
                    and findMurderer()
                or findKnifeAnalysisTarget(requestedAim)
            local targetTrajectory: {TrajectoryPoint} = {}
            if target then
                local initialPoint: TrajectoryPoint? = captureTrajectoryPoint(
                    target,
                    now,
                    pingMs
                )
                if initialPoint then
                    table.insert(targetTrajectory, initialPoint)
                end
            end
            local shotId: string = nextShotId()
            appendEvent({shotId = shotId, kind = gun and "gun" or "knifeActivation",
                phase = gun and "attempt" or "activation",
                serverTime = workspace:GetServerTimeNow(), pingMs = pingMs,
                targetName = target and target.Name or nil})
            emitShot("authoringShot", {shotId = shotId, kind = gun and "gun" or "knifeActivation",
                toolName = tool.Name, originPos = toolOrigin(tool), aimPos = requestedAim,
                targetName = target and target.Name or nil, eventSource = "tool-activation"})
            if gun then
                runtime.sessionGunAttempts += 1
                beginPendingShot("gun", {
                    shotId = shotId,
                    source = "native-activation",
                    attemptCounted = true,
                    tool = tool,
                    activatedAt = now,
                    origin = toolOrigin(tool),
                    requestedAim = requestedAim,
                    pingMs = pingMs,
                    targetTrajectory = targetTrajectory,
                }, target)
            elseif knife then
                runtime.rawKnifeActivations += 1
                beginPendingShot("knife", {
                    shotId = shotId,
                    attemptCounted = false,
                    tool = tool,
                    activatedAt = now,
                    origin = toolOrigin(tool),
                    requestedAim = requestedAim,
                    pingMs = pingMs,
                    targetTrajectory = targetTrajectory,
                }, target)
            end
        end))
    end

    local function observeContainer(container: Instance?): ()
        if not container then
            return
        end
        for _, child: Instance in ipairs(container:GetChildren()) do
            if child:IsA("Tool") then
                observeTool(child)
            end
        end
        trackConnection(container.ChildAdded:Connect(function(child: Instance): ()
            if child:IsA("Tool") then
                observeTool(child)
            end
        end))
    end

    local function installGunConfirmation(generation: number): ()
        local function current(): boolean
            return runtime.active and runtime.observationGeneration == generation
        end
        task.spawn(function(): ()
            local clientServices: Instance? = nil
            local weaponModule: Instance? = nil
            for _attempt: number = 1, 20 do
                if not current() then
                    return
                end
                clientServices = game:GetService("ReplicatedStorage")
                    :FindFirstChild("ClientServices")
                weaponModule = clientServices
                    and clientServices:FindFirstChild("WeaponService")
                if weaponModule then
                    break
                end
                task.wait(0.25)
            end
            if not weaponModule then
                warn(trajectoryLogPrefix .. " WeaponService did not appear; Knife remains active.")
                return
            end
            local loaded: boolean, weaponService: any = pcall(
                state.requireModule,
                weaponModule
            )
            if not current() then return end
            if not loaded or type(weaponService) ~= "table" then
                warn(
                    trajectoryLogPrefix .. " Could not observe WeaponService: "
                        .. tostring(weaponService)
                )
                return
            end
            pcall(function(): ()
                local signal: any = weaponService.KnifeThrown and weaponService.KnifeThrown.Event
                if not signal or type(signal.Connect) ~= "function" then return end
                trackConnection(signal:Connect(function(): ()
                    if not current() then return end
                    local knife: Tool? = getPlayerWeapon(LocalPlayer, "Knife", true)
                    if not knife or knife.Parent ~= LocalPlayer.Character then return end
                    local aim: Vector3? = getRequestedAim()
                    controller:noteAuthoredShot({
                        kind = "knife", tool = knife, toolName = knife.Name,
                        originPos = toolOrigin(knife), aimPos = aim,
                        target = findKnifeAnalysisTarget(aim), source = "native-throw-event",
                        settings = {mode = "Manual", aimScope = "mouse at input; actual redirected aim may differ"},
                    })
                end))
            end)
            local connected: boolean, connection: any = pcall(function(): any
                return weaponService.GunFired.OnClientEvent:Connect(function(...: any): ()
                    if current() then handleGunFired(...) end
                end)
            end)
            if connected and connection then
                trackConnection(connection :: RBXScriptConnection)
                print(trajectoryLogPrefix .. " GunFired confirmation connected.")
            else
                warn(
                    trajectoryLogPrefix .. " GunFired no es compatible: "
                        .. tostring(connection)
                )
            end
        end)
    end

    controller = {} :: Controller

    function controller:prepare(): ()
        if not runtime.historyLoaded then
            runtime.historyLoaded = true
            loadSavedHistory() -- read-only; the backup still waits for Yes
        end
    end

    function controller:start(): ()
        local states: any = type(configData) == "table" and configData.states or nil
        if not states or states["MM2.Calibration.Consent"] ~= true then
            return
        end
        if runtime.active then
            return
        end

        if not GAME_CHECK.MM2Active then
            warn(trajectoryLogPrefix .. " Inicio omitido fuera de MM2.")
            return
        end
        runtime.active = true
        runtime.observationGeneration += 1
        local generation: number = runtime.observationGeneration
        runtime.startedAt = os.clock()
        runtime.startedAtUnix = os.time()
        self:prepare()
        -- The predictor may load after this adapter: retry briefly instead of
        -- dropping what the previous matches taught it.
        if type(task) == "table" and type(task.spawn) == "function" then
            task.spawn(function(): ()
                for _attempt: number = 1, 20 do
                    if not runtime.active or runtime.observationGeneration ~= generation then return end
                    if applyLearnedSeeds() then return end
                    task.wait(0.5)
                end
            end)
        end
        observeContainer(LocalPlayer:FindFirstChildOfClass("Backpack"))
        observeContainer(LocalPlayer.Character)
        trackConnection(LocalPlayer.CharacterAdded:Connect(function(
            character: Model
        ): ()
            observeContainer(character)
        end))
        trackConnection(
            CollectionService:GetInstanceAddedSignal("ThrowingKnife"):Connect(
                resolveKnifeProjectile
            )
        )
        pcall(function(): ()
            for _, projectile: Instance in ipairs(CollectionService:GetTagged("ThrowingKnife")) do
                resolveKnifeProjectile(projectile)
            end
        end)
        installGunConfirmation(generation)
        print(trajectoryLogPrefix .. " Passive calibration started in the background.")
    end

    local function clearHistory(): ()
        runtime.gunAcceptance = newStats()
        runtime.knifeSpeed = newStats()
        runtime.knifeSpawnDelay = newStats()
        runtime.motionBuckets = {}
        runtime.events = {}
        runtime.archivedEvents = 0
        runtime.archiveFiles = {}
        runtime.archiveSequence = 0
        runtime.freshGunLatency = {}
        estimatesCache = nil
        estimatesAt = -math.huge
        runtime.sessionGunAttempts = 0
        runtime.sessionGunConfirmed = 0
        runtime.sessionKnifeAttempts = 0
        runtime.sessionKnifeConfirmed = 0
        runtime.sessionKnifeObserved = 0
        runtime.rawKnifeActivations = 0
        runtime.unmatchedGunSignals = 0
        runtime.sessionStabAttempts = 0
        runtime.startedAt = os.clock()
        runtime.startedAtUnix = os.time()
        for _, track in pairs(runtime.tracks) do
            if track.destroyConnection then track.destroyConnection:Disconnect() end
        end
        for _, queue in ipairs({runtime.pendingGuns, runtime.pendingKnives}) do
            for _, pending in ipairs(queue) do
                if pending.healthConnection then pending.healthConnection:Disconnect() end
            end
        end
        table.clear(runtime.tracks)
        disconnectFeatureConnection("MM2TrajectorySampler")
        runtime.sessionId = HttpService:GenerateGUID(false)
        runtime.shotSequence = 0
        table.clear(runtime.pendingGuns)
        table.clear(runtime.pendingKnives)
    end

    local function consentValue(): boolean?
        local states: any = type(configData) == "table" and configData.states or nil
        if not states then
            return nil
        end
        local value: any = states["MM2.Calibration.Consent"]
        if value == true then return true end
        if value == false then return false end
        return nil
    end

    function controller:getConsent(): boolean?
        return consentValue()
    end

    -- Yes starts observation and attempts a save. No (or unanswered) stops
    -- observation and writes without deleting any prior telemetry or backups.
    function controller:setConsent(value: boolean?): boolean
        local nextValue: boolean? = nil
        if value == true then
            nextValue = true
        elseif value == false then
            nextValue = false
        end
        if type(configData) == "table" and configData.states then
            configData.states["MM2.Calibration.Consent"] = nextValue
        end
        if type(host.queueConfigSave) == "function" then
            pcall(host.queueConfigSave)
        end
        if nextValue == true then
            self:start()
            if not runtime.active then return false end
            runtime.dirty = true
            local generation: number = runtime.observationGeneration
            -- The call is synchronous until it reaches the writer: capture
            -- whether this consent save will be coalesced rather than failed.
            local queued: boolean = runtime.snapshotInProgress
            local saved: boolean = saveSnapshot("consent")
            -- A No/Yes while an executor write yielded started a newer
            -- recorder. The old call must never tear that recorder down.
            if runtime.observationGeneration ~= generation then return saved or queued end
            if not saved and not queued then
                runtime.dirty = false
                self:destroy()
            end
            return saved or queued
        end
        runtime.saveScheduled = false
        runtime.dirty = false
        if runtime.active then self:destroy() end
        return true
    end

    function controller:save(reason: string?): boolean
        -- BindToClose callbacks outlive a reinjected menu. Once this
        -- calibration is retired, it must not overwrite the newer session.
        if not runtime.active then
            return false
        end
        local saved: boolean = saveSnapshot(reason or "manual")
        return saved
    end

    function controller:reset(): ()
        if consentValue() ~= true or not runtime.active or runtime.persistenceBlocked then return end
        -- Use the same conflict checks and serialized writer as every other
        -- snapshot. Deleting the file out of band lets an older yielding save
        -- resurrect cleared history and makes the next save look conflicted.
        clearHistory()
        runtime.revision += 1
        runtime.dirty = true
        local queued: boolean = runtime.snapshotInProgress
        local saved: boolean = saveSnapshot("reset")
        if saved or queued then
            print(trajectoryLogPrefix .. " History cleared.")
        else
            warn(trajectoryLogPrefix .. " Cleared in memory; the new snapshot could not be saved.")
        end
    end

    function controller:getEstimates(): Estimates
        return estimates()
    end

    -- Separate feedback event: never count an echo as another authored shot
    -- or use endpoint-to-client-position distance as proof of a server miss.
    function controller:noteTracerData(info: any): ()
        if not runtime.active or type(info) ~= "table" then return end
        local function validVector(value: any): boolean
            return typeof(value) == "Vector3"
                and predictionMath.finite(value.X) and predictionMath.finite(value.Y)
                and predictionMath.finite(value.Z) and value.Magnitude < 1e7
        end
        if not validVector(info.origin) or not validVector(info.endpoint) then return end
        local function pack(value: Vector3): {number}
            return {value.X, value.Y, value.Z}
        end
        local shotId: string? = nil
        local now: number = os.clock()
        for index: number = #runtime.pendingGuns, 1, -1 do
            local pending: PendingGun = runtime.pendingGuns[index]
            if now - pending.activatedAt <= 2.5 and pending.origin
                and (pending.origin - info.origin).Magnitude <= 8 then
                shotId = pending.shotId
                break
            end
        end
        local target: any = info.target
        local targetPosition: Vector3? = validVector(info.targetPosition) and info.targetPosition or nil
        local path: string? = nil
        local hitTarget: boolean? = nil
        if typeof(info.hitPart) == "Instance" then
            pcall(function(): () path = string.sub(info.hitPart:GetFullName(), 1, 512) end)
            if target and target.Character then
                hitTarget = info.hitPart:IsDescendantOf(target.Character)
            end
        end
        appendEvent({kind = "gun", phase = "tracer-data", shotId = shotId,
            serverTime = workspace:GetServerTimeNow(), pingMs = getPingMilliseconds(),
            origin = pack(info.origin), endpoint = pack(info.endpoint),
            shotRange = (info.endpoint - info.origin).Magnitude,
            targetUserId = target and target.UserId or nil,
            targetName = target and target.Name or nil,
            observedTargetPosition = targetPosition and pack(targetPosition) or nil,
            endpointToObservedTarget = targetPosition and (info.endpoint - targetPosition).Magnitude or nil,
            targetPositionScope = "client-observed-at-GunFired-receipt; not server impact-time position",
            hitPartPath = path, hitTarget = hitTarget, evidence = "GunFired endpoint/hitPart",
        })
    end

    -- A shot the client refused. Recorded so the blocker that the server
    -- respects (invisible wall, barrier, tagged part) can be identified
    -- instead of being inferred from a miss. Throttled: a held auto-shoot
    -- would otherwise flood the event ring.
    function controller:noteBlockedShot(blocker: any): ()
        if not runtime.active or type(blocker) ~= "table" then
            return
        end
        local now: number = os.clock()
        if now - runtime.lastBlockedAt < 1 then
            return
        end
        runtime.lastBlockedAt = now
        appendEvent({
            kind = "gun",
            phase = "blocked",
            serverTime = workspace:GetServerTimeNow(),
            pingMs = getPingMilliseconds(),
            -- v139.3: the refusal carries its own reason (such as "wall"),
            -- so a calibration session can tell a real barrier apart from a
            -- policy decision that cost a shot.
            reason = type(blocker.reason) == "string" and blocker.reason or "wall",
            blockedName = type(blocker.name) == "string" and blocker.name or nil,
            blockedTransparency = tonumber(blocker.transparency),
            blockedCanCollide = blocker.canCollide == true,
            blockedSkipped = blocker.skipped == true,
            blockedDistance = tonumber(blocker.distance),
        })
    end

    function controller:noteAuthoredShot(info: any): ()
        if not runtime.active or type(info) ~= "table" then
            return
        end
        local kind: string = tostring(info.kind or "gun")
        local shotId: string = nextShotId()
        local now: number = os.clock()
        local pingMs: number = getPingMilliseconds()
        local target: Player? =
            info.target and info.target.Character ~= nil and info.target or nil
        -- Captured before the authored event so the record carries the window
        -- the predictor actually had, not a reconstruction.
        local targetHistory: {HistoryPoint} = captureTargetHistory(target, now)
        if kind ~= "stab" then
            appendEvent({kind = kind, shotId = shotId, phase = "authored",
                serverTime = workspace:GetServerTimeNow(), clock = now,
                pingMs = pingMs,
                settings = info.settings, source = info.source or "menu",
                origin = typeof(info.originPos) == "Vector3" and vectorArray(info.originPos) or nil,
                endpoint = typeof(info.aimPos) == "Vector3" and vectorArray(info.aimPos) or nil,
                targetUserId = target and target.UserId or nil,
                targetName = target and target.Name or nil,
                targetHistory = #targetHistory > 0 and targetHistory or nil})
        end
        local targetTrajectory: {TrajectoryPoint} = {}
        if target then
            local initialPoint: TrajectoryPoint? = captureTrajectoryPoint(
                target,
                now,
                pingMs
            )
            if initialPoint then
                table.insert(targetTrajectory, initialPoint)
            end
        end
        if kind == "stab" then
            runtime.sessionStabAttempts += 1
            local targetRoot: BasePart? = getTargetRoot(target)
            local localRoot: BasePart? =
                LocalPlayer.Character
                and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                :: BasePart?
            local distance: number? = targetRoot
                and localRoot
                and (targetRoot.Position - localRoot.Position).Magnitude
            appendEvent({
                kind = "stab", shotId = shotId, phase = "attempt",
                serverTime = workspace:GetServerTimeNow(),
                pingMs = pingMs,
                distance = distance and math.floor(distance * 10 + 0.5) / 10 or nil,
                targetUserId = target and target.UserId or nil,
                targetName = target and target.Name or nil,
                targetState = targetTrajectory[1]
                    and targetTrajectory[1].humanoidState
                    or nil,
                targetTrajectory = #targetTrajectory > 0 and targetTrajectory or nil,
                targetHistory = #targetHistory > 0 and targetHistory or nil,
            })
        else
            local isGun: boolean = kind ~= "knife"
            local authoredTool: Tool? = nil
            if typeof(info.tool) == "Instance" and info.tool:IsA("Tool") then
                authoredTool = info.tool :: Tool
            end

            if isGun or authoredTool ~= nil then
                if isGun then
                    local countedActivation: boolean = false
                    if info.source == "native-redirect" and authoredTool then
                        -- Tool.Activated and the redirected native packet are
                        -- two observations of one click. Keep both events but
                        -- retire the tentative pending entry so its muzzle
                        -- cannot steal the CFrame echo or double-count it.
                        for index: number = #runtime.pendingGuns, 1, -1 do
                            local pending: any = runtime.pendingGuns[index]
                            local age: number = now - (pending.activatedAt or now)
                            if pending.source == "native-activation" and pending.tool == authoredTool
                                and not pending.confirmedAt and age >= 0 and age <= 0.3 then
                                if pending.healthConnection then pending.healthConnection:Disconnect() end
                                table.remove(runtime.pendingGuns, index)
                                countedActivation = true
                                break
                            end
                        end
                    end
                    if not countedActivation then runtime.sessionGunAttempts += 1 end
                else
                    runtime.sessionKnifeAttempts += 1
                    if info.source == "native-throw-event" then
                        -- Tool.Activated can precede the game's actual throw
                        -- signal and also occurs for stabs. Retire its matching
                        -- tentative record so a later projectile cannot reuse
                        -- it as a second throw or inherit a stale health watch.
                        for index: number = #runtime.pendingKnives, 1, -1 do
                            local pending: any = runtime.pendingKnives[index]
                            local age: number = now - (pending.activatedAt or now)
                            if not pending.attemptCounted and pending.tool == authoredTool
                                and age >= 0 and age <= 0.3 then
                                if pending.healthConnection then pending.healthConnection:Disconnect() end
                                table.remove(runtime.pendingKnives, index)
                                break
                            end
                        end
                    end
                end
                beginPendingShot(isGun and "gun" or "knife", {
                    shotId = shotId,
                    attemptCounted = true,
                    source = info.source or "menu",
                    tool = authoredTool,
                    shotMode = type(info.settings) == "table"
                            and info.settings.mode
                        or (info.silent and "Silent" or nil),
                    silentSpawn = info.variant,
                    activatedAt = now,
                    origin = info.originPos,
                    requestedAim = info.aimPos,
                    -- v179: only the knife author fills these in.
                    requestedRoot = typeof(info.aimRoot) == "Vector3"
                            and info.aimRoot
                        or nil,
                    aimVelocity = typeof(info.aimVelocity) == "Vector3"
                            and info.aimVelocity
                        or nil,
                    aimLeadSeconds = predictionMath.finite(info.leadSeconds)
                            and info.leadSeconds
                        or nil,
                    pingMs = pingMs,
                    targetTrajectory = targetTrajectory,
                    targetHistory = targetHistory,
                }, target)
            end
        end

        if type(state.emitGameBridgeEvent) == "function" then
            emitShot("authoringShot", {
                shotId = shotId,
                eventSource = "authored",
                settings = info.settings,
                kind = kind,
                toolName = tostring(info.toolName or (kind == "knife" and "Knife" or "Gun")),
                originPos = info.originPos,
                aimPos = info.aimPos,
                targetName = target and target.Name or nil,
                silent = info.silent == true,
                variant = info.variant,
                offset = info.offset,
            })
        end
    end

    function controller:status(): string
        local current: Estimates = estimates()
        local knifeText: string = current.knifeSpeed
                and string.format("%.2f studs/s", current.knifeSpeed)
            or "learning"
        local bucketCount: number = 0
        for _key: string in pairs(runtime.motionBuckets) do
            bucketCount += 1
        end
        local consent: boolean? = consentValue()
        local consentText: string = consent == true
                and ((runtime.persistenceBlocked or type(environment.writefile) ~= "function")
                    and "saving unavailable; see console" or "giving calibration")
            or (consent == false and "not giving calibration")
            or "calibration not answered"
        return string.format(
            "MM2 session observations · guns %d · knives %d · motion buckets %d · knife %s · %s",
            runtime.sessionGunConfirmed,
            runtime.sessionKnifeConfirmed,
            bucketCount,
            knifeText,
            consentText
        )
    end

    function controller:destroy(): ()
        if not runtime.active then
            return
        end
        -- Retire pending async service loads before any save can yield.
        runtime.observationGeneration += 1
        if consentValue() == true then
            local projectiles: {Instance} = {}
            for projectile: Instance in pairs(runtime.tracks) do table.insert(projectiles, projectile) end
            for _, projectile: Instance in ipairs(projectiles) do
                finishKnifeTrack(projectile, "menu-unload")
            end
        end
        if runtime.dirty then saveSnapshot("module-destroy") end
        runtime.active = false
        disconnectFeatureConnection("MM2TrajectorySampler")
        disconnectFeatureConnection("MM2KnifeSampler")
        if runtime.trajectorySampler then
            runtime.trajectorySampler:Disconnect()
            runtime.trajectorySampler = nil
        end
        for projectile: Instance, track: KnifeTrack in pairs(runtime.tracks) do
            if track.destroyConnection then
                track.destroyConnection:Disconnect()
            end
            if track.pending and track.pending.healthConnection then
                track.pending.healthConnection:Disconnect()
            end
            runtime.tracks[projectile] = nil
        end
        for _, connection: RBXScriptConnection in ipairs(runtime.connections) do
            connection:Disconnect()
        end
        table.clear(runtime.connections)
        for _, queue in ipairs({runtime.pendingGuns, runtime.pendingKnives}) do
            for _, pending in ipairs(queue) do
                if pending.healthConnection then pending.healthConnection:Disconnect() end
            end
            table.clear(queue)
        end
        table.clear(runtime.observedTools)
    end

    return controller
end

local trajectoryCalibration: any = createTrajectoryCalibration()
state.mm2TrajectoryCalibration = trajectoryCalibration
-- Read existing history to protect it against conflicting writers, but do not
-- observe or write anything until the player explicitly agrees.
trajectoryCalibration:prepare()
local calibrationPromptLive: boolean = true
local calibrationStates: any = type(configData) == "table" and configData.states or {}
local rememberedCalibration: boolean = calibrationStates["MM2.Calibration.DontShowAgain"] == true
    and type(calibrationStates["MM2.Calibration.Consent"]) == "boolean"
if rememberedCalibration then
    if calibrationStates["MM2.Calibration.Consent"] == true then
        if not trajectoryCalibration:setConsent(true) then
            notify("Calibration could not save; check the console and executor file support.")
        end
    end
else
    -- Legacy profiles did not have the checkbox, so their old answer must not
    -- silently become a remembered choice in this version.
    calibrationStates["MM2.Calibration.Consent"] = nil
    task.delay(3, function(): ()
        if not calibrationPromptLive
            or (type(state.ownsRuntimeData) == "function" and not state.ownsRuntimeData()) then
            return
        end
        if type(state.confirmDialog) ~= "function" then return end
        local function answer(value: boolean, remember: boolean): ()
            if not calibrationPromptLive
                or (type(state.ownsRuntimeData) == "function" and not state.ownsRuntimeData()) then
                return
            end
            calibrationStates["MM2.Calibration.DontShowAgain"] = remember == true
            local saved: boolean = trajectoryCalibration:setConsent(value)
            if value then
                if saved then
                    notify("Calibration ON: saving observed MM2 knife and shot data to Wurst/Telemetry.")
                else
                    notify("Calibration could not save; check the console and executor file support.")
                end
            else
                notify("Calibration OFF: no new data will be recorded; previous files are kept.")
            end
        end
        state.confirmDialog({
            title = "Give your calibration?",
            message = "Would you like to save the MM2 knives and shots your client observes to your executor workspace for analysis? Previous files are kept if you choose No.",
            yes = "Yes",
            no = "No",
            rememberLabel = "Don't Show Again",
            onYes = function(remember: boolean): () answer(true, remember) end,
            onNo = function(remember: boolean): () answer(false, remember) end,
        })
    end)
end

pcall(function(): ()
    if type((game :: any).BindToClose) == "function" then
        game:BindToClose(function(): ()
            if type(trajectoryCalibration.save) == "function" then
                pcall(trajectoryCalibration.save, trajectoryCalibration, "close")
            end
        end)
    end
end)

local function stop(): ()
    calibrationPromptLive = false
    trajectoryCalibration:destroy()
end

return {
    trajectoryCalibration = trajectoryCalibration,
    stop = stop,
}
end

function Module.init(_runtime: any): any
    state.mm2Parts = state.mm2Parts or {}
    state.mm2Parts.Calibration = buildPart
    Module.Initialized = true
    return Module
end

function Module.destroy(): ()
    if state.mm2Parts then
        state.mm2Parts.Calibration = nil
    end
    Module.Initialized = false
end

return Module
