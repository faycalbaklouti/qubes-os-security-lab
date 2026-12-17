"""Does an admin.vm.Start call get an answer when cancel_start() stops it?

Runs the real QubesDaemonProtocol, the real admin.vm.Start handler and the
real QubesVM.cancel_start() of the checked-out tree. Only the qube is a stub:
its start() keeps the two lines of QubesVM.start() that matter here (take the
startup lock, record the current task) and then waits, as a start does while
it waits for storage or for the net qube.
"""

import asyncio
import socket
import subprocess
import unittest.mock

import qubes.api
import qubes.api.admin
import qubes.exc
import qubes.vm.qubesvm


class StubVM:
    def __init__(self, name, fail=False):
        self.name = name
        self.fail = fail
        self.startup_lock = asyncio.Lock()
        self.startup_task = None
        self.log = unittest.mock.Mock()
        self.in_start = asyncio.Event()

    async def start(self):
        async with self.startup_lock:
            self.startup_task = asyncio.current_task()
            self.in_start.set()
            if self.fail:
                raise qubes.exc.QubesException("start failed")
            await asyncio.sleep(3600)

    cancel_start = qubes.vm.qubesvm.QubesVM.cancel_start


async def call_start(app, vm, cancel):
    csock, ssock = socket.socketpair()
    reader, writer = await asyncio.open_connection(sock=csock)
    transport, _ = await asyncio.get_running_loop().create_connection(
        lambda: qubes.api.QubesDaemonProtocol(
            qubes.api.admin.QubesAdminAPI, app=app
        ),
        sock=ssock,
    )
    writer.write(b"admin.vm.Start dom0 name " + vm.name.encode() + b"\0")
    writer.write_eof()
    await asyncio.wait_for(vm.in_start.wait(), 5)
    if cancel:
        print("cancel_start() returned", await vm.cancel_start())
    try:
        data = await asyncio.wait_for(reader.read(), 3)
        print("client got", repr(data))
    except asyncio.TimeoutError:
        print("client got no reply and no EOF within 3 s")
    writer.close()
    transport.close()


async def main():
    head = subprocess.run(
        ["git", "log", "-1", "--format=%h %s"],
        capture_output=True,
        text=True,
        check=False,
    ).stdout.strip()
    print("tree:", head)
    dom0 = unittest.mock.Mock()
    dom0.name = "dom0"
    app = unittest.mock.Mock()
    app.domains = {
        "dom0": dom0,
        "test-app": StubVM("test-app"),
        "test-fail": StubVM("test-fail", fail=True),
    }
    print("== qvm-start, then cancel_start() as qvm-kill calls it")
    await call_start(app, app.domains["test-app"], cancel=True)
    print("== qvm-start whose start raises QubesException (control)")
    await call_start(app, app.domains["test-fail"], cancel=False)


asyncio.run(main())
