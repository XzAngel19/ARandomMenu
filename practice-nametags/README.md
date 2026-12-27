# Nametags

Sistema de nametags para un place **tuyo**: nombre legible, color de equipo, barra de vida,
desvanecido por distancia y **oclusión real** (si hay pared entre la cámara y la cabeza, el tag
se apaga). No es un ESP: no dibuja jugadores a través de geometría ni los marca ocultos.

Todo compila en Luau (`luau-compile` limpio en los tres archivos).

## Árbol (Rojo)

```
src/
  ServerScriptService/
    NametagService.server.luau     -- publica DisplayName/TeamColor como atributos
    NametagStress.server.luau      -- opcional: 12 maniquíes que corren, giran y saltan
  StarterPlayer/StarterPlayerScripts/
    Nametags.client.luau           -- construye y actualiza los BillboardGui
```

`default.project.json` mínimo si no tienes uno:

```json
{
  "name": "NametagsDemo",
  "tree": {
    "$className": "DataModel",
    "ServerScriptService": { "$path": "src/ServerScriptService" },
    "StarterPlayer": {
      "$className": "StarterPlayer",
      "StarterPlayerScripts": { "$path": "src/StarterPlayer/StarterPlayerScripts" }
    }
  }
}
```

`rojo serve` → conectar en Studio → Play. El stress rig solo corre en Studio
(`RunService:IsStudio()`), nunca en un servidor en vivo.

## Qué hace distinto a un nametag naíf

| Problema típico | Aquí |
| --- | --- |
| Tag visible a través de muros | `AlwaysOnTop = false` + raycast de oclusión cada 12 Hz con presupuesto de 6 rayos por frame (`occlusionBudget`), repartidos en round-robin |
| 20 tags = 20 raycasts por frame | Se rota un cursor; cada tag se reevalúa a 12 Hz como máximo, y solo si está visible por distancia |
| Pop instantáneo al ocultarse | `alpha` se interpola a `lerpPerSecond = 14`; el tag se apaga suave y `gui.Enabled = false` cuando baja de 0.02 (no se dibuja lo invisible) |
| Tag gigante de cerca, ilegible de lejos | `MaxDistance` recortado a `maxDistance * 1.05` y fade lineal desde `0.55 × maxDistance` |
| Gui duplicada al respawnear | `destroyTag` en `CharacterRemoving` y comprobación `player.Character ~= tag.character` en cada pasada |
| Nombre falsificable desde el cliente | El servidor publica `DisplayName` como atributo del `Player`; el cliente solo lo lee |
| Loop propio por jugador | Una sola conexión a `RenderStepped` y una tabla de roster |

## Coste

* 1 conexión a `RenderStepped`, 1 a `Heartbeat` (solo el stress rig).
* Actualizaciones de texto/salud a **20 Hz**, no por frame.
* Raycasts: `occlusionHz × jugadores / 60`, acotado por `occlusionBudget` por frame.
  Con 24 jugadores → ~4.8 rayos/s por tag → ~0.08 rayos por frame en total.

## Cómo medirlo

1. `NametagStress` activo → 12 maniquíes a 10–22 studs/s, con saltos.
2. Mira la barra de rendimiento de Studio (`Ctrl+Alt+F` / MicroProfiler) antes y después:
   el delta debería quedar por debajo de 0.2 ms con 24 tags.
3. Prueba de oclusión: pon una pared entre cámara y maniquí → el tag debe apagarse en
   ≤ 150 ms, sin parpadeo al caminar en paralelo a la pared.
4. Prueba de lejos: a 140 studs el tag desaparece; a 120 se ve al ~40 % de opacidad.

## Notas de diseño

* `StudsOffsetWorldSpace = (0, 1.6, 0)` ancla el bloque encima de la cabeza sin pelear con
  la escala del personaje; si usas R15 con accesorios altos, súbelo a 2.0.
* El acento inferior usa `TeamColor` del equipo; si no hay equipo, cae a un gris neutro.
* La barra de vida lee `Humanoid.Health` (replicado), no atributos: cero tráfico extra.
* Si quieres nombres sobre NPCs, reutiliza `buildTag` con un `Model` + `Humanoid`; el resto
  del módulo no asume que el dueño sea un `Player`.

## Límite claro

Este código no revela jugadores ocultos ni los resalta a través de paredes: precisamente
hace lo contrario, los apaga. Una versión que los muestre a través de geometría en una
partida ajena no la voy a escribir; en un place propio no tiene sentido, y en el de otro
es una ventaja contra gente que no la tiene.
