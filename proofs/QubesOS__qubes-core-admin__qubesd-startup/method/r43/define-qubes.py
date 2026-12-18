#!/usr/bin/python3
"""Define every qube without a libvirt domain the way qubesd does when it
first starts a qube (QubesVM._update_libvirt_domain(), defineXML), without
starting it, so the lab looks like a system whose qubes were all started
before. Copy of PERF-QUBESD-STARTUP-20261217 define-qubes.py for a fresh
install, where the default qubes were never started either.

usage: define-qubes.py   (dom0, as root; works on a copy of qubes.xml)
"""
import os
import shutil
import tempfile

import qubes

tmp = tempfile.mkdtemp(prefix="define-")
store = os.path.join(tmp, "qubes.xml")
shutil.copy("/var/lib/qubes/qubes.xml", store)
app = qubes.Qubes(store)
defined = 0
for vm in app.domains:
    if vm.klass != "AdminVM" and vm.libvirt_domain is None:
        # pylint: disable=protected-access
        vm._update_libvirt_domain()
        defined += 1
app.close()
shutil.rmtree(tmp)
print("DEFINED", defined)
