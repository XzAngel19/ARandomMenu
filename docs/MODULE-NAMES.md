# Module names

Every module now has one name in one style, `ModuleName`: no spaces, and the menu
shows the same name as the file. Universal modules come first, then MM2.

The saved key does **not** change with the name. Your settings and keybinds from
before keep working, and the menu's search still finds a card by its old name
(`FORMER_NAMES` in `src/libraries/Framework.lua`). For a new module, use the same
word for the file, the card's `Name` and its line in `src/libraries/Manifest.lua`.

| Folder | Old name in the menu | New name | Old file | Saved key |
| --- | --- | --- | --- | --- |
| Blatant | Air Swim | **AirSwim** | Swim.lua | `Universal.Swim` |
| Blatant | same | **Fly** | same | `Universal.Fly` |
| Blatant | same | **Invisibility** | Invisible.lua | `Universal.Ghost` |
| Blatant | same | **Noclip** | same | `Universal.Noclip` |
| Blatant | Walk Fling | **WalkFling** | same | `Universal.WalkFling` |
| Blatant | Wall Crawling | **WallClimb** | Spider.lua | `Universal.Spider` |
| Combat | same | **Aimbot** | AimAssist.lua | `Universal.AimAssist` |
| Combat | same | **KillAura** | same | `Universal.KillAura` |
| Movement | Air Walk | **AirWalk** | same | `Universal.AirWalk` |
| Movement | Anti Fling | **AntiFling** | same | `Universal.AntiFling` |
| Movement | same | **Gravity** | same | `Universal.Gravity` |
| Movement | Infinite Jump | **InfiniteJump** | same | `Universal.InfiniteJump` |
| Movement | Jump Settings | **JumpControl** | Jump.lua | `Universal.Jump` |
| Movement | Freeze Animations | **MotionFreeze** | FreezeMovements.lua | `Movement.FreezeMovements` |
| Movement | Speed Settings | **SpeedControl** | Speed.lua | `Universal.Speed` |
| Movement | same | **Teleport** | ClickTeleport.lua | `Universal.ClickTeleport` |
| Other | Animations | **AnimationPlayer** | Animations.lua | `Universal.Animations` |
| Other | Anti AFK | **AntiAFK** | AntiAfk.lua | `Universal.AntiAFK` |
| Other | same | **Disguise** | same | `Universal.Disguise` |
| Other | Improve FPS | **Optimizer** | ImproveFps.lua | `Universal.ImproveFPS` |
| Other | Proximity Prompts | **ProximityPrompts** | same | `Universal.InteractExtender` |
| Other | Rejoin Server | **RejoinServer** | same | none, it is a button |
| Other | Server Settings | **ServerTools** | ServerSettings.lua | `Universal.ServerSettings` |
| Render | Zoom | **CameraZoom** | ZoomUnlocker.lua | `Universal.ZoomUnlocker` |
| Render | same | **Chams** | same | `Universal.Chams` |
| Render | FOV | **FieldOfView** | same | `Universal.FOV` |
| Render | same | **FreeCam** | same | `Universal.FreeCam` |
| Render | same | **Fullbright** | same | `Universal.Fullbright` |
| Render | HP | **HealthBars** | HP.lua | `Universal.HP` |
| Render | same | **ItemESP** | ItemRender.lua | `Universal.ItemRender` |
| Render | Nametags | **NameTags** | Nametags.lua | `Universal.Nametags` |
| Render | NPCESP | **NpcESP** | NPCESP.lua | `Universal.NPCESP` |
| Render | Player Pointers | **PlayerArrows** | Arrows.lua | `Universal.Arrows` |
| Render | same | **PlayerESP** | same | `Universal.PlayerESP` |
| Render | Markers | **Waypoints** | Markers.lua | `Universal.Markers` |
| Render | X-Ray | **XRay** | same | `Universal.XRay` |

## What changed in how they work

Only modules that change your own view, comfort or performance were reworked. All
others were renamed and nothing else.

| Module | What is better |
| --- | --- |
| Optimizer | Two presets (light, maximum FPS), shows the live FPS on the card, and scans the map once when several options change together. |
| Fullbright | Removes fog and haze, adjustable light level, adjustable day length. |
| FieldOfView | Changes smoothly at any frame rate (can be turned off). |
| CameraZoom | Gives back the limits the game set last, not the ones from when it was turned on. |
| FreeCam | Glides to a stop, adjustable boost, mouse wheel changes speed. |
| AntiAFK | Only acts after 150 seconds without any input from you. |
| AnimationPlayer | Fixed: turning it on raised an error and a saved ID did nothing when picked. Also loops reliably, survives a respawn and changes speed at once. |
| RejoinServer | Joins another server when yours is full or closed. |
| ServerTools | Asks for the place name once instead of every second, and marks subplaces correctly. |

## MM2

| Old name in the menu | New name | Old file | Saved key |
| --- | --- | --- | --- |
| Gun Aimbot | **GunAimbot** | Blatant/Shoot.lua | `MM2.Shoot` |
| KnifeStab | same | Blatant/KnifeAura.lua | `Universal.KillAura` |
| Auto Shoot | **AutoShoot** | same | `MM2.AutoShoot` |
| Knife Throw | **KnifeThrow** | same | `MM2.KnifeThrow` |
| Coin ESP | **CoinESP** | Render/CoinEsp.lua | `MM2.CoinESP` |
| Blurt Roles | **BlurtRoles** | same | `MM2.BlurtRoles` |
| Notifications | **RoundAlerts** | Other/Notifications.lua | `MM2.Notifications` |
| Auto Unbox | **AutoUnbox** | same | `MM2.AutoUnbox` |
| Auto Farm | **AutoFarm** | same | `MM2.AutoFarm` |
| Auto Vote | **AutoVote** | same | `MM2.AutoVote` |
| Auto Win | **AutoWin** | same | `MM2.AutoWin` |
| Coins Aura | **CoinAura** | Other/CoinsAura.lua | `MM2.CoinsAura` |
| Gun Aura | **GunAura** | same | `MM2.GunAura` |
| Get All Emotes | **EmoteUnlocker** | Other/GetAllEmotes.lua | `MM2.GetAllEmotes` |
| Fling | same | same | `MM2.Fling` |

These have no card of their own; they add options to another card or serve the rest:

| New file | Old file | What it is |
| --- | --- | --- |
| Render/GunTrapESP.lua | Render/RoundEsp.lua | the Gun ESP and Trap ESP options of ItemESP |
| Movement/MapTeleport.lua | Movement/Teleport.lua | the MM2 options of Teleport |
| Movement/Sprint.lua | same | the Sprint button of SpeedControl |
| Other/FlingEngine.lua | same | the engine behind Fling |
| Prediction.lua | same | shared by the gun and knife cards |

The MM2 cards work as before; only their names and files changed. The one thing
that behaves differently is the cleanup: unloading MM2 now also closes the
role-select events and removes the marker folder and the cooldown bar.
