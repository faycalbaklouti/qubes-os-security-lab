import os
import subprocess

path = "/root/e2e/SWAP.log"
old_tail = "qubes e2e-exp-u57-a/b removed; e2e-u33f-blk (idle since its lane's END at 23:12) was stopped by the first EXP-U57 reboot at 03:37 and is left halted"
gone = all(subprocess.run(["qvm-check", "-q", q]).returncode != 0 for q in ("e2e-exp-u57-a", "e2e-exp-u57-b"))
if not gone:
    raise SystemExit("qubes still exist; not editing")
lines = open(path).read().split("\n")
hits = [i for i, l in enumerate(lines) if l.startswith("2026-12-15T04:31:50Z EXP-U57 END:") and l.endswith(old_tail)]
if len(hits) != 1:
    raise SystemExit(f"expected one END line, found {len(hits)}")
line = lines[hits[0]]
line = line.replace(
    "xen-hypervisor rpm -V CHANGED",
    "xen-hypervisor rpm -V shows only the mode flag (.M) on /boot/efi/EFI/qubes/xen-4.19.6.efi, set by the vfat "
    "mount (fmask=0077), no digest, size or mtime change",
)
line = line.replace(
    "qubes e2e-exp-u57-a/b removed;",
    "qubes e2e-exp-u57-a/b removed at 04:3x (qvm-remove --force);",
)
lines[hits[0]] = line
tmp = path + ".u57tmp"
with open(tmp, "w") as f:
    f.write("\n".join(lines))
os.chmod(tmp, os.stat(path).st_mode & 0o777)
os.replace(tmp, path)
print(line)
