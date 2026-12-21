#!/usr/bin/python3
import json
import statistics
import time
import qubes

app = qubes.Qubes()
rows = []
for vm in sorted(app.domains, key=lambda v: v.name):
    if vm.klass == "AdminVM" or not vm.is_running():
        continue
    dom = vm.libvirt_domain
    if dom is None:
        continue
    sizes = []
    times = []
    for _ in range(10):
        t0 = time.monotonic()
        xml = dom.XMLDesc()
        dt = (time.monotonic() - t0) * 1000.0
        sizes.append(len(xml))
        times.append(dt)
    rows.append({
        "name": vm.name,
        "klass": vm.klass,
        "virt_mode": vm.virt_mode,
        "stubdom_xid": vm.stubdom_xid,
        "xml_bytes": sizes[0],
        "median_ms": round(statistics.median(times), 3),
        "min_ms": round(min(times), 3),
        "max_ms": round(max(times), 3),
    })

by_mode = {}
for r in rows:
    by_mode.setdefault(r["virt_mode"], []).append(r)

summary = {}
for mode, items in by_mode.items():
    summary[mode] = {
        "count": len(items),
        "xml_bytes_median": round(statistics.median(x["xml_bytes"] for x in items), 1),
        "xml_bytes_min": min(x["xml_bytes"] for x in items),
        "xml_bytes_max": max(x["xml_bytes"] for x in items),
        "xmldesc_ms_median": round(statistics.median(x["median_ms"] for x in items), 3),
        "xmldesc_ms_min": min(x["min_ms"] for x in items),
        "xmldesc_ms_max": max(x["max_ms"] for x in items),
    }

out = {"summary": summary, "vms": rows}
print(json.dumps(out, indent=2))
app.close()
