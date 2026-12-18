#!/usr/bin/python3
"""Run qubes.tests.run with the test qubes on the VM kernel in E2E_KERNEL.

The kernel is set in the test's own copy of qubes.xml (qubes-test.xml),
so the real qubes.xml and qubes-prefs default_kernel stay unchanged. The
test serves its API sockets in SOCKDIR instead of /var/run, so calls that
other users of this host make while qubesd is stopped fail instead of
reaching the test's copy of qubes.xml.
"""
import os
import sys

import qubes.api.admin
import qubes.api.internal
import qubes.api.misc
import qubes.tests
import qubes.tests.run

KERNEL = os.environ["E2E_KERNEL"]
SOCKDIR = "/run/gnttab-integ"
APIS = (
    qubes.api.admin.QubesAdminAPI,
    qubes.api.internal.QubesInternalAPI,
    qubes.api.misc.QubesMiscAPI,
)

if any(os.path.exists(api.SOCKNAME) for api in APIS):
    sys.exit("refusing to run: a qubesd socket exists in /var/run")
os.makedirs(SOCKDIR, exist_ok=True)
for api in APIS:
    api.SOCKNAME = os.path.join(SOCKDIR, os.path.basename(api.SOCKNAME))
    if os.path.exists(api.SOCKNAME):
        # left by a runner that was killed
        os.unlink(api.SOCKNAME)
print("API sockets:", " ".join(api.SOCKNAME for api in APIS), flush=True)
set_up = qubes.tests.SystemTestCase.setUp


def set_up_with_kernel(self):
    set_up(self)
    self.app.default_kernel = KERNEL


qubes.tests.SystemTestCase.setUp = set_up_with_kernel
sys.exit(not qubes.tests.run.main())
