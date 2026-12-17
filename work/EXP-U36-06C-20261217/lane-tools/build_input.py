#!/usr/bin/env python3
import re
import sys
from pathlib import Path

plan_path, out_path = sys.argv[1:3]
logs = sys.argv[3:]
plan = Path(plan_path).read_text()
section = plan.split("### 4.6 EXP-U36-06:", 1)[1].split("\n## 5.", 1)[0]
behaviour = re.search(r"^Behaviour to check\..*$", section, re.M).group(0)
question_c = re.search(r"^- \(c\) with the journal back end.*$", section, re.M).group(0)
rule_c = re.search(r"^- \(c\) Present:.*$", section, re.M).group(0)

parts = [
    "# One functional check on Qubes OS: decision rule and recorded output",
    "",
    "Apply the decision rule of part (c) of item EXP-U36-06 below to the recorded output listed under it. "
    "Answer present or absent, or another result that the rule itself names, and if the rule asks for a further "
    "statement (whether the missing lines depend on journald's rate limiting), give it too. Quote the lines from the "
    "output that the decision rests on, together with the name of the file each line comes from. Report the "
    "\"Suppressed\" lines and the unit fields of both senders, as the rule asks. Base every answer only on the recorded "
    "output in this file.",
    "",
    "Recorded facts: the output below comes from the Qubes OS R4.4 development build (Qubes release 4.4.1 (Rdevel), "
    "qubes-core-dom0 4.4.1-1.99.fc41, qubes-core-agent 4.4.2-1.42.fc44 and systemd 259.10 in the receiving qube) in a "
    "nested virtual machine, with KSM off on the virtualization host and in dom0. In an earlier run of the test plan's "
    "step for part (c), the single-sender control started 19 seconds after the paired run started and stored none of "
    "its lines, so that run gave no result. This rerun keeps the default journald settings for every counted run and "
    "waits 40 seconds without traffic before each run (journald's documented default RateLimitIntervalSec is 30 "
    "seconds): C-1 is the single-sender "
    "control, C-2 the paired run, C-3 the single-sender control again, and C-4 the paired run with rate limiting "
    "switched off in the receiving qube. The script that produced the output is included after the output.",
    "",
    "## EXP-U36-06, part (c)",
    "",
    "### Behaviour and question (from the test plan)",
    "",
    behaviour,
    "",
    question_c,
    "",
    "### Decision rule (from the test plan)",
    "",
    rule_c,
    "",
    "### Recorded output",
    "",
]
for item in logs:
    label, path = item.split("=", 1)
    body = Path(path).read_text(errors="replace").rstrip("\n")
    parts += [f"#### {label}", "", "```text", body, "```", ""]
Path(out_path).write_text("\n".join(parts))
print(f"wrote {out_path}: {Path(out_path).stat().st_size} bytes")
