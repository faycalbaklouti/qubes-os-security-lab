#!/usr/bin/env python3
import pathlib
import re
import shutil
import sys

SRC = pathlib.Path("/srv/lanes/FINDINGS-EXP-U59/src")
FIN = SRC / "EXP-U59"
VER = SRC / "EXP-U59-ver"
TRK = pathlib.Path("/srv/lanes/FINDINGS-EXP-U59/tracker")
REPORT = pathlib.Path("/srv/lanes/FINDINGS-EXP-U59/tmp/build-report.txt")

WHX = TRK / "proofs/Whonix__qubes-whonix__uplink-without-firewall"
MIN = TRK / "proofs/QubesOS__qubes-core-agent-linux__minimal-template-firewall-qubes"
CMP = TRK / "proofs/QubesOS__templates__debian-minimal-gnome-comparison"

# Ordered: the longer and more specific patterns first.
SECOND_RUN = [
    ("/root/e2e/exp-u59-ver", "/root/test"),
    ("e2e-exp-u59-ver-gwt", "gateway-template"),
    ("e2e-exp-u59-ver-gw", "gateway"),
    ("e2e-exp-u59-ver-ws", "workstation"),
    ("e2e-exp-u59-ver-up", "uplink"),
    ("(EXP-U12-01 scope on whonix-workstation-18)", "(scope check on whonix-workstation-18)"),
    ("u59v", "test"),
]
FIRST_RUN_QUBES = [
    ("ssh perf2bm bash", "ssh dom0 bash"),
    ("e2e-exp-u59-d13min-tpl", "template-d13min"),
    ("e2e-exp-u59-f44min-tpl", "template-f44min"),
    ("e2e-exp-u59-wg-tpl", "gateway-template"),
    ("e2e-exp-u59-ws-tpl", "workstation-template"),
    ("e2e-exp-u59-wup", "uplink"),
    ("e2e-exp-u59-wg", "gateway"),
    ("e2e-exp-u59-ws", "workstation"),
    ("e2e-exp-u59-fw-d13", "fw-d13"),
    ("e2e-exp-u59-fw-f44", "fw-f44"),
    ("e2e-exp-u59-net-d13", "net-d13"),
    ("e2e-exp-u59-net-f44", "net-f44"),
    ("e2e-exp-u59-cli", "client"),
    ("e2e-exp-u59-up", "uplink"),
]
RULES = [
    ("/root/e2e/exp-u59", "/root/test"),
    ("/root/e2e/", "/root/test/"),
    ("/srv/lanes/EXP-U40/tmp/inv", "/scratch/tmp/inv"),
    ("aws4-lab-dom0", "dom0"),
    ("AWS4_CLEAN", "DOM0_CLEAN"),
    ("EXP-U59 END", "END"),
    ("(EXP-U27-02)", "(qubes-issues#2248)"),
    ("(EXP-11352)", "(qubes-issues#11352)"),
    ("e2e-exp-u59-", "test-"),
    ("e2e-exp-u59", "test"),
    ("qubes-lab-aws2", "a build host"),
    ("u59", "tst"),
    ("U59", "TST"),
]

FORBIDDEN = re.compile(
    r"perf2bm|perf3bm|aws[0-9]?-lab|aws[234]\b|AWS4|e2e1|lab2-dom0|lab3-dom0|qubes-lab|"
    r"EXP-U[0-9]|EXP-11352|e2e-exp|[uU]59|/srv/lanes|/srv/qubes-lab|/root/e2e|"
    r"44\.255\.58\.149|3\.81\.24\.164|54\.145\.69\.244|16\.148\.201\.169|162\.19\.99\.30|"
    r"198\.244\.200\.57|5\.222\.87\.173"
)

report = []
failures = []


MACHINE_ID = re.compile(r"systemd\.machine_id=[0-9a-f]{32}")


def scrub(text, rules=None):
    counts = {}
    for old, new in (rules or []) + RULES:
        n = text.count(old)
        if n:
            counts[old] = n
            text = text.replace(old, new)
    text, n = MACHINE_ID.subn("systemd.machine_id=<redacted>", text)
    if n:
        counts["systemd.machine_id"] = n
    return text, counts


def put(src, dst, rules=None):
    data = src.read_bytes()
    try:
        text = data.decode("utf-8")
    except UnicodeDecodeError:
        text = data.decode("latin-1")
        report.append(f"WARN latin-1 decode {src}")
    new, counts = scrub(text, rules)
    for m in FORBIDDEN.finditer(new):
        line = new[: m.start()].count("\n") + 1
        failures.append(f"{dst}:{line}: {m.group(0)!r}")
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_bytes(new.encode("utf-8"))
    if counts:
        report.append(f"{dst.relative_to(TRK)}: " + ", ".join(f"{k!r} x{v}" for k, v in counts.items()))


def name_map(name):
    new, _ = scrub(name)
    return new


def copy_tree(src_dir, dst_dir, rules=None, skip_ext=(".pcap",)):
    for p in sorted(src_dir.rglob("*")):
        if p.is_dir() or p.suffix in skip_ext:
            continue
        rel = p.relative_to(src_dir)
        put(p, dst_dir / name_map(str(rel)), rules)


pp = VER / "proof-for-publish/Whonix__qubes-whonix__uplink-without-firewall"
copy_tree(pp / "logs", WHX / "logs")
copy_tree(pp / "scripts", WHX / "scripts")
put(VER / "logs/01-upstream-heads.txt", WHX / "logs/upstream-heads.txt")
put(VER / "logs/02-code-read.txt", WHX / "logs/upstream-code-read.txt")
put(VER / "logs/lab/postchecks.txt", WHX / "logs/postchecks.txt", SECOND_RUN)
put(VER / "scripts/postchecks.sh", WHX / "scripts/postchecks.sh", SECOND_RUN)
for p in sorted((FIN / "raw/aws4-whonix").iterdir()):
    if p.suffix == ".pcap" or p.name.startswith("ws-appvm-"):
        continue
    put(p, WHX / "first-run/logs" / name_map(p.name), FIRST_RUN_QUBES)
for s in ["whonix_run.py", "u59_whonix_probe.py", "w2b_deep.sh", "w2b_tp_and_cleanup.sh"]:
    put(FIN / "raw/scripts" / s, WHX / "first-run/scripts" / name_map(s), FIRST_RUN_QUBES)

copy_tree(FIN / "raw/perf2bm-steady", MIN / "logs/steady", FIRST_RUN_QUBES)
copy_tree(FIN / "raw/perf2bm-failures", MIN / "logs/failures", FIRST_RUN_QUBES)
copy_tree(FIN / "raw/perf2bm-extra", MIN / "logs/extra", FIRST_RUN_QUBES)
put(FIN / "raw/perf2bm-dom0.meta", MIN / "logs/dom0.meta")
for s in ["steady_min.py", "failures_min.py", "extra_min.py", "u59_probe.py", "u59_uplink_srv.py"]:
    put(FIN / "raw/scripts" / s, MIN / "scripts" / name_map(s), FIRST_RUN_QUBES)
put(pathlib.Path("/srv/lanes/FINDINGS-EXP-U59/tmp/setup-from-session.sh"), MIN / "scripts/setup-from-session.sh", FIRST_RUN_QUBES)

for t in ["debian-12-xfce", "fedora-44-gnome", "whonix-gateway-18", "whonix-workstation-18"]:
    copy_tree(FIN / "raw/inventories" / t / "u40inv", CMP / "inventory" / t)
    put(FIN / f"raw/inventories/{t}.mime.tsv", CMP / f"inventory/{t}.mime.tsv")
    put(FIN / f"raw/inventories/{t}.uni.json", CMP / f"inventory/{t}.uni.json")
for p in ["ws-appvm-openinvm.txt", "ws-appvm-parity.txt", "ws-appvm-mime.tsv"]:
    put(FIN / "raw/aws4-whonix" / p, CMP / "logs/whonix-18" / name_map(p), FIRST_RUN_QUBES)
put(FIN / "difference-tables.md", CMP / "difference-tables-nine-templates.generated.md")

REPORT.write_text("\n".join(report + ["", "FAILURES:"] + failures) + "\n")
print(f"{len(report)} report lines, {len(failures)} scrub failures")
for f in failures[:50]:
    print("FAIL", f)
sys.exit(1 if failures else 0)
