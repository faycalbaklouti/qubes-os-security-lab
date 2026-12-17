#!/usr/bin/python3
"""Benchmark of the device listing paths of qubesd (QubesOS/qubes-core-admin#855), R4.4 lab version.

Run in dom0 as root:  python3 bench.py --label <name> --out <dir>

What it measures, in this order:
  tools   wall-clock of `qvm-block ls`, `qvm-pci ls`, `qvm-usb ls` (the user-facing commands)
  api     each Admin API device call per qube, through the qubesd socket like the client tools do
  attach  `qvm-block attach` and `qvm-block detach` of one spare device, round trips
  micro   in-process costs: libvirt XMLDesc() per running domain, lxml parse, xenstore reads,
          libvirt node device lookups, and the qubesd code paths run in-process on a read-only
          copy of the configuration with every XMLDesc() call counted
  restart `systemctl restart qubesd` until the Admin API answers again (optional, --restart)

Every timed step runs WARMUP times untimed, then RUNS times timed; results are written as JSON
(all samples) and a text summary (min / median / mean / p90 / max in milliseconds).
"""
import argparse
import json
import os
import statistics
import subprocess
import sys
import time

WARMUP = 3
RUNS = 20


def summary(samples_ms):
    s = sorted(samples_ms)
    n = len(s)
    p90 = s[min(n - 1, int(round(0.9 * (n - 1))))]
    return {
        "n": n,
        "min": round(s[0], 2),
        "median": round(statistics.median(s), 2),
        "mean": round(statistics.mean(s), 2),
        "p90": round(p90, 2),
        "max": round(s[-1], 2),
    }


def timed(fn, warmup=WARMUP, runs=RUNS):
    for _ in range(warmup):
        fn()
    samples = []
    for _ in range(runs):
        t0 = time.monotonic()
        fn()
        samples.append((time.monotonic() - t0) * 1000.0)
    return samples


def run_cmd(cmd):
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def environment():
    def out(cmd):
        return subprocess.run(cmd, capture_output=True, text=True).stdout.strip()

    return {
        "boot_id": open("/proc/sys/kernel/random/boot_id").read().strip(),
        "ksm_run": open("/sys/kernel/mm/ksm/run").read().strip(),
        "qubes_release": open("/etc/qubes-release").read().strip(),
        "kernel": out(["uname", "-r"]),
        "xen_version": out(["bash", "-c", "xl info | awk '/^xen_version/{print $3}'"]),
        "packages": out(
            [
                "rpm", "-q", "qubes-core-dom0", "qubes-core-admin-client",
                "libvirt-daemon", "python3-libvirt", "python3-lxml",
                "qubes-usb-proxy-dom0", "xen-hypervisor",
            ]
        ).split("\n"),
        "nproc": os.cpu_count(),
        "qubes_defined": out(["bash", "-c", "qvm-ls --raw-list | wc -l"]),
        "qubes_running": out(["bash", "-c", "qvm-ls --running --raw-list | wc -l"]),
        "running_names": out(["qvm-ls", "--running", "--raw-list"]).split(),
        "block_devices": out(["bash", "-c", "qvm-block ls | tail -n +2"]).split("\n"),
        "usb_devices": out(["bash", "-c", "qvm-usb ls | tail -n +2 | wc -l"]),
        "pci_devices": out(["bash", "-c", "qvm-pci ls | tail -n +2 | wc -l"]),
        "memory_mb": out(["bash", "-c", "xl info | awk '/^(total|free)_memory/{print $1\"=\"$3}' | tr '\\n' ' '"]),
        "time_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
    }


def bench_tools(outdir, label):
    res = {}
    for name, cmd in (
        ("qvm-block ls", ["qvm-block", "ls"]),
        ("qvm-pci ls", ["qvm-pci", "ls"]),
        ("qvm-usb ls", ["qvm-usb", "ls"]),
    ):
        first = subprocess.run(cmd, capture_output=True, text=True)
        with open(os.path.join(outdir, f"{label}.{cmd[0]}.txt"), "w") as f:
            f.write(first.stdout)
        samples = timed(lambda c=cmd: run_cmd(c))
        res[name] = {"samples_ms": samples, "exit_first": first.returncode,
                     "lines_first": len(first.stdout.splitlines()), **summary(samples)}
        print(f"  {name:14s} {res[name]['median']:9.1f} ms median  (n={RUNS})", flush=True)
    return res


def bench_api(running):
    import qubesadmin

    app = qubesadmin.Qubes()

    def call(dest, method):
        return app.qubesd_call(dest, method)

    res = {}
    per_vm = {
        "admin.vm.device.block.Attached": running,
        "admin.vm.device.block.Available": running,
        "admin.vm.device.block.Assigned": running,
        "admin.vm.device.pci.Attached": running,
        "admin.vm.device.pci.Available": ["dom0"],
        "admin.vm.device.usb.Available": running,
    }
    for method, vms in per_vm.items():
        res[method] = {}
        total_median = 0.0
        for vm in vms:
            samples = timed(lambda d=vm, m=method: call(d, m))
            res[method][vm] = {"samples_ms": samples, **summary(samples)}
            total_median += res[method][vm]["median"]
        res[method]["_sum_of_medians_ms"] = round(total_median, 2)
        print(f"  {method:34s} sum of per-qube medians {total_median:9.1f} ms over {len(vms)} qubes", flush=True)
    return res


def bench_attach(frontend, device):
    res = {}

    def attach():
        run_cmd(["qvm-block", "attach", frontend, device])

    def detach():
        run_cmd(["qvm-block", "detach", frontend, device])

    att, det = [], []
    for i in range(WARMUP + RUNS):
        t0 = time.monotonic()
        attach()
        t1 = time.monotonic()
        detach()
        t2 = time.monotonic()
        if i >= WARMUP:
            att.append((t1 - t0) * 1000.0)
            det.append((t2 - t1) * 1000.0)
    res["qvm-block attach"] = {"samples_ms": att, **summary(att)}
    res["qvm-block detach"] = {"samples_ms": det, **summary(det)}
    for k in res:
        print(f"  {k:18s} {res[k]['median']:9.1f} ms median", flush=True)
    return res


def bench_micro(running):
    import libvirt
    import lxml.etree
    import xen.lowlevel.xs

    res = {}
    conn = libvirt.open("xen:///system")
    doms = [d for d in conn.listAllDomains() if d.name() in running and d.name() != "dom0"]

    xmldesc = {}
    parse = {}
    for dom in doms:
        samples = timed(dom.XMLDesc, warmup=5, runs=100)
        xml = dom.XMLDesc()
        xmldesc[dom.name()] = {"xml_bytes": len(xml), "disks": xml.count("<disk "), **summary(samples)}
        psamples = timed(lambda x=xml: lxml.etree.fromstring(x), warmup=5, runs=100)
        parse[dom.name()] = summary(psamples)
    res["libvirt XMLDesc per domain (100 calls)"] = xmldesc
    res["lxml fromstring per domain (100 parses)"] = parse
    med = statistics.median(v["median"] for v in xmldesc.values())
    print(f"  XMLDesc() median over domains: {med:.3f} ms; parse median: "
          f"{statistics.median(v['median'] for v in parse.values()):.3f} ms", flush=True)

    xs = xen.lowlevel.xs.xs()

    def xs_vbd(domid):
        out = []
        for devid in xs.ls("", f"/libxl/{domid}/device/vbd") or []:
            path = f"/libxl/{domid}/device/vbd/{devid}"
            out.append(tuple(xs.read("", f"{path}/{k}") for k in ("backend", "params", "dev", "mode", "device-type")))
        return out

    xsres = {}
    for dom in doms:
        samples = timed(lambda d=dom.ID(): xs_vbd(d), warmup=5, runs=100)
        xsres[dom.name()] = {"vbds": len(xs_vbd(dom.ID())), **summary(samples)}
    res["xenstore /libxl vbd records per domain (100 calls)"] = xsres
    print(f"  xenstore /libxl vbd records per domain, median over domains: "
          f"{statistics.median(v['median'] for v in xsres.values()):.3f} ms", flush=True)

    def xs_all():
        return {d: xs_vbd(d) for d in xs.ls("", "/libxl") or []}

    samples = timed(xs_all, warmup=5, runs=100)
    res["xenstore /libxl vbd records of every domain (100 walks)"] = {
        "domains": len(xs_all()), "records": sum(len(v) for v in xs_all().values()), **summary(samples)}
    print(f"  xenstore walk of every domain's vbd records: "
          f"{res['xenstore /libxl vbd records of every domain (100 walks)']}", flush=True)

    samples = timed(lambda: conn.listDevices("pci"), warmup=3, runs=20)
    names = conn.listDevices("pci")
    res["libvirt listDevices('pci') (20 calls)"] = {"devices": len(names), **summary(samples)}
    nd = {}
    for name in names[:5]:
        samples = timed(lambda n=name: conn.nodeDeviceLookupByName(n).XMLDesc(), warmup=5, runs=100)
        nd[name] = summary(samples)
    res["libvirt nodeDeviceLookupByName+XMLDesc (100 calls, first 5 devices)"] = nd
    print(f"  listDevices('pci'): {res['libvirt listDevices(\'pci\') (20 calls)']['median']:.3f} ms, "
          f"{len(names)} devices; node XMLDesc median: "
          f"{statistics.median(v['median'] for v in nd.values()):.3f} ms", flush=True)

    res["qubesd code paths in-process"] = bench_inprocess(running)
    return res


def bench_inprocess(running):
    """Run the qubesd device handlers in this process on a read-only copy of qubes.xml,
    counting every libvirt round trip they make (domain XMLDesc separately)."""
    import libvirt

    counter = {"calls": 0, "ms": 0.0, "xmldesc": 0, "xmldesc_ms": 0.0, "by_name": {}}
    patched = []

    def wrap(cls, name):
        real = getattr(cls, name)

        def counted(self, *args, **kwargs):
            t0 = time.monotonic()
            try:
                return real(self, *args, **kwargs)
            finally:
                dt = (time.monotonic() - t0) * 1000.0
                counter["calls"] += 1
                counter["ms"] += dt
                key = f"{cls.__name__}.{name}"
                counter["by_name"][key] = counter["by_name"].get(key, 0) + 1
                if cls is libvirt.virDomain and name == "XMLDesc":
                    counter["xmldesc"] += 1
                    counter["xmldesc_ms"] += dt

        setattr(cls, name, counted)
        patched.append((cls, name, real))

    for cls, names in (
        (libvirt.virDomain, ("XMLDesc", "isActive", "ID", "state", "info", "attachDevice", "detachDevice")),
        (libvirt.virConnect, ("lookupByUUID", "lookupByName", "listDevices", "listAllDevices",
                              "nodeDeviceLookupByName", "listAllDomains")),
        (libvirt.virNodeDevice, ("XMLDesc", "listCaps")),
    ):
        for name in names:
            wrap(cls, name)

    def reset():
        counter["calls"] = 0
        counter["ms"] = 0.0
        counter["xmldesc"] = 0
        counter["xmldesc_ms"] = 0.0
        counter["by_name"] = {}

    def measure(fn, warmup=1, runs=5):
        for _ in range(warmup):
            fn()
        samples = []
        for _ in range(runs):
            reset()
            t0 = time.monotonic()
            fn()
            samples.append((time.monotonic() - t0) * 1000.0)
        return {
            **summary(samples),
            "xmldesc_calls_per_run": counter["xmldesc"],
            "libvirt_calls_per_run": counter["calls"],
            "libvirt_ms_last_run": round(counter["ms"], 2),
            "libvirt_calls_by_name": dict(counter["by_name"]),
            "runs": runs,
        }

    import qubes

    res = {}
    reset()
    t0 = time.monotonic()
    app = qubes.Qubes()
    res["qubes.Qubes() load (fires domain-load for every qube)"] = {
        "ms": round((time.monotonic() - t0) * 1000.0, 1),
        "xmldesc_calls": counter["xmldesc"],
        "xmldesc_ms": round(counter["xmldesc_ms"], 1),
        "libvirt_calls": counter["calls"],
        "libvirt_ms": round(counter["ms"], 1),
        "libvirt_calls_by_name": dict(counter["by_name"]),
    }
    res["qubes_package"] = qubes.__file__
    print(f"  Qubes() load: {res['qubes.Qubes() load (fires domain-load for every qube)']}", flush=True)

    dom0 = app.domains[0]
    # the PCI caches start empty in a fresh app: time the first listing on its own
    reset()
    t0 = time.monotonic()
    first = [d.serialize() for d in dom0.devices["pci"].get_exposed_devices()]
    res["pci Available dom0, first listing of a fresh app"] = {
        "devices": len(first), "ms": round((time.monotonic() - t0) * 1000.0, 2),
        "libvirt_calls": counter["calls"], "libvirt_calls_by_name": dict(counter["by_name"])}
    print(f"  pci available dom0 first listing: {res['pci Available dom0, first listing of a fresh app']}", flush=True)

    import qubes.ext.block

    ext = qubes.ext.block.BlockDeviceExtension()
    vms = [app.domains[n] for n in running]

    per = {}
    for vm in vms:
        per[vm.name] = measure(lambda v=vm: list(v.devices["block"].get_attached_devices()))
    res["block get_attached_devices() per qube"] = per
    print("  block attached: " + ", ".join(f"{k}={v['median']}ms/{v['xmldesc_calls_per_run']}xml/{v['libvirt_calls_per_run']}lv" for k, v in per.items()), flush=True)

    per = {}
    for vm in vms:
        devs = list(vm.devices["block"].get_exposed_devices())
        if not devs:
            continue
        per[vm.name] = {
            "devices": len(devs),
            **measure(lambda v=vm: [d.serialize() for d in v.devices["block"].get_exposed_devices()]),
        }
    res["block get_exposed_devices()+serialize() per backend qube (= Available)"] = per
    print("  block available: " + ", ".join(f"{k}={v['median']}ms/{v['xmldesc_calls_per_run']}xml/{v['libvirt_calls_per_run']}lv" for k, v in per.items()), flush=True)

    per = {}
    for vm in vms:
        if not list(vm.devices["block"].get_exposed_devices()):
            continue
        per[vm.name] = measure(lambda v=vm: ext.get_device_attachments(v))
    res["block get_device_attachments(backend) (runs on every QubesDB change and at load)"] = per
    print("  block get_device_attachments: " + ", ".join(f"{k}={v['median']}ms/{v['xmldesc_calls_per_run']}xml/{v['libvirt_calls_per_run']}lv" for k, v in per.items()), flush=True)

    per = {}
    for vm in vms:
        per[vm.name] = measure(lambda v=vm: list(v.devices["pci"].get_attached_devices()))
    res["pci get_attached_devices() per qube"] = per
    print("  pci attached: " + ", ".join(f"{k}={v['median']}ms/{v['xmldesc_calls_per_run']}xml/{v['libvirt_calls_per_run']}lv" for k, v in per.items()), flush=True)

    import cProfile
    import io
    import pstats

    profiles = {}
    backends = [vm for vm in vms if list(vm.devices["block"].get_exposed_devices())]
    targets = {
        "block Available of " + backends[-1].name: lambda v=backends[-1]: [
            d.serialize() for d in v.devices["block"].get_exposed_devices()],
        "block Attached of " + vms[-1].name: lambda v=vms[-1]: list(v.devices["block"].get_attached_devices()),
        "pci Available of dom0": lambda: [d.serialize() for d in app.domains[0].devices["pci"].get_exposed_devices()],
    }
    for name, fn in targets.items():
        fn()
        prof = cProfile.Profile()
        prof.enable()
        for _ in range(5):
            fn()
        prof.disable()
        buf = io.StringIO()
        pstats.Stats(prof, stream=buf).sort_stats("cumulative").print_stats(30)
        profiles[name] = buf.getvalue()
    res["cProfile (5 runs each, cumulative, top 30)"] = profiles

    dom0 = app.domains[0]
    res["pci get_exposed_devices()+serialize() dom0 (= Available)"] = {
        "devices": len(list(dom0.devices["pci"].get_exposed_devices())),
        **measure(lambda: [d.serialize() for d in dom0.devices["pci"].get_exposed_devices()]),
    }
    print(f"  pci available dom0: {res['pci get_exposed_devices()+serialize() dom0 (= Available)']}", flush=True)
    for cls, name, real in patched:
        setattr(cls, name, real)
    return res


def bench_restart():
    samples = []
    for _ in range(3):
        t0 = time.monotonic()
        run_cmd(["systemctl", "restart", "qubesd"])
        while True:
            r = subprocess.run(["qvm-ls", "--raw-list"], capture_output=True)
            if r.returncode == 0:
                break
            time.sleep(0.05)
        samples.append((time.monotonic() - t0) * 1000.0)
        time.sleep(5)
    print(f"  qubesd restart until Admin API answers: {summary(samples)}", flush=True)
    return {"samples_ms": samples, **summary(samples)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--label", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--attach-frontend", default="e2e-p855-f4")
    ap.add_argument("--attach-device", required=True, help="backend:port_id of a spare device")
    ap.add_argument("--restart", action="store_true")
    ap.add_argument("--only", default="", help="comma list of steps to run (default all)")
    args = ap.parse_args()
    os.makedirs(args.out, exist_ok=True)
    steps = set(args.only.split(",")) if args.only else {"tools", "api", "attach", "micro", "restart"}

    result = {"label": args.label, "warmup": WARMUP, "runs": RUNS, "environment": environment()}
    running = result["environment"]["running_names"]
    print(f"== {args.label}: {result['environment']['qubes_running']} running qubes, "
          f"{len(result['environment']['block_devices'])} block devices, boot_id "
          f"{result['environment']['boot_id']}, ksm_run={result['environment']['ksm_run']}", flush=True)
    if "tools" in steps:
        print("== tools", flush=True)
        result["tools"] = bench_tools(args.out, args.label)
    if "api" in steps:
        print("== api", flush=True)
        result["api"] = bench_api(running)
    if "attach" in steps:
        print("== attach/detach", flush=True)
        result["attach"] = bench_attach(args.attach_frontend, args.attach_device)
    if "micro" in steps:
        print("== micro", flush=True)
        result["micro"] = bench_micro(running)
    if "restart" in steps and args.restart:
        print("== restart", flush=True)
        result["restart"] = bench_restart()
    with open(os.path.join(args.out, f"{args.label}.json"), "w") as f:
        json.dump(result, f, indent=1)
    print(f"== written {args.out}/{args.label}.json", flush=True)


if __name__ == "__main__":
    sys.exit(main())
