#!/usr/bin/env python3
"""Log every change of a client's firewall entries in the firewall qube's QubesDB, read in dom0
through the qubesdb module (one process, no command spawned per sample).
usage: qdbwatch.py FIREWALL_QUBE CLIENT_IP LOGFILE"""
import sys
import time

import qubesdb

fw, ip, out = sys.argv[1:4]
prefix = "/qubes-firewall/%s/" % ip
log = open(out, "a", buffering=1)
q = None
last = None
while True:
    try:
        if q is None:
            q = qubesdb.QubesDB(fw)
        entries = q.multiread(prefix)
        cur = "".join("%s = %s;" % (k[len(prefix):], v.decode(errors="replace")) for k, v in sorted(entries.items()))
    except Exception as e:  # the daemon of a restarting qube goes away for a moment
        cur = "error %r" % (e,)
        q = None
    if cur != last:
        log.write("%.3f %s\n" % (time.time(), cur))
        last = cur
    time.sleep(0.1)
