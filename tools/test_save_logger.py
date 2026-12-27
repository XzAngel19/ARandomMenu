#!/usr/bin/env python3
"""Boot standalone/WurstSaveLogger.lua outside Roblox and exercise it.

The logger is plain Lua syntax on purpose, so a Lua runtime can load it with a
mocked DataModel. This harness checks the things that actually break in the
wild:

  * remote discovery + outgoing/incoming capture, with argument rendering
  * remotes that appear after start
  * instance watching (class, attributes, ValueBase values)
  * serializer safety on cyclic tables and Instance arguments
  * the events-per-second budget, including the suppressed summary
  * file rotation, so one session cannot produce an unbounded file
  * snapshot files (tree txt, tree jsonl, remote list)
  * stop() restoring __namecall and silencing capture

Requires lupa:  python3 -m pip install lupa
Run:            python3 tools/test_save_logger.py
"""

from __future__ import annotations

import sys
import tempfile
from pathlib import Path

try:
    from lupa import LuaRuntime
except ModuleNotFoundError:  # pragma: no cover - dependency guard
    sys.exit("lupa is required for this harness: python3 -m pip install lupa")

ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "standalone/WurstSaveLogger.lua").read_text(encoding="utf-8")

PRELUDE = r"""
-- Roblox datatypes the module references at load time (ui = false keeps the
-- rest of the GUI path unexercised, but Color3 constants are built eagerly).
Color3 = {fromRGB = function(r, g, b) return {R = r, G = g, B = b} end}
Vector2 = {new = function(x, y) return {X = x, Y = y} end}
UDim2 = {new = function(...) return {args = {...}} end, fromOffset = function(x, y) return {X = x, Y = y} end}
UDim = {new = function(...) return {args = {...}} end}
Enum = setmetatable({}, {__index = function() return setmetatable({}, {__index = function() return nil end}) end})
Instance = {new = function(className) error("Instance.new should not run with ui = false: " .. tostring(className)) end}

-- Minimal DataModel / Instance / Signal mock, enough for the logger.
local instanceMeta
local instanceMethods = {}
local classAncestors = {
    DataModel = {"DataModel"},
    Instance = {"Instance"},
    Folder = {"Folder", "Instance"},
    Workspace = {"Workspace", "Instance"},
    ReplicatedStorage = {"ReplicatedStorage", "Instance"},
    ReplicatedFirst = {"ReplicatedFirst", "Instance"},
    Players = {"Players", "Instance"},
    Player = {"Player", "Instance"},
    Part = {"Part", "BasePart", "PVInstance", "Instance"},
    MeshPart = {"MeshPart", "BasePart", "PVInstance", "Instance"},
    RemoteEvent = {"RemoteEvent", "Instance"},
    UnreliableRemoteEvent = {"UnreliableRemoteEvent", "Instance"},
    RemoteFunction = {"RemoteFunction", "Instance"},
    StringValue = {"StringValue", "ValueBase", "Instance"},
    NumberValue = {"NumberValue", "ValueBase", "Instance"},
    Humanoid = {"Humanoid", "Instance"},
    TextLabel = {"TextLabel", "GuiObject", "Instance"},
}

local function newSignal()
    local handlers = {}
    local signal = {handlers = handlers}
    function signal:Connect(fn)
        local entry = {fn = fn, connected = true}
        handlers[#handlers + 1] = entry
        return {
            Disconnect = function()
                entry.connected = false
                for index = #handlers, 1, -1 do
                    if handlers[index] == entry then
                        table.remove(handlers, index)
                    end
                end
            end,
        }
    end
    function signal:Fire(...)
        local snapshot = {}
        for index = 1, #handlers do
            snapshot[index] = handlers[index]
        end
        for index = 1, #snapshot do
            if snapshot[index].connected then
                snapshot[index].fn(...)
            end
        end
    end
    return signal
end

local function rawInstance(className, name)
    local props = {ClassName = className, Name = name or className}
    local instance = setmetatable({props = props, children = {}, signals = {}}, instanceMeta)
    if className == "RemoteEvent" or className == "UnreliableRemoteEvent" then
        instance.signals.OnClientEvent = newSignal()
    elseif className == "RemoteFunction" then
        instance.signals.OnClientInvoke = newSignal()
    elseif className == "StringValue" or className == "NumberValue" then
        instance.signals.Changed = newSignal()
    end
    instance.signals.AttributeChanged = newSignal()
    props.Attributes = {}
    return instance
end

function typeof(value)
    if type(value) == "table" and getmetatable(value) == instanceMeta then
        return "Instance"
    end
    return type(value)
end

function instanceMethods:IsA(className)
    local chain = classAncestors[self.props.ClassName] or {self.props.ClassName, "Instance"}
    for _, entry in ipairs(chain) do
        if entry == className then
            return true
        end
    end
    return false
end

function instanceMethods:GetChildren()
    local copy = {}
    for index = 1, #self.children do
        copy[index] = self.children[index]
    end
    return copy
end

function instanceMethods:GetDescendants()
    local result = {}
    local function walk(node)
        for _, child in ipairs(node.children) do
            result[#result + 1] = child
            walk(child)
        end
    end
    walk(self)
    return result
end

function instanceMethods:GetFullName()
    local parts = {}
    local node = self
    while node do
        local name = node.props.Name
        if node.props.ClassName == "DataModel" then
            name = "Game"
        end
        table.insert(parts, 1, name)
        node = node.props.Parent
    end
    return table.concat(parts, ".")
end

function instanceMethods:GetAttributes()
    return self.props.Attributes
end

function instanceMethods:GetAttribute(name)
    return self.props.Attributes[name]
end

function instanceMethods:FindFirstChild(name)
    for _, child in ipairs(self.children) do
        if child.props.Name == name then
            return child
        end
    end
    return nil
end

function instanceMethods:FindFirstChildOfClass(className)
    for _, child in ipairs(self.children) do
        if child.props.ClassName == className then
            return child
        end
    end
    return nil
end

function instanceMethods:IsDescendantOf(other)
    local node = self.props.Parent
    while node do
        if node == other then
            return true
        end
        node = node.props.Parent
    end
    return false
end

instanceMeta = {
    __index = function(self, key)
        local method = instanceMethods[key]
        if method then
            return method
        end
        local signal = rawget(self, "signals")[key]
        if signal then
            return signal
        end
        return rawget(self, "props")[key]
    end,
    __newindex = function(self, key, value)
        if key == "Value" then
            rawget(self, "props")[key] = value
            local changed = rawget(self, "signals").Changed
            if changed then
                changed:Fire("Value")
            end
            return
        end
        if key == "Parent" then
            local props = rawget(self, "props")
            local previous = props.Parent
            if previous then
                for index = #previous.children, 1, -1 do
                    if previous.children[index] == self then
                        table.remove(previous.children, index)
                    end
                end
            end
            props.Parent = value
            if value then
                table.insert(value.children, self)
            end
            return
        end
        rawget(self, "props")[key] = value
    end,
}

function buildGame()
    local game = rawInstance("DataModel", "Game")
    game.PlaceId = 93978595733734
    game.JobId = "job-test"
    local services = {}
    local function addService(className, name)
        local service = rawInstance(className, name)
        service.Parent = game
        services[name] = service
        return service
    end
    addService("Workspace", "Workspace")
    addService("ReplicatedStorage", "ReplicatedStorage")
    addService("ReplicatedFirst", "ReplicatedFirst")
    addService("Players", "Players")
    local originalIndex = instanceMeta.__index
    instanceMeta.__index = function(self, key)
        if key == "GetService" then
            return function(_, name)
                return services[name]
            end
        end
        return originalIndex(self, key)
    end
    game.DescendantAdded = newSignal()
    game.DescendantRemoving = newSignal()
    return game
end

local rawCallCount = 0
function rawNamecall(self, ...)
    rawCallCount = rawCallCount + 1
    return nil
end
function namecallCount()
    return rawCallCount
end

function sparams(...)
    return ...
end

_G.currentMethod = ""

function typeof(value)
    if type(value) == "table" and getmetatable(value) == instanceMeta then
        return "Instance"
    end
    return type(value)
end

-- executor surface
function getgenv()
    return _GENV
end
_GENV = {}
instanceMeta.__namecall = function(self, ...)
    return rawNamecall(self, ...)
end
_NAME_CALL_ORIGINAL = instanceMeta.__namecall
function trueNamecall()
    return _NAME_CALL_ORIGINAL
end

function getrawmetatable(object)
    local metatable = getmetatable(object)
    if metatable then
        return metatable
    end
    return {__namecall = rawNamecall}
end
function setreadonly() return true end
function hookmetamethod(object, name, replacement)
    local metatable = getrawmetatable(object)
    local previous = rawget(metatable, name)
    rawset(metatable, name, replacement)
    return previous
end
function getnamecallmethod()
    return _G.currentMethod
end
function newcclosure(fn)
    return fn
end
function identifyexecutor()
    return "MockExecutor"
end

task = {spawn = function(fn) return fn end, wait = function() end, delay = function(_, fn) return fn end}
wait = function() end

function addChild(parent, child)
    child.Parent = parent
    if parent ~= nil then
        local root = parent
        while root.props.Parent do
            root = root.props.Parent
        end
        if root.DescendantAdded then
            root.DescendantAdded:Fire(child)
        end
    end
    return child
end

function newInstance(className, name)
    return rawInstance(className, name)
end

function setAttribute(instance, name, value)
    instance.props.Attributes[name] = value
    local signal = rawget(instance, "signals").AttributeChanged
    if signal then
        signal:Fire(name)
    end
end
"""


class Harness:
    def __init__(self, config: dict[str, object]):
        self.tmp = Path(tempfile.mkdtemp(prefix="wsl-"))
        self.log = LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
        g = self.log.globals()

        g.writefile = self._writefile
        g.appendfile = self._appendfile
        g.makefolder = self._makefolder
        g.isfolder = self._isfolder
        g.isfile = self._isfile
        g.print = lambda *args: None
        self.log.execute(PRELUDE)
        self.log.execute("game = buildGame()")
        pairs = ", ".join(f"{key} = {self._lua(value)}" for key, value in config.items())
        self.log.execute(f"getgenv().WURST_SAVE_LOGGER_CONFIG = {{{pairs}}}")
        self.api = self.log.execute(SOURCE)
        assert self.api is not None, "logger did not return its API table"

    @staticmethod
    def _lua(value: object) -> str:
        if isinstance(value, bool):
            return "true" if value else "false"
        if isinstance(value, (int, float)):
            return repr(value)
        return '"' + str(value).replace("\\", "\\\\").replace('"', '\\"') + '"'

    def _path(self, relative: str) -> Path:
        target = self.tmp / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        return target

    def _writefile(self, path: str, body: str) -> None:
        self._path(path).write_text(body, encoding="utf-8")

    def _appendfile(self, path: str, body: str) -> None:
        with self._path(path).open("a", encoding="utf-8") as handle:
            handle.write(body)

    def _makefolder(self, path: str) -> None:
        (self.tmp / path).mkdir(parents=True, exist_ok=True)

    def _isfolder(self, path: str) -> bool:
        return (self.tmp / path).is_dir()

    def _isfile(self, path: str) -> bool:
        return (self.tmp / path).is_file()

    def run(self, code: str):
        return self.log.execute(code)

    def flush(self) -> None:
        self.api.flush()

    def logs(self, suffix: str = ".log") -> str:
        chunks = []
        for path in sorted(self.tmp.rglob("*" + suffix)):
            chunks.append(path.read_text(encoding="utf-8"))
        return "".join(chunks)

    def files(self, pattern: str) -> list[Path]:
        return sorted(self.tmp.rglob(pattern))

    def snapshot_text(self) -> str:
        return "".join(path.read_text(encoding="utf-8") for path in self.files("tree-*.txt"))


BASE_CONFIG = {
    "ui": False,
    "autoFlush": False,
    "console": False,
    "eventsPerSecond": 10000,
    "maxFileBytes": 4 * 1024 * 1024,
}


def config(**overrides):
    merged = dict(BASE_CONFIG)
    merged.update(overrides)
    return merged


def test_boots_and_scans_existing_remotes():
    harness = Harness(config())
    harness.run(
        """
        remoteA = newInstance("RemoteEvent", "HitRemote")
        remoteA.Parent = game:GetService("ReplicatedStorage")
        functionB = newInstance("RemoteFunction", "BuyThing")
        functionB.Parent = game:GetService("ReplicatedStorage")
        """
    )
    # start() already ran with zero remotes; a second start is a no-op by design.
    harness.api.stop()
    fresh = Harness(config())
    fresh.run(
        """
        remoteA = newInstance("RemoteEvent", "HitRemote")
        addChild(game:GetService("ReplicatedStorage"), remoteA)
        """
    )
    assert fresh.api.remotes == 1, fresh.api.remotes
    fresh.flush()
    assert "session start" in fresh.logs(), fresh.logs()[:400]
    assert "namecall hook installed" in fresh.logs(), fresh.logs()[:400]
    print("ok  boot + remote scan")


def test_captures_outgoing():
    harness = Harness(config())
    harness.run(
        """
        remote = addChild(game:GetService("ReplicatedStorage"), newInstance("RemoteEvent", "HitRemote"))
        local mt = getrawmetatable(game)
        _G.currentMethod = "FireServer"
        mt.__namecall(remote, 1, "abc", {nested = true})
        _G.currentMethod = "InvokeServer"
        mt.__namecall(remote, workspaceWaiter)
        _G.currentMethod = "GetChildren"
        mt.__namecall(remote)
        """
    )
    harness.flush()
    log = harness.logs()
    assert "HitRemote : FireServer(1, \"abc\", {nested = true})" in log, log
    assert "InvokeServer(nil)" in log, log
    assert "GetChildren" not in log, log
    assert "<-" in log, "call site missing from outgoing capture"
    print("ok  outgoing remote capture")


def test_captures_incoming():
    harness = Harness(config())
    harness.run(
        """
        remote = addChild(game:GetService("ReplicatedStorage"), newInstance("RemoteEvent", "StateRemote"))
        remote.OnClientEvent:Fire("round", 3, {reason = "test"})
        """
    )
    harness.flush()
    log = harness.logs()
    assert "StateRemote .OnClientEvent(\"round\", 3, {reason = \"test\"})" in log, log
    print("ok  incoming remote capture")


def test_watches_remotes_added_later():
    harness = Harness(config())
    harness.run(
        """
        late = addChild(game:GetService("ReplicatedStorage"), newInstance("UnreliableRemoteEvent", "Positions"))
        late.OnClientEvent:Fire(1, 2)
        """
    )
    harness.flush()
    log = harness.logs()
    assert "Positions .OnClientEvent(1, 2)" in log, log
    assert harness.api.remotes == 1, harness.api.remotes
    print("ok  late remote discovery")


def test_instance_watch_includes_attributes_and_values():
    harness = Harness(config())
    harness.run(
        """
        local folder = addChild(game:GetService("Workspace"), newInstance("Folder", "Map"))
        local part = newInstance("Part", "SpawnPad")
        part.Attributes.Owner = "red"
        part.Attributes.Score = 12
        part.Anchored = true
        addChild(folder, part)
        local value = newInstance("StringValue", "Phase")
        value.Value = "intermission"
        addChild(folder, value)
        """
    )
    harness.flush()
    log = harness.logs()
    assert "Workspace.Map  (Folder)" in log, log
    assert "SpawnPad  (Part)" in log, log
    assert 'attr{Owner="red", Score=12}' in log, log
    assert "Anchored=true" in log, log
    assert 'value="intermission"' in log, log
    print("ok  instance watch (class, attributes, inherited properties, values)")


def test_value_and_attribute_changes_are_logged():
    harness = Harness(config())
    harness.run(
        """
        local value = addChild(game:GetService("Workspace"), newInstance("StringValue", "Phase"))
        value.Value = "playing"
        setAttribute(value, "Round", 4)
        """
    )
    harness.flush()
    log = harness.logs()
    assert '~ Game.Workspace.Phase  (StringValue)  value="playing"' in log, log
    assert "~ Game.Workspace.Phase  attr Round=4" in log, log
    print("ok  live value + attribute changes")


def test_serializer_survives_cycles_and_instances():
    harness = Harness(config())
    harness.run(
        """
        remote = addChild(game:GetService("ReplicatedStorage"), newInstance("RemoteEvent", "Cyclic"))
        local cyclic = {name = "loop"}
        cyclic.self = cyclic
        local mt = getrawmetatable(game)
        _G.currentMethod = "FireServer"
        mt.__namecall(remote, cyclic, remote)
        """
    )
    harness.flush()
    log = harness.logs()
    assert "{cycle}" in log, log
    assert "«RemoteEvent Game.ReplicatedStorage.Cyclic»" in log, log
    print("ok  serializer cycles + instance args")


def test_rate_limit_aggregates_instead_of_flooding():
    harness = Harness(config(eventsPerSecond=50))
    harness.run(
        """
        remote = addChild(game:GetService("ReplicatedStorage"), newInstance("RemoteEvent", "Spam"))
        local mt = getrawmetatable(game)
        _G.currentMethod = "FireServer"
        for index = 1, 500 do
            mt.__namecall(remote, index)
        end
        """
    )
    harness.flush()
    log = harness.logs()
    captured = log.count("Spam : FireServer(")
    # The budget is per clock second, so a slow loop can legitimately span two
    # windows. What must never happen is 500 captured lines.
    assert 0 < captured <= 150, captured
    # force the limiter into the next window so the summary is emitted
    harness.run(
        """
        local start = os.clock()
        while os.clock() - start < 1.2 do end
        _G.currentMethod = "FireServer"
        getrawmetatable(game).__namecall(remote, "after")
        """
    )
    harness.flush()
    log = harness.logs()
    assert "events suppressed" in log, log[-500:]
    print(f"ok  rate limit (captured {captured}/500, summary written)")


def test_rotation_bounds_file_size():
    harness = Harness(config(maxFileBytes=600))
    harness.run(
        """
        remote = addChild(game:GetService("ReplicatedStorage"), newInstance("RemoteEvent", "Rotate"))
        local mt = getrawmetatable(game)
        _G.currentMethod = "FireServer"
        for index = 1, 80 do
            mt.__namecall(remote, "payload-" .. index)
        end
        """
    )
    harness.flush()
    sessions = harness.files("session-*.log")
    assert len(sessions) >= 2, [path.name for path in sessions]
    biggest = max(path.stat().st_size for path in sessions)
    assert biggest < 2000, biggest
    print(f"ok  rotation ({len(sessions)} files, largest {biggest}B)")


def test_session_byte_cap_stops_writing():
    harness = Harness(config(maxFileBytes=400, maxSessionBytes=1200))
    harness.run(
        """
        remote = addChild(game:GetService("ReplicatedStorage"), newInstance("RemoteEvent", "Cap"))
        local mt = getrawmetatable(game)
        _G.currentMethod = "FireServer"
        for index = 1, 200 do
            mt.__namecall(remote, "filler-payload-" .. index)
        end
        """
    )
    harness.flush()
    total = sum(path.stat().st_size for path in harness.files("*.log"))
    assert total < 4000, total
    assert "session cap" in harness.logs(), "cap marker missing"
    before = total
    harness.run(
        """
        _G.currentMethod = "FireServer"
        getrawmetatable(game).__namecall(remote, "after-cap")
        """
    )
    harness.flush()
    after = sum(path.stat().st_size for path in harness.files("*.log"))
    assert after == before, (before, after)
    print(f"ok  session byte cap ({after}B written, then silence)")


def test_snapshot_writes_tree_json_and_remote_list():
    harness = Harness(config())
    harness.run(
        """
        local folder = addChild(game:GetService("Workspace"), newInstance("Folder", "Arena"))
        local part = addChild(folder, newInstance("Part", "Floor"))
        part.Anchored = true
        part.Attributes.Material = "metal"
        local nested = addChild(part, newInstance("Part", "Trim"))
        local remote = addChild(game:GetService("ReplicatedStorage"), newInstance("RemoteEvent", "Fire"))
        """
    )
    result = harness.api.snapshot()
    assert result.instances >= 6, result.instances
    assert result.remotes == 1, result.remotes
    text = harness.snapshot_text()
    assert "Arena : Folder" in text, text
    assert "Trim : Part" in text, text
    assert 'attr{Material="metal"}' in text, text
    assert "remotes" in text
    jsonl = "".join(path.read_text(encoding="utf-8") for path in harness.files("tree-*.jsonl"))
    assert '"class":"RemoteEvent"' in jsonl, jsonl[:400]
    assert '"path":"Game.Workspace.Arena.Floor"' in jsonl, jsonl[:600]
    remote_list = "".join(path.read_text(encoding="utf-8") for path in harness.files("remotes-*.txt"))
    assert "Game.ReplicatedStorage.Fire" in remote_list, remote_list
    print(f"ok  snapshot ({result.instances} instances, {result.remotes} remotes)")


def test_stop_restores_metamethod_and_silences_capture():
    harness = Harness(config())
    harness.run(
        """
        remote = addChild(game:GetService("ReplicatedStorage"), newInstance("RemoteEvent", "Stopme"))
        local mt = getrawmetatable(game)
        _G.currentMethod = "FireServer"
        mt.__namecall(remote, "before")
        """
    )
    harness.flush()
    assert "before" in harness.logs()
    harness.api.stop()
    harness.run(
        """
        _G.currentMethod = "FireServer"
        getrawmetatable(game).__namecall(remote, "after")
        remote.OnClientEvent:Fire("after")
        """
    )
    harness.flush()
    log = harness.logs()
    assert "after" not in log, log[-400:]
    restored = harness.run("return getrawmetatable(game).__namecall == trueNamecall()")
    assert restored is True, "stop() did not restore the original __namecall"
    before = harness.run("return namecallCount()")
    harness.run('_G.currentMethod = "FireServer"; getrawmetatable(game).__namecall(remote, "passthrough")')
    after = harness.run("return namecallCount()")
    assert after == before + 1, "restored __namecall no longer reaches the game"
    print("ok  stop restores hook")


def test_pause_and_resume():
    harness = Harness(config())
    harness.run(
        """
        remote = addChild(game:GetService("ReplicatedStorage"), newInstance("RemoteEvent", "Pausable"))
        _G.currentMethod = "FireServer"
        getrawmetatable(game).__namecall(remote, "one")
        """
    )
    harness.api.set("paused", True)
    harness.run('getrawmetatable(game).__namecall(remote, "two")')
    harness.api.set("paused", False)
    harness.run('getrawmetatable(game).__namecall(remote, "three")')
    harness.flush()
    log = harness.logs()
    assert '"one"' in log and '"three"' in log, log[-400:]
    assert '"two"' not in log, "pause leaked a captured call"
    print("ok  pause/resume")


def test_restart_captures_again():
    harness = Harness(config())
    harness.run(
        """
        remote = addChild(game:GetService("ReplicatedStorage"), newInstance("RemoteEvent", "Restart"))
        _G.currentMethod = "FireServer"
        getrawmetatable(game).__namecall(remote, "first-run")
        """
    )
    harness.api.stop()
    harness.api.start()
    harness.run(
        """
        _G.currentMethod = "FireServer"
        getrawmetatable(game).__namecall(remote, "second-run")
        remote.OnClientEvent:Fire("incoming-run")
        """
    )
    harness.flush()
    log = harness.logs()
    assert '"second-run"' in log, log[-600:]
    assert '"incoming-run"' in log, log[-600:]
    sessions = harness.files("session-*.log")
    assert len(sessions) == 2, [path.name for path in sessions]
    print("ok  restart re-arms capture in a fresh session file")


def main() -> int:
    tests = [value for key, value in sorted(globals().items()) if key.startswith("test_")]
    for test in tests:
        test()
    print(f"\n{len(tests)} checks passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
