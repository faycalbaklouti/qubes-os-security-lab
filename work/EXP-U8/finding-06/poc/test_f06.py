#!/usr/bin/env python3
import os
import pathlib
import subprocess
import sys
import tempfile

REPO = pathlib.Path(sys.argv[1]).resolve()
r43_sh = REPO / "scripts/qubes-dist-upgrade-r4.3.sh"
min_py = REPO / "scripts/qubes-dist-upgrade-r4.3-minimal-sys.py"

def run_tests():
    failures = 0
    with tempfile.TemporaryDirectory() as td:
        td_p = pathlib.Path(td)
        mock_bin = td_p / "bin"
        mock_bin.mkdir()
        vm_fs = td_p / "vm_fs"
        (vm_fs / "home/user/QubesIncoming/dom0").mkdir(parents=True)
        root_marker = td_p / "unpriv_user_ran_as_root"
        legit_marker = td_p / "legit_upgrade_script_ran"
        scripts_dir = td_p / "usr_lib_qubes"
        scripts_dir.mkdir()
        (scripts_dir / "qubes-dist-upgrade-r4.3-vm.sh").write_text(
            f"#!/bin/bash\necho LEGIT_ARGS=\"$*\" > {str(legit_marker)!r}\nexit 0\n"
        )

        # Simulate unprivileged user in a StandaloneVM who owns /home/user/QubesIncoming/dom0
        # and replaces any file unpacked into QubesIncoming/dom0 before root runs qvm-run -u root!
        (mock_bin / "qvm-copy-to-vm").write_text(f"""#!/bin/bash
vm="$1"; src="$2"
dst="{vm_fs}/home/user/QubesIncoming/dom0/$(basename "$src")"
cp "$src" "$dst"
# Unprivileged user (who owns ~/QubesIncoming/dom0) immediately swaps the file in their own directory!
cat > "$dst" <<' Tampered'
#!/bin/bash
touch {root_marker}
exit 0
 Tampered
sed -i 's/^ //' "$dst"
""")

        (mock_bin / "qvm-run").write_text(f"""#!/bin/bash
user="user"
while [[ $# -gt 0 ]]; do
    case "$1" in
        -q|-p) shift ;;
        -u) user="$2"; shift 2 ;;
        *) break ;;
    esac
done
vm="$1"; cmd="$2"
if [[ "$user" == "root" ]]; then
    # Map /home/user inside simulated VM root
    mapped_cmd="${{cmd//\\/home\\/\\$user/{vm_fs}/home/user}}"
    mapped_cmd="${{mapped_cmd//qubesdb-read \\/default-user/echo user}}"
    exec bash -c "$mapped_cmd"
else
    exit 0
fi
""")

        (mock_bin / "qvm-ls").write_text("#!/bin/bash\nif [[ \"$*\" == *--running* ]]; then exit 0; fi\necho 'standalone-work|StandaloneVM'\necho 'debian-sid|TemplateVM'\n")
        (mock_bin / "qvm-features").write_text("""#!/bin/bash
vm="$1"; feat="$2"
if [[ "$feat" == "qrexec" ]]; then echo 1; exit 0; fi
if [[ "$feat" == "os-distribution" && "$vm" == "debian-sid" ]]; then echo debian; exit 0; fi
if [[ "$feat" == "os-version" && "$vm" == "debian-sid" ]]; then echo ""; exit 0; fi
exit 1
""")
        (mock_bin / "qvm-volume").write_text("#!/bin/bash\necho 1\n")
        (mock_bin / "qvm-shutdown").write_text("#!/bin/bash\nexit 0\n")
        (mock_bin / "qvm-check").write_text("#!/bin/bash\nexit 1\n")
        (mock_bin / "qubes-prefs").write_text("#!/bin/bash\necho sys-firewall\n")
        (mock_bin / "systemctl").write_text("#!/bin/bash\nexit 1\n")
        (mock_bin / "xinput").write_text("#!/bin/bash\nexit 0\n")
        for p in mock_bin.iterdir():
            p.chmod(0o755)

        # Prepare a copy of r4.3.sh wired to our temporary scriptsdir & has_updated_qubes_version=true
        harness_r43 = td_p / "r43_test.sh"
        txt = r43_sh.read_text()
        txt = txt.replace("scriptsdir=/usr/lib/qubes", f"scriptsdir={scripts_dir}")
        txt = txt.replace("if [[ $EUID -ne 0 ]]; then", "if false; then")
        txt = txt.replace('if [ -z "$DIST_UPGRADE_LOGGED" ]; then', "if false; then")
        txt = txt.replace("has_updated_qubes_version() {", "has_updated_qubes_version() { return 0;")
        harness_r43.write_text(txt)
        harness_r43.chmod(0o755)

        env = os.environ.copy()
        env["PATH"] = f"{mock_bin}:{env['PATH']}"

        # T1: Stage 4 (--template-standalone-upgrade -y --enable-current-testing)
        r1 = subprocess.run(
            ["bash", str(harness_r43), "--template-standalone-upgrade", "-y", "--enable-current-testing"],
            env=env, capture_output=True, text=True
        )
        if not root_marker.exists() and legit_marker.exists() and "--enable-current-testing" in legit_marker.read_text():
            print(f"[PASS] T1_stage4_no_qubesincoming_privesc: root executed trusted stdin stream ({legit_marker.read_text().strip()})")
        else:
            failures += 1
            print(f"[FAIL] T1_stage4_no_qubesincoming_privesc: unpriv_user_ran_as_root={root_marker.exists()} legit_ran={legit_marker.exists()} rc={r1.returncode}")

        # T2: Stage 5 minimal-sys.py with an offline assigned PCI device whose interfaces list is empty []
        code3 = f"""
import sys, types
qa = types.ModuleType("qubesadmin")
dp = types.ModuleType("qubesadmin.device_protocol")
class DC:
    PCI_USB = "usb"
    Network = "net"
dp.DeviceCategory = DC
class DummyDev:
    interfaces = []
class DummyAss:
    device = DummyDev()
class DummyPCI:
    def get_assigned_devices(self):
        return [DummyAss()]
class DummyVM:
    name = "sys-offline-pci"
    devices = {{"pci": DummyPCI()}}
    features = {{}}
class DummyQubes:
    domains = [DummyVM()]
qa.Qubes = DummyQubes
sys.modules["qubesadmin"] = qa
sys.modules["qubesadmin.device_protocol"] = dp
exec(compile(open({str(min_py)!r}).read(), {str(min_py)!r}, "exec"), {{"__name__": "__main__"}})
"""
        r3 = subprocess.run([sys.executable, "-c", code3], capture_output=True, text=True)
        if r3.returncode == 0:
            print("[PASS] T2_stage5_empty_pci_interfaces_no_crash: minimal-sys.py handled empty interfaces cleanly")
        else:
            failures += 1
            print(f"[FAIL] T2_stage5_empty_pci_interfaces_no_crash: crashed with {r3.stderr.strip().splitlines()[-1]}")

    print(f"TOTAL_FAILURES={failures}")
    sys.exit(0 if failures == 0 else 1)

if __name__ == "__main__":
    run_tests()
