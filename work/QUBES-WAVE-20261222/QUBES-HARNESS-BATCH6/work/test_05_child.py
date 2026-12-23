import jinja2
import os
import sys
import unittest.mock

WORK = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, WORK)
from _qubes_harness_util import make_qubes_app
import qubes.api.admin
import qubes.api.internal
import qubes.exc
from qrexec.policy import parser

def run_tree(rel, base):
    app, loop, tmpdir, exts, cleanup = make_qubes_app(WORK)
    try:
        dvm_tpl = app.add_new_vm("AppVM", label="red", name="dvm-tpl")
        dvm_tpl.template_for_dispvms = True
        restore_dvm = app.add_new_vm("DispVM", label="red", name="disp-restore", template=dvm_tpl)
        restore_dvm.tags.add("backup-restore-mgmt")

        restored_vm = app.add_new_vm("StandaloneVM", label="orange", name="restored-hvm")
        restored_vm.virt_mode = "hvm"
        restored_vm.tags.add("backup-restore-in-progress")

        pol_path = f"{base}/qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy"
        with open(pol_path) as pf:
            pol_text = pf.read()
        pol = parser.StringPolicy(policy=pol_text + "\n* * @anyvm @anyvm deny\n")
        sys_info = qubes.api.internal.SystemInfoCache.get_system_info(app)

        test_features = [
            ("gui-secure-paste-sequence", "Return"),
            ("gui-secure-copy-sequence", "BackSpace"),
            ("gui-allow-fullscreen", "1"),
            ("gui-override-redirect", "allow"),
            ("gui-allow-utf8-titles", "1"),
            ("rpc-clipboard", "1"),
            ("qemu-extra-args", "-qubes-audio:audiovm_xid=0 -sandbox off"),
        ]

        pol_allowed = []
        api_stored = []
        for feat, val in test_features:
            req = parser.Request(
                "admin.vm.feature.Set", "+" + feat, "disp-restore", "restored-hvm",
                system_info=sys_info,
            )
            res = pol.evaluate(req)
            pol_allowed.append((feat, isinstance(res, parser.AllowResolution) and res.target == "dom0"))
            api = qubes.api.admin.QubesAdminAPI(
                app, b"disp-restore", b"admin.vm.feature.Set", b"restored-hvm", feat.encode()
            )
            loop.run_until_complete(api.execute(untrusted_payload=val.encode()))
            api_stored.append((feat, restored_vm.features.get(feat) == val))

        prohibited_blocked = False
        try:
            api_p = qubes.api.admin.QubesAdminAPI(
                app, b"disp-restore", b"admin.vm.feature.Set", b"restored-hvm", b"deferred-netvm-original"
            )
            loop.run_until_complete(api_p.execute(untrusted_payload=b"sys-net"))
        except qubes.exc.PermissionDenied:
            prohibited_blocked = True

        for vol in restored_vm.volumes.values():
            if getattr(vol, "path", None):
                os.makedirs(os.path.dirname(vol.path), exist_ok=True)
                open(vol.path, "wb").close()
        app.env = jinja2.Environment(loader=jinja2.FileSystemLoader(f"{base}/qubes-core-admin/templates"), undefined=jinja2.StrictUndefined)
        xml_cfg = restored_vm.create_config_file()
        emul_lines = [l.strip() for l in xml_cfg.splitlines() if "-qubes-audio:audiovm_xid=0" in l or "cmdline=" in l]

        print(f"[{rel}] 85-admin-backup-restore.policy allow_all_7={all(x[1] for x in pol_allowed)}")
        print(f"[{rel}] QubesAdminAPI+AdminExtension stored_all_7={all(x[1] for x in api_stored)} prohibited_blocked={prohibited_blocked}")
        print(f"[{rel}] Stored gui-secure-paste-sequence={restored_vm.features.get('gui-secure-paste-sequence')!r} "
              f"gui-override-redirect={restored_vm.features.get('gui-override-redirect')!r}")
        print(f"[{rel}] Rendered HVM libvirt emulator cmdline: {emul_lines[0] if emul_lines else 'NONE'}")
    finally:
        cleanup()

if __name__ == "__main__":
    run_tree(sys.argv[1], sys.argv[2])
