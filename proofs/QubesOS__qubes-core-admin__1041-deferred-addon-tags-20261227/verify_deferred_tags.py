# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
# Keep the offline state machine in one file for both source pairs.
# ─── How to run ───
# From the prepared root with its core test venv (no PYTHONPATH needed):
# ../rev-core-admin-1011-20261226/venv/bin/python -B proof/verify_deferred_tags.py before
# ../rev-core-admin-1011-20261226/venv/bin/python -B proof/verify_deferred_tags.py after
# before --strict: fixed expectations on stock. after: working add-ons, with
# independent --stock-whonix and --stock-kicksecure negative controls.
"""Check deferred tag changes in-process; no qubesd, VM boot or persistence."""

from __future__ import annotations

import asyncio
import os
import shlex
import sys
import traceback
from collections.abc import Callable, Iterator
from contextlib import contextmanager
from importlib import import_module
from itertools import permutations
from pathlib import Path
from typing import Final, Literal, NamedTuple
from unittest.mock import Mock, patch

ROOT: Final = Path(__file__).resolve().parents[1]
CORE: Final = ROOT / "core-main"
DEPS: Final = ROOT.parent / "rev-core-admin-1011-20261226"
ARGS: Final = sys.argv[1:]
BASELINE: Final = ARGS == ["before"]
STOCK: Final = BASELINE or ARGS == ["before", "--strict"]
FLAGS: Final = {"--stock-whonix", "--stock-kicksecure"}
if not STOCK and (ARGS[:1] != ["after"] or set(ARGS[1:]) - FLAGS):
    sys.exit("before [--strict] | after [--stock-whonix] [--stock-kicksecure]")
if not __debug__:
    sys.exit("Run without -O: fixture and handler checks require assertions")

print("command:", shlex.join(sys.orig_argv))
os.environ["QUBES_TEST"] = "1"
SOURCES: Final = {
    "qubes": CORE,
    "libvirt": CORE / "test-packages",
    "qrexec": DEPS / "qubes-core-qrexec",
}
for addon in ("whonix", "kicksecure"):
    parent = ROOT / "stock" if STOCK or f"--stock-{addon}" in ARGS else ROOT
    SOURCES["qubes" + addon] = parent / ("addon-" + addon)
excluded = ("test-packages", str(DEPS / "repo"))
sys.path[:] = [p for p in sys.path if not any(x in p for x in excluded)]
sys.path[:0] = map(str, SOURCES.values())

from qubes.exc import QubesException
from qubes.firewall import Firewall
from qubes.tests.vm.appvm import TestPool
from qubes.tests.vm.dispvm import TestApp
from qubes.vm.adminvm import AdminVM
from qubes.vm.appvm import AppVM
from qubes.vm.dispvm import DispVM
from qubes.vm.templatevm import TemplateVM
from qubeskicksecure import QubesKicksecureExtension
from qubeswhonix import QubesWhonixExtension

PARTS: Final = ("vm.appvm", "vm.dispvm", "events", "features")
for module in (*SOURCES, *("qubes." + part for part in PARTS)):
    directory = SOURCES[module.partition(".")[0]]
    origin = Path(import_module(module).__file__).resolve()
    print(f"import {module}: {origin}")
    assert origin.is_relative_to(directory), (module, origin, directory)

WHONIX: Final = QubesWhonixExtension()
KICK: Final = QubesKicksecureExtension()
F, W, K = "fedora", "whonix-ws", "kicksecure"
USER: Final = "user-keep"
DELAY: Final = "gui-events-max-delay"
TAGS: Final = {
    F: frozenset({USER}),
    W: frozenset({USER, "anon-vm", "sdwdate-gui-client"}),
    K: frozenset({USER, "sdwdate-gui-client"}),
}
ORDERS: Final = ("WKC", "KWC", "CWK", "CKW")
ADD: Final = "domain-tag-add:"
DROP: Final = "domain-tag-delete:"
WRITE: Final = "domain-feature-set:"
DELETE: Final = "domain-feature-delete:"
type VM = AppVM | DispVM
type Handlers = list[Callable[..., None]]
type Templates = dict[str, TemplateVM | AppVM]


class Case(NamedTuple):
    route: tuple[str, ...]
    power: Literal["Running", "Paused", "Halted"] = "Running"
    disp: bool = False
    reload: Literal["Running", "Halted"] | None = None
    delay: str | None = None


TRANSITIONS: Final = ((F, W), (W, F), (K, W), (F, K), (K, F))
CASES: Final = (
    *(Case(pair) for pair in TRANSITIONS),
    *(Case((a, b, a)) for a, b in ((W, F), (F, W), (K, F))),
    Case((F, W, K)),
    *(Case((F, b), disp=True) for b in (W, K)),
    Case((F, W), power="Paused"),
    Case((F, W), delay="37"),
    *(Case((a, F), reload="Running") for a in (W, K)),
    Case((F, K), reload="Halted"),
    *(Case(pair, power="Halted") for pair in permutations((F, W, K), 2)),
)


@contextmanager
def fixture(case: Case) -> Iterator[tuple[VM, Templates]]:
    """Use core's DispVM test pools and clone firewall defaults in memory."""
    app = TestApp()
    new = app.add_new_vm
    app.save = Mock()
    app.vmm.offline_mode = True
    app.default_dispvm = None
    for pool in ("default", "linux-kernel"):
        app.pools[pool] = TestPool(name=pool)
    try:
        new(AdminVM)
        templates: Templates = {}
        for name in dict.fromkeys(case.route):
            tpl = new(TemplateVM, name=name, label="red")
            if name != F:
                tpl.features[name] = True
            if case.disp:
                tpl = new(AppVM, template=tpl, label="red", name=name + "-dvm")
                tpl.template_for_dispvms = True
                tpl.fire_event("domain-load")
            templates[name] = tpl
        start = templates[case.route[0]]
        if case.disp:
            with patch.object(Firewall, "load", Firewall.load_defaults):
                vm = new(DispVM, template=start, name="named-disp", dispid=42)
            assert vm.auto_cleanup is False and vm.name == "named-disp"
        else:
            vm = new(AppVM, template=start, name="subject", label="red")
        vm.tags.add(USER)
        if case.delay is not None:
            vm.features[DELAY] = case.delay
        yield vm, templates
    finally:
        for qube in app.domains:
            qube.close()
        app.close()
        app.domains.clear()
        app.pools.clear()


class Trace:
    """Separate a VM's post-write events on either side of each reset."""

    def __init__(self, vm: VM, order: str) -> None:
        self.vm = vm
        self.lookup = vm._get_event_funcs
        self.order = order
        self.roles = {
            WHONIX.on_property_set_template: "W",
            KICK.on_property_set_template: "K",
            type(vm).on_property_set_template: "C",
        }
        self.orders: list[str] = []
        self.writes: list[list[str]] = [[]]

    def handlers(
        self, event: str, pre_event: bool = False
    ) -> tuple[Handlers, Handlers]:
        sync, asynchronous = self.lookup(event, pre_event=pre_event)
        if event == "property-set:template":
            slots = [i for i, fn in enumerate(sync) if fn in self.roles]
            selected = {self.roles[sync[i]]: sync[i] for i in slots}
            assert len(slots) == len(selected) == 3, (sync, self.roles)
            sync = sync.copy()
            for slot, role in zip(slots, self.order, strict=True):
                sync[slot] = selected[role]
            self.orders.append("".join(self.roles[sync[i]] for i in slots))
        if event == "property-reset:active_template":
            vm = self.vm
            power = vm.get_power_state()
            print(f"  {event} power={power} template={vm.template}")
            assert vm.property_is_default("active_template")
            assert vm.active_template is vm.template
            for fn, role in self.roles.items():
                if role != "C":
                    assert sync.count(fn) == 1, fn
            self.writes.append([])
        if event in ("property-set:template", "property-reset:active_template"):
            names = " > ".join(f.__qualname__ for f in sync)
            print(f"  {event} handlers: {names}")
        if event.startswith((ADD, DROP, WRITE, DELETE)):
            self.writes[-1].append(event)
        return sync, asynchronous


def changes(old: frozenset[str], new: frozenset[str]) -> list[str]:
    return [ADD + t for t in new - old] + [DROP + t for t in old - new]


async def exercise(case: Case, order: str) -> tuple[int, int]:
    """Compare each step against the route, never the last observed state."""
    early = BASELINE and order.endswith("C")
    halted = case.power == "Halted"
    first = target = active = case.route[0]
    previous, delay = TAGS[F], case.delay
    stages = failures = 0
    with (
        fixture(case) as (vm, templates),
        patch.object(vm, "get_power_state", return_value=case.power) as power,
    ):
        trace = Trace(vm, order)

        def check(
            stage: str, visible: str, at_reset: frozenset[str] | None = None
        ) -> None:
            nonlocal previous, delay, stages, failures
            tags = TAGS[visible]
            if halted and first == W and target == K:
                tags |= {"anon-vm"}
                print("  Pre-existing limitation: WS -> K retains anon-vm")
            groups = []
            if at_reset is not None:
                groups.append(changes(previous, at_reset))
                previous = at_reset
            groups.append(changes(previous, tags))
            if visible == W and delay is None:
                delay = "100"
                groups[-1].append(WRITE + DELAY)
            override = not vm.property_is_default("active_template")
            fields = {
                "template": (vm.template.name, templates[target].name),
                "active": (vm.active_template.name, templates[active].name),
                "override": (override, target != active),
                "tags": (sorted(vm.tags), sorted(tags)),
                "delay": (vm.features.get(DELAY), delay),
                "resets": (len(trace.writes) - 1, len(groups) - 1),
                "writes": (
                    list(map(sorted, trace.writes)),
                    list(map(sorted, groups)),
                ),
                "orders": (trace.orders, [order] if stage == "set" else []),
            }
            state = " ".join(f"{k}={v!r}" for k, (v, _) in fields.items())
            print(f"  {stage} {vm.get_power_state()} {state}")
            stages += 1
            for key, (got, expected) in fields.items():
                if got != expected:
                    failures += 1
                    print(f"  FAIL expected {key}={expected!r}")
            previous = tags
            trace.writes, trace.orders = [[]], []

        with patch.object(vm, "_get_event_funcs", trace.handlers):
            vm.fire_event("domain-load")
            check("initial-load", first)
            for step, target in enumerate(case.route[1:]):
                vm.template = templates[target]
                if halted:
                    active = target
                # Only the first assignment can expose a pending template.
                visible = target if early and step == 0 else active
                check("set", visible, TAGS[first] if target == first else None)
            if not halted:
                if case.reload == "Running":
                    for tag in TAGS[first] - {USER}:
                        vm.tags.discard(tag)
                    check("deliberately-missing", F)
                    vm.fire_event("domain-load")
                    check("running-load", first)
                power.return_value = "Halted"
                if case.reload == "Halted":
                    vm.fire_event("domain-load")
                    active = target
                    check("halted-load", target, TAGS[first])
                split = previous if active != target else None
                await vm.fire_event_async("domain-shutdown")
                active = target
                check("shutdown", target, split)
    return stages, failures


async def main() -> int:
    print("C=core AppVM/DispVM, W=Whonix, K=Kicksecure; left to right")
    print("writes: groups split at property-reset:active_template")
    print("expectations:", "stock reproduction" if BASELINE else "fixed")
    total = failed = 0
    for order in ORDERS:
        bad = stages = 0
        for case in CASES:
            total += 1
            print(f"case {total} order={order} {case}")
            try:
                async with asyncio.timeout(10):
                    count, mismatches = await exercise(case, order)
            except (
                AssertionError,
                AttributeError,
                LookupError,
                OSError,
                QubesException,
                RuntimeError,
                TypeError,
                ValueError,
            ):
                traceback.print_exc()
                print("  FAIL case aborted")
                bad += 1
            else:
                stages += count
                bad += int(mismatches != 0)
        print(f"order={order} cases={len(CASES)} stages={stages} failed={bad}")
        failed += bad
    print(f"cases={total} passed={total - failed} failed={failed}")
    return int(failed != 0)


if __name__ == "__main__":
    sys.exit(asyncio.run(main()))
