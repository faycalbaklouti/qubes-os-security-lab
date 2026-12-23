#!/usr/bin/env python3
import qubes.api.admin as api_admin
import qubes.ext.admin as ext_admin
import qubes.ext.gui as ext_gui
import qubes.ext.audio as ext_audio
import qubes.ext.relay as ext_relay
import qubes.vm
import qubes.vm.adminvm
import qubes.exc
import qubes.events

print("=== Q44-G-0103-01: VMProperty set/reset vs PROTECTED_TAG_PREFIXES ===")
print("Modules:", api_admin.__file__, ext_admin.__file__)

class DummyLog:
    def info(self, *a, **k): pass
    def warning(self, *a, **k): pass
    def error(self, *a, **k): pass
    def debug(self, *a, **k): pass

class MiniVM(qubes.vm.LocalVM):
    guivm = qubes.vm.VMProperty("guivm", allow_none=True, default=lambda self: self.app.default_guivm)
    audiovm = qubes.vm.VMProperty("audiovm", allow_none=True, default=lambda self: self.app.default_audiovm)
    relayvm = qubes.vm.VMProperty("relayvm", allow_none=True, default=None)

    def __init__(self, app, name, qid, tags=None):
        qubes.events.Emitter.__init__(self)
        self.app = app
        self._qubesprop_name = name
        self._qubesprop_qid = qid
        self.tags = set(tags or [])
        self.features = type("F", (), {"check_with_template": lambda s, k, d=None: None})()
        self.log = DummyLog()
        self.untrusted_qdb = None
        self.remote_name = None
        self.xid = qid
        self.events_enabled = True
    def is_running(self):
        return False
    def __str__(self):
        return self.name

class MiniAdminVM(qubes.vm.adminvm.AdminVM):
    def __init__(self, app, name, qid):
        qubes.events.Emitter.__init__(self)
        self.app = app
        self._qubesprop_name = name
        self._qubesprop_qid = qid
        self.tags = set()
        self.log = DummyLog()
        self.events_enabled = True
    def is_running(self):
        return True
    def __str__(self):
        return self.name

class MiniApp(qubes.events.Emitter):
    def __init__(self):
        super().__init__()
        self.domains = {}
        self.default_guivm = None
        self.default_audiovm = None
        self.saved = 0
        self.events_enabled = True
    def save(self):
        self.saved += 1

app = MiniApp()
dom0 = MiniAdminVM(app, "dom0", 0)
sys_gui = MiniVM(app, "sys-gui", 1)
vault = MiniVM(app, "vault", 2)
victim = MiniVM(app, "restored-vm", 3, tags={"guivm-sys-gui", "audiovm-sys-gui", "backup-restore-in-progress"})
caller = MiniVM(app, "backup-dispvm", 4, tags={"backup-restore-mgmt"})
app.domains = {v.name: v for v in [dom0, sys_gui, vault, victim, caller]}
app.default_guivm = dom0
app.default_audiovm = dom0

admin_ext = object.__new__(ext_admin.AdminExtension)
gui_ext = ext_gui.GUI()
audio_ext = ext_audio.AUDIO()
relay_ext = ext_relay.Relay()

caller.add_handler("admin-permission:admin.vm.tag.Set", admin_ext.on_tag_set_or_remove)
caller.add_handler("admin-permission:admin.vm.tag.Remove", admin_ext.on_tag_set_or_remove)
caller.add_handler("admin-permission:admin.vm.property.Set", admin_ext.on_property_set_or_reset)
caller.add_handler("admin-permission:admin.vm.property.Reset", admin_ext.on_property_set_or_reset)

victim.add_handler("property-set:guivm", gui_ext.on_property_set)
victim.add_handler("property-reset:guivm", gui_ext.on_property_reset)
victim.add_handler("property-set:audiovm", audio_ext.on_property_set)
victim.add_handler("property-reset:audiovm", audio_ext.on_property_reset)
victim.add_handler("property-set:relayvm", relay_ext.on_property_set)
victim.add_handler("property-reset:relayvm", relay_ext.on_property_reset)

def make_api(method, arg, src=caller, dest=victim):
    api = object.__new__(api_admin.QubesAdminAPI)
    api.app = app
    api.src = src
    api.dest = dest
    api.arg = arg
    api.method = method
    return api

try:
    api_tag = make_api("admin.vm.tag.Set", "guivm-vault")
    api_tag.fire_event_for_permission()
    raise AssertionError("direct tag.Set guivm-vault should have been denied")
except qubes.exc.PermissionDenied as e:
    print(f"1. Direct admin.vm.tag.Set('guivm-vault'): BLOCKED as expected -> {e}")

print(f"   Before _property_set: victim.tags={sorted(victim.tags)}")
api_set = make_api("admin.vm.property.Set", "guivm")
api_set._property_set(victim, b"vault")
print(f"2. admin.vm.property.Set('guivm', b'vault'): SUCCEEDED -> victim.guivm={victim.guivm}, victim.tags={sorted(victim.tags)}")
assert "guivm-vault" in victim.tags and "guivm-sys-gui" not in victim.tags

api_set_audio = make_api("admin.vm.property.Set", "audiovm")
api_set_audio._property_set(victim, b"vault")
print(f"3. admin.vm.property.Set('audiovm', b'vault'): SUCCEEDED -> victim.audiovm={victim.audiovm}, victim.tags={sorted(victim.tags)}")
assert "audiovm-vault" in victim.tags and "audiovm-sys-gui" not in victim.tags

api_set_relay = make_api("admin.vm.property.Set", "relayvm")
api_set_relay._property_set(victim, b"vault")
print(f"4. admin.vm.property.Set('relayvm', b'vault'): SUCCEEDED -> victim.relayvm={victim.relayvm}, victim.tags={sorted(victim.tags)}")
assert "relayvm-vault" in victim.tags

api_reset = make_api("admin.vm.property.Reset", "guivm")
api_reset._property_reset(victim)
print(f"5. admin.vm.property.Reset('guivm'): SUCCEEDED -> victim.guivm={victim.guivm}, victim.tags={sorted(victim.tags)}")
assert "guivm-dom0" in victim.tags

for probe in [b"nonexistent-secret-qube", b"vault"]:
    try:
        api_probe = make_api("admin.vm.property.Set", "guivm")
        api_probe._property_set(victim, probe)
        print(f"6. Oracle probe {probe!r}: EXISTS (set succeeded)")
    except qubes.exc.QubesPropertyValueError as e:
        print(f"6. Oracle probe {probe!r}: QubesPropertyValueError -> {e}")

print("CONFIRMED: _property_set/_property_reset bypass PROTECTED_TAG_PREFIXES for guivm/audiovm/relayvm and leak VM existence.")
