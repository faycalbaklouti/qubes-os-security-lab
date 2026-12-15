#!/usr/bin/python3
"""Runs INSIDE the throwaway qube (as an unprivileged qube process would).

Writes N entries /features-request/supported-rpc.u7.<i> = 1 into the qube's
own QubesDB, then calls qubes.FeaturesRequest (allowed for @anyvm by the
shipped 90-default.policy) and reports how long dom0 took to answer.
"""
import subprocess
import sys
import time

import qubesdb

n = int(sys.argv[1])
tag = sys.argv[2] if len(sys.argv) > 2 else "u7"
qdb = qubesdb.QubesDB()
t0 = time.time()
for i in range(n):
    qdb.write("/features-request/supported-rpc.%s.%d" % (tag, i), "1")
t1 = time.time()
p = subprocess.run(
    ["qrexec-client-vm", "dom0", "qubes.FeaturesRequest"],
    stdin=subprocess.DEVNULL,
    stdout=subprocess.DEVNULL,
    stderr=subprocess.DEVNULL,
    check=False,
)
t2 = time.time()
print(
    "entries=%d qubesdb_write_s=%.2f features_request_rc=%d features_request_s=%.2f"
    % (n, t1 - t0, p.returncode, t2 - t1)
)
