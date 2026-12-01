import asyncio
import sys
import types
from unittest import mock

qubes_mod = types.ModuleType("qubes")
qubes_ext = types.ModuleType("qubes.ext")
qubes_exc = types.ModuleType("qubes.exc")
qubes_vm = types.ModuleType("qubes.vm")
qubes_adminvm = types.ModuleType("qubes.vm.adminvm")
qubes_devproto = types.ModuleType("qubes.device_protocol")

class Extension:
    pass

def handler(*events, **kwargs):
    def deco(fn):
        fn._events = events
        return fn
    return deco

class AdminVM:
    pass

class QubesException(Exception):
    pass

class QubesVMError(QubesException):
    def __init__(self, vm, msg):
        super().__init__(msg)

class Port:
    def __init__(self, backend_domain, port_id, devclass):
        self.backend_domain = backend_domain
        self.port_id = port_id
        self.devclass = devclass
    def __eq__(self, other):
        return (self.backend_domain, self.port_id, self.devclass) == (other.backend_domain, other.port_id, other.devclass)

class DeviceInterface:
    def __init__(self, ident, devclass):
        self.ident = ident
        self.devclass = devclass

class DeviceInfo:
    def __init__(self, port, product, manufacturer):
        self.port = port
        self.product = product
        self.manufacturer = manufacturer
    def __eq__(self, other):
        return isinstance(other, DeviceInfo) and self.port == other.port

qubes_ext.Extension = Extension
qubes_ext.handler = handler
qubes_exc.QubesException = QubesException
qubes_exc.QubesVMError = QubesVMError
qubes_exc.QubesVMNotRunningError = QubesVMError
qubes_adminvm.AdminVM = AdminVM
qubes_vm.adminvm = qubes_adminvm
qubes_devproto.Port = Port
qubes_devproto.DeviceInterface = DeviceInterface
qubes_devproto.DeviceInfo = DeviceInfo
qubes_mod.ext = qubes_ext
qubes_mod.exc = qubes_exc
qubes_mod.vm = qubes_vm
qubes_mod.device_protocol = qubes_devproto

sys.modules["qubes"] = qubes_mod
sys.modules["qubes.ext"] = qubes_ext
sys.modules["qubes.exc"] = qubes_exc
sys.modules["qubes.vm"] = qubes_vm
sys.modules["qubes.vm.adminvm"] = qubes_adminvm
sys.modules["qubes.device_protocol"] = qubes_devproto
sys.path.insert(0, "/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src/qubes-gui-daemon")

from qubesguidaemon import mic

def make_env():
    dom0_qdb = {}
    sys_audio_qdb = {}
    dom0 = mock.Mock()
    dom0.name = "dom0"
    dom0.is_running.return_value = True
    dom0.features.check_with_netvm.return_value = False
    dom0.untrusted_qdb.read.side_effect = dom0_qdb.get
    dom0.untrusted_qdb.write.side_effect = lambda k, v: dom0_qdb.__setitem__(k, v.encode() if isinstance(v, str) else v)

    sys_audio = mock.Mock()
    sys_audio.name = "sys-audio"
    sys_audio.is_running.return_value = True
    sys_audio.features.check_with_netvm.return_value = False
    sys_audio.untrusted_qdb.read.side_effect = sys_audio_qdb.get
    sys_audio.untrusted_qdb.write.side_effect = lambda k, v: sys_audio_qdb.__setitem__(k, v.encode() if isinstance(v, str) else v)

    work = mock.Mock()
    work.name = "work"
    work.is_running.return_value = True
    work.audiovm = sys_audio
    work.app.domains = {0: dom0, "dom0": dom0, "sys-audio": sys_audio, "work": work}
    return dom0, dom0_qdb, sys_audio, sys_audio_qdb, work

# 1. Test upstream unpatched MicDeviceExtension
ext = mic.MicDeviceExtension()
dom0, dom0_qdb, sys_audio, sys_audio_qdb, work = make_env()
sys_audio_qdb["/audio-input-config/work"] = b"1"  # Forged by compromised sys-audio

attached = list(ext.on_device_list_attached_mic(work, "device-list-attached:mic"))
key = "/audio-input-config/work"
print(f"[PRE-FIX ] forged device-list-attached:mic count = {len(attached)}")
assert len(attached) == 1

work.audiovm = dom0
ext.on_property_set(work, "property-set:audiovm", "audiovm", newvalue=dom0, oldvalue=sys_audio)
print(f"[PRE-FIX ] dom0 QubesDB {key} after switch = {dom0_qdb.get(key)}")
assert dom0_qdb.get(key) == b"1"

# 2. Test minimal fix: track authorized mic attachments in dom0 (self.attached_vms)
class FixedMicDeviceExtension(mic.MicDeviceExtension):
    def __init__(self):
        super().__init__()
        self.attached_vms = set()

    def on_device_list_attached_mic(self, vm, event, persistent=None):
        if persistent is True:
            return
        audiovm = getattr(vm, "audiovm", None)
        if audiovm is None or not audiovm.is_running():
            return
        if vm.name in self.attached_vms:
            yield self.get_device(vm.app), {}

    async def on_device_pre_attach_mic(self, vm, event, device, options):
        await super().on_device_pre_attach_mic(vm, event, device, options)
        self.attached_vms.add(vm.name)

    async def on_device_pre_detach_mic(self, vm, event, port):
        await super().on_device_pre_detach_mic(vm, event, port)
        self.attached_vms.discard(vm.name)

    def on_property_set(self, subject, event, name, newvalue, oldvalue=None):
        if not subject.is_running() or not newvalue or newvalue == oldvalue:
            return
        if not newvalue.is_running():
            return
        mic_allowed_value = "1" if subject.name in self.attached_vms else "0"
        newvalue.untrusted_qdb.write(f"/audio-input-config/{subject.name}", mic_allowed_value)

fixed_ext = FixedMicDeviceExtension()
dom0, dom0_qdb, sys_audio, sys_audio_qdb, work = make_env()
sys_audio_qdb[key] = b"1"  # Forged by compromised sys-audio without dom0 attach

attached_fixed = list(fixed_ext.on_device_list_attached_mic(work, "device-list-attached:mic"))
print(f"[POST-FIX] forged device-list-attached:mic count = {len(attached_fixed)}")
assert len(attached_fixed) == 0

work.audiovm = dom0
fixed_ext.on_property_set(work, "property-set:audiovm", "audiovm", newvalue=dom0, oldvalue=sys_audio)
print(f"[POST-FIX] dom0 QubesDB {key} after unattached switch = {dom0_qdb.get(key)}")
assert dom0_qdb.get(key) == b"0"

# Verify legitimate dom0-authorized attach still migrates properly
work.audiovm = sys_audio
asyncio.run(fixed_ext.on_device_pre_attach_mic(work, "device-pre-attach:mic", fixed_ext.get_device(work.app), {}))
work.audiovm = dom0
fixed_ext.on_property_set(work, "property-set:audiovm", "audiovm", newvalue=dom0, oldvalue=sys_audio)
print(f"[POST-FIX] dom0 QubesDB {key} after authorized attach + switch = {dom0_qdb.get(key)}")
assert dom0_qdb.get(key) == b"1"
