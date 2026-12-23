#!/usr/bin/env python3
import sys, pathlib, tempfile, types

def test_tree(label, admin_root, qrexec_root):
    sys.path.insert(0, admin_root)
    sys.path.insert(0, qrexec_root)
    import qubes.app
    import qubes.events
    import qubes.api.internal
    from qubes.ext import admin as ext_admin
    from qrexec.policy import parser

    class FakeVM(qubes.events.Emitter):
        def __init__(self, app, qid, name, klass="AppVM", tags=()):
            super().__init__()
            self.events_enabled = True
            self.app = app
            self.qid = qid
            self.name = name
            self.klass = klass
            self.tags = set(tags)
            self.uuid = f"00000000-0000-0000-0000-{qid:012d}"
            self.default_dispvm = None
            self.template_for_dispvms = False
            self.guivm = None
            self.label = types.SimpleNamespace(icon="appvm-red", color="0xcc0000")
            self.features = {}
        def __lt__(self, other):
            return self.name < other.name
        def get_power_state(self):
            return "Halted"
        def is_halted(self):
            return True
        def libvirt_undefine(self):
            pass

    class FakeApp(qubes.events.Emitter):
        def __init__(self):
            super().__init__()
            self.events_enabled = True
            self.domains = qubes.app.VMCollection(self)

    app = FakeApp()
    dom0 = FakeVM(app, 0, "dom0", "AdminVM")
    monitor = FakeVM(app, 1, "monitor", "AppVM")
    sys_gui = FakeVM(app, 2, "sys-gui", "AppVM")
    secret = FakeVM(app, 3, "secret-vm", "AppVM", tags=("guivm-sys-gui",))
    for v in (dom0, monitor, sys_gui, secret):
        app.domains._dict[v.qid] = v

    qubes.api.internal.SystemInfoCache.cache = None
    qubes.api.internal.SystemInfoCache.cache_for_app = None
    si_before = qubes.api.internal.SystemInfoCache.get_system_info(app)
    assert "secret-vm" in si_before["domains"]

    with tempfile.TemporaryDirectory() as td:
        td_path = pathlib.Path(td)
        (td_path / "50-test.policy").write_text(
            "admin.Events * monitor secret-vm deny\n"
            "admin.Events * monitor @anyvm allow target=dom0\n"
            "admin.Events * sys-gui @tag:guivm-sys-gui allow target=dom0\n"
        )
        policy = parser.FilePolicy(policy_path=td_path)

        aext = ext_admin.AdminExtension.__new__(ext_admin.AdminExtension)
        aext.policy_cache = types.SimpleNamespace(get_policy=lambda: policy)

        filter_monitor = aext.admin_events(monitor, "admin-permission:admin.Events", "")[0]
        filter_gui = aext.admin_events(sys_gui, "admin-permission:admin.Events", "")[0]

        pre_mon = filter_monitor((app, "domain-pre-delete", {"vm": secret}))
        pre_gui = filter_gui((app, "domain-pre-delete", {"vm": secret}))
        print(f"[{label}] BEFORE delete (domain-pre-delete): monitor_allowed={pre_mon}, sys_gui_allowed={pre_gui}")
        assert pre_mon is False
        assert pre_gui is True

        app.add_handler("domain-pre-delete", lambda _s, _e, vm: setattr(qubes.api.internal.SystemInfoCache, "cache", None))

        observed = {}
        def on_del(_subj, ev, vm):
            observed["in_domains"] = vm.name in app.domains
            observed["monitor_allowed"] = filter_monitor((app, ev, {"vm": vm}))
            observed["sys_gui_allowed"] = filter_gui((app, ev, {"vm": vm}))
            si_after = qubes.api.internal.SystemInfoCache.get_system_info(app)
            observed["in_sysinfo"] = vm.name in si_after["domains"]
            req = parser.Request("admin.Events", "+domain-delete", "monitor", vm.name, system_info=si_after)
            observed["rewritten_target"] = str(req.target)

        app.add_handler("domain-delete", on_del)
        del app.domains["secret-vm"]

        print(f"[{label}] ON domain-delete: in_domains={observed['in_domains']}, in_sysinfo={observed['in_sysinfo']}, rewritten_target={observed['rewritten_target']!r}, monitor_allowed={observed['monitor_allowed']} (DENY BYPASSED), sys_gui_allowed={observed['sys_gui_allowed']} (ALLOWLIST DROPPED)")
        assert observed["in_domains"] is False
        assert observed["in_sysinfo"] is False
        assert observed["rewritten_target"] == "@default"
        assert observed["monitor_allowed"] is True
        assert observed["sys_gui_allowed"] is False
        print(f"[{label}] PASS: reproduced domain-delete @default rewrite")

if __name__ == "__main__":
    test_tree(sys.argv[1], sys.argv[2], sys.argv[3])
