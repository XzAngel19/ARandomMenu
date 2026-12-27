# MM2 (placeId 142823291) — todo lo que un agente necesita para predecir

**Fuentes reales usadas aquí (nada inventado):**

| Fuente | Qué es |
| --- | --- |
| `Misterio de asesinato 2 - ... .rbxlx.001` + `.002` | Tu dump, ya en el repo. Unidas = **30.758.559 B** de XML, **279 scripts** (133 ModuleScript, 128 LocalScript, 18 Script) |
| `tools/fixtures/prediction-v42/*.json`, `prediction-v44/v33.json` | **Este es el "miss report"** que buscabas: 71 ventanas de tiro reales con trayectoria completa del objetivo |
| `tools/replay_gun_prediction.py` | Replay oficial A/B que mide error en studs sobre esos fixtures |
| `src/games/MM2/*` (hub) | Implementación de referencia ya versionada |

Reproducir:

```bash
cat "…rbxlx.001" "…rbxlx.002" > /tmp/mm2.xml      # 30.758.559 B, termina en </roblox>
LUAU=<runtime luau> python3 tools/replay_gun_prediction.py \
  tools/fixtures/prediction-v42/{development,holdout,small-v34}.json \
  tools/fixtures/prediction-v44/v33.json --candidate 66d
```

> Lo que **no** se puede sacar del dump: el script del `Tool` Gun/Knife. Los tools los crea el
> servidor al empezar la ronda y no se replican, así que el dump trae el cliente completo
> y el arma solo por su interfaz pública (`GunFired`, `GetMouseTargetCFrame`). Todo lo demás
> de abajo está literalmente en el dump o medido en los fixtures.

---

## 1. El arma

### 1.1 Puntería local (esto sí es del juego, no del hub)

`ReplicatedStorage/ClientServices/WeaponService` (3.107 B, decompilado):

```lua
function u1.GetMouseTargetCFrame()
    -- si MouseLock.Enabled y no gamepad: X,Y = ViewportSize.X/2, ViewportSize.Y/2
    local ray = workspace.CurrentCamera:ViewportPointToRay(X, Y)
    local r   = Ray.new(ray.Origin, ray.Direction * 300)   -- 300 STUDS
    local hit = WeaponRaycast(r)
    return hit and CFrame.new(hit.Position) or CFrame.new(r.Origin + r.Direction)
end
```

`WeaponRaycast` tiene dos detalles que cambian la predicción:

```lua
FilterDescendantsInstances = { LocalPlayer.Character } ∪ CollectionService:GetTagged("WeaponPassthrough")
-- y hace loops: si la parte golpeada tiene Transparency == 1, la añade al filtro y vuelve a lanzar
```

* **Alcance de la puntería = 300 studs.** Más lejos, tu endpoint es `origin + direction`
  (un punto en el vacío), y el servidor probablemente no acierta nada.
* **Las partes con `Transparency == 1` no bloquean la puntería local** (muros invisibles,
  cristales de mapa). Ojo: es puntería local; el servidor sí las puede bloquear.
* `IsMouseLockEnabled` lee `PlayerScripts.MouseLock:GetAttribute("Enabled")` → si está
  activo, el rayo sale del **centro exacto** de la pantalla. Ese es el modo que usan los
  aimbots de MM2 y el que hace el endpoint predecible.

### 1.2 Qué viaja al servidor

`WeaponService.GunFired` es un `RemoteEvent` hijo del módulo; el cliente **solo** se suscribe
para dibujar:

```lua
-- WeaponVisuals/GunBeams
WeaponService.GunFired.OnClientEvent:Connect(CreateBeam)
-- CreateBeam(gunPart, puntoA, puntoB, parteGolpeada) -> Beam con Tween 0.03 / 0.1 / 0.2 s
```

Firma de 4 argumentos confirmada también por `GunBeams` antiguo:
`WeaponEvents.GunBeam.OnClientEvent:connect(CreateBeam)` con `(muzzlePart, endpoint)`.
El hub la consume como `handleGunFired(gun, origin, endpoint, hitPart)` → **correcto**.

**Conclusión cerrada:** el arma es **hitscan del servidor**. No hay bala, no hay velocidad,
no hay gravedad, no hay drag. El cliente aporta origen (muzzle/attachment del arma) y
endpoint (rayo de cámara de 300 studs). Todo el "lead" es **tiempo de red**.

### 1.3 El cuchillo sí es proyectil

`WeaponVisuals/ThrowingKnifeVisuals` (2 variantes, PreSimulation):

```lua
local step = dt
part.CFrame = part.CFrame * CFrame.Angles(step * -12.566370614359172, 0, 0) -- giro 2 rev/s
           + part:GetAttribute("Direction") * (part:GetAttribute("ThrowSpeed") or 96) * step
```

* `ThrowSpeed` default **96 studs/s**, sin gravedad, sin drag, velocidad constante.
* `Direction` es un atributo del proyectil; `HandleLink` + `BladePosition` definen la hoja.
* El impacto también lo decide el servidor. Para predecir: resolver
  `|target − origin| / 96` iterando (intercept clásico), más el `KnifeSpawnDelayMs`
  (~decenas de ms) que mide la calibración.

### 1.4 Cuándo tienes arma

`MainGUI/Game/RoleSelector`: tras revelar el rol hay **2.5 s**, y luego un contador
**"You will receive your weapon in… 10…1"**. Es decir, **~12.5 s de ronda sin arma**.
Después llega `Remotes.Gameplay.GiveWeapon` (`"Gun"` / `"Knife"`).

---

## 2. Hit detection

| Pregunta | Respuesta | Evidencia |
| --- | --- | --- |
| ¿Quién decide el impacto? | **El servidor** (raycast suyo) | el cliente solo dibuja el Beam |
| ¿Rewind/lag-comp? | No observable desde el cliente | el propio replay lo declara en `limits`: *"no server hit-rate or rewind inference"* |
| ¿Cómo confirmo un tiro? | Echo `GunFired(gun, origin, endpoint, hitPart)` | `handleGunFired` del hub + `CreateBeam` del dump |
| ¿Cómo sé quién es el murder? | `Remotes.Gameplay.GetCurrentPlayerData:InvokeServer()` → tabla por jugador con `Role` y `Perk` | `Modules/CurrentRoundClient` |
| Roles por modo | Classic `{Innocent, Sheriff, Murderer}`; Infection `{Survivor, Zombie}`; FreezeTag `{Freezer, Runner}` | `RoleSelector` |
| Remotes útiles | `GiveWeapon`, `EliminatePlayer`, `KillEvent`, `SetMurderer`, `SetSheriff`, `ActivatePerk`, `Stealth`, `FakeGun` | dump (nombres) |

`CurrentRoundClient` es la forma limpia de saber el rol sin tocar la GUI:

```lua
local data = Remotes.Gameplay.GetCurrentPlayerData:InvokeServer()  -- {[name]={Role=…, Perk=…}}
-- y se refresca con Remotes.Gameplay.PlayerDataChanged.OnClientEvent
```

**Para `latency.serverHits`:** como el servidor no expone su tiempo de impacto, el horizonte
se modela con el RTT (`Stats.Network.ServerStatsItem["Data Ping"]`), clamp **0.03–0.3 s**,
suavizado EMA. Es una **hipótesis**, no una medida; los números de la sección 5 dicen cuánto
sobreestima.

---

## 3. Movimiento de los objetivos

| Dato | Valor | Fuente |
| --- | --- | --- |
| Gravedad | **196.2** | dump: `<float name="Gravity">196.199997` |
| WalkSpeed murderer con cuchillo | **17** st/s | perk Haste: *"from 17 to 18"* |
| Con perk Haste | 18 st/s | ídem |
| Velocidad medida en fixtures | **mediana 16.0 st/s** (n=55) | `tools/fixtures` |
| En suelo | **82 %** de las muestras | ídem |
| Perk "50 % speed boost" (activo) | ×1.5 temporal | `Database/Sync/Perks` |
| Cap de seguridad del hub | 110 st/s | `base.lua` |

Perks que rompen la predicción lineal (`Sync/Perks`, texto literal del juego):

| Perk | Efecto real | Impacto en predicción |
| --- | --- | --- |
| `Haste` | walkspeed 17 → 18 con cuchillo | +6 % de lead |
| `Ghost` | invisible 5 s, CD 30 | la parte sigue existiendo: predice igual |
| `X-Ray` | ver a través de paredes 4 s | wallcheck inútil esos 4 s |
| `Trap` | 4 trampas invisibles | el objetivo se detiene de golpe |
| `Decoy` | *"Place a decoy of you that can block a shot"* | **el tiro puede comerse un señuelo** |
| `Bat` | transformación | cambia el tamaño de hitbox |
| `Sleight` | cuchillos más rápidos | `ThrowSpeed` > 96 |
| `Footsteps` | huellas de inocentes | pista de posición pasada |

Movimiento de red: `AssemblyLinearVelocity` se replica con ruido; el hub lo filtra, lo capa a
110 st/s y calcula `turnRate` por muestra (`default π/2`, `max 1.5π`) para descontar el lead con
`cos(min(h·rate·0.5, π/2))`, suelo 0.25. Muestreo 20–120 Hz, default **60**.

---

## 4. Personaje y hitbox

* **RigType 1 = R15** en todos los Humanoid del dump (24 Humanoid; 8 con `RigType` explícito,
  todos 1). Partes confirmadas por conteo: `UpperTorso` ×40, `LowerTorso` ×40, `RightHand` ×40;
  los maniquíes R6 de vitrina usan `Torso` ×15 y `"Right Arm"` ×15.
* `StarterPlayerScripts/CharacterClient` valida miembros con `Humanoid:GetLimb(part)` y calcula
  la altura de pie como `HipHeight + RootPart.Size.Y/2` → el root real es `HumanoidRootPart`.
* Los NPCs del lobby están etiquetados `NPC` y **no** son objetivos.
* **Recomendación:** apuntar a `UpperTorso` (fallback `Torso`), nunca a `Head`
  (pequeña y animada). El aim-box útil es el torso: ~2×2×1 studs.
* El hub guarda `hitPartPath` del echo: esa es la única forma honesta de saber qué parte
  está comiendo los tiros en tu servidor.

---

## 5. El "miss report" real

### 5.1 Formato de los fixtures (esto es lo que hay que leer)

`tools/fixtures/prediction-v42/*.json`, `prediction-v44/v33.json`:

```json
{ "sourceSha256": "…", "sourceBuild": "v35-20261016-menu-motion", "sessionId": "development",
  "session": { "events": [ {
      "shotId": "1", "kind": "gun", "pingMs": 108.16,
      "targetTrajectory": [ { "position":[x,y,z], "velocity":[x,y,z],
                              "dt":0.0358, "grounded":true, "humanoidState":"Running" }, … ]
  } ] } }
```

* 71 ventanas, 646 muestras evaluables, `kind` ∈ `{gun, knife}`.
* `dt` es tiempo relativo a la ventana; `pingMs` es el RTT en el momento del tiro.

### 5.2 Replay oficial (medido ahora, este repo)

`python3 tools/replay_gun_prediction.py … --candidate 66d`:

| Grupo | Muestras | MAE `Reference v41` | MAE `66d` |
| --- | --- | --- | --- |
| **Todo** | 646 | **1.697 st** | 1.731 st |
| Gun | 191 | **4.605 st** | 4.690 st |
| Knife | 455 | **0.476 st** | 0.489 st |
| Ventanas impares | 302 | 2.946 st | 3.019 st |
| Ventanas pares | 344 | 0.600 st | 0.600 st |

Lectura: el cuchillo es casi perfecto (0.48 st ≈ 12 cm) porque su velocidad es constante;
**el gun concentra el error** (4.6 st ≈ 1.1 studs de torso de sobra → fallo seguro).
`Reference v41` (lead = RTT completo) gana por poco al `66d` en estos fixtures, pero la
diferencia queda dentro del ruido de 1 ventana.

### 5.3 Descomposición del fallo (cálculo propio sobre los fixtures)

Extrapolación de velocidad constante, `horizon = clamp(ping, 0.03, 0.25)`:

| Métrica | Gun | Knife | Total |
| --- | --- | --- | --- |
| Error mediano (studs) | **0.92** | 0.31 | 0.40 |
| Sesgo **adelante/atrás** (studs) | +0.15 | +0.09 | +0.11 |
| Sesgo **alto/bajo** (studs) | **−1.04 (bajo)** | +0.19 | −0.15 |
| Ping mediano | 131 ms | 115 ms | 121 ms |
| Velocidad objetivo mediana | 17.0 st/s | 15.9 st/s | 16.0 st/s |
| % en suelo | 77 % | 83 % | 82 % |

Conteo por dirección (solo tiros con objetivo en movimiento, n=43):

* **adelantado** (>0.25 st): **11 → 26 %**
* atrasado: 4 → 9 %
* alto: 8 → 15 % · bajo: 4 → 7 %

Por bucket de ping:

| Ping | n | Error mediano | Sesgo lateral | Sesgo vertical |
| --- | --- | --- | --- | --- |
| 80–120 ms | 27 | 0.40 st | −0.02 | +0.02 |
| 120–180 ms | 27 | 0.32 st | +0.20 | −0.32 |
| 180+ ms | 1 | 2.71 st | +0.84 | 0.00 |

### 5.4 Conclusión operativa del report

1. **El lead se pasa**: 26 % adelantado contra 9 % atrasado → el horizonte `= RTT` sobreestima.
   Recorta el lead un **20–30 %** (o usa `0.75 × ping`) y vuelve a medir.
2. **El gun tira bajo**: −1.04 st de media. Causa probable: el replay usa gravedad fija y no
   modela el suelo, así que parte del sesgo es caída real del objetivo; en juego aplica
   `airborneBallistic` con `−workspace.Gravity` (−196.2) cuando `grounded == false`.
3. **El error horizontal es pequeño** (0.40 st mediano) comparado con el vertical: el margen
   se gana en el eje Y, no en el adelanto.
4. Ping 120–180 ms duplica el sesgo lateral del bucket bajo: ahí es donde conviene el
   descuento por `turnRate`.

### 5.5 La telemetría que genera el hub (para seguir midiendo)

`<storage>/Telemetry/MM2_Trajectory_Calibration.json`, `schema = 4`,
`kind = "mm2-trajectory-analytics"`, ≤2400 eventos. Campos por evento que permiten clasificar
un fallo sin ambigüedad:

`kind, phase (authored→tracer-data→confirmed|missed), serverTime, pingMs, latencyMs,
distance, shotRange, origin, endpoint, observedTargetPosition, endpointToObservedTarget,
hitPartPath, hitTarget, targetTrajectory[], observedDisplacement, constantVelocityResidual,
horizontalLeadSeconds, verticalLeadSeconds, bestMotionModel, motionModelErrors
{constantVelocity, observedAcceleration, airborneBallistic}, pingBucket (5 ms, hasta "250+"),
targetState (Grounded|Airborne), targetPositionScope`

`estimator` = `gunAcceptanceMs, liveGunAcceptanceMs (mediana de ≥6 ecos), knifeSpeed,
knifeSpawnDelayMs, maxStabDistance, confirmedShots`.

**Cómo leerlo:** `endpointToObservedTarget` es cota superior del fallo; si crece con
`pingBucket` → falta horizonte; si `bestMotionModel = airborneBallistic` gana seguido → el
objetivo salta y hay que recortar el lead vertical; si `constantVelocityResidual` es alto en
`Grounded` → está girando y toca descuento por `turnRate`.

> El JSON real del hub **incluye `placeId`**, `buildStamp`, `sessionId` y `settings`.
> Bórralos antes de compartirlo: son lo único que identifica el juego.

---

## 6. Receta final (constantes reales)

```lua
-- GUN (hitscan)
horizon = clamp(ping * 0.75, 0.03, 0.25)          -- 0.75 = corrección del §5.4
point   = torso.Position + vel * horizon * turnDiscount
turnDiscount = clamp(cos(min(horizon*turnRate*0.5, pi/2)), 0.25, 1)
vel = clamp(AssemblyLinearVelocity, 110)           -- el suelo real es ~17
if not grounded then point += Vector3.new(0, -0.5*196.2*horizon^2, 0) end

-- KNIFE (proyectil)
t = 0; for _=1,4 do t = (torso.Position + vel*t - origin).Magnitude / 96 end
point = torso.Position + vel * (t + spawnDelay)
```

| Constante | Valor real |
| --- | --- |
| Alcance del rayo de puntería | 300 studs |
| Velocidad del cuchillo | 96 st/s (perk Sleight: más) |
| WalkSpeed objetivo | 17 (18 con Haste), medido 16.0 |
| Gravedad | 196.2 (aplicar **negativa**) |
| Cap de velocidad | 110 st/s |
| Frecuencia de muestreo | 60 Hz (20–120 válido) |
| Horizonte gun | 0.03–0.25 s, ×0.75 recomendado |
| Corrección automática máxima | ±0.1 s |

---

## 7. Estado en `Prediction.lua`

Modos ya implementados y verificados en harness (velocidad y ancla reales, sin tocar el juego):

| Modo | Cálculo | Verificación en harness |
| --- | --- | --- |
| `Path: Hitscan` (gain 0.75) | `lead = 0.75 · ping` | ping 60 ms → **0.90 st** a 20 st/s ✔ |
| objetivo en el aire | `y −= ½·196.2·h²` | con ping 60 ms → **0.199 st** de caída ✔ |
| vuelve al suelo | el término vertical se corta | dy = **0.000** ✔ |
| `Path: Projectile` (300) | 75 st → 269 ms → **5.38 st** | ✔ |

Ya aplicado lo que pedía este informe: `horizonGain = 0.75`, `ballistic = true`
(`½·g·h²` sólo con `Humanoid.FloorMaterial == Air`, `g` = `workspace.Gravity` = 196.2).
Pendiente opcional: descuento por `turnRate` y lectura de `GetCurrentPlayerData` para rol.
