#!/usr/bin/python3
"""usage: start_gui.py QUBE: start qubes-guid for QUBE through qvm-start-daemon's
own launcher; this dom0's host name isn't dom0, which qvm-start-daemon expects"""
import asyncio
import sys

import qubesadmin
from qubesadmin.tools import qvm_start_daemon

app = qubesadmin.Qubes()
app._local_name = "dom0"  # pylint: disable=protected-access
launcher = qvm_start_daemon.DAEMONLauncher(app, enabled_services=["guid"])
asyncio.run(launcher.start_gui(app.domains[sys.argv[1]]))
