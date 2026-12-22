from contextlib import redirect_stdout
from io import StringIO
from unittest.mock import patch

from qubesadmin.tools import qvm_ls
from probe import NS, Reader, add, clock, d0, guest, new, qa, reset, state, app

with patch.object(qa, "time", clock):
    reset()
    app.stats_interval = 3
    add(d0, b"Domain-0")
    app.host.get_vm_stats()
    add(guest.libvirt_domain, b"blue")
    for tick in (102.999, 103):
        clock.now = tick
        vm = Reader(state(guest))
        vm.name = "blue"
        args = ["--raw-data", "-O", "NAME,STATE,MEMORY"]
        output = StringIO()
        with redirect_stdout(output):
            rc = qvm_ls.main(args, app=NS(domains=[vm]))
        row = output.getvalue().strip()
        print("R4 CLI", tick, row)
        assert rc == 0
        assert row == ("blue|Running|0" if new and tick < 103 else "blue|Running|512")
