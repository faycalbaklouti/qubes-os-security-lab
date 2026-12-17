#!/usr/bin/python3
"""Run the dom0 side of `qubes-fwupdmgr update-heads` from one code arm against one stand-in case.

Lab substitutions, stated in the proof: `fwupdtool hwids` returns a fixed Heads/ThinkPad X230 text (the host runs a
vendor BIOS); the UpdateVM is the throwaway qube instead of the `updatevm` pref; dom0's cache and /boot/updates are
redirected to a scratch directory; case G uses a test CA in place of the LVFS CA, every other case dom0's real PKI;
the archive download gets the `--filter-escape-chars` that R4.3's qvm-run requires next to `--color-output` (the
upstream command lacks it, a separate bug). The reboot prompt is answered "N".
"""

import hashlib
import io
import os
import shutil
import subprocess
import sys
import traceback

ARM, CASE, SRC, SCR, VM = sys.argv[1:6]
REAL_PKI = "real-pki" in sys.argv[6:]
sys.path.insert(0, SRC)
import fwupd_receive_updates  # noqa: E402
import qubes_fwupd_common  # noqa: E402
import qubes_fwupd_heads  # noqa: E402
import qubes_fwupd_update  # noqa: E402
import qubes_fwupdmgr  # noqa: E402

shutil.rmtree(SCR, ignore_errors=True)
os.makedirs(SCR)
for mod in (fwupd_receive_updates, qubes_fwupd_common, qubes_fwupd_heads, qubes_fwupd_update, qubes_fwupdmgr):
    for name, val in list(vars(mod).items()):
        if isinstance(val, str) and val.startswith("/var/cache/fwupd/qubes"):
            setattr(mod, name, val.replace("/var/cache/fwupd/qubes", SCR + "/cache", 1))
        elif isinstance(val, str) and val.startswith("/boot/updates"):
            setattr(mod, name, val.replace("/boot/updates", SCR + "/boot-updates", 1))
if not REAL_PKI:
    shutil.copytree("/root/e2e/u48f/art/pki", SCR + "/pki")
    fwupd_receive_updates.FWUPD_PKI = SCR + "/pki"
    if hasattr(fwupd_receive_updates, "FWUPD_PKI_P7B"):
        fwupd_receive_updates.FWUPD_PKI_P7B = SCR + "/pki/lvfs-ca.pem"
TRUST = getattr(fwupd_receive_updates, "FWUPD_PKI_P7B", fwupd_receive_updates.FWUPD_PKI)


def stub_hwids(self):
    self.dom0_hwids_info = "BiosVendor: coreboot\nBiosVersion: Heads-v0.2.1-3340-gca3541e\nFamily: ThinkPad X230\n"


def stub_updatevm(self):
    self.updatevm = VM


real_popen = subprocess.Popen


def popen(cmd, *args, **kwargs):
    if cmd[:1] == ["qvm-run"] and "--color-output=31" in cmd and "--filter-escape-chars" not in cmd:
        cmd = [cmd[0], "--filter-escape-chars", *cmd[1:]]
    return real_popen(cmd, *args, **kwargs)


qubes_fwupd_heads.FwupdHeads._get_hwids = stub_hwids
qubes_fwupd_update.FwupdUpdate._specify_updatevm = stub_updatevm
subprocess.Popen = popen
sys.stdin = io.StringIO("N\n")

print(f"=== harness arm={ARM} case={CASE} trust={TRUST} updatevm={VM} src={SRC}", flush=True)
q = qubes_fwupdmgr.QubesFwupdmgr()
try:
    rc = q.heads_update(device="x230", metadata_url="https://fwupd.org/downloads/firmware.xml.xz")
    print(f"RESULT=returned rc={rc}", flush=True)
except SystemExit as e:
    print(f"RESULT=exit code={e.code}", flush=True)
except Exception as e:  # noqa: BLE001 - the refusal is the observation
    print(f"RESULT=refused {type(e).__name__}: {e}", flush=True)
    traceback.print_exc(limit=1)
written = False
for root, _, files in os.walk(SCR + "/boot-updates"):
    for f in files:
        path = os.path.join(root, f)
        data = open(path, "rb").read()
        written = True
        print(f"WRITTEN {path.replace(SCR, '<scratch>')} sha256={hashlib.sha256(data).hexdigest()[:16]} content={data[:40]!r}")
if not written:
    print("WRITTEN none (nothing under <scratch>/boot-updates)")
