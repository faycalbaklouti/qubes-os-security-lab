#!/usr/bin/python3
"""EXP-U48 method 5: run `qubes-fwupdmgr update-heads` dom0 code against one stand-in case.

Lab stubs (stated in the proof): the nested lab boots SeaBIOS, so `fwupdtool hwids` is replaced by a fixed
Heads/ThinkPad hwids text; the UpdateVM is the throwaway qube instead of `qubes-prefs updatevm`; dom0 cache and
/boot/updates are redirected to a scratch directory; the test CA stands in for the LVFS CA in every case.
With `fix-check-updatevm`, upstream's `_check_updatevm` (reads returncode before `xl list` exits) is replaced by a
version that waits, i.e. the obvious fix, so the metadata check behind it can be exercised.
"""
import hashlib
import io
import os
import shutil
import subprocess
import sys
import traceback

ARM, CASE, SRC, SCR, VM = sys.argv[1:6]
FIX_CHECK_UPDATEVM = "fix-check-updatevm" in sys.argv[6:]
REAL_PKI = "real-pki" in sys.argv[6:]
sys.path.insert(0, SRC)
import fwupd_receive_updates
import qubes_fwupd_common
import qubes_fwupd_heads
import qubes_fwupd_update
import qubes_fwupdmgr

shutil.rmtree(SCR + "/cache", ignore_errors=True)
shutil.rmtree(SCR + "/boot-updates", ignore_errors=True)
for mod in (fwupd_receive_updates, qubes_fwupd_common, qubes_fwupd_heads, qubes_fwupd_update, qubes_fwupdmgr):
    for name, val in list(vars(mod).items()):
        if isinstance(val, str) and val.startswith("/var/cache/fwupd/qubes"):
            setattr(mod, name, val.replace("/var/cache/fwupd/qubes", SCR + "/cache", 1))
        elif isinstance(val, str) and val.startswith("/boot/updates"):
            setattr(mod, name, val.replace("/boot/updates", SCR + "/boot-updates", 1))
if not REAL_PKI:
    if hasattr(fwupd_receive_updates, "FWUPD_PKI_P7B"):
        fwupd_receive_updates.FWUPD_PKI_P7B = SCR + "/pki/lvfs-ca.pem"
    fwupd_receive_updates.FWUPD_PKI = SCR + "/pki"
TRUST = getattr(fwupd_receive_updates, "FWUPD_PKI_P7B", fwupd_receive_updates.FWUPD_PKI)

HWIDS = "BiosVendor: coreboot\nBiosVersion: Heads-v0.2.1-3340-gca3541e\nFamily: ThinkPad X230\n"


def stub_hwids(self):
    self.dom0_hwids_info = HWIDS


def stub_updatevm(self):
    self.updatevm = VM


def waited_check_updatevm(self):
    return subprocess.run(["xl", "list", "--", self.updatevm], capture_output=True).returncode == 0


qubes_fwupd_heads.FwupdHeads._get_hwids = stub_hwids
qubes_fwupd_update.FwupdUpdate._specify_updatevm = stub_updatevm
if FIX_CHECK_UPDATEVM:
    qubes_fwupd_update.FwupdUpdate._check_updatevm = waited_check_updatevm
sys.stdin = io.StringIO("N\n")

print(f"=== ARM={ARM} CASE={CASE} src={SRC} trust_anchor={TRUST} updatevm={VM} "
      f"fix_check_updatevm={FIX_CHECK_UPDATEVM}", flush=True)
q = qubes_fwupdmgr.QubesFwupdmgr()
try:
    rc = q.heads_update(device="x230", metadata_url="https://fwupd.org/downloads/firmware.xml.xz")
    print(f"RESULT=returned rc={rc}", flush=True)
except SystemExit as e:
    print(f"RESULT=exit code={e.code}", flush=True)
except Exception as e:
    print(f"RESULT=refused {type(e).__name__}: {e}", flush=True)
    traceback.print_exc(limit=2)
found = False
for root, _, files in os.walk(SCR + "/boot-updates"):
    for f in files:
        p = os.path.join(root, f)
        data = open(p, "rb").read()
        found = True
        print(f"WRITTEN {p} sha256={hashlib.sha256(data).hexdigest()} content={data[:40]!r}")
if not found:
    print("WRITTEN none (nothing placed under boot-updates)")
