import pathlib

W = pathlib.Path("/srv/lanes/REV-1046-BEN-20261218/work/e2e-scripts")
E = "/srv/e2e/REV-1046-BEN-20261218"

s = (W / "inst-p855.sh").read_text()
s = s.replace(
    "# PERF-855-BEN: unattended install of the Qubes OS devel ISO (R4.4 development) into lab p855 on aws.",
    "# REV-1046-BEN-20261218: unattended install of the stock Qubes OS R4.3.2 ISO into lab r43 on aws\n"
    "# (copy of PERF-855-BEN inst-p855.sh with the R4.3.2 ISO and this lane's paths).",
)
s = s.replace("LAB=p855\n", "LAB=r43\n")
s = s.replace(
    "ISO=/srv/e2e/p855/iso/Qubes-devel.202612061907-x86_64.iso",
    "ISO=/srv/e2e/EXP-U72/iso/Qubes-R4.3.2-x86_64.iso",
)
s = s.replace("X=/srv/e2e/p855/iso/x", "X=%s/r43/x" % E)
s = s.replace("VM=/srv/e2e/$LAB/vm", "VM=%s/$LAB/vm" % E)
s = s.replace("/root/ks-post-p855.log", "/root/ks-post-r43.log")
s = s.replace("00-lab-p855.preset", "00-lab-r43.preset")
s = s.replace(
    "PERF-855-BEN nested lab p855: Qubes OS R4.4 development (devel/rdevel), installed from "
    "Qubes-devel.202612061907-x86_64.iso\n(signed by the Qubes OS Weekly Builds Signing Key "
    "9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB). Lab-only settings: hvc1 root",
    "REV-1046-BEN-20261218 nested lab r43: Qubes OS R4.3.2, installed from the stock "
    "Qubes-R4.3.2-x86_64.iso (signed by\nthe Qubes OS Release 4.3 Signing Key). Lab-only settings: hvc1 root",
)
left = [l for l in s.splitlines() if "p855" in l and "PERF-855-BEN inst-p855.sh" not in l]
assert not left, left
(W / "inst-r43.sh").write_text(s)

b = (W / "boot-lab-p855.sh").read_text()
old_head = 'LABNAME="${1:?usage: boot-lab-r44dev.sh <labname>}"\nVM="/srv/e2e/$LABNAME/vm"'
assert old_head in b
b = b.replace(old_head, 'LABNAME="${1:?usage: boot-lab.sh <labname>}"\nVM="%s/$LABNAME/vm"' % E)
b = b.replace("python3 /srv/e2e/p855/scripts/unlock-wait-r44dev.py", "python3 %s/scripts/unlock-wait.py" % E)
b = b.replace('echo "BOOTING_QUBES_R4.4_DEVEL lab=', 'echo "BOOTING_QUBES lab=')
b = (
    "#!/bin/bash\n# REV-1046-BEN-20261218: copy of PERF-855-BEN boot-lab-p855.sh with this lane's lab directory\n"
    "# (/srv/e2e/REV-1046-BEN-20261218/<labname>/vm/<labname>.qcow2); same machine, guest RAM not KSM-mergeable.\n"
    + b.split("\n", 1)[1]
)
assert "unlock-wait.py" in b and "p855/scripts" not in b
(W / "boot-lab.sh").write_text(b)
(W / "unlock-wait.py").write_text((W / "unlock-wait-r44dev.py").read_text())

for name in ("ui.py", "wait-region.py"):
    t = (W / name).read_text()
    t2 = t.replace('vm = f"/srv/e2e/{lab}/vm"', 'vm = f"%s/{lab}/vm"' % E)
    assert t2 != t, name
    (W / name).write_text(t2)

h = (W / "hvc1-exec.py").read_text()
h = h.replace(
    "# PERF-855-BEN: run one shell command in the p855 lab dom0 over the hvc1 console (root getty).\n"
    "# usage: hvc1-exec.py '<command>' [timeout]",
    "# REV-1046-BEN-20261218 copy of PERF-855-BEN hvc1-exec.py: run one shell command in a lab dom0 over hvc1.\n"
    "# usage: hvc1-exec.py <lab> '<command>' [timeout]",
)
h = h.replace(
    "cmd = sys.argv[1]\nlimit = float(sys.argv[2]) if len(sys.argv) > 2 else 60",
    "lab = sys.argv[1]\ncmd = sys.argv[2]\nlimit = float(sys.argv[3]) if len(sys.argv) > 3 else 60",
)
h = h.replace('s.connect("/srv/e2e/p855/vm/hvc1.sock")', 's.connect("%s/%%s/vm/hvc1.sock" %% lab)' % E)
assert "lab = sys.argv[1]" in h and '/vm/hvc1.sock" % lab' in h
(W / "hvc1-exec.py").write_text(h)

for n in ("inst-p855.sh", "boot-lab-p855.sh", "unlock-wait-r44dev.py"):
    (W / n).unlink()
print(sorted(p.name for p in W.iterdir()))
