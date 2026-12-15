
import pathlib, re
LANE = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM")
pats = {
  "lab host alias": re.compile(r"\b(aws[234]?|e2e1|perf[23]bm|qubes-lab-aws\d+|<local-dispvm>)\b"),
  "ipv4": re.compile(r"\b(?!10\.0\.2\.|127\.0\.0\.1|10\.13[78]\.|0\.0\.0\.0)(\d{1,3}\.){3}\d{1,3}\b"),
  "instance id": re.compile(r"\bi-0[0-9a-f]{8,17}\b"),
  "secret-ish": re.compile(r"(ghp_|github_pat_|BEGIN [A-Z ]*PRIVATE KEY|syt_|AKIA[0-9A-Z]{12})"),
  "local path": re.compile(r"/home/user/(?!QubesIncoming|adv20-note|\.ssh|\.Xauthority)[\w.-]+"),
  "internal id": re.compile(r"\b(EXP-U\d+|IF\d+|JQ-[A-Z0-9-]+|H02-0\d)\b"),
}
for d in sorted((LANE / "proof").iterdir()):
    hits = {}
    for p in sorted(d.rglob("*")):
        if not p.is_file() or p.suffix == ".png":
            continue
        t = p.read_text(errors="replace")
        for name, rx in pats.items():
            for m in rx.finditer(t):
                hits.setdefault(name, {}).setdefault(str(p.relative_to(d)), set()).add(m.group(0))
    print("==", d.name)
    for name, files in hits.items():
        for f, vals in sorted(files.items()):
            print(f"  {name}: {f}: {sorted(vals)[:8]}")
t = (LANE / "proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/traces.md").read_text()
print("--- traces.md summaries")
for m in re.finditer(r"<summary>(.*?)</summary>", t):
    print("  ", m.group(1))
print(t[:1800])
