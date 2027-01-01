"""Checks for the qubes-core-admin changes, run against a clone in CLONE.

Each test drives the real modules with the libvirt, QubesDB and storage
calls replaced by stand-ins, and states what must happen. Without the patches
the tests fail, with them they pass.
"""

import asyncio
import os
import sys
from unittest import mock

import pytest

CLONE = os.environ["CLONE"]
QREXEC = os.path.join(os.environ["REPOS_DIR"], "qubes-core-qrexec")
for entry in (QREXEC, os.path.join(CLONE, "test-packages"), CLONE):
    sys.path.insert(0, entry)

# pylint: disable=wrong-import-position
import libvirt
import qubes
import qubes.exc
import qubes.storage.lvm
import qubes.vm.appvm
import qubes.vm.dispvm
import qubes.vm.qubesvm
import qubesdb


def holder(cls):
    """An instance of cls with properties but without an application."""
    obj = object.__new__(cls)
    qubes.PropertyHolder.__init__(obj, None)
    obj.events_enabled = False
    return obj


class Domains(dict):
    """The part of the qube collection that the code under test uses."""

    @staticmethod
    def _key(key):
        return key if isinstance(key, str) else key.name

    def __getitem__(self, key):
        return super().__getitem__(self._key(key))

    def __contains__(self, key):
        return super().__contains__(self._key(key))

    def __delitem__(self, key):
        super().__delitem__(self._key(key))

    def __iter__(self):
        return iter(self.values())


def run(coro):
    return asyncio.run(asyncio.wait_for(coro, 5))


def lifecycle_waiters():
    return {
        e["event"]: None
        for e in qubes.vm.qubesvm.QubesVM.libvirt_event_dict.values()
    }


def test_suspend_of_a_qube_that_halts_returns(monkeypatch):
    """A guest that halts while suspending fails suspend() instead of
    leaving it waiting for an event that never comes."""
    # the libvirt module of the test hosts may not know this detail
    monkeypatch.setattr(
        libvirt, "VIR_DOMAIN_EVENT_STOPPED_REBOOT", 100, raising=False
    )

    async def scenario():
        vm = holder(qubes.vm.qubesvm.QubesVM)
        vm.name = "work"
        vm.log = mock.MagicMock()
        vm._lifecycle_waiter = lifecycle_waiters()
        vm._is_running = True
        vm._power_state = "Running"
        vm._start_time = 100
        vm._id = 7
        vm._stubdom_xid = -1
        vm._stubdom_uuid = ""
        vm._domain_stopped_event_received = False
        vm._domain_stopped_event_handled = False
        vm._domain_stopped_lock = asyncio.Lock()
        vm._start_requested = False
        vm.startup_task = None
        vm.startup_lock = asyncio.Lock()
        vm.allowed_reboots = 0
        vm.allowed_reboots_counter = 0
        vm.features = mock.MagicMock()
        vm.features.check_with_template.return_value = False
        vm.app = mock.MagicMock()
        vm.app.vmm.offline_mode = False
        vm.fire_event_async = mock.AsyncMock(return_value=[])
        vm.fire_event = mock.MagicMock(return_value=[])
        vm._libvirt_domain = mock.MagicMock()
        vm._libvirt_domain.pMSuspendForDuration.side_effect = (
            lambda *_: vm.on_libvirt_domain_stopped(
                detail=libvirt.VIR_DOMAIN_EVENT_STOPPED_SHUTDOWN
            )
        )
        with mock.patch.object(
            libvirt, "VIR_NODE_SUSPEND_TARGET_MEM", 0, create=True
        ):
            with pytest.raises(qubes.exc.QubesVMNotRunningError):
                await vm.suspend()

    run(scenario())


def make_disposable_template(app):
    dvm = holder(qubes.vm.appvm.AppVM)
    dvm.app = app
    dvm.name = "fedora-dvm"
    dvm.qid = 10
    dvm.log = mock.MagicMock()
    dvm.template_for_dispvms = True
    dvm.features = {"preload-dispvm": "disp1001", "preload-dispvm-max": "1"}
    dvm.volumes = {"private": mock.MagicMock(size=2048)}
    dvm.memory = 400
    dvm.property_dict = lambda: {"memory": dvm.memory}
    dvm.fire_event_async = mock.AsyncMock()
    app.domains[dvm.name] = dvm
    return dvm


def make_disposable(app, dvm, name="disp1001"):
    disp = holder(qubes.vm.dispvm.DispVM)
    disp.app = app
    disp.name = name
    disp.qid = 11
    disp.log = mock.MagicMock()
    disp.template = dvm
    disp.active_template = dvm
    disp.auto_cleanup = True
    disp.qrexec_timeout = 60
    disp.features = {"internal": "1", "preload-dispvm-completed": "1"}
    disp.preload_complete = asyncio.Event()
    disp.preload_requested_event = asyncio.Event()
    disp.volumes = {
        "private": mock.MagicMock(size=2048, is_outdated=lambda: False)
    }
    disp.memory = 400
    disp.property_dict = lambda: {"memory": disp.memory}
    disp.fire_event = mock.MagicMock()
    disp.cleanup = mock.AsyncMock()
    disp.remove_from_disk = mock.AsyncMock()
    app.domains[disp.name] = disp
    return disp


def test_refresh_of_outdated_preloads_keeps_a_requested_disposable():
    """A disposable on its way to a caller is not cleaned up."""

    async def scenario():
        app = mock.MagicMock()
        app.domains = Domains()
        dvm = make_disposable_template(app)
        disp = make_disposable(app, dvm)
        disp.preload_complete.set()
        disp.mark_preload_requested()
        dvm.memory = 800
        assert disp.is_preload_outdated() == {"properties": ["memory"]}

        dvm.refresh_outdated_preload(delay=0)

        disp.cleanup.assert_not_called()
        dvm.fire_event_async.assert_not_called()

    run(scenario())


def test_request_for_a_preload_that_failed_to_start_falls_back():
    """A caller that got a disposable which then fails to start gets a
    normal disposable at once, not after the preload timeout."""

    async def scenario():
        app = mock.MagicMock()
        app.domains = Domains()
        dvm = make_disposable_template(app)
        dvm.features = {}
        disp = make_disposable(app, dvm, "disp2002")
        disp.features = {"preload-dispvm-in-progress": "1"}
        disp._preload_requested = True
        disp.kill = mock.AsyncMock(
            side_effect=qubes.exc.QubesVMNotStartedError(disp)
        )
        disp._update_ephemeral_storage = mock.AsyncMock()

        requested = asyncio.create_task(disp.get_preload())
        await asyncio.sleep(0)
        with mock.patch.object(
            qubes.vm.qubesvm.QubesVM,
            "start",
            new=mock.AsyncMock(side_effect=qubes.exc.QubesException("boom")),
        ):
            with pytest.raises(qubes.exc.QubesException, match="boom"):
                await disp.start()

        assert disp not in app.domains
        assert await asyncio.wait_for(requested, 5) is False

    run(scenario())


def test_qube_waits_for_a_netvm_that_is_starting():
    """The second of two qubes started together waits for the netvm which
    the first one is starting, instead of using its unfinished QubesDB."""

    async def scenario():
        app = mock.MagicMock()
        app.vmm.offline_mode = False

        def make_vm(name, qid):
            vm = holder(qubes.vm.qubesvm.QubesVM)
            vm.app = app
            vm.name = name
            vm.qid = qid
            vm.log = mock.MagicMock()
            vm._is_running = False
            vm._power_state = "Halted"
            vm._libvirt_domain = mock.MagicMock()
            vm._libvirt_domain.ID.return_value = 20 + qid
            vm._qdb_connection = None
            vm._id = -1
            vm._stubdom_xid = -1
            vm._stubdom_uuid = ""
            vm._start_time = None
            vm._domain_stopped_event_received = True
            vm._domain_stopped_event_handled = True
            vm._domain_stopped_future = None
            vm._domain_stopped_lock = asyncio.Lock()
            vm._lifecycle_waiter = lifecycle_waiters()
            vm.startup_lock = asyncio.Lock()
            vm.startup_task = None
            vm._start_requested = False
            vm.allowed_reboots = 0
            vm.allowed_reboots_counter = 0
            vm.devices = {
                "pci": mock.MagicMock(get_assigned_devices=lambda **kw: [])
            }
            vm.virt_mode = "pvh"
            vm.features = mock.MagicMock()
            vm.features.get.return_value = False
            vm.features.check_with_template.return_value = False
            vm.storage = mock.MagicMock()
            vm.storage.verify = mock.AsyncMock()
            vm.storage.start = mock.AsyncMock()
            vm.storage.stop = mock.AsyncMock()
            vm.request_mem = mock.MagicMock(return_value=None)
            vm._update_libvirt_domain = mock.MagicMock()
            vm.create_xs_entries = mock.MagicMock()
            vm.create_qdb_entries = mock.MagicMock()
            vm.start_qdb_watch = mock.MagicMock()
            vm.start_qrexec_daemon = mock.AsyncMock()
            vm.fire_event = mock.MagicMock(return_value=[])
            vm.fire_event_async = mock.AsyncMock(return_value=[])
            vm._libvirt_domain.createWithFlags.side_effect = (
                lambda flags: vm.on_libvirt_domain_started(
                    detail=libvirt.VIR_DOMAIN_EVENT_STARTED_BOOTED
                )
            )
            vm._libvirt_domain.resume.side_effect = vm.on_libvirt_domain_resumed
            return vm

        netvm = make_vm("sys-firewall", 2)
        netvm.provides_network = True
        netvm_in_spawn = asyncio.Event()
        netvm_may_go_on = asyncio.Event()

        async def start_qubesdb():
            netvm_in_spawn.set()
            await netvm_may_go_on.wait()
            netvm._qdb_connection = mock.MagicMock()

        netvm.start_qubesdb = start_qubesdb

        loop = asyncio.get_running_loop()
        second_decided = asyncio.Event()
        qdb_ready_when_used = []

        def past_netvm(client):
            def request_mem(_mem):
                qdb_ready_when_used.append(netvm.untrusted_qdb is not None)
                if client.name == "work-2":
                    loop.call_soon_threadsafe(second_decided.set)
                raise RuntimeError("past the netvm")

            return request_mem

        clients = [make_vm("work-1", 10), make_vm("work-2", 11)]
        for client in clients:
            client.request_mem = past_netvm(client)
        app.domains = [netvm, *clients]

        second = None
        netvm_start = netvm.start

        async def start_netvm(*args, **kwargs):
            if asyncio.current_task() is second:
                second_decided.set()
            return await netvm_start(*args, **kwargs)

        netvm.start = start_netvm

        with mock.patch.object(
            qubesdb, "QubesDB", side_effect=qubesdb.Error("not ready")
        ), mock.patch.object(
            qubes.vm.qubesvm.QubesVM,
            "netvm",
            new=property(lambda self: None if self is netvm else netvm),
        ):
            first = asyncio.create_task(clients[0].start())
            await netvm_in_spawn.wait()
            assert netvm.is_running() is True
            second = asyncio.create_task(clients[1].start())
            # the second qube either waits for the netvm or goes on without it
            await second_decided.wait()
            netvm_may_go_on.set()
            results = await asyncio.gather(
                first, second, return_exceptions=True
            )

        assert all(
            qdb_ready_when_used
        ), "a qube used the netvm before it was up"
        for result in results:
            assert isinstance(result, RuntimeError), repr(result)
            assert "past the netvm" in str(result)

    run(scenario())


def test_removing_a_volume_without_a_device_forgets_it(monkeypatch):
    """The volumes of a disposable have no LV of their own, but the pool
    must still drop them from its cache when they are removed."""

    async def scenario():
        pool = qubes.storage.lvm.ThinPool(
            name="vm-pool", volume_group="qubes_dom0", thin_pool="vm-pool"
        )
        source = qubes.storage.lvm.ThinVolume(
            name="root",
            pool=pool,
            vid="qubes_dom0/vm-fedora-root",
            volume_group="qubes_dom0",
            rw=True,
            save_on_stop=True,
            snap_on_start=False,
            size=4096,
        )
        vm = mock.MagicMock()
        vm.name = "disp4444"
        volume = pool.init_volume(
            vm,
            {
                "name": "root",
                "rw": True,
                "snap_on_start": True,
                "save_on_stop": False,
                "source": source,
                "size": 4096,
            },
        )
        assert pool.get_volume(volume.vid) is volume

        monkeypatch.setattr(qubes.storage.lvm, "size_cache", {})
        monkeypatch.setattr(
            qubes.storage.lvm, "qubes_lvm_coro", mock.AsyncMock()
        )
        monkeypatch.setattr(
            qubes.storage.lvm, "reset_cache_coro", mock.AsyncMock()
        )
        monkeypatch.setattr("os.path.exists", lambda path: False)
        await volume.remove()

        assert pool.get_volume(volume.vid) is not volume

    run(scenario())
