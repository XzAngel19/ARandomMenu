#!/usr/bin/env python3
"""Destruct must run the MM2 module's own cleanup.

The destructor used to receive that cleanup by value before the MM2 module had
loaded, so it always called an empty function and MM2 stayed registered.
"""
import os
import subprocess
import tempfile
from pathlib import Path
import audit_menu

source = audit_menu.build(debug=True).read_text(encoding='utf-8') + r'''
local state=ex.state
local module=assert(state.activeGameModule)
assert(state.activeGameName=='MM2' and module.Initialized and state.mm2Core and state.gameRoleProvider,
 'MM2 must be running before the test')
state.destruct()
assert(not module.Initialized,'destruct never reached the MM2 module')
assert(state.mm2Core==nil and state.gameRoleProvider==nil and state.gameTargetProvider==nil,
 'MM2 left its core or its providers registered')
state.destruct()
print('PASS MM2 destruct: the module cleans up, and a second destruct is harmless')
'''
with tempfile.TemporaryDirectory(prefix='mm2-destruct-') as tmp:
    path = Path(tmp) / 'boot.luau'
    path.write_text(source, encoding='utf-8')
    done = subprocess.run([os.environ.get('LUAU', 'luau'), str(path)], capture_output=True, text=True)
    output = done.stdout + done.stderr
    assert done.returncode == 0, output[-1500:]
    # cleanupStep() swallows errors on purpose, so look for them in the log.
    failed = [line for line in output.splitlines() if 'destruct/' in line]
    assert not failed, failed
    print(output.strip().splitlines()[-1])
