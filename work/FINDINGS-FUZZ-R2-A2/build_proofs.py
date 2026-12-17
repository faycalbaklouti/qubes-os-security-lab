#!/usr/bin/env python3
"""Build the proof folders for the 13 Dec fuzzing round in the tracker clone.

Copies text files from the three lane directories, applying only the
replacement table below (host names, lab qube names, internal work paths and
lane labels).  Small reproducer inputs are written as hex dumps; corpora,
fuzzer artifacts and other binaries are skipped.  Prints a manifest.
"""
import os
import re
import sys
import shutil

LANE = "/srv/lanes/FINDINGS-FUZZ-R2-A2"
SRC = f"{LANE}/src"
TRK = f"{LANE}/tracker"
P = f"{TRK}/proofs"

# Ordered: longest and most specific first.
REPL = [
    ("/srv/qubes-lab/runs/completion-20261212/EXP-U20", "/srv/audit/qemu-fuzz"),
    ("/srv/qubes-lab/runs/completion-20261212/EXP-U21", "/srv/audit/qrexec-fuzz"),
    ("/srv/qubes-lab/runs/completion-20261212/EXP-U22", "/srv/audit/gui-fuzz"),
    ("/root/completion-20261212/EXP-U21", "/srv/audit/qrexec-fuzz"),
    ("/srv/qubes-lab/runs/completion-20261212", "/srv/audit"),
    ("/srv/lanes/EXP-U20", "/srv/audit/qemu-fuzz"),
    ("/srv/lanes/EXP-U21", "/srv/audit/qrexec-fuzz"),
    ("/srv/lanes/EXP-U22", "/srv/audit/gui-fuzz"),
    ("/srv/exp-u21", "/srv/audit/qrexec-fuzz/work"),
    ("/srv/exp-u20", "/srv/audit/qemu-fuzz/work"),
    ("e2e-exp-u20-hvm-dm", "test-hvm-dm"),
    ("e2e-exp-u20-hvmk", "test-hvm-kernel"),
    ("e2e-exp-u20-hvm", "test-hvm"),
    ("e2e-exp-u20-net", "test-net"),
    ("e2e-u21-k1", "test-vm"),
    ("e2e-u21-tpl", "test-template"),
    ("e2e-u21-sa", "stock-a"),
    ("e2e-u21-sb", "stock-b"),
    ("e2e-u21-a", "patched-a"),
    ("e2e-u21-b", "patched-b"),
    ("e2e-sb-persist", "stock-b-persist"),
    ("e2e-test", "test-vm"),
    ("qubes-lab-aws2", "build-host-1"),
    ("<cloud-host>", "<host>"),
    ("live-perf3bm", "live-baremetal"),
    ("perf3bm", "baremetal-host-1"),
    ("perf2bm", "baremetal-host-2"),
    ("EXPU20_", "QEMUFUZZ_"),
    ("EXP-U20", "qemu-fuzz"),
    ("EXP-U21", "qrexec-fuzz"),
    ("EXP-U22", "gui-fuzz"),
    ("exp-u20", "qemu-fuzz"),
    ("exp-u21", "qrexec-fuzz"),
    ("completion-20261212", "audit"),
]
REPL_RE = [
    (re.compile(r"\baws2\b"), "build-host-1"),
    (re.compile(r"\baws3\b"), "kvm-host-1"),
    (re.compile(r"\baws4\b"), "kvm-host-2"),
    (re.compile(r"\baws\b"), "lab-host"),
    (re.compile(r"\b172\.31\.\d{1,3}\.\d{1,3}\b"), "<ip>"),
]
REPL += [("EXP-U10", "the earlier GUI daemon audit"), ("EXP-U16", "the PCI passthrough audit")]


def scrub(text):
    for a, b in REPL:
        text = text.replace(a, b)
    for rx, b in REPL_RE:
        text = rx.sub(b, text)
    return text


def is_text(path):
    with open(path, "rb") as f:
        data = f.read()
    if b"\0" in data:
        return False
    try:
        data.decode("utf-8")
    except UnicodeDecodeError:
        return False
    return True


def hexdump(path):
    with open(path, "rb") as f:
        data = f.read()
    lines = []
    for off in range(0, len(data), 16):
        chunk = data[off:off + 16]
        hx = " ".join(f"{b:02x}" for b in chunk)
        asc = "".join(chr(b) if 32 <= b < 127 else "." for b in chunk)
        lines.append(f"{off:08x}: {hx:<47}  {asc}")
    return "\n".join(lines) + "\n"


manifest = {}
skipped = {}


def copy_file(src, dst, hex_ok=False):
    folder = dst[len(P) + 1:].split("/")[0]
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if is_text(src):
        with open(src, "r", encoding="utf-8") as f:
            text = f.read()
        with open(dst, "w", encoding="utf-8") as f:
            f.write(scrub(text))
        manifest.setdefault(folder, []).append(dst[len(P) + 1:])
    elif hex_ok and os.path.getsize(src) <= 4096:
        with open(dst + ".hex", "w") as f:
            f.write(hexdump(src))
        manifest.setdefault(folder, []).append(dst[len(P) + 1:] + ".hex")
    else:
        skipped.setdefault(folder, []).append(src[len(SRC) + 1:])


def copy_tree(src, dst, hex_ok=False, exclude=()):
    for root, dirs, files in os.walk(src):
        dirs.sort()
        for name in sorted(files):
            s = os.path.join(root, name)
            rel = os.path.relpath(s, src)
            if any(re.search(x, rel) for x in exclude):
                skipped.setdefault(dst[len(P) + 1:].split("/")[0], []).append(s[len(SRC) + 1:])
                continue
            copy_file(s, os.path.join(dst, scrub(rel)), hex_ok=hex_ok)


U20 = f"{SRC}/EXP-U20"
U21 = f"{SRC}/EXP-U21"
U22 = f"{SRC}/EXP-U22"

P1 = f"{P}/QubesOS__qubes-vmm-xen-stubdom-linux__qemu-fuzzing-2026-12-13"
P2 = f"{P}/qemu-project__qemu__ehci-invalid-qtd-pid-abort"
P3 = f"{P}/qemu-project__qemu__dma-helpers-partial-map-hang"
P4 = f"{P}/QubesOS__qubes-core-qrexec__parser-fuzzing-2026-12-13"
P5 = f"{P}/QubesOS__qubes-core-qrexec__client-hangs-after-peer-dies"
P6 = f"{P}/QubesOS__qubes-core-qubesdb__fuzz-harness-reaches-parser"
P7 = f"{P}/QubesOS__qubes-gui-daemon__gui-protocol-fuzzing-2026-12-13"
P8 = f"{P}/QubesOS__qubes-gui-daemon__stale-frame-extents-abort-and-move-loop"
P9 = f"{P}/QubesOS__qubes-gui-agent-linux__unchecked-xgetwindowattributes"
P10 = f"{P}/QubesOS__qubes-gui-daemon__handle-create-windowdata-leak"

for d in (P1, P2, P3, P4, P5, P6, P7, P8, P9, P10):
    if os.path.isdir(d):
        shutil.rmtree(d)

copy_file(f"{U20}/campaign-stats.md", f"{P1}/campaign-stats.md")
copy_tree(f"{U20}/campaign/scripts", f"{P1}/harness")
copy_tree(f"{U20}/campaign/logs", f"{P1}/build-logs")
copy_tree(f"{U20}/campaign/jobs", f"{P1}/jobs")
copy_tree(f"{U20}/campaign/smoke", f"{P1}/smoke")
copy_tree(f"{U20}/campaign/hookcheck", f"{P1}/hookcheck")
copy_file(f"{U20}/triage/triage-log.txt", f"{P1}/triage/triage-log.txt")
copy_tree(f"{U20}/triage/pipeline-test", f"{P1}/triage/pipeline-test")
copy_tree(f"{U20}/verification", f"{P1}/verification")
copy_tree(f"{U20}/logs", f"{P1}/upstream-fix-lists")
copy_tree(f"{U20}/devset/live-perf3bm", f"{P1}/devset/live-baremetal")

copy_tree(f"{U20}/finding-01/patch", f"{P2}/patch")
copy_tree(f"{U20}/finding-01/poc", f"{P2}/poc")
copy_tree(f"{U20}/finding-01/regression", f"{P2}/regression")
copy_tree(f"{U20}/finding-01/fuzzer-origin", f"{P2}/fuzzer-origin", hex_ok=True)
copy_tree(f"{U20}/triage/ehci-0d4cd798", f"{P2}/triage")

copy_tree(f"{U20}/finding-02/patch", f"{P3}/patch")
copy_tree(f"{U20}/finding-02/poc", f"{P3}/poc")
copy_tree(f"{U20}/finding-02/regression", f"{P3}/regression")
copy_tree(f"{U20}/finding-02/campaign-origin", f"{P3}/campaign-origin")

copy_tree(f"{U21}/campaigns", f"{P4}/campaigns")
copy_tree(f"{U21}/coverage", f"{P4}/coverage")
copy_tree(f"{U21}/harnesses", f"{P4}/harnesses")
copy_tree(f"{U21}/notes", f"{P4}/notes", hex_ok=True)

copy_tree(f"{U21}/finding-01/patch", f"{P5}/patch")
copy_tree(f"{U21}/finding-01/poc", f"{P5}/poc", hex_ok=True)

copy_tree(f"{U21}/finding-02/patch", f"{P6}/patch")
copy_tree(f"{U21}/finding-02/poc", f"{P6}/poc")

copy_tree(f"{U22}/evidence", f"{P7}/evidence", exclude=[r"^f02-real-xfwm4\.log$"])
copy_tree(f"{U22}/harness", f"{P7}/harness")

copy_tree(f"{U22}/finding-01/patch", f"{P8}/patch")
copy_tree(f"{U22}/finding-01/poc", f"{P8}/poc", hex_ok=True)
copy_file(f"{U22}/evidence/f02-real-xfwm4.log", f"{P8}/real-xfwm4-before-after.log")
copy_tree(f"{U22}/finding-02/patch", f"{P9}/patch")
copy_tree(f"{U22}/finding-02/poc", f"{P9}/poc", hex_ok=True)
copy_tree(f"{U22}/finding-03/patch", f"{P10}/patch")
copy_tree(f"{U22}/finding-03/poc", f"{P10}/poc", hex_ok=True)

for folder in sorted(manifest):
    print(f"== {folder}: {len(manifest[folder])} files copied, {len(skipped.get(folder, []))} skipped")
with open(f"{LANE}/proof-manifest.txt", "w") as f:
    for folder in sorted(manifest):
        f.write(f"== {folder}\n")
        for x in manifest[folder]:
            f.write(f"  {x}\n")
        for x in skipped.get(folder, []):
            f.write(f"  SKIPPED {x}\n")
print("manifest:", f"{LANE}/proof-manifest.txt")
