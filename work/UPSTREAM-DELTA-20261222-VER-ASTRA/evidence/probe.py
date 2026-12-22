import sys
from types import SimpleNamespace as NS
from unittest.mock import Mock, patch

import libvirt
import qubes.exc
import qubes.app as qa
import qubes.api.admin as api
from qubes.vm.adminvm import AdminVM
from qubes.vm.qubesvm import QubesVM
from qubesadmin.vm import QubesVM as Client
from qubesadmin.tools.qvm_ls import Column

new = sys.argv[1] == "new"
clock = Mock()
rows = []
xs = {}
app = qa.Qubes(load=False, offline_mode=True)
offline = app.vmm
dom0 = AdminVM(app, xml=None)
vmm = Mock(is_xen=True, offline_mode=False)
vmm.xc.domain_getinfo.side_effect = lambda start, count: [
    row for row in rows if row["domid"] >= start
][:count]
vmm.xs.read.side_effect = lambda _, path: xs.get(path)


def domain(xid: int, ns: int) -> Mock:
    dom = Mock()
    dom.ID.return_value = xid
    dom.isActive.return_value = True
    dom.memoryStats.return_value = {"actual": 524288}
    dom.info.return_value = [1, 1048576, 524288, 2, ns]
    return dom


def reset() -> None:
    guest.xid = 7
    guest._is_running = None
    app.host = qa.QubesHost(app)
    app.vmm = vmm
    rows.clear()
    xs.clear()
    xs["/local/domain/0/memory/static-max"] = b"1048576"
    clock.now = 100
    clock.monotonic.side_effect = clock.time.side_effect = lambda: clock.now


def add(dom: Mock, name: bytes) -> None:
    xid = dom.ID()
    rows.append(dict(domid=xid, maxmem_kb=1048576, mem_kb=524288,
                     online_vcpus=2, cpu_time=dom.info()[4], hvm=0))
    xs[f"/local/domain/{xid}/name"] = name


class Guest:
    get_mem = QubesVM.get_mem
    get_cputime = QubesVM.get_cputime
    get_mem_static_max = QubesVM.get_mem_static_max
    is_running = QubesVM.is_running
    name = "blue"
    maxmem = 1024
    xid = 7
    libvirt_domain = domain(7, 2_345_678_901)
    _is_running = None

    def get_power_state(self) -> str:
        return "Running" if self.is_running() else "Halted"


guest = Guest()
guest.app = app
d0 = domain(0, 9_000_000_000)
vmm.libvirt_conn.lookupByID.return_value = d0


class Request:
    _send_stats_single = api.QubesAdminAPI._send_stats_single
    vm_stats = api.QubesAdminAPI.vm_stats
    vm_current_state = api.QubesAdminAPI.vm_current_state

    def __init__(self, target: Guest | AdminVM):
        self.app = app
        self.dest = target
        self.send_event = Mock()
        self.fire_event_for_permission = Mock(return_value=[])


class Reader:
    _method_dest = "blue"
    _power_state_cache = None
    app = NS(cache_enabled=False)
    _get_current_state = Client._get_current_state
    get_power_state = Client.get_power_state
    get_mem = Client.get_mem
    is_running = Client.is_running

    def __init__(self, response: str):
        self.qubesd_call = Mock(return_value=response.encode())


def state(target: Guest | AdminVM) -> str:
    return api.asyncio.run(Request(target).vm_current_state())


def observe(target: Guest | AdminVM) -> list:
    result = []
    for fn in (target.get_mem, target.get_cputime, lambda: state(target)):
        try:
            result.append(fn())
        except (AttributeError, KeyError, qubes.exc.QubesException, libvirt.libvirtError) as exc:
            result.append(repr(exc))
    return result


def units() -> None:
    reset()
    add(d0, b"Domain-0")
    add(guest.libvirt_domain, b"blue")
    for target, ns, ms in ((guest, 2345678901, 2345), (dom0, 9000000000, 9000)):
        value = target.get_cputime()
        wire = state(target)
        assert value == (ms if new else ns)
        assert f"cputime={value} " in wire
        print("R1", target.name, value, wire)
    req = Request(dom0)
    if new:
        req._send_stats_single(None, [])
    else:
        req._send_stats_single(None, None, None, [])
    times = [event.kwargs["cpu_time"] for event in req.send_event.call_args_list]
    print("R1 Stats ms", times)
    assert times == [9000, 2345]


def missing() -> None:
    reset()
    add(guest.libvirt_domain, b"blue")
    result = observe(dom0)
    print("R2 absent", result)
    assert result[:2] == (["KeyError(0)"] * 2 if new else [524288, 9000000000])
    reset()
    app.vmm = offline
    offline_vm = AdminVM(app, xml=None)
    result = observe(offline_vm)
    print("R2 offline", result)
    assert result[0] == 4242
    assert result[1].startswith("QubesException" if new else "AttributeError")
    reset()
    add(guest.libvirt_domain, b"blue")
    with patch.object(vmm.libvirt_conn, "lookupByID", return_value=None):
        other = AdminVM.__new__(AdminVM)
        other.app = app
        other._libvirt_domain = None
        result = observe(other)
        print("R2 no handle", result[:2])
        assert result[0] == 0
        assert result[1].startswith("KeyError" if new else "AttributeError")
    reset()
    if new:
        try:
            dom0.get_mem()
        except KeyError as exc:
            assert exc.args == (0,)
        else:
            raise AssertionError("empty sample unexpectedly returned dom0")
        clock.now += 0.01
        try:
            dom0.get_cputime()
        except KeyError as exc:
            assert exc.args == (0,)
            print("R2 empty, distinct ticks: KeyError(0) for both")
        else:
            raise AssertionError("empty sample unexpectedly returned CPU time")
    reset()
    d0.XMLDesc.return_value = "<domain><currentMemory>1048576</currentMemory></domain>"
    with patch.object(vmm, "is_xen", False), patch.object(d0, "info", side_effect=libvirt.libvirtError("unavailable")):
        vmm.libvirt_conn.listAllDomains.return_value = [d0]
        result = observe(dom0)
        print("R2 libvirt info error", result[:2])
        assert result[1] == ("libvirtError('unavailable')" if new else 0)


def unnamed() -> None:
    reset()
    add(guest.libvirt_domain, b"blue")
    del xs["/local/domain/7/name"]
    previous = app.host.get_vm_stats()
    print("R3 first", previous[1][7])
    xs["/local/domain/7/name"] = b"blue"
    assert app.get_name_from_domid(7) == "blue"
    for tick in (103, 106, 109):
        clock.now = tick
        previous = app.host.get_vm_stats() if new else app.host.get_vm_stats(*previous)
        assert previous[0] == tick and previous[1][7] == {"name": None}
        print("R3 refresh", tick, previous[1][7])
    result = observe(guest)
    print("R3 getters and state", result)
    mem, cpu = "KeyError('memory_assigned_usable')", "KeyError('cpu_time')"
    assert result == [mem, cpu, mem] if new else result[:2] == [524288, 2345678901]
    clock.now = 112
    rows.clear()
    add(d0, b"Domain-0")
    assert 7 not in app.host.get_vm_stats()[1]
    clock.now = 115
    add(guest.libvirt_domain, b"blue")
    print("R3 reappeared", state(guest))
    assert guest.get_mem() == 524288


def started() -> None:
    reset()
    assert app.stats_interval == 3
    add(d0, b"Domain-0")
    assert 7 not in app.host.get_vm_stats()[1]
    add(guest.libvirt_domain, b"blue")
    for tick in (100.001, 102.999, 103):
        clock.now = tick
        wire = state(guest)
        cell = Column.columns["MEMORY"].cell(Reader(wire))
        print("R4", tick, wire, "qvm-ls MEMORY", cell)
        assert cell == ("0" if new and tick < 103 else "512")
        assert guest.get_cputime() == ((0 if tick < 103 else 2345) if new else 2345678901)


def stream(interval: int, halted: bool, step: int) -> None:
    reset()
    add(d0, b"Domain-0")
    app.stats_interval = interval
    guest.xid = -1
    guest._is_running = False
    req = Request(guest if halted else dom0)
    waits = []

    async def advance(delay: float) -> None:
        waits.append(delay)
        if len(waits) == 3:
            raise api.asyncio.CancelledError
        clock.now += step
        if halted and len(waits) == 2:
            guest.xid = 7
            guest._is_running = True
            add(guest.libvirt_domain, b"blue")

    outcome = "cancelled"
    with patch.object(api.asyncio, "sleep", advance):
        try:
            api.asyncio.run(req.vm_stats())
        except (qubes.exc.QubesVMNotRunningError, ZeroDivisionError) as exc:
            outcome = type(exc).__name__
    events = [e.args[1] for e in req.send_event.call_args_list]
    print("R5", interval, "halted" if halted else "all", "step", step, waits, events, outcome)
    if halted:
        assert outcome == ("cancelled" if new else "QubesVMNotRunningError")
        assert events == ["connection-established"] + (["vm-stats"] if new else [])
    elif step:
        assert waits == [interval] * 3 and outcome == "cancelled"
    else:
        assert outcome == "ZeroDivisionError"


if __name__ == "__main__":
    print(qa.__file__, Column.cell.__code__.co_filename, sys.version)
    with patch.object(qa, "time", clock):
        units()
        missing()
        unnamed()
        started()
        stream(3, True, 3)
        for delay in (0, -1):
            stream(delay, False, 1)
            stream(delay, False, 0)
