#!/usr/bin/env python3
"""Assemble proof/QubesOS__qubes-core-admin-linux__255-uki from the lane logs (scrubbed, ANSI stripped)."""
import pathlib, re, shutil, glob, os
W = pathlib.Path("/srv/qubes-lab/runs/REV-255-UKI")
P = W / "proof" / "QubesOS__qubes-core-admin-linux__255-uki"
if P.exists():
    shutil.rmtree(P)
for d in ("logs", "logs/console", "scripts", "patches"):
    (P / d).mkdir(parents=True, exist_ok=True)
ANSI = re.compile(r"\x1b\[[0-9;?]*[ -/]*[@-~]|\x1b[()][AB012]|\x1b[=>]|\x1b\[=3h")
def scrub(s):
    s = ANSI.sub("", s).replace("\r", "")
    s = re.sub(r"ip-\d+-\d+-\d+-\d+(-lab1-mux)?", "lab-host", s)
    s = re.sub(r"\b(lab-host[0-9]?|lab-host)\b", "lab-host", s)
    s = s.replace("LAB-PASSPHRASE", "LAB-PASSPHRASE")
    s = re.sub(r"\n{3,}", "\n\n", s)
    return s
def put(src, dst):
    t = pathlib.Path(src).read_text(errors="replace")
    (P / dst).write_text(scrub(t))
L = W / "logs"
# per-arm logs and results, and a summary recomputed from the result files
rows = []
order = [l.split()[0] for l in (L / "arms-summary.txt").read_text().splitlines() if l and not l.startswith("#") and " " in l]
for name in order:
    res = (L / f"arm-{name}.result").read_text() if (L / f"arm-{name}.result").exists() else ""
    m = re.search(r"RESULT ([A-Z0-9_]+)", res)
    got = m.group(1) if m else "?"
    line = next(l for l in (L / "arms-summary.txt").read_text().splitlines() if l.startswith(name + " "))
    exp = re.search(r"expected=([A-Z0-9_]+)", line).group(1)
    rd = re.search(r"initrd_bytes=([0-9?]+)", line)
    td = re.search(r"testdisk=(\d)", line).group(1)
    rows.append(f"{name} testdisk={td} expected={exp} got={got} initrd_bytes={rd.group(1) if rd else '?'} {'OK' if got == exp else 'MISMATCH'}")
    put(L / f"arm-{name}.txt", f"logs/arm-{name}.txt")
    c = L / f"arm-{name}-com1.log"
    if c.exists():
        put(c, f"logs/console/arm-{name}-com1.log")
(P / "logs/arms-summary.txt").write_text("\n".join(rows) + "\n")
for f in ["arms-dom0.txt", "45-s1-build-ukis.txt", "20-build.txt", "21-build-rpms.txt", "40-p1-kernel-grubefi.txt", "41-p1b-kernel.txt",
          "44c-mk-testdisk-host-osrelease.txt", "46-lab-autostart-off.txt", "47-mk-esp.txt", "60-btrfs.txt", "64-btrfs-results.txt",
          "30-btrfs-iso.txt", "31-btrfs-install-start.txt", "63-btrfs-offline-edit.txt", "shellcheck.txt"]:
    if (L / f).exists():
        put(L / f, f"logs/{f}")
# the UEFI attempts that could not reach the initramfs, kept for the record
(P / "logs/earlier-attempts").mkdir(exist_ok=True)
for f in glob.glob(str(L / "arm-*attempt*")) + glob.glob(str(L / "arms-summary-attempt*")):
    put(f, f"logs/earlier-attempts/{os.path.basename(f)}")
for f in sorted(glob.glob(str(W / "bin/*"))):
    if os.path.isfile(f) and not f.endswith((".png",)):
        put(f, f"scripts/{os.path.basename(f)}")
for f in glob.glob(str(W / "planned/*.patch")) + glob.glob(str(W / "planned/*.diff")):
    put(f, f"patches/{os.path.basename(f)}")
print("\n".join(rows))
tot = sum(p.stat().st_size for p in P.rglob("*") if p.is_file())
print("files:", sum(1 for p in P.rglob("*") if p.is_file()), "bytes:", tot)
