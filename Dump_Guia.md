# Dump de un juego: qué es lo mejor hoy (dic 2026) y cómo mejorarlo

> Resumen de la investigación. Fecha de los datos: 27 de diciembre de 2026.
> Primero el veredicto, después los tips ordenados por lo que más mejora el resultado.

---

## 1. Veredicto corto

**SaveInstance 420 no es "el mejor decompiler" porque no es un decompiler.** Los
dumpers (420, USSI, BetterSaveinstance…) recorren el DataModel y escriben el
`.rbxl/.rbxlx`; el código de los scripts lo saca el **decompiler del executor**
(o un servicio HTTP si el executor no tiene). Son dos piezas distintas y se
pueden combinar como quieras.

| Pieza | Mejor opción hoy | Por qué |
| --- | --- | --- |
| Decompiler | **Luacid** (`luacid.dev`) | El mejor gratis desde agosto 2026: recupera tipos, des-inlinea funciones, nombres reales. Keyless 512 KB / 60 rpm; key gratis 24 h (2 MB / 120 rpm); $5.99 mes (4 MB / 240 rpm). Se instala con un `loadstring` y **reemplaza la función `decompile` del executor**, así que Dex y los dumpers lo usan solos. |
| Decompiler (alternativas) | **Medal** (shrimp-nz), **Oracle**, **lua.expert**, **LunaUX** | Medal: el mejor naming pero el output no siempre es runnable. Oracle: rapidísimo (HTTP). lua.expert: bueno y gratis pero HTTP. LunaUX: nuevo, gratis, online. **Konstant 2.1 está muerto** (la v3 sigue en desarrollo) y ya falla con trucos simples. |
| Dumper (fidelidad) | **USSI** — UniversalSynSaveInstance | La referencia: `SaveBytecode`, `DecompileIgnore`, `scriptcache`, `RecoverScriptsFromAssets`, `NilInstances`, `RiskyServicesDisabled`. El repo original (`luau/UniversalSynSaveInstance`) **fue borrado el 19-20 nov 2026**; quedan mirrors: `TrapstarKS` (último commit oficial 949503c, con módulos incluidos, 25 dic 2026), `sasahussein01` (fork "Clean Map" v3.0.0 con presets, manifest y verificación, 9 dic 2026), `rbxlx` (loader de 1 KB que baja de codeberg), `astralsc`, `externaldarkwolfx`. |
| Dumper (comodidad + discreción) | **Save Instance 420 Edition** (lollopanta/Cloning) | Rewrite v2: no descarga nada en runtime, lee propiedades con **ReflectionService** en vez de UGCValidationService, 16 decompilaciones en paralelo, `SetStreaming` para mapas con streaming. Contras: telemetría a robloxscripts.com (se apaga con `RSOPS_OFF`/`rsops/optout.txt`) y si no hay decompiler nativo manda **tu bytecode a `api.lua.expert`** (`DecompilerFallback`). |
| Dumper (terrain/unions) | **BetterSaveinstance** (Devraj2010isme / ledutuu "Complete") | Fork de USSI que arregla `gethiddenproperty` (terrain) y trae Konstant 2.1 local. |
| Explorador | **DexMinus** (`wis-hh/DexMinus`, 7 dic 2026) | Fork vivo de Dex++: "Dump Scripts" por selección, decompile en paralelo, API dump con backup, ya no rompe con `cloneref`, usa USSI como fallback. El Dex de Concealium sigue funcionando pero está menos mantenido. |

**Conclusión práctica:** 420 es la mejor *puerta de entrada* (fácil, silenciosa),
pero para "que sepa todo el juego" conviene **USSI con `SaveBytecode`** y el
decompiler apuntando a **Luacid**. En el repo ya tienes `SaveInstancePro.lua`,
que hace exactamente eso y elige motor con `Dumper = "ussi" | "420"`.

---

## 2. Cómo te detecta el juego (y cómo bajar el ruido)

Nada de esto es magia: el cliente ve lo que ve, y un juego con anti-cheat mira
señales concretas. Ordenadas de la que más se usa a la que menos.

1. **`game:FindService("UGCValidationService")`.** USSI (y `gethiddenproperty`
   de muchos executors) crea ese servicio para leer propiedades ocultas. Un
   juego que lo busca en bucle sabe que hay un saveinstance corriendo, y hay
   PoCs que directamente crashean el cliente al verlo. Mitigación: en USSI pon
   `RiskyServicesDisabled = { UGC = true }`, o usa 420 (ReflectionService).
   Contra: sin UGC se pierden terrain/unions/mesh ids.
2. **Tablas débiles del GC.** `setmetatable({servicio}, {__mode="v"})`: si al
   soltar la referencia fuerte el objeto sigue vivo, hay un script externo
   agarrando servicios. Es la detección clásica de **Dex** (la versión original
   se detecta con 5 líneas). Mitigación real: ningún Dex está libre de esto al
   100 %; usa forks con `cloneref` sano (DexMinus) y **cierra Dex cuando no lo
   uses**.
3. **Detección de hooks.** `namecall`/`index` hookeados dejan rastro (stack,
   `getfenv` con `getgenv`, metatablas raras). Todo executor es detectable ahí;
   solo cambia el trabajo que le das al del otro lado.
4. **Picos de streaming / réplica.** `SetStreaming = true` con
   `StreamingAreaSize` enorme dispara cientos de `RequestStreamAroundAsync` y
   sube memoria: es visible en el servidor y en el cliente. Mitigación: área
   moderada, `StreamingSettleTime`, y mejor hacerlo en **servidor privado**.
5. **`SafeMode` / `KillAllScripts`.** Desconectan al jugador o matan los scripts
   del juego: el servidor ve una salida rara a mitad de partida. Déjalos en
   `false` salvo que el dump sea imposible de otra forma.
6. **Rastros en el archivo.** Nombre del place + place id + hora en el nombre
   del archivo, `README`, `SaveInstance420/` en ServerStorage, `Debug` logs,
   tu PlayerGui/Backpack copiados (`IsolateLocalPlayer`), tu personaje en
   Workspace (`RemovePlayerCharacters = false`). Todo eso hace que el dump se
   delate solo. Los defaults de `SaveInstancePro.lua` ya lo dejan limpio:
   `FilePath` neutro, `ReadMe/ShowStatus/Debug = false`, `Isolate* = false`,
   `RemovePlayerCharacters = true`, `IgnoreList = {CoreGui, CorePackages}`.

**Lo que no se puede evitar:** el hilo del executor existe en el cliente. Un
juego con anti-cheat serio (o un chequeo externo de memoria) te va a ver
eventualmente. La meta realista es *no dar señales baratas*.

---

## 3. "Que sepa todo el juego": lo que sí y lo que no

Límite duro, y es el que más importa: **el cliente nunca ve el servidor**.
`ServerScriptService`, `ServerStorage` y los `Script` del servidor llegan
vacíos; lo que ves de ellos es `nil` o un `Script` sin `Source`. Un juego de
1000 jugadores jamás va a salir "completo" desde un executor: sale **la mitad
cliente** (LocalScripts, ModuleScripts de ReplicatedStorage, GUI, mapa
replicado, remotes).

Para exprimir esa mitad:

- `Decompile = true` + `SaveBytecode = true`: si el decompiler falla, guardas el
  bytecode y lo decompilas después con Luacid/LuaUndo/LunaUX.
- `scriptcache = true` y `RecoverScriptsFromAssets = true`: menos tiempo,
  más scripts originales recuperados de assets publicados.
- `DecompileIgnore` solo para scripts gigantes obfuscados (uno solo puede
  colgar el save entero 60 s).
- `NilInstances = true`: GUIs y objetos que el juego crea y deja fuera del árbol
  (mucho "client-only" vive ahí).
- `IgnoreDefaultPlayerScripts = true`: te ahorra cientos de módulos del engine.
- **Terrain**: sin `gethiddenproperty` sale vacío. O usas un executor que lo
  soporte con `RiskyServicesDisabled = { UGC = false }`, o BetterSaveinstance,
  o aceptas perder el terreno.
- **Mapa con StreamingEnabled**: el cliente solo tiene lo que ya se replicó.
  Vuela por el mapa antes, o usa 420 con `SetStreaming = true` (USSI no tiene
  esa opción en estos builds).
- **Animaciones/sonidos**: `CaptureAnimations` en el fork de sasahussein01.
- **Servidor**: se reconstruye con **remote spy** (SimpleSpy2 / el de tu
  executor) + `getconnections`, `firesignal`, y leyendo los `RemoteEvent` que
  guarda el propio dump. Sin eso, el dump es un mapa bonito pero no un juego.
- **Verifica antes de confiar**: abre el `.rbxlx` en Studio, cuenta scripts,
  mira `Lighting`, `Workspace.Terrain` y los `ReplicatedStorage` remotes. El
  fork de sasahussein01 trae `VerifyOutput` y `manifest.json` justo para eso.

---

## 4. Tips de Dex

- Usa **DexMinus** (`out.lua`), no el Dex original: ya trae "Dump Scripts"
  (guarda la jerarquía seleccionada con `.lua/.client.lua/.server.lua`),
  decompile en paralelo y fallback a USSI.
- Cárgalo **después** de hookear el decompiler (Luacid): así el visor de
  scripts ya te muestra código limpio y no el output crudo del executor.
- Ciérralo **antes** de hacer el saveinstance: si queda abierto, su GUI entra
  en el dump y el `Chat`/GC lo puede detectar.
- Vive en `CoreGui`/`gethui()` siempre que el executor lo permita
  (`syn.protect_gui`, `protectgui`): en `PlayerGui` lo detecta cualquier juego
  que escanee `DescendantAdded`.
- Para lo que solo existe en vivo (values, attributes, tags, remotes que
  aparecen al entrar a una ronda) el camino es Dex + copiar a mano o el
  "Save Live Data" que ya tiene tu hub, no el dump.
- `getnilinstances()` desde Dex es la vista que más veces revela cosas
  interesantes antes de dumpear.

---

## 5. Flujo recomendado

1. Servidor **privado** (menos jugadores = menos réplica y menos anti-cheat).
2. `loadstring(...)("https://luacid.dev/script.lua")()` → hook del decompiler.
3. `SaveInstancePro.lua` con `Dumper = "ussi"`, `mode = "full"`,
   `SaveBytecode = true`. Si el juego detecta UGCValidationService, repite con
   `Dumper = "420"`.
4. Abre el archivo en Studio y valida: scripts, terrain, remotes, GUI.
5. Remote spy para la parte servidor; Dex para lo que solo existe en vivo.
6. Si algo no decompiló: los `SaveBytecode` comments + Luacid/LuaUndo offline.

---

## 6. Modo stealth: sin nombre y sin rastro del juego

`SaveInstanceStealth.lua` hace el dump con **decompile ON y todo ON**, pero:

- **Telemetría apagada antes de cargar**: `getgenv().RSOPS_OFF = true` +
  `rsops/optout.txt`. El 420 no reporta nada a robloxscripts.com.
- **Sin ReflectionService**: `getgenv().__SaveInstance420NoReflection = true`
  hace que el 420 use su snapshot interno en vez de `game:GetService("ReflectionService")`.
  Es el mismo tipo de huella que `UGCValidationService`: un juego puede hacer
  `game:FindService("ReflectionService")` y saber que hay un dumper. Con el flag,
  ese servicio nunca se crea (pierdes alguna propiedad muy nueva; `Script.Source`
  y `AttributesSerialize` siguen saliendo porque están en el snapshot).
  En USSI el equivalente es `RiskyServicesDisabled = { UGC = true, Reflection = true, Encoding = true }`
  (`Paranoid = true` en el script).
- **Nombre neutro**: `Map_#######.rbxlx`. El 420 por defecto guarda
  `"<nombre del juego> - <placeid> - <fecha UTC>"`; eso es exactamente lo que se
  quita.
- **Scrub del contenido** (lee el archivo, lo reescribe y borra el temporal):
  - nombre del lugar, `PlaceId`, `GameId`, `CreatorId`, nombre del creador
    (`GetProductInfo`) → `Game` / `0` / `Creator`;
  - URLs, webhooks y dominios propios → `https://example.invalid`
    (`ScrubLinks = true`);
  - firmas del dumper: `SaveInstance420`, `SaveInstance 420`,
    `UniversalSynSaveInstance` y la carpeta `ServerStorage.SaveInstance420`
    donde el 420 mete los nil instances → `Extras`;
  - `ExtraTokens = { "NombreInterno", "discord.gg/algo", "@autor" }` para
    cualquier otra cadena que delate el juego.
- **Verificación**: si algún token sobrevive al scrub (por ejemplo escapado en
  el XML), escupe `[Stealth] quedan restos: ...` en vez de callarse.
- **Limpieza**: borra el temporal y `SaveInstance420/` / `SaveInstance/` del
  workspace del executor.

Lo que **no** puede borrar (y conviene saber antes de creerse invisible):

| Rastro | Por qué queda | Cómo se quita |
| --- | --- | --- |
| `rbxassetid://…` de texturas, sonidos, mallas, animaciones | Es el contenido del juego; quitarlo lo deja en gris | `ScrubAssets = true` (rompe visuales) o volver a subir los assets |
| Nombres internos de modelos, carpetas, GUI y textos | Son parte del juego | `ExtraTokens` para los que conozcas |
| Código decompilado con sus strings, endpoints y estilo | Es el juego | `ScrubLinks = true` ayuda; el resto es leerlo y reescribirlo |
| Forma del mapa, `Lighting`, terreno | Geometría | Nada: es literalmente el juego |
| Cabecera del decompiler (`-- Decompiled with …`) | La pone el decompiler | `gsub` a mano si molesta |

Con eso, un archivo no dice **ni el nombre, ni el id, ni el creador, ni de dónde
salió**; lo que sigue contando el juego es el juego en sí.

## 7. Nota

Todo esto es para estudiar y entender cómo está hecho un juego (y de paso
aprender a proteger el tuyo). Volver a subir un lugar copiado es infracción de
los TOS de Roblox y de los derechos del autor, y Roblox sí puede comparar
contenido entre universos: los tips de arriba bajan el ruido del *dumper
mientras trabajas*, no convierten una copia en algo legítimo.

---

### Fuentes

- Save Instance 420 Edition / Cloning (SirMeme): README y opciones — https://github.com/lollopanta/Cloning
- USSI (docs de opciones) — https://luau.github.io/UniversalSynSaveInstance/api/UniversalSynSaveInstance/
- USSI mirror con módulos (último commit oficial 949503c) — https://github.com/TrapstarKS/UniversalSynSaveInstance
- USSI "Clean Map" v3.0.0 (presets, manifest, verificación) — https://github.com/sasahussein01/UniversalSynSaveInstance
- BetterSaveinstance (terrain/`gethiddenproperty`) — https://github.com/ledutuu/BetterSaveinstance-Complete
- Luacid decompiler — https://luacid.dev/ (release: r/robloxhackers, ago 2026)
- Medal decompiler — https://github.com/shrimp-nz/medal
- LunaUX decompiler — https://github.com/boydev-1444/lunaux-decompiler
- BetterDecompiler (post-proceso con IA, hookea `decompile`) — https://github.com/officialmelon/BetterDecompiler
- DexMinus — https://github.com/wis-hh/DexMinus
- Detección de saveinstance vía UGCValidationService — https://devforum.roblox.com/t/saveinstance-injection-detection-exploit-detection/3659786
- Detección de Dex por tablas débiles/GC — https://devforum.roblox.com/t/awp-injection-detection-hook-detection-infinite-yield-detection-dex-explorer-detection/3560554
- Detección de saveinstance (discusión 2026) — https://devforum.roblox.com/t/how-to-create-a-saveinstance-detection/4689056
- Anti-decompile de Konstant v2.1 — https://devforum.roblox.com/t/anti-decompile-technique-for-konstant-v21-decompiler/3797428
- Luau/LocalScripts no decompilables con `RunContext = Client` — https://devforum.roblox.com/t/prevent-localscripts-from-being-decompiled/3379556
