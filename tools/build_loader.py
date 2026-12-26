#!/usr/bin/env python3
"""Regenerate (or verify) src/Wurst.lua from loader/.

src/Wurst.lua is the one file the executor downloads, so it has to stay a single
script. Its source lives in loader/: main.lua is the entry point and every other
file is inlined where main.lua says `--@loader-parts`.

Usage:
    python3 tools/build_loader.py
    python3 tools/build_loader.py --check          # exit 1 when out of date
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LOADER = ROOT / "loader"
OUTPUT = ROOT / "src" / "Wurst.lua"
MARKER = "local include: (name: string) -> any = nil :: any --@loader-parts\n"


def render() -> str:
    main = (LOADER / "main.lua").read_text(encoding="utf-8")
    if main.count(MARKER) != 1:
        raise SystemExit("loader/main.lua must contain the @loader-parts line exactly once")
    parts = {
        path.stem: path.read_text(encoding="utf-8")
        for path in sorted(LOADER.glob("*.lua"))
        if path.name != "main.lua"
    }
    used = set(re.findall(r'\binclude\("([^"]+)"\)', main))
    if used != set(parts):
        raise SystemExit(f"loader parts differ: missing={sorted(used - set(parts))} "
                         f"unused={sorted(set(parts) - used)}")
    out = ["local LOADER_PARTS: {[string]: any} = {}\n"]
    for name, body in parts.items():
        out.append(f'LOADER_PARTS["{name}"] = (function()\n{body.rstrip()}\nend)()\n\n')
    out.append("local function include(name: string): any\n    return LOADER_PARTS[name]\nend\n")
    return main.replace(MARKER, "".join(out))


def main() -> int:
    text = render()
    if "--check" in sys.argv[1:]:
        if OUTPUT.read_text(encoding="utf-8") != text:
            print("src/Wurst.lua is out of date: run python3 tools/build_loader.py")
            return 1
        print("src/Wurst.lua is current")
        return 0
    OUTPUT.write_text(text, encoding="utf-8")
    print(f"wrote src/Wurst.lua: {text.count(chr(10))} lines")
    return 0


if __name__ == "__main__":
    sys.exit(main())
