# MM2 — datos del arma, hit detection, movimiento y reportes de fallo

> **Antes de nada:** los archivos `Misterio de asesinato 2 - 142823291 - 2026-12-27 17.38.51.rbxlx.001/.002`
> **no están en el workspace** (solo hay `Place_93978595733734_parte*.rbxlx`, que es otro juego).
> Todo lo que sigue sale del **código cliente de MM2 que sí está versionado** en el repo
> (`src/games/MM2/base.lua`, `Blatant/Shoot.lua`, `Blatant/KnifeThrow.lua`,
> `Other/TrajectoryCalibration.lua`), que es la implementación real y no una suposición.
> Si subes las dos partes del dump, las concateno y saco de ahí el script original del arma.

---

## 1. El arma / el proyectil

**Es hitscan. No hay proyectil.**

```lua
-- src/games/MM2/Blatant/Shoot.lua
local remote = gun:FindFirstChild("Shoot")            -- RemoteEvent del Tool "Gun"
remote:FireServer(
    CFrame.lookAt(origin.Position, resolved.endpoint), -- rayo: de dónde
    CFrame.new(resolved.endpoint)                      -- rayo: hasta dónde
)
```

Consecuencias directas para la predicción:

| Pregunta | Respuesta | Fuente |
| --- | --- | --- |
| ¿Hitscan o proyectil? | **Hitscan** (`Raycast` en el servidor) | `Shoot.lua:592`, `:622` |
| Velocidad de lanzamiento | **Infinita** (no existe) | — |
| Gravedad / drag | **Ninguno** | — |
| Punto de origen | `HumanoidRootPart.GunRaycastAttachment.WorldCFrame`; si no existe: `Muzzle` → `Handle` → `RightHand` → `Right Arm` → `Head` → cámara | `base.lua:1620-1655` |
| Fire delay | Ninguno propio: solo `gun.Enabled`, atributos `Disabled` / `Reloading` / `IsReloading` | `Shoot.lua:508-514` |
| Lifetime | N/A (el rayo se resuelve en un frame del servidor) | — |
| ¿Hereda tu movimiento? | **Sí**: el origen está pegado a tu root, así que se mueve contigo entre que disparas y el servidor procesa | `getGunOriginCFrame` |

Modo *silent*: reconstruye el origen cerca del objetivo (`buildSilentShot`) y, si eso choca,
vuelve al muzzle real; nunca cambia el destino.

**Lo que esto implica:** la distancia **no** entra en el cálculo. Lo único que separa tu
punto de mira del punto que ve el servidor es **tiempo** (`RTT` + interpolación), no una
cuadrática de velocidad de bala. Modelar `speed = 300` para el arma de MM2 es un error de
modelo: sobra la velocidad y falta el horizonte de red.

---

## 2. Hit detection

- **Decide el servidor.** El cliente solo manda `origin` y `endpoint`; el impacto lo resuelve
  el raycast del servidor sobre la posición que él tiene en ese instante.
- **Rewind del servidor:** no es observable desde el cliente. El repo modela dos hipótesis
  (`predictionModel`):
  - `"Reference v41"` (default): el punto se adelanta por **todo el RTT** (clamp 0–0.25 s).
  - `"66d"` (legado): usa la **aceptación medida** de disparos confirmados
    (`estimator.gunAcceptanceMs`) + `1/40 + 1/120` y biasses acotadas.
- **Validación previa** (`base.lua:3995 validateGunShot`): el objetivo debe seguir siendo
  murderer, ronda activa, cuerpo vivo, geometría válida, y con WallCheck el camino
  muzzle→endpoint **y** origen→endpoint debe estar libre. Con WallCheck off se permite
  atravesar mapa, pero el rayo tiene que terminar dentro del objetivo (no disparar al aire).
- **Confirmación:** el echo `GunFired` trae `origin`, `endpoint` y `hitPart`; de ahí salen
  `hitPartPath`, `hitTarget` y `endpointToObservedTarget`.

**Para `latency.serverHits`**: usa el RTT (medido por `Stats.Network.ServerStatsItem["Data Ping"]`
en `getEstimatedLatency`, suavizado con `alpha = 1 - exp(-dt/0.5)`), clamp **0.03–0.3 s**.
Si hay historial, el número bueno es la mediana de los últimos ecos confirmados
(`liveGunAcceptanceMs`, ≥6 muestras) o `estimator.gunAcceptanceMs`.

---

## 3. Cómo se mueven los objetivos

- **Velocidad**: `root.AssemblyLinearVelocity`, filtrada y **capada a 110 studs/s**
  (`base.lua:1416`). Sirve para dash/fling sin que el predictor explote.
- **Tasa de giro**: medida por muestra en `getFilteredVelocity`; límites
  `defaultTurnRate = π/2`, `maxTurnRate = 3π/2` rad/s. Se usa para descontar el lead:
  `discount = clamp(cos(min(horizon * rate * 0.5, π/2)), 0.25, 1)`.
- **Estado**: `isMotionGrounded(humanoid, velocity)` → `Grounded` / `Airborne` (salto,
  caída, plataforma). En el reporte se etiqueta `targetState` y `targetJumped`.
- **Muestreo**: `motionSampleHz` configurable **20–120 Hz**, default **60**.
- **Tres modelos candidatos** que el propio sistema puntúa contra la posición final real:
  `constantVelocity`, `observedAcceleration` (aceleración capada a 500), y
  `airborneBallistic` (con `workspace.Gravity`). Gana el de menor error y se guarda como
  `bestMotionModel` (sirve para saber si el objetivo estaba caminando, girando o volando).

Clamps de lead del repo: horizontal y vertical en **[-0.15, 0.6] s**; horizonte
**0.02–0.45 s** (66d) y **0–0.25 s** (reference); bias manual **±0.15 s**; corrección
automática **±0.1 s**.

---

## 4. Personajes, NPCs y hitbox

- **Partes que usa**: `HumanoidRootPart`, `UpperTorso` (R15), con fallback a `Torso`,
  `Head`; brazos R6 como `Right Arm` / `RightHand`. El predictor debe preferir
  **UpperTorso/Torso**, no la cabeza (cabeza = hitbox pequeña y animada).
- **Hitbox real**: el nombre exacto de la parte golpeada viene del echo `GunFired` y se
  guarda como `hitPartPath` (ruta completa, máx. 512 chars). Eso te dice qué parte está
  recibiendo los tiros en la práctica (torso vs brazo vs cabeza).
- **NPCs**: el core actual solo itera `Players` (`isPlayerAlive`, `Players:GetPlayers`), así
  que **no** cubre NPCs de mapa ni modelos; si el dump revela NPCs con Humanoid habría que
  añadir escaneo de `workspace` por `Humanoid` + `HumanoidRootPart`.
- **Evidencia de rol** sin depender de la UI: `hasMurdererCollisionGroup` (collision group
  `Murderer`) y `getPlayerWeapon(player, "Knife"/"Gun")`.

---

## 5. El "miss report" (calibración)

**Dónde vive:** `<carpeta del producto>/Telemetry/MM2_Trajectory_Calibration.json`
(en el hub: `Wurst/Telemetry/MM2_Trajectory_Calibration.json`), `schema = 4`,
`kind = "mm2-trajectory-analytics"`, hasta **2400 eventos** por sesión.

### Estructura del JSON

```
schema, kind, buildStamp, sessionId, historyBackup,
settings { motionSampleHz, silentSpawn, silentAim, silentSweep, wallCheck,
           leadBias, autoTuneLead, predictionModel },
placeId,            <-- ojo: esto identifica el juego
savedAt, reason, aggregateScope,
aggregate { gunAcceptanceMs{count,mean,m2,min,max}, knifeSpeedStudsPerSecond{...},
            knifeSpawnDelayMs{...} },
estimator { gunAcceptanceMs, confirmedShots, knifeSpeed, knifeSpawnDelayMs,
            liveGunAcceptanceMs, liveGunSamples, maxStabDistance,
            confirmedSpawnDelays },
motionBuckets[], events[]
```

### Campos por evento (los que importan)

| Campo | Qué te dice |
| --- | --- |
| `kind`, `phase` | `gun` / `stab`, y `authored` → `tracer-data` → `confirmed` / `missed` |
| `pingMs`, `latencyMs` | ping al disparar y **delay del echo** (transporte real) |
| `distance`, `shotRange` | distancia objetivo / longitud del rayo |
| `origin`, `endpoint` | qué pediste tú |
| `observedTargetPosition`, `endpointToObservedTarget` | posición del objetivo al recibir el echo y **cuánto se te fue el punto** (cota superior del fallo, no un miss probado) |
| `hitPartPath`, `hitTarget` | qué parte golpeó el servidor |
| `targetTrajectory[]` | `dt, serverTime, pingMs, position, velocity, moveDirection, humanoidState, grounded, jumping` |
| `observedDisplacement`, `constantVelocityResidual` | desplazamiento real vs. lo que predecía velocidad constante |
| `horizontalLeadSeconds`, `verticalLeadSeconds` | el lead real observado (clamp -0.15..0.6) |
| `bestMotionModel`, `motionModelErrors` | `constantVelocity` / `observedAcceleration` / `airborneBallistic` y el error de cada uno |
| `pingBucket`, `targetState` | bucket de ping (5 ms, hasta `250+`) y `Grounded`/`Airborne` |
| `targetPositionScope` | aviso explícito: posición observada al recibir, no en el instante del impacto |

### Cómo se lee (receta)

1. `estimator.gunAcceptanceMs` (o `liveGunAcceptanceMs` con ≥6 muestras) → **horizonte base**.
2. Media de `endpointToObservedTarget` por `pingBucket` y `targetState`:
   si los fallos van **adelantados** (endpoint por delante del objetivo) → el horizonte es
   demasiado largo; si van **detrás** → falta lead.
3. Si `bestMotionModel` = `airborneBallistic` gana mucho → los objetivos saltan/planean:
   recorta el lead vertical y no extrapoles Y con velocidad constante.
4. Si `constantVelocityResidual` es grande en `Grounded` → están girando: aplica el
   descuento por `turnRate`.
5. `hitPartPath` te dice dónde están entrando los tiros → elige esa parte como referencia
   del predictor (torso casi siempre).

---

## 6. Receta final para el predictor

```lua
horizon = clamp(ping, 0.03, 0.25) + bias        -- hitscan: SOLO tiempo, sin velocidad
point   = part.Position + velocity * horizon     -- part = UpperTorso | Torso
discount = clamp(cos(min(horizon*turnRate*0.5, pi/2)), 0.25, 1)
final    = part.Position + velocity * horizon * discount
```

- `speed` no entra: el arma es hitscan.
- `velocity` capada a **110 studs/s**; si es ~0 y hay `MoveDirection`, usa `MoveDirection`.
- Muestreo a **60 Hz** (20–120 vale), historia de ~0.35 s.
- WallCheck: `RaycastParams` excluyendo tu personaje; tramo final con `Include` del objetivo.
- Auto-tune con el JSON: nunca inventes más de **±0.1 s** de corrección.

### Estado en `Prediction.lua`

Añadí el modo que faltaba para este juego:

| Modo | Cálculo | Verificado en harness |
| --- | --- | --- |
| `Path: Hitscan` | `lead = ping` (60 ms de ping → **1.20 studs** a 20 studs/s) | ✔ |
| `Hitscan + 50 ms` | 110 ms → **2.20 studs** | ✔ |
| `Path: Projectile` (300) | cuadrática: 75 studs → 269 ms → **5.38 studs** | ✔ |

---

## 7. Nota de anonimato

El JSON de calibración contiene **`placeId`** (142823291 = el juego), además de
`settings`, `buildStamp` y `sessionId`. Si lo vas a compartir o pasar por una IA, borra
esas cuatro claves; el resto (`aggregate`, `estimator`, `events`) son solo números de física
y no dicen de qué juego son.
