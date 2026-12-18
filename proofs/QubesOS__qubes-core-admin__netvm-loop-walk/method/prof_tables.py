#!/usr/bin/python3
"""Tables from a cProfile file of one qubesd start.

usage: prof_tables.py <file.prof> [<label>]

Prints the functions with the most cumulative time, the functions called most
often, the cheap functions that add up because they run many times (at least
10,000 calls), and the callers of the functions this lane looks at.
"""
import pstats
import sys

path = sys.argv[1]
label = sys.argv[2] if len(sys.argv) > 2 else path
st = pstats.Stats(path)
rows = []
for (filename, line, func), (cc, nc, tt, ct, callers) in st.stats.items():
    short = filename
    for cut in ("site-packages/", "lib64/python3.13/", "lib/python3.13/"):
        if cut in short:
            short = short.split(cut, 1)[1]
            break
    rows.append((short, line, func, cc, nc, tt, ct))


def name(r):
    return "{}:{}({})".format(r[0], r[1], r[2])


def table(title, items, n):
    print("\n## {} ({})\n".format(title, label))
    print("| function | calls | own s | cumulative s | us per call (own) |")
    print("|---|---|---|---|---|")
    for r in items[:n]:
        print("| {} | {:,} | {:.3f} | {:.3f} | {:.2f} |".format(
            name(r), r[4], r[5], r[6], 1e6 * r[5] / max(r[4], 1)))


print("total profiled time: {:.3f} s, {:,} calls".format(st.total_tt, st.total_calls))
skip = ("{built-in method builtins.exec}", "<module>")
table("by cumulative time", sorted((r for r in rows if r[2] not in skip), key=lambda r: -r[6]), 45)
table("by number of calls", sorted(rows, key=lambda r: -r[4]), 30)
table("cheap but called at least 10,000 times, by own time",
      sorted((r for r in rows if r[4] >= 10000), key=lambda r: -r[5]), 30)

st.sort_stats("cumulative")
for pattern in (
    r"metadata/__init__.py:\d+\(entry_points\)",
    r"app.py:\d+\(vms\)",
    r"qubes/__init__.py:\d+\(get_default\)",
    r"mix/net.py:\d+\(connected_vms\)",
    r"app.py:\d+\(get_vms_connected_to\)",
    r"traceback.py:\d+\(extract_stack\)",
):
    print("\n## callers of {} ({})\n".format(pattern, label))
    sys.stdout.flush()
    st.print_callers(pattern)
