--!nocheck
-- ═══════════════════════════════════════════════════════════════════════════
-- Dark Dex (Dex Explorer de Concealium) - script suelto, sin hub.
--
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/XzAngel19/ARandomMenu/refs/heads/arena/11086496-arandommenu/DarkDex.lua"))()
--
-- Descarga Dex en el momento y lo abre. Nada más se carga.
-- Ciérralo antes de hacer un saveinstance: si sigue abierto, su GUI aparece
-- en el dump y además el juego puede detectarlo por las tablas débiles del GC.
-- ═══════════════════════════════════════════════════════════════════════════

-- DexMinus (fork vivo de Dex++: Dump Scripts, decompile en paralelo, API dump
-- con backup y fallback a USSI) primero; el Dex de Concealium como respaldo.
local URLS = {
	"https://raw.githubusercontent.com/wis-hh/DexMinus/main/out.lua",
	"https://raw.githubusercontent.com/Concealium/Dex-Explorer/main/DexExplorer.lua",
	"https://raw.githubusercontent.com/Concealium/Dex-Explorer/master/DexExplorer.lua",
}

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
	warn("[DarkDex] no se pudo descargar Dex")
	return
end

local loader = loadstring
if type(getgenv) == "function" then
	local environment = getgenv()
	if type(environment) == "table" and type(environment.loadstring) == "function" then
		loader = environment.loadstring
	end
end

if type(loader) ~= "function" then
	warn("[DarkDex] loadstring no disponible")
	return
end

local chunk, failure = loader(source, "=DexExplorer")
if type(chunk) ~= "function" then
	warn("[DarkDex] " .. tostring(failure))
	return
end

local ok, reason = pcall(chunk)
if not ok then
	warn("[DarkDex] " .. tostring(reason))
end
