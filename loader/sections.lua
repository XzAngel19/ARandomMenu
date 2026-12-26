-- Part of src/Wurst.lua. Edit here, then run `python3 tools/build_loader.py`.
-- Registers menu sections and starts them, reporting each failure.

return function(deps: any): any
local PRODUCT: any = deps.PRODUCT
local print: any = deps.print
local state: any = deps.state
local warn: any = deps.warn

local SectionManager = {
    entries = {},
}

function SectionManager.register(sectionName, builder)
    SectionManager.entries[sectionName] = {
        builder = builder,
        loaded = false,
        loading = false,
    }
end

function SectionManager.initialize(sectionName: string): (boolean, string?)
    local entry = SectionManager.entries[sectionName]
    if not entry or entry.loaded or entry.loading then
        return entry ~= nil and entry.loaded == true, nil
    end

    entry.loading = true

    local success, errorMessage = xpcall(entry.builder, function(message)
        local text = tostring(message)
        if debug and type(debug.traceback) == "function" then
            return debug.traceback(text, 2)
        end
        return text
    end)

    entry.loading = false
    if success then
        entry.loaded = true
        return true, nil
    end

    warn(
        "[" .. PRODUCT.name .. "] "
            .. sectionName
            .. " failed to initialize: "
            .. tostring(errorMessage)
    )
    return false, tostring(errorMessage)
end

function SectionManager.initializeAllAsync(): ()
    local sectionNames: {string} = {}
    for sectionName: string in pairs(SectionManager.entries) do
        table.insert(sectionNames, sectionName)
    end
    table.sort(sectionNames)

    local total: number = #sectionNames
    local completed: number = 0
    local failures: number = 0

    local function finishLoading(): ()
        print("[" .. PRODUCT.logPrefix .. ":Bootstrap] Load complete · failures=" .. tostring(failures))
        -- With no game-specific section, the universal menu is already built.
        -- It still needs to release its launcher, especially on mobile.
        local function finish(): ()
            state.menuReady = true
            if type(state.refreshLauncher) == "function" then
                pcall(state.refreshLauncher)
            end
        end
        if type(task) == "table" and type(task.defer) == "function" then
            task.defer(finish)
        else
            finish()
        end
    end

    if total == 0 then
        finishLoading()
        return
    end

    for _, sectionName: string in ipairs(sectionNames) do
        task.spawn(function(): ()
            print("[" .. PRODUCT.logPrefix .. ":Bootstrap] Initializing section " .. sectionName)
            local success: boolean, errorMessage: string? =
                SectionManager.initialize(sectionName)
            if not success then
                failures += 1
                local environment=state.frameworkEnvironment
                if environment and type(environment.notify)=="function" then
                    environment.notify("Could not load "..sectionName.." — check the console")
                end
                warn(
                    "[" .. PRODUCT.logPrefix .. ":Bootstrap] Section "
                        .. sectionName
                        .. " failed: "
                        .. tostring(errorMessage)
                )
            end
            completed += 1
            if completed >= total then
                finishLoading()
            end
        end)
    end
end

return SectionManager
end
