#!/usr/bin/env python3
import sys, asyncio, logging, subprocess, types, unittest.mock

def test_tree(label, admin_root, qrexec_root):
    sys.path.insert(0, admin_root)
    sys.path.insert(0, qrexec_root)
    import qubes.vm.dispvm
    import qubes.vm.qubesvm
    import qubes.vm.mix.net
    from qubes.ext import utils as ext_utils
    from qubes import device_protocol

    async def run():
        class FakeDvmTmpl:
            def __init__(self):
                self.features = {}
                self.events_fired = []
            def remove_preload_from_list(self, names, reason=""):
                pass
            def get_feat_preload_delay(self):
                return 0
            def get_feat_preload(self):
                return []
            async def fire_event_async(self, ev, **kw):
                self.events_fired.append((ev, kw))

        class FakeDispA(qubes.vm.dispvm.DispVM):
            def __init__(self, tmpl):
                self.events_enabled = False
                self._tmpl = tmpl
                self._template = tmpl
                self.name = "disp1001"
                self.qrexec_timeout = 60
                self.log = logging.getLogger("disp1001")
                self.features = {
                    "internal": True,
                    "preload-dispvm-completed": True,
                    "preload-dispvm-in-progress": True,
                    "deferred-netvm-original": "sys-firewall",
                }
                self.preload_requested_event = asyncio.Event()
                self.preload_requested = True
                self.preload_complete = asyncio.Event()
                self.preload_complete.set()
                self.saved = 0
                self._netvm = types.SimpleNamespace(name="sys-net", is_running=lambda: True)
                self.app = types.SimpleNamespace(
                    save=lambda: setattr(self, "saved", self.saved + 1),
                    domains={"sys-firewall": types.SimpleNamespace(name="sys-firewall"), "sys-net": self._netvm},
                )
            @property
            def template(self):
                return self._template
            @property
            def netvm(self):
                return self._netvm
            def is_paused(self):
                return False
            def is_running(self):
                return True
            def is_fully_usable(self):
                return True
            def fire_event(self, *a, **k):
                pass
            async def run_service_for_stdio(self, svc, user=None, **kw):
                raise subprocess.CalledProcessError(3, svc)

        tmpl_a = FakeDvmTmpl()
        disp_a = FakeDispA(tmpl_a)
        caught_exc = None
        ctx = unittest.mock.patch.object(qubes.vm.qubesvm, "get_active_template", return_value=tmpl_a) if hasattr(qubes.vm.qubesvm, "get_active_template") else unittest.mock.MagicMock()
        with ctx:
            try:
                await disp_a.get_preload()
            except subprocess.CalledProcessError as exc:
                caught_exc = exc
        print(f"[{label}] 12a Path A (WaitForNetworkUplink rc=3): escaped_exc={type(caught_exc).__name__ if caught_exc else None}, internal_in_features={'internal' in disp_a.features}, preload_in_progress={disp_a.features.get('preload-dispvm-in-progress')}, preload_requested={disp_a.preload_requested}, app_saved={disp_a.saved}, refill_events={tmpl_a.events_fired}")
        assert isinstance(caught_exc, subprocess.CalledProcessError)
        assert "internal" not in disp_a.features
        assert disp_a.features.get("preload-dispvm-in-progress") is True
        assert disp_a.preload_requested is False
        assert disp_a.saved == 0
        assert len(tmpl_a.events_fired) == 0

        class FakeDispB(FakeDispA):
            def __init__(self, tmpl):
                super().__init__(tmpl)
                self.unpaused = False
            def is_paused(self):
                return not self.unpaused
            def is_fully_usable(self):
                return False
            async def unpause(self):
                self.unpaused = True
                await self.on_domain_unpaused("domain-unpaused")

        tmpl_b = FakeDvmTmpl()
        disp_b = FakeDispB(tmpl_b)
        ctx2 = unittest.mock.patch.object(qubes.vm.qubesvm, "get_active_template", return_value=tmpl_b) if hasattr(qubes.vm.qubesvm, "get_active_template") else unittest.mock.MagicMock()
        with ctx2:
            ret_b = await disp_b.get_preload()
        print(f"[{label}] 12a Path B (paused + not is_fully_usable): get_preload()={ret_b}, unpaused={disp_b.unpaused}, preload_in_progress={disp_b.features.get('preload-dispvm-in-progress')}, internal_in_features={'internal' in disp_b.features}, refill_events={tmpl_b.events_fired}")
        assert ret_b is True
        assert disp_b.unpaused is True
        assert disp_b.features.get("preload-dispvm-in-progress") is True
        assert "internal" in disp_b.features
        assert len(tmpl_b.events_fired) == 0

        class FakeDevice:
            def __init__(self, backend, port_id, dev_id, desc):
                self.backend_domain = backend
                self.port_id = port_id
                self.port = device_protocol.Port(backend, port_id, "usb")
                self.device_id = dev_id
                self.description = desc

        class FakeAssignment:
            def __init__(self, dev, mode_val="auto-attach"):
                self.device = dev
                self.devices = [dev]
                self.mode = types.SimpleNamespace(value=mode_val)
            def matches(self, d):
                return d.port_id == self.device.port_id
            def clone(self, device=None):
                a = FakeAssignment(device or self.device, self.mode.value)
                a.device = device or self.device
                return a
            def __lt__(self, other):
                return False

        class HObj:
            def __init__(self, **kw):
                self.__dict__.update(kw)
        dom0 = HObj(name="dom0", klass="AdminVM", icon="adminvm-black", guivm=HObj(name="dom0"), is_running=lambda: False)
        sys_usb = HObj(name="sys-usb", klass="AppVM", icon="appvm-red", is_running=lambda: True, devices={"usb": HObj(get_assigned_devices=lambda: [])}, fire_event=lambda *a, **k: None, fire_event_async=lambda *a, **k: asyncio.sleep(0))
        app_ref = HObj(domains={})
        front1 = HObj(name="work", klass="AppVM", icon="appvm-blue", app=app_ref, is_running=lambda: True, devices={})
        front2 = HObj(name="personal", klass="AppVM", icon="appvm-green", app=app_ref, is_running=lambda: True, devices={})
        class FakeDomains:
            def __init__(self, items):
                self._map = {d.name: d for d in items}
            def values(self):
                return list(self._map.values())
            def __iter__(self):
                return iter(self._map.values())
            def __getitem__(self, k):
                return self._map[k]
        app_ref.domains = FakeDomains([dom0, sys_usb, front1, front2])
        sys_usb.app = app_ref

        dev_a = FakeDevice(sys_usb, "1-1", "dev-id-A", "USB Keyboard A")
        dev_b = FakeDevice(sys_usb, "1-1", "dev-id-B", "USB Storage B")
        front1.devices["usb"] = types.SimpleNamespace(get_assigned_devices=lambda: [FakeAssignment(dev_a)])
        front2.devices["usb"] = types.SimpleNamespace(get_assigned_devices=lambda: [FakeAssignment(dev_a)])

        attached_calls = []
        class FakeExt:
            def __init__(self):
                self.devices_cache = {"sys-usb": {}}
            async def attach_and_notify(self, target, assignment):
                attached_calls.append((target.name, assignment.device.port_id, assignment.device.device_id))

        ext = FakeExt()
        gate = asyncio.Event()
        prompt_calls = []
        async def fake_call_socket_service(guivm, socket, src, params, sock_path):
            prompt_calls.append((params["argument"], params["device_name"]))
            await gate.wait()
            return "allow:work"

        class USBDevice(device_protocol.DeviceInfo):
            def __init__(self, port):
                super().__init__(port)

        with unittest.mock.patch.object(ext_utils, "call_socket_service", side_effect=fake_call_socket_service):
            for _ in range(10):
                ext_utils.device_list_change(ext, {"1-1": None}, sys_usb, "/qubes-usb-devices", USBDevice)
                ext_utils.device_list_change(ext, {}, sys_usb, "/qubes-usb-devices", USBDevice)
            await asyncio.sleep(0.05)
            concurrent_prompts = len(prompt_calls)
            ext.devices_cache["sys-usb"] = {"1-1": None}
            front1.devices["usb"] = types.SimpleNamespace(get_assigned_devices=lambda: [FakeAssignment(dev_b)])
            gate.set()
            await asyncio.sleep(0.15)

        print(f"[{label}] 12b prompt flood & TOCTOU: 10 toggles spawned concurrent_prompts={concurrent_prompts}, stale_attach_calls_after_swap={len(attached_calls)}, first_attached={attached_calls[0] if attached_calls else None}")
        assert concurrent_prompts == 10
        assert len(attached_calls) == 10
        assert attached_calls[0] == ("work", "1-1", "dev-id-A")
        print(f"[{label}] PASS: reproduced 12a (get_preload/use_preload leak) and 12b (concurrent prompt flood + attach TOCTOU)")

    asyncio.run(run())

if __name__ == "__main__":
    test_tree(sys.argv[1], sys.argv[2], sys.argv[3])
