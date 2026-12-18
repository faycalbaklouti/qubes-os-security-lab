#!/usr/bin/env python3
import asyncio
import sys
import qubesadmin
import qubesadmin.tools.qvm_start_daemon as m


async def run(names):
    app = qubesadmin.Qubes()
    app._local_name = "dom0"
    launcher = m.DAEMONLauncher(app, ["gui"])
    for name in names:
        vm = app.domains[name]
        await launcher.start_gui(vm)


if __name__ == "__main__":
    asyncio.run(run(sys.argv[1:]))
