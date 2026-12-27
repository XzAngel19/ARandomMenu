--!nocheck
-- ═══════════════════════════════════════════════════════════════════════════
-- SaveInstance PRO - dump del lugar con dos motores, para elegir:
--
--   "ussi"  -> UniversalSynSaveInstance (mirror del último commit oficial).
--              Más opciones de scripts (bytecode, DecompileIgnore, cache) y
--              streaming de propiedades por ReflectionService.
--   "420"   -> Save Instance 420 Edition (Cloning). El más cómodo: no descarga
--              nada en runtime y no toca UGCValidationService (menos detectable),
--              pero si no hay decompiler nativo manda bytecode a lua.expert.
--
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/XzAngel19/ARandomMenu/refs/heads/arena/11086496-arandommenu/SaveInstancePro.lua"))()
--
--   local save = loadstring(...)()            -- guarda una vez con "ussi"
--   save({ Dumper = "420" })                  -- guarda con 420
--   save({ mode = "optimized", SaveBytecode = false })
--   save({ RiskyServicesDisabled = { UGC = true, Encoding = true, Reflection = true } })
--                                              -- modo discreto: no crea servicios raros
--   save({ FilePath = "Mapa", Binary = false }) -- XML en vez de .rbxl
-- ═══════════════════════════════════════════════════════════════════════════

-- Nada de telemetría: opt-out antes de cargar cualquier motor.
if type(getgenv) == "function" then
	local environment = getgenv()
	if type(environment) == "table" then
		environment.RSOPS_OFF = true
	end
end
if type(writefile) == "function" then
	if type(makefolder) == "function" then
		pcall(makefolder, "rsops")
	end
	pcall(writefile, "rsops/optout.txt", "")
end

local USSI_URLS = {
	"https://raw.githubusercontent.com/TrapstarKS/UniversalSynSaveInstance/main/saveinstance.luau",
	"https://raw.githubusercontent.com/sasahussein01/UniversalSynSaveInstance/main/saveinstance.luau",
	"https://codeberg.org/phoriah/UniversalSynSaveInstance/raw/branch/main/saveinstance.luau",
}

local CLONING_URLS = {
	"https://raw.githubusercontent.com/lollopanta/Cloning/main/saveinstance.luau",
	"https://raw.githubusercontent.com/lollopanta/Cloning/master/saveinstance.luau",
}

-- Opciones de UniversalSynSaveInstance.
local USSI_DEFAULTS = {
	mode = "full", -- "full" = todo, "optimized" = servicios clave, "scripts" = solo ramas con scripts
	Binary = true, -- false = .rbxlx (XML, lo abre cualquier herramienta)
	FilePath = "MenuDump",
	Decompile = true,
	DecompileTimeout = 20,
	SaveBytecode = true, -- si el decompiler falla, el bytecode queda para decompilar luego
	scriptcache = true,
	RecoverScriptsFromAssets = true,
	IgnoreDefaultPlayerScripts = true,
	NilInstances = true,
	RemovePlayerCharacters = true,
	IsolateLocalPlayer = false,
	IsolateLocalPlayerCharacter = false,
	IsolatePlayers = false,
	SaveNotCreatable = false,
	ShowStatus = false,
	SafeMode = false,
	KillAllScripts = false,
	BoostFPS = false,
	IgnoreList = { "CoreGui", "CorePackages", "SoundService" },
	-- { UGC = true } evita UGCValidationService (el servicio que usan los juegos
	-- para detectar saveinstance con game:FindService). A cambio, se pierden
	-- algunas propiedades ocultas (terrain, unions, mesh ids).
	RiskyServicesDisabled = { UGC = false, Encoding = false, Reflection = false },
}

-- Opciones de Save Instance 420 Edition.
local CLONING_DEFAULTS = {
	Mode = "full",
	FilePath = "MenuDump",
	Decompile = true,
	DecompilerFallback = false, -- true = lua.expert (saca tu bytecode del cliente)
	DecompileTimeout = 20,
	ReadMe = false,
	ShowStatus = false,
	Debug = false,
	AntiIdle = true,
	NilInstances = true,
	RemovePlayerCharacters = true,
	IsolateLocalPlayer = false,
	IsolateLocalPlayerCharacter = false,
	IsolatePlayers = false,
	SaveNotCreatable = false,
	SetStreaming = false,
	StreamingAreaSize = 10000,
	NeutralizeLighting = false,
	SafeMode = false,
	IgnoreList = { "CoreGui", "CorePackages" },
}

local cache = {}

---Baja la primera URL que responda y devuelve la función del motor.
local function loadEngine(name, urls)
	if cache[name] then
		return cache[name]
	end
	local source, usedUrl = nil, nil
	for _, url in ipairs(urls) do
		local ok, body = pcall(function()
			return game:HttpGet(url, true)
		end)
		if ok and type(body) == "string" and #body > 64 then
			source, usedUrl = body, url
			break
		end
	end
	if not source then
		return nil, "no se pudo descargar " .. name
	end
	local loader = loadstring
	if type(getgenv) == "function" then
		local environment = getgenv()
		if type(environment) == "table" and type(environment.loadstring) == "function" then
			loader = environment.loadstring
		end
	end
	if type(loader) ~= "function" then
		return nil, "loadstring no disponible"
	end
	local chunk, failure = loader(source, "=" .. name)
	if type(chunk) ~= "function" then
		return nil, tostring(failure)
	end
	local ok, engine = pcall(chunk)
	if not ok then
		return nil, tostring(engine)
	end
	if type(engine) ~= "function" then
		return nil, name .. " no devolvió función"
	end
	cache[name] = engine
	cache[name .. "@url"] = usedUrl
	return engine
end

local function merged(defaults, overrides)
	local options = {}
	for key, value in pairs(defaults) do
		options[key] = value
	end
	if type(overrides) == "table" then
		for key, value in pairs(overrides) do
			options[key] = value
		end
	end
	return options
end

---Corre el dump. `overrides` acepta `Dumper = "ussi" | "420"` y cualquier opción del motor.
local function save(overrides)
	local requested = type(overrides) == "table" and overrides.Dumper or nil
	local dumper = requested or "ussi"

	local options
	local urls
	local engineName
	if dumper == "420" then
		engineName = "SaveInstance420"
		urls = CLONING_URLS
		options = merged(CLONING_DEFAULTS, overrides)
		options.Dumper = nil
	else
		engineName = "UniversalSynSaveInstance"
		urls = USSI_URLS
		options = merged(USSI_DEFAULTS, overrides)
		options.Dumper = nil
	end

	local engine, reason = loadEngine(engineName, urls)
	if not engine then
		if not requested then
			-- Si USSI no está disponible, cae al 420 sin preguntar.
			engineName = "SaveInstance420"
			urls = CLONING_URLS
			options = merged(CLONING_DEFAULTS, overrides)
			options.Dumper = nil
			engine, reason = loadEngine(engineName, urls)
		end
		if not engine then
			warn("[SaveInstancePRO] " .. tostring(reason))
			return false, reason
		end
	end

	print("[SaveInstancePRO] " .. engineName .. " -> " .. tostring(options.FilePath))
	local ok, result = pcall(engine, options)
	if not ok then
		warn("[SaveInstancePRO] " .. tostring(result))
		return false, result
	end
	if type(result) == "table" then
		local scripts = result.scripts or {}
		print(
			string.format(
				"[SaveInstancePRO] ok=%s archivo=%s bytes=%s scripts=%s/%s tiempo=%.1fs",
				tostring(result.ok),
				tostring(result.path or options.FilePath),
				tostring(result.bytes or "?"),
				tostring(scripts.decompiled or "?"),
				tostring(scripts.total or "?"),
				tonumber(result.elapsed) or 0
			)
		)
	end
	return true, result
end

local ran, result = save(nil)
if not ran then
	warn("[SaveInstancePRO] falló: " .. tostring(result))
end

return save
