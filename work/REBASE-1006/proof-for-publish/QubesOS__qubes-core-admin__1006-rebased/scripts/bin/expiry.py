#!/usr/bin/python3
"""expiry.py JOURNAL REC DOMID: when qmemman released the memory it saved for DOMID, and what woke it up."""
import re
import sys

journal, rec, domid = sys.argv[1], sys.argv[2], sys.argv[3]
rows = []
for line in open(journal, encoding="utf-8", errors="replace"):
    m = re.match(r"\[\s*([\d.]+)\].*?\]:\s*(.*)", line)
    if m:
        rows.append((float(m.group(1)), m.group(2).rstrip()))
saves = [t for t, s in rows if "save_mem(domid='%s')" % domid in s]
if not saves:
    print("no save_mem for domain %s in the journal" % domid)
    sys.exit(0)
t_save = saves[0]
held = [s for t, s in rows if "domain '%s' holds" % domid in s]
skipped = any("skipping domain '%s' deletion" % domid in s for t, s in rows)
dels = [t for t, s in rows if "del_domain(domid='%s')" % domid in s and t > t_save + 5]
t_rel = dels[0] if dels else None
end = t_rel if t_rel is not None else rows[-1][0]
calls = [t for t, s in rows if "release_unclaimed_mem()" in s and t_save + 15 <= t <= end]
balances = [t for t, s in rows if s.endswith("do_balance()") and t_save + 15 <= t <= end]
meminfo = 0
for line in open(rec, encoding="ascii", errors="replace"):
    p = line.split()
    if len(p) >= 3 and p[0] == "E" and p[2].endswith("/memory/meminfo") and t_save + 15 <= float(p[1]) <= end:
        meminfo += 1
print("save_mem at %.3f (%s); deletion skipped while reserved: %s" % (t_save, held[0] if held else "no 'holds' line", skipped))
if t_rel is None:
    print("NOT released by the end of the journal (%.1f s after save_mem)" % (end - t_save))
else:
    print("released (del_domain) %.1f s after save_mem" % (t_rel - t_save))
print("from 15 s after save_mem until then: %d release_unclaimed_mem() calls, %d do_balance() calls, %d meminfo updates"
      % (len(calls), len(balances), meminfo))
