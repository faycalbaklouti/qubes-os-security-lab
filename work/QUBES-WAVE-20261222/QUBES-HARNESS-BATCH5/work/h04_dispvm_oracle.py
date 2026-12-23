#!/usr/bin/env python3
import sys, pathlib, tempfile, shutil, json, unittest.mock

def test_tree(label, admin_root, qrexec_root):
    sys.path.insert(0, qrexec_root)
    from qrexec.policy import parser
    from qrexec.exc import AccessDenied
    import qrexec.utils

    raw_system_info = {
        "domains": {
            "dom0": {"tags": [], "type": "AdminVM", "default_dispvm": None, "template_for_dispvms": False, "guivm": None, "icon": "adminvm-black", "uuid": "00000000-0000-0000-0000-000000000000"},
            "untrusted": {"tags": [], "type": "AppVM", "default_dispvm": "default-dvm", "template_for_dispvms": False, "guivm": "dom0", "icon": "appvm-red", "uuid": "11111111-1111-1111-1111-111111111111"},
            "secret-dvm": {"tags": [], "type": "AppVM", "default_dispvm": None, "template_for_dispvms": True, "guivm": "dom0", "icon": "appvm-orange", "uuid": "22222222-2222-2222-2222-222222222222"},
            "secret-app": {"tags": [], "type": "AppVM", "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0", "icon": "appvm-black", "uuid": "33333333-3333-3333-3333-333333333333"},
        }
    }
    with unittest.mock.patch.object(qrexec.utils, "qubesd_call", return_value=json.dumps(raw_system_info).encode()):
        system_info = qrexec.utils.get_system_info()

    with tempfile.TemporaryDirectory() as td:
        td_path = pathlib.Path(td)
        shutil.copy(pathlib.Path(admin_root) / "qubes-rpc-policy" / "90-default.policy", td_path / "90-default.policy")
        policy = parser.FilePolicy(policy_path=td_path)

        probes = [
            "@dispvm:secret-dvm",
            "@dispvm:uuid:22222222-2222-2222-2222-222222222222",
            "@dispvm:secret-app",
            "@dispvm:uuid:33333333-3333-3333-3333-333333333333",
            "@dispvm:does-not-exist",
            "secret-app",
        ]
        results = {}
        for target in probes:
            try:
                req = parser.Request("qubes.GetDate", "+", "untrusted", target, system_info=system_info)
                res = policy.evaluate(req)
                outcome = f"ALLOW(target={res.target})"
            except AccessDenied as exc:
                outcome = f"DENY({exc})"
            results[target] = outcome
            print(f"[{label}] probe {target:52s} -> {outcome}")

        assert results["@dispvm:secret-dvm"].startswith("ALLOW(target=dom0)")
        assert results["@dispvm:uuid:22222222-2222-2222-2222-222222222222"].startswith("ALLOW(target=dom0)")
        assert results["@dispvm:secret-app"].startswith("DENY(not a template for dispvm:")
        assert results["@dispvm:uuid:33333333-3333-3333-3333-333333333333"].startswith("DENY(not a template for dispvm:")
        assert results["@dispvm:does-not-exist"].startswith("DENY(not a template for dispvm:")
        print(f"[{label}] PASS: reproduced DispVMTemplate.verify name & UUID oracle via real 90-default.policy")

if __name__ == "__main__":
    test_tree(sys.argv[1], sys.argv[2], sys.argv[3])
