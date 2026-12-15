#!/usr/bin/env python3
"""
Defensive reproducer & regression suite for EXP-U13-03:
rustybird/qubes-split-dm-crypt dom0/bin/qvm-block-split
  Case 1: Untrusted backend VM (/qubes-block-devices/<dev>/desc) spoofing
          USED BY in `qvm-block list` -> `qvm-block-split detach` kills victim VM!
  Case 2: `--ro` multi-VM attachment (`vm1 (...), vm2 (...)`) -> `detach` leaves
          vm1 attached and `split-dm-crypt.Unmap` hangs infinitely!
  Case 3: Aborted unlock (`SendKey` failure with `--key-file`) -> leaks running
          `HEADER_DISP` (holding copied keyfile in RAM) and stranded `DEV_DISP`!
  Case 4: Normal `attach` + `detach` regression check.
"""
import argparse
import json
import os
import string
import subprocess
import sys
import tempfile
from pathlib import Path


def write_qubes_harness(work: Path):
    bin_dir = work / "bin"
    py_dir = work / "pylib"
    bin_dir.mkdir()
    (py_dir / "qubesadmin").mkdir(parents=True)
    state_file = work / "qubes_state.json"

    # Realistic Qubes 4.3.2 BlockDevice._sanitize + DeviceInfo.description + print_table (`column -t`)
    (py_dir / "qubesadmin/exc.py").write_text("""
class QubesException(Exception):
    pass
""")
    (py_dir / "qubesadmin/__init__.py").write_text(f"""
import json, os, string
from pathlib import Path
from . import exc

STATE_PATH = Path({str(state_file)!r})

def sanitize_qdb_desc(raw: str):
    safe = set(string.ascii_letters + string.digits + "()+,-.:=_/ ")
    desc = "".join(c if c in safe else "_" for c in raw)
    model, _, label = desc.partition(" ")
    serial = model.replace("_", " ").strip() if model else "unknown"
    name = label.replace("_", " ")[1:-1].strip() if label[1:-1] else "unknown"
    prod = name if name != "unknown" else (serial if serial != "unknown" else "unknown block device")
    return name, serial, prod

class _DevInfo:
    def __init__(self, backend_name, port_id, qdb_desc):
        self.port_id = port_id
        self.name, self.serial, prod = sanitize_qdb_desc(qdb_desc)
        self.description = f"BLOCK device: hosted by {{backend_name}} {{prod}}"

class _Asn:
    def __init__(self, backend_name, port_id, options):
        self.backend_domain = None
        self.backend_name = backend_name
        self.port_id = port_id
        self.options = options

class _BlockColl:
    def __init__(self, vm_name, state):
        self._vm = vm_name
        self._state = state
    def get_exposed_devices(self):
        vm_d = self._state["vms"].get(self._vm, {{}})
        if not vm_d.get("running"):
            return []
        return [
            _DevInfo(self._vm, pid, d["qdb_desc"])
            for pid, d in sorted(vm_d.get("exposed", {{}}).items())
        ]
    def get_attached_devices(self):
        vm_d = self._state["vms"].get(self._vm, {{}})
        if not vm_d.get("running"):
            return []
        return [
            _Asn(a["backend"], a["port_id"], a.get("options", {{}}))
            for a in vm_d.get("attached", [])
        ]

class _VM:
    def __init__(self, name, state):
        self.name = name
        self._state = state
        self.devices = {{"block": _BlockColl(name, state)}}
    def is_running(self):
        return bool(self._state["vms"].get(self.name, {{}}).get("running"))

class _Domains:
    def __init__(self, state):
        self._state = state
    def __getitem__(self, name):
        if name not in self._state["vms"]:
            raise exc.QubesException(f"No such domain: {{name}}")
        return _VM(name, self._state)
    def __iter__(self):
        for name in sorted(self._state["vms"]):
            yield _VM(name, self._state)

class Qubes:
    def __init__(self):
        self._state = json.loads(STATE_PATH.read_text())
        self.domains = _Domains(self._state)
""")

    # Mock dom0 CLI tools (`qvm-block`, `qvm-create`, `qvm-start`, `qvm-kill`, `qvm-run`, `qvm-prefs`, `qubes-prefs`)
    (bin_dir / "qvm-block").write_text(f"""#!{sys.executable}
import json, subprocess, sys
from pathlib import Path
sys.path.insert(0, {str(py_dir)!r})
import qubesadmin

STATE = Path({str(state_file)!r})
st = json.loads(STATE.read_text())
cmd = sys.argv[1]
if cmd == "list":
    backends = sys.argv[2:] or sorted(st["vms"].keys())
    rows = []
    for b in backends:
        vm = st["vms"].get(b)
        if not vm or not vm.get("running"):
            continue
        for pid, d in sorted(vm.get("exposed", {{}}).items()):
            _, _, prod = qubesadmin.sanitize_qdb_desc(d["qdb_desc"])
            desc = f"BLOCK device: hosted by {{b}} {{prod}}"
            fronts = []
            for f_name, f_vm in sorted(st["vms"].items()):
                if not f_vm.get("running"):
                    continue
                for a in f_vm.get("attached", []):
                    if a["backend"] == b and a["port_id"] == pid:
                        opts = ", ".join(f"{{k}}={{v}}" for k, v in a.get("options", {{}}).items())
                        fronts.append(f"{{f_name}} ({{opts}})" if opts else f_name)
            rows.append((f"{{b}}:{{pid}}", desc, ", ".join(fronts)))
    if rows:
        sep = chr(31)
        payload = "\\n".join(sep.join(r) for r in rows) + "\\n"
        p = subprocess.Popen(["column", "-t", "-s", sep], stdin=subprocess.PIPE)
        p.communicate(payload.encode())
    sys.exit(0)
elif cmd == "attach":
    args = sys.argv[2:]
    opts = {{"frontend-dev": "xvdi"}}
    ro = False
    pos = []
    i = 0
    while i < len(args):
        if args[i] == "--option":
            k, v = args[i+1].split("=", 1)
            opts[k] = v
            i += 2
        elif args[i] == "--ro":
            opts["read-only"] = "yes"
            ro = True
            i += 1
        else:
            pos.append(args[i])
            i += 1
    dest, spec = pos
    b, pid = spec.split(":", 1)
    st["vms"][dest].setdefault("attached", []).append({{"backend": b, "port_id": pid, "options": opts}})
    st["events"].append(f"attach:{{spec}}->{{dest}}")
    STATE.write_text(json.dumps(st))
elif cmd == "detach":
    dest, spec = sys.argv[2], sys.argv[3]
    b, pid = spec.split(":", 1)
    att = st["vms"][dest].get("attached", [])
    new_att = [a for a in att if not (a["backend"] == b and a["port_id"] == pid)]
    if len(new_att) == len(att):
        sys.exit(1)
    st["vms"][dest]["attached"] = new_att
    st["events"].append(f"detach:{{spec}}->{{dest}}")
    STATE.write_text(json.dumps(st))
""")

    (bin_dir / "qubes-prefs").write_text(f"""#!{sys.executable}
print("fedora-41-dvm")
""")
    (bin_dir / "qvm-prefs").write_text(f"""#!{sys.executable}
import json, sys
from pathlib import Path
st = json.loads(Path({str(state_file)!r}).read_text())
vm, prop = sys.argv[1], sys.argv[2]
if prop == "label":
    print("red")
elif prop == "klass":
    print(st["vms"].get(vm, {{}}).get("klass", "AppVM"))
""")
    (bin_dir / "qvm-create").write_text(f"""#!{sys.executable}
import json, sys
from pathlib import Path
STATE = Path({str(state_file)!r})
st = json.loads(STATE.read_text())
name = sys.argv[-1]
if name in st["vms"]:
    sys.exit(1)
st["vms"][name] = {{"running": False, "klass": "DispVM", "exposed": {{}}, "attached": [], "has_keyfile": False}}
st["events"].append(f"create:{{name}}")
STATE.write_text(json.dumps(st))
""")
    (bin_dir / "qvm-start").write_text(f"""#!{sys.executable}
import json, sys
from pathlib import Path
STATE = Path({str(state_file)!r})
st = json.loads(STATE.read_text())
name = sys.argv[-1]
st["vms"][name]["running"] = True
st["events"].append(f"start:{{name}}")
STATE.write_text(json.dumps(st))
""")
    (bin_dir / "qvm-kill").write_text(f"""#!{sys.executable}
import json, sys
from pathlib import Path
STATE = Path({str(state_file)!r})
st = json.loads(STATE.read_text())
name = sys.argv[-1]
if name in st["vms"]:
    st["vms"][name]["running"] = False
    if st["vms"][name].get("klass") == "DispVM":
        del st["vms"][name]
st["events"].append(f"kill:{{name}}")
STATE.write_text(json.dumps(st))
""")
    (bin_dir / "qvm-run").write_text(f"""#!{sys.executable}
import json, sys
from pathlib import Path
STATE = Path({str(state_file)!r})
st = json.loads(STATE.read_text())
args = sys.argv[1:]
is_service = "--service" in args
clean = [a for a in args if a not in ("--no-color-output", "--no-color-stderr", "--pass-io", "--service")]
if clean[0] == "--user":
    clean = clean[2:]
vm, cmd = clean[0], clean[1]
st["events"].append(f"run:{{vm}}:{{cmd}}")

if cmd.startswith("split-dm-crypt.ReceiveHeader"):
    _ = sys.stdin.buffer.read()
    STATE.write_text(json.dumps(st))
elif cmd == "split-dm-crypt.ReceiveKeyfile":
    data = sys.stdin.buffer.read()
    st["vms"][vm]["has_keyfile"] = len(data) > 0
    STATE.write_text(json.dumps(st))
elif cmd.startswith("split-dm-crypt.SendHeader"):
    STATE.write_text(json.dumps(st))
    sys.stdout.buffer.write(b"H" * 16)
elif cmd.startswith("split-dm-crypt.SendKey"):
    STATE.write_text(json.dumps(st))
    if st.get("fail_sendkey"):
        sys.exit(1)
    print("aes-xts-plain64 " + ("a" * 64) + " 32768")
elif cmd.startswith("split-dm-crypt.Map"):
    _ = sys.stdin.buffer.read()
    st["vms"][vm].setdefault("exposed", {{}})["dm-0"] = {{"qdb_desc": "dm (split-dm-crypt)"}}
    STATE.write_text(json.dumps(st))
elif cmd == "split-dm-crypt.Unmap":
    # Real Unmap loops `dmsetup remove split-dm-crypt || sleep 1` while device is still open/attached to any VM!
    in_use = any(
        f["running"] and any(a["backend"] == vm and a["port_id"] == "dm-0" for a in f.get("attached", []))
        for f in st["vms"].values()
    )
    if in_use:
        st["events"].append(f"unmap_busy_hang:{{vm}}")
        STATE.write_text(json.dumps(st))
        import time
        time.sleep(10)
        sys.exit(124)
    st["vms"][vm].get("exposed", {{}}).pop("dm-0", None)
    STATE.write_text(json.dumps(st))
else:
    STATE.write_text(json.dumps(st))
""")

    for p in bin_dir.iterdir():
        p.chmod(0o755)

    env = dict(os.environ)
    env["PATH"] = f"{bin_dir}:{env.get('PATH', '/usr/bin:/bin')}"
    env["PYTHONPATH"] = f"{py_dir}:{env.get('PYTHONPATH', '')}"
    return state_file, env


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--tree", type=Path, required=True)
    args = ap.parse_args()
    qbs = args.tree / "dom0/bin/qvm-block-split"
    failures = []

    with tempfile.TemporaryDirectory() as td:
        work = Path(td)
        state_file, env = write_qubes_harness(work)

        # --- Case 1a: Non-DispVM AppVM attached directly + BRE regex metacharacter match -> detach qvm-kills persistent AppVM! ---
        state_file.write_text(json.dumps({
            "vms": {
                "sysXusb": {
                    "running": True,
                    "klass": "AppVM",
                    "exposed": {"sda": {"qdb_desc": "USB (Disk)"}},
                    "attached": [],
                },
                "sys.usb": {
                    "running": True,
                    "klass": "AppVM",
                    "exposed": {},
                    "attached": [],
                },
                "work-appvm": {
                    "running": True,
                    "klass": "AppVM",
                    "exposed": {"dm-0": {"qdb_desc": "lvm (split-dm-crypt)"}},
                    "attached": [{"backend": "sysXusb", "port_id": "sda", "options": {"frontend-dev": "xvdi"}}],
                },
            },
            "events": [],
        }))
        res1 = subprocess.run([str(qbs), "detach", "sysXusb:sda"], env=env, capture_output=True, text=True)
        st1 = json.loads(state_file.read_text())
        appvm_killed = "kill:work-appvm" in st1["events"]
        print(f"[Case 1a: detach against directly-attached persistent AppVM] rc={res1.returncode} persistent_appvm_killed={appvm_killed}")
        if appvm_killed or res1.returncode == 0:
            failures.append("Case 1a")

        # --- Case 1b: Stranded dm-device-disp without dm-0 cannot be detached by `qvm-block-split detach` ---
        state_file.write_text(json.dumps({
            "vms": {
                "sys-usb": {
                    "running": True,
                    "klass": "AppVM",
                    "exposed": {"sda": {"qdb_desc": "USB (Disk)"}},
                    "attached": [],
                },
                "dm-device-disp7777": {
                    "running": True,
                    "klass": "DispVM",
                    "exposed": {},
                    "attached": [{"backend": "sys-usb", "port_id": "sda", "options": {"frontend-dev": "xvds"}}],
                },
            },
            "events": [],
        }))
        res1b = subprocess.run([str(qbs), "detach", "sys-usb:sda"], env=env, capture_output=True, text=True)
        st1b = json.loads(state_file.read_text())
        still_stranded = "dm-device-disp7777" in st1b["vms"]
        print(f"[Case 1b: detach recovery of unmapped dm-device-disp] rc={res1b.returncode} dispvm_still_stranded={still_stranded}")
        if still_stranded or res1b.returncode != 0:
            failures.append("Case 1b")

        # --- Case 2: `--ro` dm_dev attached to two VMs (work1 & work2) -> detach hangs in Unmap ---
        state_file.write_text(json.dumps({
            "vms": {
                "sys-usb": {
                    "running": True,
                    "klass": "AppVM",
                    "exposed": {"sda": {"qdb_desc": "USB (Disk)"}},
                    "attached": [],
                },
                "dm-device-disp1111": {
                    "running": True,
                    "klass": "DispVM",
                    "exposed": {"dm-0": {"qdb_desc": "dm (split-dm-crypt)"}},
                    "attached": [{"backend": "sys-usb", "port_id": "sda", "options": {"frontend-dev": "xvds", "read-only": "yes"}}],
                },
                "work1": {
                    "running": True,
                    "klass": "AppVM",
                    "exposed": {},
                    "attached": [{"backend": "dm-device-disp1111", "port_id": "dm-0", "options": {"frontend-dev": "xvdi", "read-only": "yes"}}],
                },
                "work2": {
                    "running": True,
                    "klass": "AppVM",
                    "exposed": {},
                    "attached": [{"backend": "dm-device-disp1111", "port_id": "dm-0", "options": {"frontend-dev": "xvdi", "read-only": "yes"}}],
                },
            },
            "events": [],
        }))
        import signal
        proc2 = subprocess.Popen([str(qbs), "detach", "sys-usb:sda"], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, start_new_session=True)
        try:
            proc2.communicate(timeout=3)
            timed_out2 = False
            rc2 = proc2.returncode
        except subprocess.TimeoutExpired:
            os.killpg(proc2.pid, signal.SIGKILL)
            proc2.wait()
            timed_out2 = True
            rc2 = -1
        st2 = json.loads(state_file.read_text())
        hung2 = timed_out2 or "unmap_busy_hang:dm-device-disp1111" in st2["events"] or "dm-device-disp1111" in st2["vms"]
        print(f"[Case 2: multi-VM --ro detach] rc={rc2} hung_or_left_attached={hung2}")
        if hung2 or rc2 != 0:
            failures.append("Case 2")

        # --- Case 3: Aborted unlock (SendKey fails after --key-file copied) -> leaks HEADER_DISP + DEV_DISP ---
        keyfile = work / "secret.key"
        keyfile.write_bytes(b"DOM0_MASTER_KEYFILE_SECRET")
        state_file.write_text(json.dumps({
            "vms": {
                "sys-usb": {
                    "running": True,
                    "klass": "AppVM",
                    "exposed": {"sda": {"qdb_desc": "USB (Encrypted)"}},
                    "attached": [],
                },
                "vault": {"running": True, "klass": "AppVM", "exposed": {}, "attached": []},
            },
            "fail_sendkey": True,
            "events": [],
        }))
        res3 = subprocess.run(
            [str(qbs), "attach", f"--key-file={keyfile}", "vault", "sys-usb:sda"],
            env=env,
            capture_output=True,
            text=True,
        )
        st3 = json.loads(state_file.read_text())
        leaked_disps = [k for k in st3["vms"] if k.startswith("dm-")]
        leaked_keyfile_vms = [k for k, v in st3["vms"].items() if v.get("has_keyfile")]
        print(f"[Case 3: aborted unlock cleanup] rc={res3.returncode} leaked_dispvms={leaked_disps} leaked_keyfile_in_ram={leaked_keyfile_vms}")
        if res3.returncode == 0 or leaked_disps or leaked_keyfile_vms:
            failures.append("Case 3")

        # --- Case 4 (Regression): full `attach` + `detach` lifecycle ---
        state_file.write_text(json.dumps({
            "vms": {
                "sys-usb": {
                    "running": True,
                    "klass": "AppVM",
                    "exposed": {"sda": {"qdb_desc": "USB (Encrypted)"}},
                    "attached": [],
                },
                "vault": {"running": True, "klass": "AppVM", "exposed": {}, "attached": []},
            },
            "fail_sendkey": False,
            "events": [],
        }))
        res4a = subprocess.run([str(qbs), "attach", "vault", "sys-usb:sda"], env=env, capture_output=True, text=True)
        st4a = json.loads(state_file.read_text())
        vault_att = st4a["vms"]["vault"]["attached"]
        res4b = subprocess.run([str(qbs), "detach", "sys-usb:sda"], env=env, capture_output=True, text=True)
        st4b = json.loads(state_file.read_text())
        reg_ok = (
            res4a.returncode == 0
            and len(vault_att) == 1
            and vault_att[0]["port_id"] == "dm-0"
            and res4b.returncode == 0
            and st4b["vms"]["vault"]["attached"] == []
            and not [k for k in st4b["vms"] if k.startswith("dm-")]
        )
        print(f"[Case 4: regression attach + detach] rc_attach={res4a.returncode} rc_detach={res4b.returncode} PASS={reg_ok}")
        if not reg_ok:
            failures.append("Case 4 (regression)")

    if failures:
        print(f"OVERALL: FAIL ({', '.join(failures)})")
        sys.exit(1)
    print("OVERALL: PASS (all 3 spoofing/hang/leak bugs fixed & regression clean)")


if __name__ == "__main__":
    main()
