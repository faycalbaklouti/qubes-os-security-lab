#!/usr/bin/env python3
import argparse
import json
import sys
import time
import qubesadmin


def count_summary(app):
    app.domains.refresh_cache(force=True)
    by_klass = {}
    running = []
    for vm in app.domains:
        k = vm.klass
        by_klass[k] = by_klass.get(k, 0) + 1
        if vm.is_running():
            running.append(vm.name)
    return {
        "total": sum(by_klass.values()),
        "by_klass": by_klass,
        "running_count": len(running),
        "running": sorted(running),
    }


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--target-total", type=int, default=0,
                   help="Create bench-vm-NNN AppVMs until total domains >= target")
    p.add_argument("--named-dispvms", type=int, default=0,
                   help="Ensure at least this many named DispVMs (auto_cleanup=False)")
    p.add_argument("--template", default="fedora-44-xfce")
    p.add_argument("--dvm-template", default="default-dvm")
    p.add_argument("--prefix", default="bench-vm-")
    p.add_argument("--start-count", type=int, default=None,
                   help="Ensure exactly this many bench-vm-* AppVMs are running")
    p.add_argument("--vm-mem", type=int, default=300,
                   help="Memory/maxmem MiB for started bench AppVMs")
    p.add_argument("--status-only", action="store_true")
    args = p.parse_args()

    app = qubesadmin.Qubes()
    if args.status_only:
        print(json.dumps(count_summary(app), indent=2))
        return

    t0 = time.monotonic()
    existing = set(app.domains.keys())

    if args.named_dispvms > 0:
        dvm_tmpl = app.domains[args.dvm_template]
        for i in range(1, args.named_dispvms + 1):
            name = f"bench-disp-{i:03d}"
            if name in existing:
                continue
            vm = app.add_new_vm("DispVM", name=name, label="orange", template=dvm_tmpl)
            vm.auto_cleanup = False
            vm.netvm = None
            existing.add(name)
            if i % 5 == 0 or i == args.named_dispvms:
                print(f"[{time.monotonic()-t0:6.1f}s] created named dispvm {name} (total={len(existing)})", flush=True)

    if args.target_total > len(existing):
        tmpl = app.domains[args.template]
        idx = 1
        while len(existing) < args.target_total:
            name = f"{args.prefix}{idx:03d}"
            idx += 1
            if name in existing:
                continue
            vm = app.add_new_vm("AppVM", name=name, label="blue", template=tmpl)
            vm.memory = args.vm_mem
            vm.maxmem = args.vm_mem
            existing.add(name)
            if len(existing) % 25 == 0 or len(existing) == args.target_total:
                print(f"[{time.monotonic()-t0:6.1f}s] created {name} (total={len(existing)})", flush=True)

    if args.start_count is not None:
        app.domains.refresh_cache(force=True)
        bench_vms = sorted(
            [vm for vm in app.domains if vm.name.startswith(args.prefix)],
            key=lambda v: v.name,
        )
        want_running = set(v.name for v in bench_vms[: args.start_count])
        for vm in bench_vms:
            is_run = vm.is_running()
            if vm.name in want_running and not is_run:
                print(f"[{time.monotonic()-t0:6.1f}s] starting {vm.name}...", flush=True)
                vm.start()
            elif vm.name not in want_running and is_run:
                print(f"[{time.monotonic()-t0:6.1f}s] shutting down {vm.name}...", flush=True)
                vm.shutdown(force=True)
        deadline = time.monotonic() + 120
        while time.monotonic() < deadline:
            still = [
                v.name for v in bench_vms
                if v.name not in want_running and v.is_running()
            ]
            if not still:
                break
            time.sleep(1)

    print(json.dumps(count_summary(app), indent=2))


if __name__ == "__main__":
    main()
