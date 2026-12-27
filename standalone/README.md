# WurstSaveLogger

A standalone remote spy + instance save-logger. Same idea as an RSPY, but the
part a remote spy cannot see — the instance tree, attributes and live values —
gets written to disk too, so you can go back and read it after the server is
gone.

Single file, no dependencies on the Wurst runtime, no network calls.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/XzAngel19/ARandomMenu/refs/heads/main/standalone/WurstSaveLogger.lua"))()
```

(While it lives on a work branch, use
`.../refs/heads/arena/0f497f9d-arandommenu/standalone/WurstSaveLogger.lua`.)

It also runs as a plain paste: copy the file into your executor and execute.

## What gets logged

| Tag | Meaning |
| --- | --- |
| `RE` | outgoing remote: `FireServer` / `InvokeServer`, with args, remote path and `script:line` of the caller |
| `RX` | incoming remote: `OnClientEvent` args |
| `IN` | instance added to the client tree: full path, class, attributes, ValueBase value, inherited properties (`Anchored`, `Material`, `Health`, …) |
| `IN ~` | live change: ValueBase `Value` or an attribute that moved after arrival |
| `RM` | instance removed (off by default, noisy in streaming games) |
| `SY` | session start/stop, snapshots, hook availability, limiter summaries |

Example lines:

```
18:04:11.230 | RE | Workspace.Remotes.Hit : FireServer(1, "knife", {range = 12})  <- Players.LocalPlayer.PlayerScripts.Tool:88
18:04:12.004 | RX | ReplicatedStorage.State .OnClientEvent("intermission", 14)
18:04:12.441 | IN | + Game.Workspace.Map.SpawnPad  (Part)  attr{Owner="red", Score=12} Anchored=true CanCollide=true
18:04:13.900 | IN | ~ Game.Workspace.Map.Phase  (StringValue)  value="playing"
```

## Files (in the executor workspace)

```
WurstSaveLogs/<placeId>-<gameName>/
    session-<ts>.log      everything, chronological
    remotes-<ts>.log      remote traffic only
    tree-<ts>.txt         snapshot: indented tree with attributes/values
    tree-<ts>.jsonl       snapshot: one JSON object per instance (scriptable)
    remotes-<ts>.txt      snapshot: every remote path + class
```

Rotation: past `maxFileBytes` (2 MB) the stream continues in `session-<ts>-2.log`.
A hard `maxSessionBytes` (64 MB) stop prevents a marathon session from filling
the disk; after that the logger goes quiet and tells you to take a snapshot.

`getgenv().WurstSaveLogger.paths()` lists every file the session wrote.

## Window

Draggable panel: `pause` (stops capture without unhooking anything), `snapshot`,
`flush`, `clear`, `stop`, plus a filter box that narrows what the window shows
(not what the file records).

## API

```lua
local logger = getgenv().WurstSaveLogger
logger.flush()                 -- force buffered lines to disk
logger.snapshot()              -- write tree/jsonl/remote-list now
logger.set("paused", true)     -- same as the pause button
logger.set("removals", true)   -- also log DescendantRemoving
logger.set("eventsPerSecond", 800)
logger.set("remoteFunctions", true) -- opt-in OnClientInvoke capture (see caveats)
logger.stop()                  -- disconnect watchers, restore __namecall, flush
logger.paths()                 -- written files
logger.folder()                -- current output folder
```

Config can also be set before loading, which is how the tests run it headless:

```lua
getgenv().WURST_SAVE_LOGGER_CONFIG = { ui = false, console = true, eventsPerSecond = 800 }
```

Defaults: `remotes`, `instances`, `values`, `callSites` on; `removals`,
`remoteFunctions`, `console` off; `ui`, `autoStart`, `autoFlush` on.

## Caveats

- **Client-visible only.** Server-only objects never reach the client, so they
  cannot be captured. That is a Roblox boundary, not a logger limitation.
- **`remoteFunctions` is opt-in.** Attaching an `OnClientInvoke` handler can
  change the value the game receives from the server, so it is off by default.
- **Hook support varies.** Outgoing capture needs `getrawmetatable` (plus
  `hookmetamethod` or `setreadonly`). If the executor cannot hook, the session
  log says `namecall hook UNAVAILABLE` and incoming remote + instance capture
  still work.
- **Rate limited** to `eventsPerSecond` (default 400) across all sources. Excess
  events are counted and summarised once per second rather than dropped silently,
  so a burst cannot freeze the client.
- **No telemetry.** Nothing is uploaded; the only destinations are the local
  workspace files (or `writefile` failing, in which case the log says so).
- Attribute watchers are capped (4000) and only attached to classes that carry
  state or instances that already have attributes — one connection per streamed
  brick would cost more than the log is worth.

## Tests

The script is written in plain Lua syntax (valid Luau) precisely so it can be
executed outside Roblox against a mocked DataModel:

```
python3 -m pip install lupa
python3 tools/test_save_logger.py
```

Checks remote discovery, outgoing/incoming capture, argument rendering,
late-added remotes, instance watching, live values/attributes, cyclic-table
safety, the rate limiter, file rotation, the session cap, snapshots, pause/resume
and that `stop()` restores `__namecall`.
