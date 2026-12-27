--!nocheck
-- ═══════════════════════════════════════════════════════════════════════════
-- Dark Dex (Dex Explorer de Concealium) - script suelto, sin hub.
--
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/XzAngel19/ARandomMenu/refs/heads/arena/11086496-arandommenu/DarkDex.lua"))()
--
-- Descarga Dex en el momento y lo abre. Nada más se carga.
-- ═══════════════════════════════════════════════════════════════════════════

local URLS = {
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
