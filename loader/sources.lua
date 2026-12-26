-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Fetches Lua sources (bundle, GitHub or local copy) and compiles them.

return function(deps: any): any
local BOOT_STARTED_AT: any = deps.BOOT_STARTED_AT
local Games: any = deps.Games
local PRODUCT: any = deps.PRODUCT
local REPOSITORY_RAW_BASE: any = deps.REPOSITORY_RAW_BASE
local RUNTIME_BRANCH: any = deps.RUNTIME_BRANCH
local SOURCE_STAMP: any = deps.SOURCE_STAMP
local print: any = deps.print
local state: any = deps.state

state.boot = {
    stamp = SOURCE_STAMP,
    bundle = nil :: {[string]: string}?,
    sources = {} :: {[string]: string},
    timing = {} :: {[string]: number},
    started = BOOT_STARTED_AT,
}

state.boot.timing.gui = os.clock() - BOOT_STARTED_AT

state.markBoot = function(phase: string, startedAt: number): ()
    state.boot.timing[phase] = os.clock() - startedAt
end

state.summarizeBoot = function(): ()
    local timing: any = state.boot.timing
    local total: number = os.clock() - (state.boot.started or os.clock())
    print(string.format(
        "[" .. PRODUCT.logPrefix .. ":Timing] fingerprint %.2fs · gui %.2fs · bundle %.2fs · manifest %.2fs · widgets %.2fs · framework %.2fs · libraries %.2fs · modules %.2fs (%d/%d) · game module %.2fs · total %.2fs",
        Games.fingerprintSeconds,
        tonumber(timing.gui) or 0,
        tonumber(timing.bundle) or 0,
        tonumber(timing.manifest) or 0,
        tonumber(timing.widgets) or 0,
        tonumber(timing.framework) or 0,
        tonumber(timing.libraries) or 0,
        tonumber(timing.modules) or 0,
        tonumber(timing.moduleCount) or 0,
        tonumber(timing.moduleTotal) or 0,
        tonumber(timing.game) or 0,
        total
    ))
end

state.sourceLooksValid = function(source: any, minimum: number): boolean
    if type(source) ~= "string" or #source < minimum then
        return false
    end
    local head: string = string.lower(string.sub(source, 1, 512))
    return string.find(head, "404: not found", 1, true) == nil
        and string.find(head, "<!doctype html", 1, true) == nil
        and string.find(head, "<html", 1, true) == nil
end

-- v195: a failed download used to be reported as whatever body came back, so a
-- wrong branch surfaced as `Bundle: 404: Not Found` (or as nothing at all when
-- the executor threw). The branch is the most common cause -- a branch that was
-- never pushed returns the same text as a missing file -- so the message names
-- it explicitly and the reason is short enough to fit in one console line.
state.describeHttpFailure = function(body: any): string
    local text: string = ""
    if type(body) == "string" then
        text = string.sub(body, 1, 512)
    else
        text = tostring(body)
    end
    local lowered: string = string.lower(text)
    local cause: string
    if string.find(lowered, "404: not found", 1, true) then
        cause = "HTTP 404"
    elseif string.find(lowered, "<!doctype html", 1, true)
        or string.find(lowered, "<html", 1, true) then
        cause = "HTML answer, not Lua"
    elseif #text < 32 then
        cause = "empty answer (" .. tostring(#text) .. " bytes)"
    else
        cause = string.sub(string.gsub(text, "%s+", " "), 1, 160)
    end
    return cause .. " · branch " .. RUNTIME_BRANCH
end

state.httpGetPath = function(path: string): (string?, string?)
    local url: string = REPOSITORY_RAW_BASE .. path .. "?v=" .. SOURCE_STAMP
    local ok: boolean, body: any = pcall(function(): string
        return (game :: any):HttpGet(url, true)
    end)
    if ok and state.sourceLooksValid(body, 32) then
        return body :: string, nil
    end
    if not ok then
        return nil, "HttpGet threw: " .. tostring(body) .. " · branch " .. RUNTIME_BRANCH
    end
    return nil, state.describeHttpFailure(body)
end

state.fetchRepositorySource = function(path: string): (string?, string?)
    local bundled: any = state.boot.bundle and state.boot.bundle[path]
    if type(bundled) == "string" then
        return bundled, nil
    end
    local remembered: string? = state.boot.sources[path]
    if remembered then
        return remembered, nil
    end
    local downloaded: string?, downloadError: string? = state.httpGetPath(path)
    if downloaded then
        state.boot.sources[path] = downloaded
        return downloaded, nil
    end
    return nil, downloadError or ("Download failed: " .. path)
end

-- Old builds wrote one file per source plus a stamp into the executor folder.
-- Nothing reads that any more; clear it once, in the background, so it neither
-- slows the boot nor keeps several hundred KB on the device.
state.purgeLegacySourceCache = function(): number
    local environment: any = getfenv()
    local listFiles: any = environment.listfiles
    local deleteFile: any = environment.delfile
    local isFolder: any = environment.isfolder
    if type(listFiles) ~= "function" or type(deleteFile) ~= "function" then
        return 0
    end
    local removed: number = 0
    local function purge(folder: string): ()
        local listed: boolean, entries: any = pcall(listFiles, folder)
        if not listed or type(entries) ~= "table" then
            return
        end
        for _, raw: any in ipairs(entries) do
            local entry: string = tostring(raw)
            local directory: boolean = false
            if type(isFolder) == "function" then
                local checked: boolean, verdict: any = pcall(isFolder, entry)
                directory = checked and verdict == true
            end
            if directory then
                purge(entry)
            else
                if pcall(deleteFile, entry) then
                    removed += 1
                end
            end
        end
    end
    purge("Wurst/src")
    pcall(deleteFile, "Wurst/.stamp")
    return removed
end

state.compileRepositorySource = function(path: string, source: string): (any, string?)
    local environment: any = getfenv()
    if type(environment.loadstring) ~= "function" then
        return nil, "The executor does not support loadstring"
    end
    local chunk: any, compileError: any = environment.loadstring(source, "@" .. path)
    if type(chunk) ~= "function" then
        return nil, "Compilation failed (" .. path .. "): " .. tostring(compileError)
    end
    if type(environment.setfenv) == "function" and state.frameworkEnvironment then
        environment.setfenv(chunk, state.frameworkEnvironment)
    end
    local ran: boolean, result: any = pcall(chunk)
    if not ran then
        return nil, "Execution failed (" .. path .. "): " .. tostring(result)
    end
    return result, nil
end

state.fetchRepositoryChunk = function(path: string): (any, string?)
    local source: string?, sourceError: string? = state.fetchRepositorySource(path)
    if not source then
        return nil, sourceError
    end
    return state.compileRepositorySource(path, source :: string)
end

state.downloadSourcesParallel = function(paths: {string}): ()
    local pending: number = #paths
    if pending == 0 then
        return
    end
    local index: number = 0
    local workers: number = math.min(8, pending)
    local timedOut: boolean = false
    for _ = 1, workers do
        task.spawn(function(): ()
            while not timedOut do
                index += 1
                local current: number = index
                if current > #paths then
                    return
                end
                local path: string = paths[current]
                if not state.boot.sources[path] then

                    local ok: boolean, source: any = pcall(
                        state.fetchRepositorySource,
                        path
                    )
                    if ok and type(source) == "string" then
                        state.boot.sources[path] = source
                    end
                end
                pending -= 1
            end
        end)
    end
    local deadline: number = os.clock() + 12
    while pending > 0 and os.clock() < deadline do
        task.wait(0.03)
    end
    if pending > 0 then
        timedOut = true

        for _, path: string in ipairs(paths) do
            if not state.boot.sources[path] then
                local source: string? = state.fetchRepositorySource(path)
                if source then
                    state.boot.sources[path] = source
                end
            end
        end
    end
end

return nil
end
