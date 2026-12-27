--!nocheck
-- ═══════════════════════════════════════════════════════════════════════════
-- SaveInstance 420 - dump de la instancia, con los scripts decompilados.
-- Script suelto: no necesita el hub ni ningún menú.
--
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/XzAngel19/ARandomMenu/refs/heads/arena/11086496-arandommenu/SaveInstance420.lua"))()
--
-- Al ejecutarse guarda una vez con las opciones de abajo. Devuelve la función,
-- así que también puedes pedir otro dump con otros ajustes:
--
--   local save = loadstring(game:HttpGet(".../SaveInstance420.lua"))()
--   save({ Mode = "optimized", FilePath = "OtroDump" })
-- ═══════════════════════════════════════════════════════════════════════════

-- Sin telemetría: el opt-out va ANTES de cargar la librería.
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

local URLS = {
	"https://raw.githubusercontent.com/lollopanta/Cloning/main/saveinstance.luau",
	"https://raw.githubusercontent.com/lollopanta/Cloning/master/saveinstance.luau",
}

local DEFAULTS = {
	Mode = "full", -- "full" = todo, "optimized" = sin basura
	FilePath = "MenuDump",
	-- lo que importa: el código de los scripts
	Decompile = true,
	DecompilerFallback = false,
	-- salida limpia
	ReadMe = false,
	ShowStatus = false,
	Debug = false,
	AntiIdle = true,
	-- qué entra
	NilInstances = false,
	RemovePlayerCharacters = true,
	IsolateLocalPlayer = false,
	IsolateLocalPlayerCharacter = false,
	IsolatePlayers = false,
	SaveNotCreatable = false,
	-- entorno
	SetStreaming = false,
	StreamingAreaSize = 10000,
	NeutralizeLighting = false,
	SafeMode = false,
	IgnoreList = { "CoreGui", "CorePackages" },
}

local library = nil

---Descarga (una sola vez) la librería y devuelve la función saveinstance().
local function download()
	if library then
		return library
	end
	local source = nil
	for _, url in ipairs(URLS) do
		local ok, body = pcall(function()
			return game:HttpGet(url, true)
		end)
		if ok and type(body) == "string" and #body > 64 then
			source = body
			break
		end
	end
	if not source then
		return nil, "no se pudo descargar saveinstance"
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
	local chunk, failure = loader(source, "=saveinstance")
	if type(chunk) ~= "function" then
		return nil, tostring(failure)
	end
	local ok, result = pcall(chunk)
	if not ok then
		return nil, tostring(result)
	end
	if type(result) ~= "function" then
		return nil, "la librería no devolvió función"
	end
	library = result
	return library
end

---Corre el dump. Cualquier clave de DEFAULTS se puede pisar desde `overrides`.
local function save(overrides)
	local options = {}
	for key, value in pairs(DEFAULTS) do
		options[key] = value
	end
	if type(overrides) == "table" then
		for key, value in pairs(overrides) do
			options[key] = value
		end
	end

	local dump, reason = download()
	if not dump then
		warn("[SaveInstance420] " .. tostring(reason))
		return false, reason
	end

	print(
		"[SaveInstance420] guardando "
			.. tostring(options.FilePath)
			.. " · modo "
			.. tostring(options.Mode)
			.. " · decompile "
			.. tostring(options.Decompile)
	)
	local ok, result = pcall(dump, options)
	if not ok then
		warn("[SaveInstance420] " .. tostring(result))
		return false, result
	end
	if type(result) == "table" then
		local scripts = result.scripts or {}
		print(
			string.format(
				"[SaveInstance420] ok=%s archivo=%s bytes=%s scripts=%s/%s tiempo=%.1fs",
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
	warn("[SaveInstance420] falló: " .. tostring(result))
end

return save
