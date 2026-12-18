#!/usr/bin/python3
import asyncio, sys, qubesadmin
from qubesadmin.tools import qvm_start_daemon
app = qubesadmin.Qubes()
app._local_name = "dom0"
launcher = qvm_start_daemon.DAEMONLauncher(app, enabled_services=["guid"])
asyncio.run(launcher.start_gui(app.domains[sys.argv[1]]))
