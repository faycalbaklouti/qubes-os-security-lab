#!/usr/bin/env python3
import sys, types

def test_tree(label, admin_root, qrexec_root):
    sys.path.insert(0, admin_root)
    sys.path.insert(0, qrexec_root)
    import qubes.exc
    from qubes.ext import admin as ext_admin
    from qubes.ext import gui as ext_gui

    class FakeVM:
        def __init__(self, name, klass="AppVM", app=None):
            self.name = name
            self.klass = klass
            self.app = app
            self.features = {}
            self.tags = set()
            self.guivm = None

    app = types.SimpleNamespace(domains={})
    dom0 = FakeVM("dom0", "AdminVM", app)
    creator = FakeVM("creator-vm", "AppVM", app)
    child = FakeVM("created-vm", "AppVM", app)
    app.domains = {"dom0": dom0, "creator-vm": creator, "created-vm": child}

    aext = ext_admin.AdminExtension.__new__(ext_admin.AdminExtension)
    gext = ext_gui.GUI.__new__(ext_gui.GUI)

    blocked = False
    try:
        aext.on_feature_set_or_remove(creator, "admin-permission:admin.vm.feature.Set", "preload-dispvm")
    except qubes.exc.PermissionDenied:
        blocked = True
    assert blocked, "control prohibited feature should be denied"

    aext.on_feature_set_or_remove(creator, "admin-permission:admin.vm.feature.Set", "tag-created-vm-with")
    aext.on_feature_set_or_remove(creator, "admin-permission:admin.vm.feature.Set", "set-created-guivm")
    print(f"[{label}] on_feature_set_or_remove ALLOWED both 'tag-created-vm-with' and 'set-created-guivm' for non-AdminVM")

    creator.features["tag-created-vm-with"] = "created-by-dom0 guivm-dom0 backup-restore-mgmt"
    creator.features["set-created-guivm"] = "dom0"

    aext.on_tag_add(child, "domain-tag-add:created-by-creator-vm", "created-by-creator-vm")
    gext.set_guivm_on_created_by(child, "domain-tag-add:created-by-creator-vm", "created-by-creator-vm")

    print(f"[{label}] child.tags={sorted(child.tags)} child.guivm={child.guivm.name if child.guivm else None}")
    assert "created-by-dom0" in child.tags
    assert "guivm-dom0" in child.tags
    assert "backup-restore-mgmt" in child.tags
    assert child.guivm is dom0
    print(f"[{label}] PASS: reproduced non-AdminVM tag-created-vm-with & set-created-guivm bypass")

if __name__ == "__main__":
    test_tree(sys.argv[1], sys.argv[2], sys.argv[3])
