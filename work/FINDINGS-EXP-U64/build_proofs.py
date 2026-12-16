#!/usr/bin/env python3
"""Copy the EXP-U64 raw logs and scripts into tracker proof folders.

Files are copied byte for byte, except for the scrub below: lab host names,
internal paths and internal run names are replaced with neutral words.
"""
import os
import re
import shutil
import sys

L = "/srv/lanes/FINDINGS-EXP-U64"
S = f"{L}/src"
F = f"{S}/EXP-U64"
V = f"{S}/EXP-U64-ver"
T = f"{L}/tracker/proofs"

PLAIN = [
    ("/srv/lanes/EXP-U64-ver-lab", "/lab"),
    ("/srv/lanes/EXP-U64-ver/work", "/work"),
    ("/srv/lanes/EXP-U64/work", "/work"),
    ("/srv/lanes/EXP-U64-ver", "/work"),
    ("/srv/lanes/EXP-U64", "/work"),
    ("/srv/e2e/u64", "/lab"),
    ("/srv/e2e", "/lab"),
    ("/srv/qubes-lab/runs/completion-20261212", "/records"),
    ("/srv/qubes-lab/repos", "/repos"),
    ("/srv/qubes-lab/tracker", "/tracker"),
    ("qubes-lab-aws2", "build-host"),
    ("<lab-host>", "kvm-host"),
    ("EXP-U64-ver", "audit-verify"),
    ("EXP-U64", "audit"),
]
WORDS = [
    (re.compile(r"(?<![-\w.])aws4(?![\w-])"), "kvm-host"),
    (re.compile(r"(?<![-\w.])aws3(?![\w-])"), "kvm-host-2"),
    (re.compile(r"(?<![-\w.])aws2(?![\w-])"), "build-host"),
    (re.compile(r"(?<![-\w.])aws(?![\w-])"), "lab-host"),
    (re.compile(r"(?<![-\w.])lanes4(?![\w-])"), "lane-host"),
]


def scrub(data: bytes) -> bytes:
    text = data.decode("latin-1")
    for old, new in PLAIN:
        text = text.replace(old, new)
    for rx, new in WORDS:
        text = rx.sub(new, text)
    return text.encode("latin-1")


def copy(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(src, "rb") as f:
        data = f.read()
    with open(dst, "wb") as f:
        f.write(scrub(data))


def copy_dir(src_dir, dst_dir):
    for name in sorted(os.listdir(src_dir)):
        copy(os.path.join(src_dir, name), os.path.join(dst_dir, name))


P1 = f"{T}/seabios__seabios__cbfs-payload-unmeasured"
P2 = f"{T}/coreboot__coreboot__crtm-skips-bootblock-with-cbfs-verification"
P3 = f"{T}/Dasharo__edk2__dasharo-variables-measurement"
P4 = f"{T}/QubesOS__qubes-antievilmaid__srtm-seal-firmware-changes"
P5 = f"{T}/Dasharo__coreboot__q35-measured-boot-and-update-checks"

for p in (P1, P2, P3, P4, P5):
    if os.path.exists(p):
        sys.exit(f"refusing to overwrite {p}")

for run in ("A", "A-probe", "A-rsmod", "B-probe", "C-probe"):
    copy_dir(f"{V}/logs/runs/{run}", f"{P1}/logs/runs/{run}")
for name in ("compare.txt", "variants.log", "evlog-A-B.txt", "boot-host.txt",
             "boot-trace.txt", "build-host.txt", "build-A.log"):
    copy(f"{V}/logs/{name}", f"{P1}/logs/{name}")
for name in ("A.config", "A.seabios-rev", "A.cbfs-list.txt", "A-probe.cbfs-list.txt",
             "A-rsmod.cbfs-list.txt", "B-probe.cbfs-list.txt", "B-probe.cbfs-verbose.txt",
             "B-probe.fw_main_a-list.txt", "C-probe.cbfs-list.txt",
             "C-probe.cbfs-verbose.txt", "C-probe.fw_main_a-list.txt"):
    copy(f"{V}/logs/roms/{name}", f"{P1}/logs/roms/{name}")
copy(f"{V}/logs/source/src-seabios.txt", f"{P1}/logs/source/src-seabios.txt")
for name in ("build.sh", "variants.sh", "run.sh", "make-reader.sh", "compare.py",
             "evlog.py", "patchbyte.py", "probe.S", "bootorder-probe"):
    copy(f"{V}/scripts/{name}", f"{P1}/scripts/{name}")
for name in ("A.config", "B.config"):
    copy(f"{V}/scripts/configs/{name}", f"{P1}/scripts/configs/{name}")
for name in ("cb-A1-stock", "cb-A5-chain", "cb-B5-chain", "sb-arm2-stock",
             "sb-arm2-imgprobe", "sb-arm3-rev-stock", "sb-arm3-rev-imgprobe"):
    copy(f"{F}/finding-02/poc/{name}.serial.log", f"{P1}/logs/first-run/{name}.serial.log")
for name in ("cb-A2-no-oprom", "cb-A3-romstage-tamper", "cb-A4-unmeasured-cbfs"):
    copy(f"{F}/logs/{name}.serial.log", f"{P1}/logs/first-run/{name}.serial.log")

for run in ("B", "B-bbmod", "C", "C-bbmod"):
    copy_dir(f"{V}/logs/runs/{run}", f"{P2}/logs/runs/{run}")
for name in ("compare.txt", "variants.log", "build-B.log", "build-C.log"):
    copy(f"{V}/logs/{name}", f"{P2}/logs/{name}")
for name in ("B.config", "B.seabios-rev", "B.cbfs-list.txt", "B.cbfs-verbose.txt",
             "B.fw_main_a-list.txt", "B-bbmod.cbfs-list.txt", "C.config", "C.seabios-rev",
             "C.cbfs-list.txt", "C.cbfs-verbose.txt", "C.fw_main_a-list.txt",
             "C-bbmod.cbfs-list.txt"):
    copy(f"{V}/logs/roms/{name}", f"{P2}/logs/roms/{name}")
copy(f"{V}/logs/C-crtm-applied.diff", f"{P2}/logs/C-crtm-test-change.diff")
copy(f"{V}/logs/D2-design-and-source.txt", f"{P2}/logs/design-and-source.txt")
copy(f"{V}/logs/source/src-coreboot.txt", f"{P2}/logs/source/src-coreboot.txt")
for name in ("cb-B1-vboot-stock", "cb-B2-vboot-ro-bootblock", "cb-arm2-fixed-stock",
             "cb-arm2-fixed-tampered", "cb-arm3-reverted-stock"):
    copy(f"{F}/finding-01/poc/{name}.serial.log", f"{P2}/logs/first-run/{name}.serial.log")
for name in ("cb-B3-vboot-rwa-tamper", "cb-B4-vboot-rwab-tamper", "dasharo-vboot-stock",
             "dasharo-vboot-tampblock"):
    copy(f"{F}/logs/{name}.serial.log", f"{P2}/logs/first-run/{name}.serial.log")

for name in ("d30-setup-base", "d30-D2-netboot-on", "d30-D3-usb-ms-off", "d30-D4-ps2-off",
             "d30-D5-oprom-off", "d30-D6-setup-pw-set"):
    copy(f"{F}/finding-03/poc/{name}.serial.log", f"{P3}/logs/{name}.serial.log")
copy(f"{F}/finding-03/poc/d30-D6-verify-pw-prompt.log", f"{P3}/logs/d30-D6-verify-pw-prompt.log")
copy(f"{F}/finding-03/poc/Tcg2Dxe-MeasureVariables-disasm.txt",
     f"{P3}/logs/Tcg2Dxe-MeasureVariables-disasm.txt")
copy(f"{F}/logs/d30-D7-sb-real-boot.serial.log", f"{P3}/logs/d30-D7-sb-real-boot.serial.log")
copy(f"{V}/logs/f03c-sanitizer.txt", f"{P3}/logs/sortbuf-sanitizer.txt")
copy(f"{V}/scripts/sortbuf.c", f"{P3}/scripts/sortbuf.c")
for name in ("run_dasharo_setup.py", "run_dasharo_setup_matrix.py", "test_dasharo_sb_real.py"):
    copy(f"{F}/harnesses/{name}", f"{P3}/scripts/{name}")

copy_dir(f"{F}/logs/aem", f"{P4}/logs/aem")
copy(f"{F}/logs/aem-matrix-summary.json", f"{P4}/logs/aem-matrix-summary.json")
for d in ("finding-01", "finding-02"):
    for name in sorted(os.listdir(f"{F}/{d}/poc")):
        if name.startswith("AEM-") and name.endswith(".serial.log"):
            copy(f"{F}/{d}/poc/{name}", f"{P4}/logs/serial/{name}")
for name in ("aem_driver.py", "aem_vm.sh"):
    copy(f"{F}/harnesses/{name}", f"{P4}/scripts/{name}")

for name in ("d21-D1a-sha256", "d21-D1b-multibank", "d30-D1c-sha256", "d30-D1d-multibank",
             "d21-D9-romstage-tamper", "d21-D10-runtime-fum", "d21-U1-unsigned-nodrv",
             "d21-U2-unsigned-edrv", "d21-U2b-unsigned-edrv2", "d21-sb-on-u2",
             "d21-U4-testcert-signed", "d30-U3-v2-unsigned-edrv"):
    copy(f"{F}/logs/{name}.serial.log", f"{P5}/logs/{name}.serial.log")
copy(f"{F}/logs/dts-verify-artifacts.log", f"{P5}/logs/dts-verify-artifacts.log")

print("copied")
