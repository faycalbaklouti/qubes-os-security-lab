#!/usr/bin/env python3
import sys, pathlib, tempfile

def test_tree(label, qrexec_root):
    sys.path.insert(0, qrexec_root)
    from qrexec.policy import parser
    from qrexec.policy.admin import PolicyAdmin
    system_info = {
        "domains": {
            "dom0": {"tags": [], "type": "AdminVM", "default_dispvm": None, "template_for_dispvms": False, "guivm": None, "icon": "adminvm-black"},
            "caller-vm": {"tags": [], "type": "AppVM", "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0", "icon": "appvm-green"},
            "target-vm": {"tags": [], "type": "AppVM", "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0", "icon": "appvm-blue"},
        }
    }
    benign_user = "testuser:echo_probe"
    with tempfile.TemporaryDirectory() as td:
        td_path = pathlib.Path(td)
        inc_dir = td_path / "include"
        inc_dir.mkdir()
        (td_path / "50-delegated.policy").write_text("!include-service benign.Service * include/delegated-svc\n")
        (inc_dir / "delegated-svc").write_text("caller-vm target-vm deny\n")

        admin = PolicyAdmin(td_path)
        admin.handle_request("policy.include.Replace", "delegated-svc", f"any\ncaller-vm target-vm allow user={benign_user}\n".encode())
        written = (inc_dir / "delegated-svc").read_text().strip()
        print(f"[{label}] PolicyAdmin.policy.include.Replace ACCEPTED: {written!r}")

        fp = parser.FilePolicy(policy_path=td_path)
        print(f"[{label}] FilePolicy loaded {len(fp.rules)} rule(s); rule.action.user={fp.rules[0].action.user!r}")
        assert fp.rules[0].action.user == benign_user

        req = parser.Request("benign.Service", "+", "caller-vm", "target-vm", system_info=system_info)
        res = fp.evaluate(req)
        assert isinstance(res, parser.AllowResolution)
        print(f"[{label}] AllowResolution: target={res.target!r}, user={res.user!r}")
        assert res.user == benign_user

        admin.handle_request("policy.include.Replace", "delegated-svc", f"any\ncaller-vm target-vm ask user={benign_user}\n".encode())
        fp_ask = parser.FilePolicy(policy_path=td_path)
        print(f"[{label}] FilePolicy (ask) rule.action.user={fp_ask.rules[0].action.user!r}")
        assert fp_ask.rules[0].action.user == benign_user

        daemon_cmdline = f"{res.user}:QUBESRPC benign.Service+ caller-vm"
        print(f"[{label}] qrexec-daemon formatted cmdline: {daemon_cmdline!r}")
        assert daemon_cmdline == "testuser:echo_probe:QUBESRPC benign.Service+ caller-vm"

if __name__ == "__main__":
    test_tree(sys.argv[1], sys.argv[2])
    print(f"[{sys.argv[1]}] PASS: reproduced unvalidated user= with colon")
