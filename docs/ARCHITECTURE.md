# Arquitectura: qué fichero tocar

| Carpeta | Qué es | ¿Se edita? |
| --- | --- | --- |
| `loader/` | El arranque. `main.lua` es la entrada; cada otro fichero hace una cosa. | Sí |
| `src/Wurst.lua` | El fichero único que descarga el ejecutor. Sale de `loader/`. | No, se genera |
| `src/libraries/` | Librerías comunes y `Manifest.lua`, el catálogo único de módulos. | Sí |
| `src/libraries/bundle.lua` | Todos los módulos en un fichero. | No, se genera |
| `src/guis/` | Las ventanas del menú. | Sí |
| `src/games/` | Las tarjetas: `universal/` y una carpeta por juego. | Sí |
| `tools/` | Generadores, auditorías y pruebas. | Sí |

## Después de un cambio

```bash
python3 tools/build_loader.py                       # si tocaste loader/
python3 tools/build_bundle.py --stamp <SOURCE_STAMP> # si tocaste src/
bash tools/validate.sh                              # todo lo demás
```

`SOURCE_STAMP` está en `loader/main.lua` y tiene que cambiar cuando cambia el
bundle: si los dos no coinciden, el menú no usa el bundle.

## Cómo son los ficheros de `loader/`

Cada uno devuelve una función que recibe `deps` y solo ve lo que le pasan ahí.
`main.lua` los llama con `include("nombre")({...})`. Así cada uno tiene su propio
límite de 200 variables locales, y se ve de un vistazo de qué depende.

## Publicar en otra rama

El menú descarga sus módulos de `RUNTIME_BRANCH` (`loader/main.lua`). Si copias
esto a otra rama, cambia ese nombre, regenera y actualiza `docs/LOADER.md`,
`docs/wurst-loader.lua` y `tools/test_v195_loader.py`.

## Nombres de los módulos

Todos en una palabra, `ModuleName`. La lista, con los nombres antiguos, está en
`docs/MODULE-NAMES.md`.

## MM2: `base.lua` y `Core/`

`src/games/MM2/base.lua` es la entrada: construye las partes de `Core/`, publica
`state.mm2Core` para las tarjetas y lo desmonta todo al cerrar.

| Parte | Qué hace |
| --- | --- |
| `Core/WeaponInfo.lua` | Quién lleva qué arma, quién está vivo, línea de visión |
| `Core/Roles.lua` | El rol de cada jugador |
| `Core/MapFinder.lua` | Mapa, lobby y pistola en el suelo |
| `Core/Markers.lua` | Carpetas y marcas que dibujan los ESP |
| `Core/RoundState.lua` | Lobby o mapa, eventos y reloj de la ronda |
| `Core/AimMath.lua` | Matemática común, latencia y origen del arma |
| `Core/Calibration.lua` | El registro opcional de disparos, que pregunta antes |
| `Core/ShotFeedback.lua` | La barra de espera tras fallar |

Cada parte recibe sus dependencias por nombre en `build("Parte", {...})`, y si
abre conexiones devuelve `stop`. El orden de carga está en `Manifest.lua`:
primero `Core/`, luego `base.lua`, luego las tarjetas. Las pruebas leen el
núcleo con `tools/mm2_source.py`, sin depender de en qué fichero está cada función.
