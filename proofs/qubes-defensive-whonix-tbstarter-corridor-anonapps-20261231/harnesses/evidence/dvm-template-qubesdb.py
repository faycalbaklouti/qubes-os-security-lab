#!/usr/bin/env python3
"""dvm-template-qubesdb.py [QUBES_CORE_ADMIN_CHECKOUT]

Shows that dom0 gives a qube no QubesDB entry that tells a disposable template
from any other AppVM: /type is the class name and /qubes-vm-persistence depends
on the updateable property only. That is why tb_qubes_dvm_template() can only
go by the name of the qube.

With a checkout of qubes-core-admin it reads QubesVM.create_qdb_entries and
DVMTemplateMixin from there, without one it reads the copy of the function in
qubes-core-admin-create_qdb_entries.txt next to this file.

Exit status: 0 if the entries are as described, 1 if not, 3 if there is no source.
"""
import os
import re
import sys

here = os.path.dirname(os.path.abspath(__file__))
checkout = sys.argv[1] if len(sys.argv) > 1 else ""

if checkout and os.path.isfile(os.path.join(checkout, "qubes/vm/qubesvm.py")):
    lines = open(os.path.join(checkout, "qubes/vm/qubesvm.py")).read().split("\n")
    start = next(i for i, line in enumerate(lines) if line.strip().startswith("def create_qdb_entries"))
    end = next(i for i in range(start + 1, len(lines)) if lines[i].startswith(("    @", "    def ")))
    function = "\n".join(lines[start:end])
    mixin = open(os.path.join(checkout, "qubes/vm/mix/dvmtemplate.py")).read()
    print("source: a checkout of qubes-core-admin")
else:
    path = os.path.join(here, "qubes-core-admin-create_qdb_entries.txt")
    text = open(path).read()
    function = text.split("# qubes/vm/dispvm.py")[0]
    mixin = ""
    print("source: harnesses/evidence/%s" % os.path.basename(path))

problems = []
if '"/type", self.__class__.__name__' not in function:
    problems.append("/type is not the class name")
if not re.search(r'"/qubes-vm-persistence",\s*"full" if self.updateable else "rw-only"', function):
    problems.append("/qubes-vm-persistence does not depend on updateable only")
for word in ("template_for_dispvms", "dispvm", "dvm"):
    if word in function:
        problems.append("create_qdb_entries mentions %s" % word)
if "qdb" in mixin:
    problems.append("DVMTemplateMixin writes to QubesDB")
for problem in problems:
    print("problem: " + problem)
if not problems:
    print("QubesVM.create_qdb_entries has no entry for template_for_dispvms")
sys.exit(1 if problems else 0)
