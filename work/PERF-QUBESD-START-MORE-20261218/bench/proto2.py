#!/usr/bin/python3
"""Compare candidate changes in-process before writing patches.

usage: proto2.py --store PATH [--runs N]

For each variant, swaps in the candidate code, then times
qubes.Qubes(<copy of store>) (one warm-up, N timed runs, the variants
interleaved round by round) and counts the sorts of the collection during one
load. Variants:
  stock    the installed code
  walk     the domain-load netvm loop check walks up the netvm chain
  cache    VMCollection keeps its sorted tuple until a qube is added or removed
  key      VMCollection.vms() sorts with a key (dom0 first, then by name)
  walk+cache, walk+key
"""
import argparse
import os
import shutil
import statistics
import tempfile
import time

import qubes
import qubes.app
import qubes.vm.adminvm
import qubes.vm.mix.net
import qubes.vm.qubesvm
import qubes.exc

NetVMMixin = qubes.vm.mix.net.NetVMMixin
VMCollection = qubes.app.VMCollection
STOCK_CHECK = NetVMMixin.on_domain_load_netvm_loop_check.__code__
STOCK = {n: VMCollection.__dict__[n] for n in ("vms", "__iter__", "values", "add", "__delitem__")}
SORTS = [0]


def walk_check(self, event):
    # pylint: disable=unused-argument
    seen = set()
    netvm = self.netvm
    while netvm is not None and netvm not in seen:
        if netvm is self:
            self.log.error("netvm loop detected on '%s', breaking the connection", self.name)
            self.netvm = None
            return
        seen.add(netvm)
        netvm = getattr(netvm, "netvm", None)


def vms_counted(self):
    SORTS[0] += 1
    return iter(sorted(self._dict.values()))


def vms_cache(self):
    cached = self.__dict__.get("_sorted")
    if cached is None:
        SORTS[0] += 1
        cached = self._sorted = tuple(sorted(self._dict.values()))
    return iter(cached)


def add_cache(self, value, _enable_events=True):
    if not isinstance(value, qubes.vm.BaseVM):
        raise TypeError("holds only LocalVM instances")
    if value.qid in self:
        raise ValueError("qid={!r} exists".format(value.qid))
    if value.name in self:
        raise ValueError("A VM named {!s} already exists".format(value.name))
    self._dict[value.qid] = value
    self._sorted = None
    if _enable_events:
        value.events_enabled = True
        self.app.fire_event("domain-add", vm=value)
    return value


def delitem_cache(self, key):
    vm = self[key]
    if isinstance(vm, qubes.vm.qubesvm.QubesVM) and not vm.is_halted():
        raise qubes.exc.QubesVMNotHaltedError(vm)
    self.app.fire_event("domain-pre-delete", pre_event=True, vm=vm)
    if isinstance(vm, qubes.vm.qubesvm.QubesVM):
        vm.libvirt_undefine()
    del self._dict[vm.qid]
    self._sorted = None
    self.app.fire_event("domain-delete", vm=vm)


def vms_key(self):
    SORTS[0] += 1
    return iter(sorted(self._dict.values(),
        key=lambda vm: (not isinstance(vm, qubes.vm.adminvm.AdminVM), vm.name)))


def install(variant):
    NetVMMixin.on_domain_load_netvm_loop_check.__code__ = (
        walk_check.__code__ if "walk" in variant else STOCK_CHECK)
    vms = vms_counted
    add, delitem = STOCK["add"], STOCK["__delitem__"]
    if "cache" in variant:
        vms, add, delitem = vms_cache, add_cache, delitem_cache
    elif "key" in variant:
        vms = vms_key
    for n in ("vms", "__iter__", "values"):
        setattr(VMCollection, n, vms)
    VMCollection.add = add
    VMCollection.__delitem__ = delitem


def per_call_us(fn, number=200, repeat=5):
    samples = []
    for _ in range(repeat):
        t0 = time.perf_counter()
        for _ in range(number):
            fn()
        samples.append((time.perf_counter() - t0) * 1e6 / number)
    return round(statistics.median(samples), 1)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--store", required=True)
    ap.add_argument("--runs", type=int, default=10)
    args = ap.parse_args()
    tmp = tempfile.mkdtemp(prefix="proto2-")
    store = os.path.join(tmp, "qubes.xml")
    shutil.copy(args.store, store)
    variants = ("stock", "walk", "cache", "key", "walk+cache", "walk+key")
    samples = {v: [] for v in variants}
    info = {}
    for v in variants:
        install(v)
        SORTS[0] = 0
        app = qubes.Qubes(store)
        order = [vm.name for vm in app.domains]
        info[v] = {"sorts": SORTS[0], "order": order,
                   "loop_us": per_call_us(lambda: list(app.domains)),
                   "netvms": {vm.name: getattr(getattr(vm, "netvm", None), "name", None) for vm in app.domains}}
        app.close()
    for _ in range(args.runs):
        for v in variants:
            install(v)
            t0 = time.perf_counter()
            app = qubes.Qubes(store)
            samples[v].append((time.perf_counter() - t0) * 1000)
            app.close()
    install("stock")
    shutil.rmtree(tmp)
    ref = info["stock"]
    for v in variants:
        s = samples[v]
        print("{:11} {} qubes: load ms median {:.1f} (min {:.1f}, max {:.1f}); sorts per load {}; "
              "list(app.domains) {} us; order as stock {}; netvms as stock {}".format(
            v, len(ref["order"]), statistics.median(s), min(s), max(s), info[v]["sorts"],
            info[v]["loop_us"], info[v]["order"] == ref["order"], info[v]["netvms"] == ref["netvms"]), flush=True)


if __name__ == "__main__":
    main()
