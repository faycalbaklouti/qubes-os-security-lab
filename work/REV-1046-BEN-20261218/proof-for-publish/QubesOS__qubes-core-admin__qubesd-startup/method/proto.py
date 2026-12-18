#!/usr/bin/python3
"""Compare candidate VMCollection changes in-process, before writing a patch.

usage: proto.py --store PATH [--runs N]

For each variant, installs the candidate methods on qubes.app.VMCollection,
then times qubes.Qubes(<copy of store>) (N runs after one warm-up) and the
loops of inproc.py. Variants:
  stock    the installed code
  name     the PR: the name scan of __getitem__ and __contains__ use
           self._dict.values(); UUID and object lookups still sort
  nosort   __getitem__ (name and UUID) and __contains__ scan self._dict.values()
  key      vms() sorts with a key (dom0 first, then by name), no __lt__ calls
  both     nosort and key together
"""
import argparse
import shutil
import statistics
import tempfile
import time
import os
import uuid

import qubes
import qubes.app
import qubes.vm
import qubes.vm.adminvm

STOCK = {
    name: getattr(qubes.app.VMCollection, name)
    for name in ("__getitem__", "__contains__", "vms", "__iter__", "values")
}


def getitem_nosort(self, key):
    if isinstance(key, int):
        return self._dict[key]
    if isinstance(key, str):
        for vm in self._dict.values():
            if vm.name == key:
                return vm
        raise KeyError(key)
    if isinstance(key, qubes.vm.BaseVM):
        key = key.uuid
    if isinstance(key, uuid.UUID):
        for vm in self._dict.values():
            if vm.uuid == key:
                return vm
        raise KeyError(key)
    raise KeyError(key)


def getitem_name_nosort(self, key):
    if isinstance(key, str):
        for vm in self._dict.values():
            if vm.name == key:
                return vm
        raise KeyError(key)
    return STOCK["__getitem__"](self, key)


def contains_nosort(self, key):
    return any((key in (vm, vm.qid, vm.name, vm.uuid)) for vm in self._dict.values())


def vms_key(self):
    return iter(
        sorted(
            self._dict.values(),
            key=lambda vm: (not isinstance(vm, qubes.vm.adminvm.AdminVM), vm.name),
        )
    )


VARIANTS = {
    "stock": {},
    "name": {"__getitem__": getitem_name_nosort, "__contains__": contains_nosort},
    "nosort": {"__getitem__": getitem_nosort, "__contains__": contains_nosort},
    "key": {"vms": vms_key, "__iter__": vms_key, "values": vms_key},
    "both": {
        "__getitem__": getitem_nosort,
        "__contains__": contains_nosort,
        "vms": vms_key,
        "__iter__": vms_key,
        "values": vms_key,
    },
}


def install(variant):
    for name, fn in STOCK.items():
        setattr(qubes.app.VMCollection, name, fn)
    for name, fn in VARIANTS[variant].items():
        setattr(qubes.app.VMCollection, name, fn)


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
    tmp = tempfile.mkdtemp(prefix="proto-")
    store = os.path.join(tmp, "qubes.xml")
    shutil.copy(args.store, store)
    order = None
    for variant in ("stock", "name", "nosort", "key", "both", "stock", "name"):
        install(variant)
        qubes.Qubes(store).close()
        samples = []
        for _ in range(args.runs):
            t0 = time.perf_counter()
            app = qubes.Qubes(store)
            samples.append((time.perf_counter() - t0) * 1000)
            app.close()
        app = qubes.Qubes(store)
        names = [vm.name for vm in app.domains]
        if order is None:
            order = names
        last = sorted(names)[-1]
        print(
            "{:7} {} qubes: load ms median {:.1f} (min {:.1f}, max {:.1f}); "
            "list(app.domains) {} us; app.domains[last] {} us; last in app.domains {} us; "
            "same order as stock: {}".format(
                variant,
                len(names),
                statistics.median(samples),
                min(samples),
                max(samples),
                per_call_us(lambda: list(app.domains)),
                per_call_us(lambda: app.domains[last]),
                per_call_us(lambda: last in app.domains),
                names == order,
            ),
            flush=True,
        )
        app.close()
    shutil.rmtree(tmp)


if __name__ == "__main__":
    main()
