#!/usr/bin/python3
"""Define the e2e-pqs-* qubes in libvirt the way qubesd does when it first
starts a qube (QubesVM._update_libvirt_domain(), defineXML), without starting
them, so the lab looks like a system whose qubes were all started before.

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
    if vm.name.startswith("e2e-pqs-") and vm.libvirt_domain is None:
        # pylint: disable=protected-access
        vm._update_libvirt_domain()
        defined += 1
app.close()
shutil.rmtree(tmp)
print("DEFINED", defined)
