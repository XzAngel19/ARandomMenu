#!/usr/bin/env python3
"""MM2 names: one style, old settings keys, old names still found, full cleanup."""
import os
import re
import subprocess
import tempfile
from pathlib import Path

import audit_menu
import card
from mm2_source import PARTS, core_source

ROOT = Path(__file__).resolve().parents[1]
MM2 = ROOT / 'src/games/MM2'

# Card name -> the key its settings and keybind are saved under, and the name it
# had before. A changed key would silently reset what the player had saved.
CARDS = {
    'GunAimbot': ('MM2.Shoot', 'Gun Aimbot'),
    'AutoShoot': ('MM2.AutoShoot', 'Auto Shoot'),
    'KnifeThrow': ('MM2.KnifeThrow', 'Knife Throw'),
    'CoinESP': ('MM2.CoinESP', 'Coin ESP'),
    'BlurtRoles': ('MM2.BlurtRoles', 'Blurt Roles'),
    'RoundAlerts': ('MM2.Notifications', 'Notifications'),
    'AutoUnbox': ('MM2.AutoUnbox', 'Auto Unbox'),
    'Fling': ('MM2.Fling', 'Fling'),
    'AutoFarm': ('MM2.AutoFarm', 'Auto Farm'),
    'AutoVote': ('MM2.AutoVote', 'Auto Vote'),
    'CoinAura': ('MM2.CoinsAura', 'Coins Aura'),
    'GunAura': ('MM2.GunAura', 'Gun Aura'),
    'AutoWin': ('MM2.AutoWin', 'Auto Win'),
    'EmoteUnlocker': ('MM2.GetAllEmotes', 'Get All Emotes'),
}

for path in sorted(MM2.rglob('*.lua')):
    if path.name == 'base.lua':
        continue
    name = re.search(r'^    Name = "([^"]+)",', path.read_text(encoding='utf-8'), re.M).group(1)
    assert name == path.stem and re.fullmatch(r'[A-Z][A-Za-z0-9]+', name), (path.name, name)

# Every connection RoundState opens is in the list that its stop() closes.
rounds = (MM2 / 'Core/RoundState.lua').read_text(encoding='utf-8')
opened = set(re.findall(r'featureConnections\.(\w+) =', rounds)) | {'MM2ShowRoleSelect', 'MM2ShowRoleSelectNew'}
closed = set(re.findall(r'"(MM2\w+)"', rounds[rounds.index('local function stop()'):]))
assert opened == closed, opened ^ closed

order = [Path(entry).stem for entry in card.game_paths(card.read(), 'MM2')]
assert tuple(order[:len(PARTS) + 1]) == PARTS + ('base',), 'Core/ loads first, then base.lua'
assert sorted(order) == sorted(path.stem for path in MM2.rglob('*.lua')), 'manifest and disk agree'

expected = '\n'.join(
    f'    {{"{name}", "{key}", "{former}"}},' for name, (key, former) in CARDS.items())
names_script = audit_menu.build(debug=True).read_text(encoding='utf-8') + r"""
local state = ex.state
local byName, count = {}, 0
for _, feature in ipairs(ex.allFeatures) do
    if string.sub(tostring(feature.configKey), 1, 4) == "MM2." then
        byName[feature.name] = feature
        count += 1
    end
end
local cards = {
""" + expected + r"""
}
assert(count == #cards, "MM2 cards: " .. count)
for _, card in ipairs(cards) do
    local feature = assert(byName[card[1]], "no card " .. card[1])
    assert(feature.configKey == card[2], card[1] .. " saves under " .. tostring(feature.configKey))
    assert(feature.kind == "group" or state.shortcutBindings[card[2]], card[1] .. " lost its keybind slot")
    local found = state.moduleSearch.Resolve(card[3])
    assert(found.status == "success" and found.entry.feature == feature, "search lost " .. card[3])
    assert(string.find(feature.searchText, string.lower(card[3]), 1, true), "menu search lost " .. card[3])
end
assert(state.mm2Core and state.mm2Parts.Roles, "MM2 is running")
local effects = state.mm2Core.GunEffects.Parent
local bar = state.mm2ShotFeedback.root
assert(effects.Parent and bar.Parent, "MM2 drew its folder and its bar")
state.activeGameModule.destroy()
assert(state.mm2Core == nil and next(state.mm2Parts) == nil, "every core part is released")
assert(effects.destroyed and bar.destroyed, "the folder and the bar are removed")
for key in pairs(ex.featureConnections) do
    assert(string.sub(key, 1, 3) ~= "MM2", "still connected after cleanup: " .. key)
end
print("PASS names: 14 MM2 cards keep their keys, old names are found, cleanup leaves nothing")
"""

source = core_source()
watch = 'local function watchOwnTools(' + source.split('local function watchOwnTools(', 1)[1].split('\nreturn {', 1)[0]
watch_script = r"""
local function signal()
    local handlers = {}
    return {
        Connect = function(_, fn)
            handlers[fn] = true
            return {Disconnect = function() handlers[fn] = nil end}
        end,
        Fire = function(_, value) for fn in pairs(table.clone(handlers)) do fn(value) end end,
        Count = function() local n = 0 for _ in pairs(handlers) do n += 1 end return n end,
    }
end
local function container(class)
    return {ChildAdded = signal(), IsA = function(_, kind) return kind == class end}
end
local backpack, body = container("Backpack"), container("Model")
local LocalPlayer = {Character = body, CharacterAdded = signal(), ChildAdded = signal(),
    FindFirstChildOfClass = function() return backpack end}
""" + watch + r"""
local calls = 0
local stop = watchOwnTools({"Gun"}, function() calls += 1 end)
body.ChildAdded:Fire({Name = "Gun"})
body.ChildAdded:Fire({Name = "Knife"})
assert(calls == 1, "only the named tools count")
backpack.ChildAdded:Fire({Name = "Gun"})
assert(calls == 2, "the Backpack is watched too")
local nextBody, nextBackpack = container("Model"), container("Backpack")
LocalPlayer.CharacterAdded:Fire(nextBody)
nextBody.ChildAdded:Fire({Name = "Gun"})
LocalPlayer.ChildAdded:Fire(nextBackpack)
nextBackpack.ChildAdded:Fire({Name = "Gun"})
assert(calls == 4, "a respawn keeps the watch")
stop()
for _, source in ipairs({body, backpack, nextBody, nextBackpack}) do
    source.ChildAdded:Fire({Name = "Gun"})
    assert(source.ChildAdded:Count() == 0, "stop disconnects everything")
end
assert(calls == 4 and LocalPlayer.CharacterAdded:Count() == 0 and LocalPlayer.ChildAdded:Count() == 0)
print("PASS watchOwnTools: named tools, respawn, stop")
"""

with tempfile.TemporaryDirectory(prefix='mm2-names-') as tmp:
    for index, script in enumerate((names_script, watch_script)):
        path = Path(tmp) / f'{index}.luau'
        path.write_text(script, encoding='utf-8')
        done = subprocess.run([os.environ.get('LUAU', 'luau'), str(path)], capture_output=True, text=True)
        if done.returncode:
            raise SystemExit(done.stdout[-1500:] + '\n' + done.stderr)
        print(done.stdout.strip().splitlines()[-1])
