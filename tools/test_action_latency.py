#!/usr/bin/env python3
"""Action-latency contract: user-triggered actions leave on the first
frame the client can produce, with no hidden polling throttle.

Heartbeat is the fastest cadence a Roblox client script gets, so
"instant" means: event handlers fire synchronously, TaskManager loops
run every Heartbeat, and waits only exist where they are either
user-configured (a slider the user owns) or load-bearing (a server /
animation / safety constraint measured in live sessions). This test
pins both halves so nobody reintroduces a silent 0.5 s poll, and
nobody "optimizes" away a deliberate gate either.
"""
from pathlib import Path
from mm2_source import core_source

ROOT = Path(__file__).resolve().parents[1]


def read(path: str) -> str:
    return (ROOT / path).read_text()


# The framework clock itself: every TaskManager task runs per Heartbeat.
WURST = read("src/Wurst.lua")
assert "RunService.Heartbeat:Connect" in WURST

teleport = read("src/games/MM2/Movement/MapTeleport.lua")
# Auto Get Gun used to poll twice a second (up to 500 ms late) and the
# dropped-gun lookup cached a miss for 0.4 s (another ~400 ms). Both
# are gone: per-frame checks, an immediate tick on enable, and a
# ~3-frame negative cache.
assert "elapsed < 0.5" not in teleport
assert "TaskManager:Connect(autoGetGunTick" in teleport
assert "autoGetGunTick()" in teleport, "enable must react the same frame"
assert "Gun pickup delay" not in teleport
assert "autoGetGunDelay" not in teleport
assert "task.wait" not in teleport, "manual and automatic gun pickup are immediate"
base = core_source()
assert "autoGetGunDelay" not in base
assert "droppedGunCache.at < 0.05" in base
assert "droppedGunCache.at < 0.4" not in base

# AutoFarm: the full-bag sequence waits for conditions (equip landed,
# respawn arrived) per frame instead of sleeping fixed amounts.
farm = read("src/games/MM2/Other/AutoFarm.lua")
assert "equipDeadline" in farm
assert "task.wait(0.25)" not in farm.split("runFullSequence")[1]
gun_touch = farm.split("local function touchDroppedGun(", 1)[1].split(
    "local function grabGunAndShoot", 1
)[0]
assert "task.wait" not in gun_touch, "farm gun touch has no fixed pickup delay"

# Deliberate delays stay. Removing these would not make anything
# faster in reality -- it would desync the knife animation, re-open
# the v105 lost-echo failure, spam the server past its swing rate,
# or bring back the AutoUnbox grey screen the user asked to avoid.
shoot = read("src/games/MM2/Blatant/GunAimbot.lua")
assert "SHOT_CONFIRM_WINDOW: number = 1.5" in shoot
knife_throw = read("src/games/MM2/Combat/KnifeThrow.lua")
assert '"Delay"' in knife_throw  # Independent module with user-controlled delay
knife_aura = read("src/games/MM2/Blatant/KnifeStab.lua")
# The measured swing cycle (0.86 s) is still the AUTOMATIC aura's gate; v191
# added "Hold Mouse", whose click path uses the knife's own cooldown (0.3 s)
# instead, so the number now travels in `swingInterval`.
assert "0.86" in knife_aura and "swingInterval" in knife_aura
assert "holdMouse and manual ~= true" in knife_aura  # click mode never auto-swings
unbox = read("src/games/MM2/Other/AutoUnbox.lua")
assert '"Delay between boxes"' in unbox  # user-owned pacing

# User-configured rates are not hidden delays: the user sets them.
kill_aura = read("src/games/universal/Combat/KillAura.lua")
assert '"Swings per second"' in kill_aura

print("PASS action latency: per-frame reactions, immediate Auto Get Gun, "
      "frame-checked AutoFarm waits; deliberate server/animation/user "
      "gates documented and intact")
