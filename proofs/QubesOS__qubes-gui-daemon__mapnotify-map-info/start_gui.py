#!/usr/bin/env python3
"""Start the stock GUI daemon for one qube through qvm-start-daemon's own
code. On this host app.local_name resolves to the host name instead of
dom0, so qvm-start-daemon skips every qube; set it to dom0 first.
usage (as the desktop user): python3 start_gui.py VMNAME"""
import asyncio
import sys

import qubesadmin
from qubesadmin.tools import qvm_start_daemon

app = qubesadmin.Qubes()
print('app.local_name was %r' % app.local_name)
app._local_name = 'dom0'  # pylint: disable=protected-access
launcher = qvm_start_daemon.DAEMONLauncher(app, ['guivm'], vm_names=[sys.argv[1]])
asyncio.run(launcher.start_gui(app.domains[sys.argv[1]]))
