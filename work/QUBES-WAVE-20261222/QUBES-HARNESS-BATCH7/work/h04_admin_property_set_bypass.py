import asyncio, logging, sys, types

if "qubesdb" not in sys.modules:
    qdb_mod = types.ModuleType("qubesdb")
    class Error(RuntimeError): pass
    qdb_mod.Error = Error
    sys.modules["qubesdb"] = qdb_mod

rel = sys.argv[1]
import qubes
import qubes.exc
import qubes.features
import qubes.api.admin
import qubes.ext.admin
import qubes.ext.gui
import qubes.ext.audio
import qubes.ext.relay
import qubes.vm
import qubes.vm.adminvm
import qubes.vm.appvm
import qubes.vm.qubesvm
import qubes.vm.remotevm
import qubes.vm.templatevm

print(f"Loaded admin.py from: {qubes.api.admin.__file__}")
print(f"PROTECTED_TAG_PREFIXES = {qubes.ext.admin.PROTECTED_TAG_PREFIXES}")
print(f"PROHIBITED_PROPERTIES = {getattr(qubes.ext.admin, 'PROHIBITED_PROPERTIES', None)}")

admin_ext = qubes.ext.admin.AdminExtension.__new__(qubes.ext.admin.AdminExtension)
gui_ext = qubes.ext.gui.GUI()
audio_ext = qubes.ext.audio.AUDIO()
relay_ext = qubes.ext.relay.Relay()

class MiniDomains(dict):
    def __iter__(self):
        return iter(self.values())
    def __getitem__(self, key):
        if not isinstance(key, str):
            key = key.name
        return super().__getitem__(key)

class MiniApp(qubes.PropertyHolder):
    default_guivm = qubes.vm.VMProperty("default_guivm", allow_none=True, default=None)
    default_audiovm = qubes.vm.VMProperty("default_audiovm", allow_none=True, default=None)
    default_template = qubes.vm.VMProperty("default_template", vmclass=qubes.vm.templatevm.TemplateVM, allow_none=True, default=None)
    def __init__(self):
        super().__init__(None)
        self.app = self
        self.domains = MiniDomains()
        self.vmm = types.SimpleNamespace(offline_mode=True)
        self.saved = 0
        self.events_enabled = True
    def save(self):
        self.saved += 1

class MiniVM(qubes.vm.qubesvm.QubesVM):
    template = qubes.vm.VMProperty("template", vmclass=qubes.vm.templatevm.TemplateVM, allow_none=False)
    def __init__(self, app, name, qid):
        qubes.PropertyHolder.__init__(self, None)
        self.app = app
        self._qubesprop_name = name
        self._qubesprop_qid = qid
        self.tags = qubes.vm.Tags(self)
        self.features = qubes.features.Features(self)
        self.log = logging.getLogger(name)
        self._halted = True
        self._qdb_connection = None
        self.events_enabled = True
    def is_halted(self):
        return self._halted
    def is_running(self):
        return not self._halted
    def __str__(self):
        return self.name

class MiniRemoteVM(qubes.vm.remotevm.RemoteVM):
    def __init__(self, app, name, qid):
        qubes.PropertyHolder.__init__(self, None)
        self.app = app
        self._qubesprop_name = name
        self._qubesprop_qid = qid
        self.tags = qubes.vm.Tags(self)
        self.features = qubes.features.Features(self)
        self.log = logging.getLogger(name)
        self.events_enabled = True
    def __str__(self):
        return self.name

class MiniAdminVM(qubes.vm.adminvm.AdminVM):
    def __init__(self, app):
        self.app = app
        self.features = qubes.features.Features(self)
        self.events_enabled = True

class MiniTemplateVM(qubes.vm.templatevm.TemplateVM):
    def __init__(self, app, name, qid):
        qubes.PropertyHolder.__init__(self, None)
        self.app = app
        self._qubesprop_name = name
        self._qubesprop_qid = qid
        self.features = qubes.features.Features(self)
        self.events_enabled = True
    def __str__(self):
        return self.name

app = MiniApp()
dom0 = MiniAdminVM(app)
sys_gui = MiniVM(app, "sys-gui", 2)
sys_audio = MiniVM(app, "sys-audio", 3)
normal_tpl = MiniTemplateVM(app, "fedora-normal", 4)
secret_tpl = MiniTemplateVM(app, "secret-template", 5)
vault = MiniVM(app, "vault", 6)
work = MiniVM(app, "work", 7)
rem = MiniRemoteVM(app, "remote-1", 8)

for obj in (dom0, sys_gui, sys_audio, normal_tpl, secret_tpl, vault, work, rem):
    app.domains[obj.name] = obj

app.default_guivm = dom0
app.default_audiovm = dom0
app.default_template = normal_tpl

work.add_handler("property-pre-reset:template", qubes.vm.appvm.AppVM.on_property_pre_reset_template)
if hasattr(qubes.vm.appvm.AppVM, "on_property_pre_set_template"):
    work.add_handler("property-pre-set:template", qubes.vm.appvm.AppVM.on_property_pre_set_template)

work.guivm = sys_gui
work.audiovm = sys_audio
work.template = normal_tpl
print(f"Initial work.tags = {sorted(work.tags)}")
assert "guivm-sys-gui" in work.tags and "audiovm-sys-audio" in work.tags

def make_api(method_name, arg, dest=None):
    api = qubes.api.admin.QubesAdminAPI.__new__(qubes.api.admin.QubesAdminAPI)
    api.app = app
    api.src = sys_gui
    api.dest = dest or work
    api.arg = arg
    api.method = method_name
    return api

async def call_no_payload(fn):
    if rel == "r43":
        return await fn(b"")
    return await fn()

async def main():
    for tag in ("guivm-dom0", "audiovm-dom0", "relayvm-dom0"):
        api = make_api("admin.vm.tag.Set", tag)
        try:
            await call_no_payload(api.vm_tag_set)
            raise AssertionError(f"Expected PermissionDenied for tag {tag}")
        except qubes.exc.PermissionDenied as e:
            print(f"1. Direct admin.vm.tag.Set+{tag} DENIED as expected: {e}")

    for prop, expected_tag, target, val in [
        ("guivm", "guivm-dom0", work, b"dom0"),
        ("audiovm", "audiovm-dom0", work, b"dom0"),
        ("relayvm", "relayvm-vault", rem, b"vault"),
    ]:
        api = make_api("admin.vm.property.Set", prop, dest=target)
        await api.vm_property_set(val)
        print(f"2. admin.vm.property.Set+{prop} {val!r} on {target.name} SUCCEEDED -> tags={sorted(target.tags)}")
        assert expected_tag in target.tags

    work.guivm = sys_gui
    assert "guivm-sys-gui" in work.tags and "guivm-dom0" not in work.tags
    api = make_api("admin.vm.property.Reset", "guivm")
    await call_no_payload(api.vm_property_reset)
    print(f"3. admin.vm.property.Reset+guivm SUCCEEDED -> work.tags={sorted(work.tags)}")
    assert "guivm-dom0" in work.tags

    api = make_api("admin.vm.property.Set", "template")
    await api.vm_property_set(b"secret-template")
    print(f"4. admin.vm.property.Set+template b'secret-template' SUCCEEDED -> work.template={work.template.name}")
    assert work.template is secret_tpl

    for probe in (b"nonexistent-vm", b"vault"):
        api = make_api("admin.vm.property.Set", "template")
        try:
            await api.vm_property_set(probe)
            raise AssertionError("Expected QubesPropertyValueError")
        except qubes.exc.QubesPropertyValueError as e:
            print(f"5. Oracle probe {probe!r} -> QubesPropertyValueError: {e}")

    api = make_api("admin.vm.property.Reset", "template")
    try:
        await call_no_payload(api.vm_property_reset)
        raise AssertionError("Expected QubesValueError")
    except qubes.exc.QubesValueError as e:
        print(f"6. Reset+template error leaks default_template: {e}")
        assert "fedora-normal" in str(e)

asyncio.run(main())
print(f"PASS [{rel}]: Q43-D-0053-02 REPRODUCED")
