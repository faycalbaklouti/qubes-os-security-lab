#!/usr/bin/env python3
"""Compare the case and leak-check lines of two harness-run.log files, tree by tree.

usage: compare_runs.py <old harness-run.log> <new harness-run.log>
Prints every (section, tree, case) whose exit code or result differs; timings are ignored.
"""
import re
import sys


def results(path):
    out, section = {}, None
    for ln in open(path, errors='replace'):
        if ln.startswith('=== '):
            section = ln.split()[1]
            continue
        if section in ('cases', 'leak') and ln.startswith('  '):
            parts = ln.split(None, 2)
            if len(parts) == 3:
                out[(section, parts[0], parts[1])] = re.sub(r' in \d+ ms', '', parts[2]).strip()
    return out


old, new = results(sys.argv[1]), results(sys.argv[2])
diff = [k for k in sorted(set(old) | set(new)) if old.get(k) != new.get(k)]
print('compared %d old and %d new result lines; %d differ' % (len(old), len(new), len(diff)))
for k in diff:
    print('%s %s %s\n  old: %s\n  new: %s' % (k + (old.get(k), new.get(k))))
