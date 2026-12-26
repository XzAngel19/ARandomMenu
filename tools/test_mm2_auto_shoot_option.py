#!/usr/bin/env python3
"""AutoShoot is now an independent module, not nested in SilentAIM."""
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
S = (ROOT / 'src/games/MM2/Blatant/GunAimbot.lua').read_text()

# AutoShoot should NOT be in Shoot.lua anymore (it's now independent)
assert 'addToggleOption(ShootFeature, "AutoShoot"' not in S, 'AutoShoot must be removed from SilentAIM (now independent module)'

# AutoShoot should exist as an independent module
auto_shoot = (ROOT / 'src/games/MM2/Combat/AutoShoot.lua').read_text()
assert 'createUniversalFeature' in auto_shoot
assert '"AutoShoot"' in auto_shoot
assert 'categoryName = "Utilities"' in auto_shoot

# Check AutoShoot has the required options
assert '"Mode"' in auto_shoot
assert '"Bullet"' in auto_shoot and '"CFrame"' in auto_shoot and '"Experimental"' in auto_shoot
assert '"WallCheck"' in auto_shoot
assert '"Proximity"' in auto_shoot
assert '"Aura"' in auto_shoot

# Proximity Warning module was removed and replaced by AutoWin in Utilities
assert not (ROOT / 'src/games/MM2/Other/ProximityWarning.lua').exists()
auto_win = (ROOT / 'src/games/MM2/Other/AutoWin.lua').read_text()
assert '"AutoWin"' in auto_win
assert '"Insta Kill as Murder"' in auto_win
assert '"Insta Kill As Sheriff"' in auto_win
assert '"Fling Sheriff and Get Gun"' in auto_win

# KnifeThrow should also be independent now
knife_throw = (ROOT / 'src/games/MM2/Combat/KnifeThrow.lua').read_text()
assert 'createUniversalFeature' in knife_throw
assert '"KnifeThrow"' in knife_throw
assert 'categoryName = "Exploits"' in knife_throw
assert '"WallCheck"' in knife_throw
assert '"Delay"' in knife_throw

# GunAimbot (formerly SilentAIM) should have Bullet/CFrame modes and WallCheck as the single gate
assert '"GunAimbot"' in S
assert '"Normal(Bullet)"' in S and '"Silent(Cframe)"' in S and '"Experimental"' in S
assert 'Avoid innocents' not in S and 'avoidInnocents' not in S
for retained in ('Aim method', 'Target', 'WallCheck', 'Macro'):
    assert f'"{retained}"' in S, f'{retained} must still be in GunAimbot'

fling = (ROOT / 'src/games/MM2/Other/FlingEngine.lua').read_text()
assert '\n        "Auto Fling Selected Target",\n' not in fling, 'Auto Fling must stay deleted'
assert 'configData.states["MM2.Fling.AutoFlingSelectedTarget"] = nil' in fling, \
    'the stale Auto Fling key must be dropped at boot'
assert '"Touch Fling"' not in fling, 'WalkFling is its own card now, not an option here'
assert 'FLING_VELOCITY' in fling and '9e7' in fling, 'Fling must use the SkidFling velocity'
walkfling = (ROOT / 'src/games/universal/Blatant/WalkFling.lua').read_text()
assert '"WalkFling"' in walkfling, 'WalkFling must be its own module'
assert 'configData.states["Universal.WalkFling"] = false' in walkfling, \
    'WalkFling must never be restored from the saved config'
assert 'MAP_FLING_WARMUP_SECONDS' in auto_win, 'AutoWin must wait for map load before Fling Sheriff'

print('PASS AutoShoot and KnifeThrow are independent Utilities/Exploits modules with required options')
