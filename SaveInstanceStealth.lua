--!nocheck
-- ═══════════════════════════════════════════════════════════════════════════
-- SaveInstance STEALTH - dump con decompiler ON y sin rastro del juego.
--
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/XzAngel19/ARandomMenu/refs/heads/arena/11086496-arandommenu/SaveInstanceStealth.lua"))()
--
-- Hace seis cosas:
--   1. Apaga toda telemetría ANTES de cargar el motor (RSOPS_OFF + optout.txt)
--      y deja el motor en modo silencioso (sin README, sin debug, sin status).
--   2. Con el 420 evita ReflectionService (`__SaveInstance420NoReflection`), que
--      es el otro servicio con el que un juego puede oler un saveinstance.
--   3. Guarda con un nombre neutro y aleatorio; nunca con el nombre ni el id
--      del juego (el 420 por defecto usa "nombre - placeid - fecha").
--   4. Pasa el archivo por un scrub: nombre del lugar, PlaceId, GameId,
--      CreatorId, nombre del creador, URLs/webhooks y las firmas del dumper
--      ("SaveInstance420", "UniversalSynSaveInstance", la carpeta de extras).
--   5. Verifica que no quede ningún rastro y avisa si algo sobrevivió.
--   6. Borra el archivo temporal y las carpetas que el motor deja al guardar.
--
-- Uso normal: ejecutar y listo (motor 420, decompile on).
--   local dump = loadstring(...)()
--   dump()                                     -- otra vez con lo mismo
--   dump({ Engine = "ussi", KeepBytecode = true })
--   dump({ ScrubLinks = true, OutputName = "Mapa" })   -- quita también URLs
-- ═══════════════════════════════════════════════════════════════════════════

local CONFIG = {
	Engine = "420", -- "420" (Save Instance 420) o "ussi" (UniversalSynSaveInstance)
	Decompile = true, -- decompiler ON, siempre
	KeepBytecode = false, -- true: guarda también el bytecode (más completo, más peso)
	OutputName = nil, -- nil = nombre neutro aleatorio tipo Map_4821
	-- scrub
	Scrub = true, -- nombre del lugar, ids y creador -> texto genérico
	ScrubLinks = true, -- además borra URLs, webhooks y discords (rompe scripts que llamen a su API)
	ScrubAssets = false, -- además asset ids -> 0 (rompe texturas, sonidos y modelos)
	-- cualquier otra cadena que delate el juego: nombres internos, discord,
	-- "@usuario", dominios propios...
	ExtraTokens = {},
	-- discreción del motor
	NoReflection = true, -- 420: no crea ReflectionService (el snapshot interno basta)
	ScrubDumper = true, -- renombra las carpetas/firmas del dumper dentro del archivo
	Paranoid = false, -- true: USSI sin UGC/Reflection/Encoding (no crea servicios detectables, pierde terrain)
	SetStreaming = false, -- 420: cargar el resto del mapa antes de guardar (más ruido de red)
	SafeMode = false, -- desconectar al guardar: NO (el servidor lo ve raro)
	MaxScrubBytes = 320 * 1024 * 1024,
}

local ENGINES = {
	["420"] = {
		lib = "SaveInstance420",
		urls = {
			"https://raw.githubusercontent.com/lollopanta/Cloning/main/saveinstance.luau",
			"https://raw.githubusercontent.com/lollopanta/Cloning/master/saveinstance.luau",
		},
	},
	ussi = {
		lib = "UniversalSynSaveInstance",
		urls = {
			"https://raw.githubusercontent.com/TrapstarKS/UniversalSynSaveInstance/main/saveinstance.luau",
			"https://raw.githubusercontent.com/sasahussein01/UniversalSynSaveInstance/main/saveinstance.luau",
			"https://codeberg.org/phoriah/UniversalSynSaveInstance/raw/branch/main/saveinstance.luau",
		},
	},
}

-- ── telemetría fuera, antes de todo ────────────────────────────────────────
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

-- ── utilidades ─────────────────────────────────────────────────────────────
local function escapePattern(text)
	return (tostring(text):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

local function fetchAny(urls)
	for _, url in ipairs(urls) do
		local ok, body = pcall(function()
			return game:HttpGet(url, true)
		end)
		if ok and type(body) == "string" and #body > 64 then
			return body, url
		end
	end
	return nil
end

local engineCache = {}

local function loadEngine(key)
	if engineCache[key] then
		return engineCache[key]
	end
	local descriptor = ENGINES[key]
	if not descriptor then
		return nil, "motor desconocido: " .. tostring(key)
	end
	local source, reason = fetchAny(descriptor.urls)
	if not source then
		return nil, "no se pudo descargar " .. descriptor.lib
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
	local chunk, failure = loader(source, "=" .. descriptor.lib)
	if type(chunk) ~= "function" then
		return nil, tostring(failure)
	end
	local ok, engine = pcall(chunk)
	if not ok then
		return nil, tostring(engine)
	end
	if type(engine) ~= "function" then
		return nil, descriptor.lib .. " no devolvió función"
	end
	engineCache[key] = engine
	return engine
end

---Nombres neutros: ni lugar, ni id, ni fecha.
local function neutralName()
	return "Map_" .. tostring(math.random(1000, 9999)) .. tostring(math.random(1000, 9999))
end

---Valores que delatan el juego. Se sustituyen por texto genérico.
local function sensitiveTokens()
	local tokens = {}
	local function add(value, replacement)
		if value == nil then
			return
		end
		local text = tostring(value)
		if text == "" or text == "0" or text == "Game" or #text < 3 then
			return
		end
		for _, entry in ipairs(tokens) do
			if entry.value == text then
				return
			end
		end
		tokens[#tokens + 1] = { value = text, replacement = replacement }
	end

	add(game.Name, "Game")
	pcall(function()
		add(tostring(game.PlaceId), "0")
	end)
	pcall(function()
		add(tostring(game.GameId), "0")
	end)
	pcall(function()
		add(tostring(game.CreatorId), "0")
	end)
	for _, extra in ipairs(CONFIG.ExtraTokens or {}) do
		add(extra, "Game")
	end
	pcall(function()
		local marketplace = game:GetService("MarketplaceService")
		local ok, info = pcall(function()
			return marketplace:GetProductInfo(game.PlaceId)
		end)
		if ok and type(info) == "table" then
			add(info.Name, "Game")
			add(info.Creator and info.Creator.Name, "Creator")
		end
	end)
	return tokens
end

local function scrubText(content, tokens)
	local total = 0
	for _, token in ipairs(tokens) do
		local value = token.value
		local before = content
		if value:match("^%d+$") then
			content = content:gsub("%f[%d]" .. value .. "%f[%D]", token.replacement)
		else
			content = content:gsub(escapePattern(value), token.replacement)
		end
		if content ~= before then
			total += 1
		end
	end
	return content, total
end

---Cuenta qué tokens sobrevivieron al scrub (debería ser cero).
local function leftovers(content, tokens)
	local remaining = {}
	for _, token in ipairs(tokens) do
		local count = 0
		if token.value:match("^%d+$") then
			_, count = content:gsub("%f[%d]" .. token.value .. "%f[%D]", "")
		else
			_, count = content:gsub(escapePattern(token.value), "")
		end
		if count > 0 then
			remaining[#remaining + 1] = token.value .. " x" .. tostring(count)
		end
	end
	return remaining
end

---Opciones del motor: decompile on, silencio total, nada de extras.
local function buildOptions(key, outputName)
	if key == "ussi" then
		return {
			mode = "full",
			Binary = false, -- XML: se puede revisar y editar línea por línea
			FilePath = outputName,
			Decompile = CONFIG.Decompile,
			DecompileTimeout = 20,
			SaveBytecode = CONFIG.KeepBytecode,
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
			SafeMode = CONFIG.SafeMode,
			KillAllScripts = false,
			BoostFPS = false,
			IgnoreList = { "CoreGui", "CorePackages" },
			RiskyServicesDisabled = CONFIG.Paranoid and { UGC = true, Encoding = true, Reflection = true }
				or { UGC = false, Encoding = false, Reflection = false },
		}
	end
	return {
		Mode = "full",
		FilePath = outputName,
		Decompile = CONFIG.Decompile,
		-- false: el bytecode no sale del cliente. Con un decompiler instalado
		-- (Luacid, Medal, Oracle del executor) no hace falta lua.expert.
		DecompilerFallback = false,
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
		SetStreaming = CONFIG.SetStreaming,
		StreamingAreaSize = 10000,
		NeutralizeLighting = false,
		SafeMode = CONFIG.SafeMode,
		IgnoreList = { "CoreGui", "CorePackages" },
	}
end

---Busca el archivo que acaba de escribir el motor.
local function findOutput(name, result)
	local candidates = {}
	if type(result) == "table" then
		for _, fieldValue in ipairs({ result.path, result.file, result.FilePath, result.name }) do
			if type(fieldValue) == "string" and fieldValue ~= "" then
				candidates[#candidates + 1] = fieldValue
			end
		end
	end
	for _, extension in ipairs({ ".rbxlx", ".rbxl", ".rbxmx", ".rbxm", "" }) do
		candidates[#candidates + 1] = name .. extension
	end
	if type(isfile) == "function" then
		for _, candidate in ipairs(candidates) do
			local ok, exists = pcall(isfile, candidate)
			if ok and exists then
				return candidate
			end
		end
	end
	return candidates[1]
end

---Deja limpio lo que el motor haya podido escribir en el workspace del executor.
local function cleanEngineTraces()
	for _, folder in ipairs({ "SaveInstance420", "SaveInstance" }) do
		if type(delfolder) == "function" then
			pcall(delfolder, folder)
		end
	end
end

-- ── dump ───────────────────────────────────────────────────────────────────
local function save(overrides)
	local config = {}
	for key, value in pairs(CONFIG) do
		config[key] = value
	end
	if type(overrides) == "table" then
		for key, value in pairs(overrides) do
			config[key] = value
		end
	end

	-- 420 pide ReflectionService para leer las propiedades; con esto usa el
	-- snapshot que trae dentro y no crea ningún servicio detectable.
	if config.NoReflection and type(getgenv) == "function" then
		local environment = getgenv()
		if type(environment) == "table" then
			environment.__SaveInstance420NoReflection = true
		end
	end

	local engineKey = tostring(config.Engine or "420")
	if not ENGINES[engineKey] then
		engineKey = "420"
	end
	local engine, reason = loadEngine(engineKey)
	if not engine then
		warn("[Stealth] " .. tostring(reason))
		return false, reason
	end

	local tokens = config.Scrub and sensitiveTokens() or {}
	local tempName = neutralName()
	local outputName = config.OutputName or neutralName()
	local options = buildOptions(engineKey, tempName)

	print("[Stealth] guardando con " .. ENGINES[engineKey].lib .. ", decompile " .. tostring(options.Decompile))
	local ok, result = pcall(engine, options)
	if not ok then
		warn("[Stealth] " .. tostring(result))
		return false, result
	end

	local path = findOutput(tempName, result)
	local finalPath = path

	-- scrub del archivo: nombre del juego, ids y creador fuera.
	if config.Scrub and type(readfile) == "function" and type(writefile) == "function" then
		local readOk, content = pcall(readfile, path)
		if readOk and type(content) == "string" and #content > 0 then
			if #content > config.MaxScrubBytes then
				warn("[Stealth] archivo demasiado grande para scrub (" .. tostring(#content) .. " bytes)")
			else
				local hits = 0
				local scrubbed
				scrubbed, hits = scrubText(content, tokens)
				if config.ScrubDumper then
					for _, signature in ipairs({ "SaveInstance420", "SaveInstance 420", "UniversalSynSaveInstance", "SaveInstance" }) do
						local before = scrubbed
						scrubbed = scrubbed:gsub(escapePattern(signature), "Extras")
						if scrubbed ~= before then
							hits += 1
						end
					end
				end
				if config.ScrubLinks then
					local links = 0
					scrubbed, links = scrubbed:gsub("https?://[%w%-%._%~%:%/%?#%[%]@!%$&'%(%)%*%+,;=]+", "https://example.invalid")
					hits += (links > 0 and 1 or 0)
				end
				if config.ScrubAssets then
					scrubbed = scrubbed:gsub("rbxassetid://%d+", "rbxassetid://0")
					scrubbed = scrubbed:gsub("rbxthumb://[^\"'<>%s]+", "rbxthumb://0")
					hits += 1
				end
				local extension = path:match("(%.[%a]+)$") or ".rbxlx"
				local target = outputName .. extension
				local writeOk = pcall(writefile, target, scrubbed)
				if writeOk then
					local remaining = leftovers(scrubbed, tokens)
					if #remaining > 0 then
						warn("[Stealth] quedan restos: " .. table.concat(remaining, ", "))
					end
					finalPath = target
					if type(delfile) == "function" and target ~= path then
						pcall(delfile, path)
					end
					print("[Stealth] scrub aplicado (" .. tostring(hits) .. " patrones) -> " .. target)
				else
					warn("[Stealth] no se pudo escribir el archivo limpio, queda el original: " .. tostring(path))
				end
			end
		else
			warn("[Stealth] no se pudo leer el archivo para scrub")
		end
	elseif config.Scrub then
		warn("[Stealth] readfile/writefile no disponibles: nombre neutro, sin scrub de contenido")
	end

	cleanEngineTraces()
	print("[Stealth] listo: " .. tostring(finalPath))
	return true, finalPath
end

local ran, path = save(nil)
if not ran then
	warn("[Stealth] falló: " .. tostring(path))
end

return save
