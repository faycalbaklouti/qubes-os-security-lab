#!/usr/bin/python3
"""Create a disposable with admin.vm.CreateDisposable, the call behind `qvm-run --dispvm`."""
import sys

import qubesadmin

template = sys.argv[1]
app = qubesadmin.Qubes()
try:
    name = app.qubesd_call(template, "admin.vm.CreateDisposable").decode()
except Exception as err:  # pylint: disable=broad-except
    print("admin.vm.CreateDisposable on %s failed: %s: %s" % (template, type(err).__name__, err))
    sys.exit(1)
print("created " + name)
