"""The source of the MM2 core as one text.

base.lua builds the parts in src/games/MM2/Core/. The suites that cut a function
out of the core read it from here, so they do not depend on which file it is in.
"""
from pathlib import Path

MM2 = Path(__file__).resolve().parents[1] / 'src/games/MM2'
PARTS = ('WeaponInfo', 'Roles', 'MapFinder', 'Markers', 'RoundState', 'AimMath',
         'Calibration', 'ShotFeedback')


def core_source() -> str:
    files = [MM2 / 'Core' / f'{name}.lua' for name in PARTS] + [MM2 / 'base.lua']
    return '\n'.join(path.read_text(encoding='utf-8') for path in files)
