-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- The per-frame scheduler every module registers its work with.

return function(deps: any): any
local PRODUCT: any = deps.PRODUCT
local RunService: any = deps.RunService
local state: any = deps.state
local warn: any = deps.warn

type TaskHandle = {
    Connected: boolean,
    Disconnect: (self: TaskHandle) -> (),
    label: string,
}

type ScheduledTask = {
    callback: (...any) -> (),
    handle: TaskHandle,
    failures: number,
    label: string,
    costMs: number,
    calls: number,
    warned: boolean,
}

-- Scheduler callbacks are timed individually. These elapsed durations can
-- include yielding/scheduling delays and cannot by themselves prove why a
-- frame was long. The frame interval and the maximum callback are reported
-- separately; no frame is attributed to whichever callback happens to run next.
local TASK_WARN_MS: number = 3
local PERFORMANCE_EVERY: number = 0.5

local TaskManager: any = {
    tasks = {} :: {ScheduledTask},
    renderTasks = {} :: {ScheduledTask},
    taskCount = 0,
    renderCount = 0,
    nextId = 0,
    connection = nil :: RBXScriptConnection?,
    renderConnection = nil :: RBXScriptConnection?,
    tasksMs = 0,
    renderMs = 0,
}

state.performance = {
    fps = 60,
    frameMs = 1000 / 60,
    tasksMs = 0,
    renderMs = 0,
    taskCount = 0,
    renderCount = 0,
    slowestTask = nil :: (string | nil),
    slowestMs = 0,
    -- Heartbeat intervals and callback durations are independent measurements.
    spikeMs = 0,
    spikeCount = 0,
    spikeAgo = -1,
    spikeAt = nil :: (number | nil),
    spikeWarnedAt = nil :: (number | nil),
    worstSpikeMs = 0,
    peakTask = nil :: (string | nil),
    peakTaskMs = 0,
    peakTaskPhase = nil :: (string | nil),
    peakTaskAt = nil :: (number | nil),
    observedSince = os.clock(),
}

local function describeTask(callback: any): string
    -- "n" is the inferred function name (usually present for a named local
    -- function), "s" is the chunk/source. A chunk path ("something/file.rs:12")
    -- is not a module name, so those are skipped instead of filling the
    -- performance report with noise.
    for _, kind: string in ipairs({"n", "s"}) do
        local ok: boolean, info: any = pcall(debug.info, callback, kind)
        if ok and type(info) == "string" and info ~= "" then
            local name: string = tostring(info)
            if not string.find(name, "/", 1, true)
                and not string.find(name, "@", 1, true)
                and string.find(name, ".rs:", 1, true) == nil then
                if #name > 64 then
                    name = string.sub(name, 1, 64)
                end
                return name
            end
        end
    end
    return "task"
end

-- Swap-remove keeps the buckets as dense arrays, so the per-frame loop is an
-- ipairs over contiguous memory instead of pairs over a hash with holes.
local function removeFromBucket(bucket: {ScheduledTask}, index: number): ()
    local last: number = #bucket
    if index ~= last then
        bucket[index] = bucket[last]
        bucket[last].handle.index = index
    end
    bucket[last] = nil
end

function TaskManager:Connect(
    callback: (...any) -> (),
    phase: string?,
    label: string?
): TaskHandle
    self.nextId += 1
    local bucket: {ScheduledTask} = phase == "render"
        and self.renderTasks
        or self.tasks
    local handle: TaskHandle
    handle = {
        Connected = true,
        label = label or describeTask(callback),
        index = 0,
        Disconnect = function(selfHandle: any): ()
            if not selfHandle.Connected then
                return
            end
            selfHandle.Connected = false
            local current: {ScheduledTask} = selfHandle.bucket
            local index: number = selfHandle.index
            if current and index >= 1 and index <= #current
                and current[index] ~= nil and current[index].handle == selfHandle then
                removeFromBucket(current, index)
            end
        end,
    } :: any
    handle.bucket = bucket
    handle.index = #bucket + 1
    bucket[handle.index] = {
        callback = callback,
        handle = handle,
        failures = 0,
        label = handle.label,
        costMs = 0,
        calls = 0,
        warned = false,
    }
    if phase == "render" then
        self.renderCount = #self.renderTasks
    else
        self.taskCount = #self.tasks
    end
    return handle
end

function TaskManager:Stats(): any
    local slowest: any = nil
    local list: {any} = {}
    for _, bucket: {ScheduledTask} in ipairs({self.tasks, self.renderTasks}) do
        for _, scheduled: ScheduledTask in ipairs(bucket) do
            table.insert(list, {
                label = scheduled.label,
                ms = scheduled.costMs,
                calls = scheduled.calls,
            })
            if not slowest or scheduled.costMs > slowest.ms then
                slowest = {label = scheduled.label, ms = scheduled.costMs}
            end
        end
    end
    table.sort(list, function(left: any, right: any): boolean
        return left.ms > right.ms
    end)
    return {
        taskCount = #self.tasks,
        renderCount = #self.renderTasks,
        tasksMs = self.tasksMs,
        renderMs = self.renderMs,
        slowest = slowest,
        top = list,
    }
end

function TaskManager:Destroy(): ()
    for _, bucket: {ScheduledTask} in ipairs({self.tasks, self.renderTasks}) do
        for _, scheduled: ScheduledTask in ipairs(bucket) do
            scheduled.handle.Connected = false
        end
        table.clear(bucket)
    end
    self.taskCount = 0
    self.renderCount = 0
    if self.connection then
        self.connection:Disconnect()
        self.connection = nil
    end
    if self.renderConnection then
        self.renderConnection:Disconnect()
        self.renderConnection = nil
    end
end

local function runBucket(
    bucket: {ScheduledTask},
    deltaTime: number,
    phase: string
): number
    local total: number = 0
    local index: number = 1
    while index <= #bucket do
        local scheduled: ScheduledTask = bucket[index]
        local startedAt: number = os.clock()
        local success: boolean, message: any = pcall(
            scheduled.callback,
            deltaTime
        )
        -- Elapsed time, not a CPU profiler; a yielding callback may include
        -- time spent waiting. Retain the peak for the internal session metrics.
        local finishedAt: number = os.clock()
        local cost: number = math.max(0, (finishedAt - startedAt) * 1000)
        local performance: any = state.performance
        if cost > (performance.peakTaskMs or 0) then
            performance.peakTaskMs = cost
            performance.peakTask = scheduled.label
            performance.peakTaskPhase = phase
            performance.peakTaskAt = finishedAt
        end
        total += cost
        scheduled.calls += 1
        -- Fast attack, slow decay: a single spike is visible in the report but
        -- does not fire the warning; a task that is genuinely heavy will.
        if cost > scheduled.costMs then
            scheduled.costMs = cost
        else
            scheduled.costMs += (cost - scheduled.costMs) * 0.05
        end
        if not success then
            scheduled.failures += 1
            warn(
                "[" .. PRODUCT.name .. "] scheduled task "
                    .. scheduled.label
                    .. " failed: "
                    .. tostring(message)
            )
            if scheduled.failures >= 3 then
                scheduled.handle.Connected = false
            end
        else
            -- A recovered task should not lose its failure budget forever.
            -- Only three consecutive failing frames disable it.
            scheduled.failures = 0
        end
        if not scheduled.warned and scheduled.costMs >= TASK_WARN_MS then
            scheduled.warned = true
            warn(
                "[" .. PRODUCT.name .. ":Perf] "
                    .. scheduled.label
                    .. string.format(" recent callback score %.2f ms", scheduled.costMs)
                    .. " (decaying peak; elapsed may include waits). Compare with the module off."
            )
        end
        if not scheduled.handle.Connected then
            -- Disabled by its third failure (a real Disconnect already took it
            -- out of the bucket). Drop it now and let the task that the
            -- swap-remove moved into this slot run in this same frame.
            if bucket[index] == scheduled then
                removeFromBucket(bucket, index)
            end
        else
            -- It ran from this slot; the next task is index + 1. If it is no
            -- longer here, another task's disconnect swapped our slot and it
            -- already ran, so advancing is still correct.
            index += 1
        end
    end
    return total
end

local function publishPerformance(deltaTime: number): ()
    local performance: any = state.performance
    local frameMs: number = math.max(deltaTime, 1 / 1000) * 1000
    performance.frameMs += (frameMs - performance.frameMs) * 0.1
    performance.fps = 1000 / math.max(performance.frameMs, 1 / 1000)
    local stats: any = TaskManager:Stats()
    performance.taskCount = stats.taskCount
    performance.renderCount = stats.renderCount
    performance.tasksMs = stats.tasksMs
    performance.renderMs = stats.renderMs
    performance.slowestTask = stats.slowest and stats.slowest.label or nil
    performance.slowestMs = stats.slowest and stats.slowest.ms or 0
    performance.spikeAgo = if performance.spikeAt
        then math.max(0, os.clock() - performance.spikeAt)
        else -1
    performance.updatedAt = os.clock()
end

local performanceElapsed: number = 0

-- v139.1: a spike is one frame far over budget (a hitch), not a steady cost.
-- 45 ms is ~2.7 frames at 60 FPS: low enough to catch a real stutter, high
-- enough that ordinary jitter does not spam the console.
local SPIKE_MS: number = 45
local SPIKE_WARN_EVERY: number = 5

TaskManager.connection = RunService.Heartbeat:Connect(function(
    deltaTime: number
): ()
    -- deltaTime describes the interval since the previous frame; tasks run
    -- below now. Do not pair this delta with the current frame's task label.
    local total: number = runBucket(TaskManager.tasks, deltaTime, "heartbeat")
    TaskManager.tasksMs = total
    performanceElapsed += deltaTime
    if performanceElapsed >= PERFORMANCE_EVERY then
        performanceElapsed = 0
        publishPerformance(deltaTime)
    end

    local frameMs: number = math.max(0, deltaTime) * 1000
    local performance: any = state.performance
    if frameMs >= SPIKE_MS then
        performance.spikeCount += 1
        performance.spikeMs = frameMs
        performance.spikeAt = os.clock()
        if frameMs > performance.worstSpikeMs then
            performance.worstSpikeMs = frameMs
        end
        local now: number = os.clock()
        if now - (performance.spikeWarnedAt or -math.huge) >= SPIKE_WARN_EVERY then
            performance.spikeWarnedAt = now
            warn(string.format(
                "[%s:Perf] frame interval %.0f ms (cause not determined)",
                PRODUCT.name,
                frameMs
            ))
        end
    end
end)

TaskManager.renderConnection = RunService.RenderStepped:Connect(function(
    deltaTime: number
): ()
    local total: number = runBucket(TaskManager.renderTasks, deltaTime, "render")
    TaskManager.renderMs = total
end)

state.taskManager = TaskManager

return TaskManager
end
