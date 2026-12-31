#!/usr/bin/env python3
"""Checks for qubes-core-admin-addon-bridge-device.

usage: harness.py REPO_DIR [GROUP]

Prints "PASS <case>" or "FAIL <case>" for every case of the group (all
groups without GROUP). Groups: names, ask, required, options, lists,
interface.

The extension runs against the real qubes.device_protocol and
qubes.devices of qubes-core-admin (QUBES_CORE_ADMIN_DIR, a directory with
the qubes package), with mock domains, QubesDB and libvirt. qubesdb and
qrexec are stubs: the extension does not use them directly.
"""
import asyncio
import os
import pathlib
import sys
import types

REPO = pathlib.Path(sys.argv[1]).resolve()
GROUPS = sys.argv[2:] or ["names", "ask", "required", "options", "lists", "interface"]
CORE_ADMIN = os.environ.get("QUBES_CORE_ADMIN_DIR") or str(REPO.parent / "_deps" / "qubes-core-admin")
RESULTS = []

sys.path.insert(0, str(REPO))
sys.path.insert(0, CORE_ADMIN)
for name in ("qubesdb", "qrexec", "qrexec.server"):
    sys.modules.setdefault(name, types.ModuleType(name))
sys.modules["qrexec.server"].call_socket_service = None

import jinja2  # noqa: E402
import qubes.device_protocol as dp  # noqa: E402
import qubes.devices as qdev  # noqa: E402
import qubes.exc  # noqa: E402
import qubes.ext.utils  # noqa: E402
import qubesbridgedevice as qbd  # noqa: E402


def case(name, ok):
    print(("PASS " if ok else "FAIL ") + name, flush=True)
    RESULTS.append(ok)


class MockQDB:
    def __init__(self, data=None):
        self.data = dict(data or {})

    def list(self, prefix):
        return [k for k in self.data if k.startswith(prefix)]

    def read(self, key):
        return self.data.get(key)

    def write(self, key, val):
        self.data[key] = val.encode() if isinstance(val, str) else val

    def rm(self, key):
        self.data.pop(key, None)


class MockLibvirt:
    def __init__(self):
        self.attached = []
        self.interfaces = []

    def XMLDesc(self):  # pylint: disable=invalid-name
        return "<domain><devices>" + "".join(self.interfaces) + "</devices></domain>"

    def attachDevice(self, xml):  # pylint: disable=invalid-name
        self.attached.append(xml)
        self.interfaces.append(xml)

    def detachDevice(self, xml):  # pylint: disable=invalid-name
        self.interfaces.remove(xml)


class MockLog:
    def __init__(self):
        self.messages = []

    def info(self, message):
        self.messages.append(("info", message))

    def warning(self, message):
        self.messages.append(("warning", message))

    def error(self, message):
        self.messages.append(("error", message))


class MockVM:
    def __init__(self, world, name, qid, qdb=None, running=True):
        self.app = world.app
        self.name = name
        self.qid = qid
        self.untrusted_qdb = MockQDB(qdb)
        self.libvirt_domain = MockLibvirt()
        self.log = MockLog()
        self.running = running
        self.started = False
        self.events_enabled = True
        # DeviceManager finds the class of the collection by entry point
        collection = object.__new__(qdev.DeviceCollection)
        collection._vm = self
        collection._bus = "bridge"
        collection._set = qdev.AssignedCollection()
        collection.devclass = qbd.BridgeDevice
        self.devices = {"bridge": collection}
        self.world = world
        self.app.domains[name] = self

    def __str__(self):
        return self.name

    def is_running(self):
        return self.running

    def is_halted(self):
        return not self.running

    async def start(self, **kwargs):
        self.started = True
        self.running = True

    def fire_event(self, event, **kwargs):
        if event == "device-get:bridge":
            return list(self.world.ext.on_device_get_bridge(self, event, **kwargs))
        if event == "device-list-attached:bridge":
            return list(self.world.ext.on_device_list_attached(self, event, **kwargs))
        return []

    async def fire_event_async(self, event, **kwargs):
        return []


class World:
    """dom0, two backend qubes and three frontend qubes with a bridge each."""

    def __init__(self):
        self.ext = qbd.BridgeDeviceExtension()
        self.app = types.SimpleNamespace(
            domains={},
            env=jinja2.Environment(autoescape=True),
            vmm=types.SimpleNamespace(offline_mode=False),
        )
        desc = {"/qubes-bridge-devices/br0/desc": b"br0 (bridge_ports: )"}
        self.dom0 = MockVM(self, "dom0", 0)
        self.backend = MockVM(self, "sys-bridge", 2, desc, running=False)
        self.backend2 = MockVM(self, "sys-bridge2", 3, dict(desc))
        self.front = MockVM(self, "work", 4)
        self.front2 = MockVM(self, "work2", 5)
        self.front3 = MockVM(self, "work3", 6)

    def assign(self, front, backend, port_id="br0", mode="auto-attach", options=None, force=False):
        """Assign a bridge. force skips the check of the mode, for a mode that
        the extension does not accept yet."""
        assignment = dp.DeviceAssignment(
            dp.VirtualDevice(dp.Port(backend, port_id, "bridge")),
            frontend_domain=front,
            options=options,
            mode=mode,
        )
        if force:
            front.devices["bridge"]._set.add(assignment)
        else:
            asyncio.run(front.devices["bridge"].assign(assignment))
        return assignment


async def _no_sleep(_seconds):
    return None


# a wait of 120 seconds in the extension ends at once
qbd.asyncio = types.SimpleNamespace(sleep=_no_sleep)


def attempt(call):
    """The result of call(), or the exception it raised."""
    try:
        return call()
    except Exception as exc:  # pylint: disable=broad-exception-caught
        return exc


def start(world, vm):
    """What qubesd does at the start of a qube: pre-start, spawn, start."""
    async def run():
        await world.ext.on_domain_pre_start(vm, "domain-pre-start", start_guid=True)
        world.ext.on_domain_spawn(vm, "domain-spawn", start_guid=True)
        await world.ext.on_domain_start(vm, "domain-start")
    return asyncio.run(run())


# ------------------------------------------------------------------ names

def group_names():
    w = World()
    case("device_get: a name outside name_re is not looked up",
         w.ext.device_get(w.backend2, "Br0") is None and w.ext.device_get(w.backend2, "../x") is None)
    case("device_get: a published bridge is found", isinstance(w.ext.device_get(w.backend2, "br0"), qbd.BridgeDevice))

    # a bridge of dom0 that dom0 does not publish
    w.assign(w.front2, w.dom0, "virbr0")
    w.ext.on_domain_spawn(w.front2, "domain-spawn", start_guid=True)
    case("spawn: an assigned bridge that dom0 does not publish is not attached", w.front2.libvirt_domain.attached == [])

    unknown = w.dom0.devices["bridge"]["virbr0"]
    result = attempt(lambda: w.ext.on_device_pre_attach_bridge(w.front2, "device-pre-attach:bridge", unknown, {}))
    case("device-pre-attach: an UnknownDevice is refused", isinstance(result, qubes.exc.UnrecognizedDevice))

    w.assign(w.front, w.backend2, "br0")
    w.ext.on_domain_spawn(w.front, "domain-spawn", start_guid=True)
    case("spawn: a published bridge is attached once", len(w.front.libvirt_domain.attached) == 1
         and 'bridge="br0"' in w.front.libvirt_domain.attached[0])


# -------------------------------------------------------------------- ask

def group_ask():
    answers = []

    async def confirm(device, frontends):
        answers.append((device.port_id, [f.name for f in frontends]))
        return answers_to_give[0]

    qubes.ext.utils.confirm_device_attachment = confirm

    for mode, expected_at_spawn in (("ask-to-attach", 0), ("auto-attach", 1)):
        w = World()
        answers_to_give = ["work"]
        w.assign(w.front, w.backend2, "br0", mode)
        w.ext.on_domain_spawn(w.front, "domain-spawn", start_guid=True)
        case(f"{mode}: {expected_at_spawn} bridge attached at spawn", len(w.front.libvirt_domain.attached) == expected_at_spawn)

    w = World()
    answers_to_give = ["work"]
    w.assign(w.front, w.backend2, "br0", "ask-to-attach")
    result = attempt(lambda: start(w, w.front))
    case("ask-to-attach: the user is asked once and the bridge is attached after confirming",
         answers == [("br0", ["work"])] and len(w.front.libvirt_domain.attached) == 1 and not isinstance(result, Exception))

    w = World()
    answers.clear()
    answers_to_give = [""]
    w.assign(w.front, w.backend2, "br0", "ask-to-attach")
    attempt(lambda: start(w, w.front))
    case("ask-to-attach: the bridge is not attached when the user refuses",
         len(answers) == 1 and w.front.libvirt_domain.attached == [])

    w = World()
    answers.clear()
    answers_to_give = ["work"]
    w.assign(w.front, w.backend2, "br0", "auto-attach")
    attempt(lambda: start(w, w.front))
    case("auto-attach: the user is not asked and the bridge is attached once",
         answers == [] and len(w.front.libvirt_domain.attached) == 1)

    w = World()
    answers.clear()
    answers_to_give = ["work"]
    w.assign(w.front2, w.dom0, "virbr0", "ask-to-attach")
    attempt(lambda: start(w, w.front2))
    case("ask-to-attach: the user is not asked about a bridge that is not published", answers == [] and w.front2.libvirt_domain.attached == [])


# --------------------------------------------------------------- required

def group_required():
    w = World()
    result = attempt(lambda: w.assign(w.front, w.backend2, "br0", "required"))
    case("assign: the required mode is accepted for a bridge", not isinstance(result, Exception))

    w = World()
    w.backend.untrusted_qdb.data.clear()
    w.assign(w.front, w.backend, "br0", "required", force=True)
    result = attempt(lambda: asyncio.run(w.ext.on_domain_pre_start(w.front, "domain-pre-start", start_guid=True)))
    case("required: a bridge that never appears stops the start", isinstance(result, qubes.exc.QubesVMError))
    case("required: its backend qube was started", w.backend.started)

    w = World()
    w.assign(w.front, w.dom0, "virbr0", "required", force=True)
    result = attempt(lambda: asyncio.run(w.ext.on_domain_pre_start(w.front, "domain-pre-start", start_guid=True)))
    case("required: a bridge that dom0 does not publish stops the start", isinstance(result, qubes.exc.QubesVMError))

    w = World()
    w.assign(w.front, w.backend2, "br0", "required", force=True)
    del w.app.domains["sys-bridge2"]
    result = attempt(lambda: asyncio.run(w.ext.on_domain_pre_start(w.front, "domain-pre-start", start_guid=True)))
    case("required: a backend qube that does not exist stops the start", isinstance(result, qubes.exc.QubesVMError))

    w = World()
    w.assign(w.front, w.backend2, "br0", "required", force=True)
    result = attempt(lambda: asyncio.run(w.ext.on_domain_pre_start(w.front, "domain-pre-start", start_guid=True)))
    case("required: a published bridge lets the qube start", not isinstance(result, Exception))

    w = World()
    w.backend.untrusted_qdb.data.clear()
    w.assign(w.front, w.backend, "br0", "auto-attach")
    result = attempt(lambda: asyncio.run(w.ext.on_domain_pre_start(w.front, "domain-pre-start", start_guid=True)))
    case("auto-attach: a bridge that never appears is logged and the qube starts",
         not isinstance(result, Exception) and any(level == "error" for level, _ in w.front.log.messages))


# ---------------------------------------------------------------- options

def pre_attach(w, options):
    device = w.ext.device_get(w.backend2, "br0")
    return attempt(lambda: w.ext.on_device_pre_attach_bridge(w.front, "device-pre-attach:bridge", device, options))


def group_options():
    case("check_ip: an IPv4 address is accepted", qbd.check_ip("10.0.0.2") is True)
    case("check_ip: an IPv6 address is refused", qbd.check_ip("2001:db8::1") is False)
    case("check_netmask: a netmask is accepted", getattr(qbd, "check_netmask", lambda v: None)("255.255.255.0") is True)
    case("check_netmask: an address that is not a netmask is refused",
         getattr(qbd, "check_netmask", lambda v: None)("1.2.3.4") is False)
    case("check_netmask: a prefix length and a host mask are refused",
         getattr(qbd, "check_netmask", lambda v: None)("24") is False
         and getattr(qbd, "check_netmask", lambda v: None)("0.0.0.255") is False)
    case("check_mac: a MAC address with colons is accepted", qbd.check_mac("00:16:3e:01:02:03") is True)
    case("check_mac: hyphens, mixed separators and a trailing newline are refused",
         not any(qbd.check_mac(m) for m in ("00-16-3e-01-02-03", "aa-bb:cc-dd:ee-ff", "00:16:3e:01:02:03\n")))

    bad = {
        "an IPv6 address and netmask": {"mac": "00:16:3e:aa:bb:cc", "ip": "2001:db8::1", "netmask": "2001:db8::2"},
        "a netmask without an address": {"mac": "00:16:3e:aa:bb:cc", "netmask": "255.255.255.0"},
        "an address without a netmask": {"mac": "00:16:3e:aa:bb:cc", "ip": "10.0.0.2"},
        "a gateway without an address": {"mac": "00:16:3e:aa:bb:cc", "gateway": "10.0.0.1"},
    }
    for label, options in bad.items():
        w = World()
        result = pre_attach(w, dict(options))
        case(f"device-pre-attach: {label} is refused with QubesValueError, writing nothing",
             isinstance(result, qubes.exc.QubesValueError) and w.front.untrusted_qdb.data == {})

    w = World()
    options = {"mac": "00:16:3e:aa:bb:cc", "ip": "10.0.0.2", "netmask": "255.255.255.0", "gateway": "10.0.0.1"}
    result = pre_attach(w, options)
    case("device-pre-attach: a full set of options is written to QubesDB",
         not isinstance(result, Exception)
         and w.front.untrusted_qdb.data.get("/net-config/00:16:3e:aa:bb:cc/netmask") == b"255.255.255.0"
         and w.front.untrusted_qdb.data.get("/net-config/00:16:3e:aa:bb:cc/gateway") == b"10.0.0.1")
    w = World()
    result = pre_attach(w, {})
    case("device-pre-attach: no options gets a generated MAC and writes nothing",
         not isinstance(result, Exception) and w.front.untrusted_qdb.data == {})


# ------------------------------------------------------------------ lists

def group_lists():
    w = World()
    device = w.dom0.devices["bridge"]["virbr0"]
    xml = w.ext.generate_bridge_xml(w.front2, device, {"mac": "00:16:3e:01:02:03"})
    w.front2.libvirt_domain.interfaces.append(xml)
    listed = list(w.ext.on_device_list_attached(w.front2, "device-list-attached:bridge"))
    case("list-attached: a bridge of dom0 (no backenddomain element) is listed with its backend",
         len(listed) == 1 and listed[0][0].backend_domain is w.dom0 and listed[0][0].port_id == "virbr0")

    device = w.ext.device_get(w.backend2, "br0")
    xml = w.ext.generate_bridge_xml(w.front, device, {"mac": "00:16:3e:01:02:04"})
    w.front.libvirt_domain.interfaces.append(xml)
    listed = list(w.ext.on_device_list_attached(w.front, "device-list-attached:bridge"))
    case("list-attached: a bridge of another backend qube is listed with its backend",
         len(listed) == 1 and listed[0][0].backend_domain is w.backend2)

    # two assignments with the same port name on different backends
    w = World()
    w.assign(w.front3, w.backend, "br0", "auto-attach", {"ip": "10.0.1.2", "netmask": "255.255.255.0"})
    w.assign(w.front3, w.backend2, "br0", "auto-attach", {"ip": "10.0.2.2", "netmask": "255.255.255.0"})
    for backend, mac in ((w.backend, "00:16:3e:00:00:01"), (w.backend2, "00:16:3e:00:00:02")):
        w.backend.running = True
        device = w.ext.device_get(backend, "br0")
        w.front3.libvirt_domain.interfaces.append(w.ext.generate_bridge_xml(w.front3, device, {"mac": mac}))
    w.ext.on_qdb_create(w.front3, "domain-qdb-create")
    written = w.front3.untrusted_qdb.data
    case("domain-qdb-create: both bridges named br0 get their addresses",
         written.get("/net-config/00:16:3e:00:00:01/ip") == b"10.0.1.2"
         and written.get("/net-config/00:16:3e:00:00:02/ip") == b"10.0.2.2")


# -------------------------------------------------------------- interface

def group_interface():
    w = World()
    bridge = qbd.BridgeDevice(dp.Port(w.backend2, "br0", "bridge")).interfaces[0]
    block = dp.DeviceInterface("******", "block")
    case("interfaces: a bridge does not have the interface of a block device", bridge != block)
    parsed = dp.DeviceInterface.from_str_bulk(repr(bridge))[0]
    case("interfaces: the encoding of a bridge is not read back as a block device", parsed.devclass != "block")
    denied_block = dp.DeviceInterface("******", "block")
    case("interfaces: denying block devices does not match a bridge", not denied_block.matches(bridge))


for group in GROUPS:
    globals()["group_" + group]()
sys.exit(0 if all(RESULTS) else 1)
