#!/usr/bin/python3
"""One qubesd-like start in a fresh process, for interleaved A/B runs.

usage: bm_start.py --store PATH [--online] [--count]

Imports qubes.tools.qubesd (which imports the Admin API modules), then loads
the store with qubes.Qubes() (offline mode unless --online), like qubesd does
before it opens its sockets. Prints one JSON line with import_ms, load_ms and
the qubes module path. With --count, also counts entry point reads, sorts of
the collection and get_vms_connected_to() calls (run separately, the counting
wrappers cost time).
"""
import argparse
import importlib.metadata
import json
import time


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--store", required=True)
    ap.add_argument("--online", action="store_true")
    ap.add_argument("--count", action="store_true")
    args = ap.parse_args()
    counts = {"entry_points": 0, "vms": 0, "get_vms_connected_to": 0}
    if args.count:
        orig_ep = importlib.metadata.entry_points

        def entry_points(**params):
            counts["entry_points"] += 1
            return orig_ep(**params)

        importlib.metadata.entry_points = entry_points
    t0 = time.perf_counter()
    import qubes.tools.qubesd  # pylint: disable=unused-import,import-outside-toplevel
    import qubes.app  # pylint: disable=import-outside-toplevel

    t1 = time.perf_counter()
    if args.count:
        for name in ("vms", "get_vms_connected_to"):
            orig = getattr(qubes.app.VMCollection, name)

            def wrapper(self, *a, _orig=orig, _name=name, **kw):
                counts[_name] += 1
                return _orig(self, *a, **kw)

            setattr(qubes.app.VMCollection, name, wrapper)
        qubes.app.VMCollection.__iter__ = qubes.app.VMCollection.vms
        qubes.app.VMCollection.values = qubes.app.VMCollection.vms
    t1b = time.perf_counter()
    app = qubes.Qubes(args.store, offline_mode=not args.online)
    t2 = time.perf_counter()
    res = {
        "import_ms": round((t1 - t0) * 1000, 2),
        "load_ms": round((t2 - t1b) * 1000, 2),
        "qubes": len(app.domains),
        "module": qubes.__file__,
    }
    if args.count:
        res["counts"] = counts
    app.close()
    print(json.dumps(res))


if __name__ == "__main__":
    main()
