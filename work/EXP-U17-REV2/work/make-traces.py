import pathlib
import sys

raw = pathlib.Path(sys.argv[1])
out = pathlib.Path(sys.argv[2])
LANE_PATH = "/root/completion-20261212/EXP-U17-REV2"

BLOCKS = [
    ("Before: 4.3.2's qubes-mgmt-salt-admin-tools 4.2.4-1, then main (f3619c8a)",
     ["arm-stock.log", "arm-main-rerun.log"], None),
    ("After: this PR", ["arm-fix.log"], None),
    ("This PR reverted (same tree as main)", ["arm-revert.log"], None),
    ("Normal use with this PR", ["mustkeep-fix.log", "templates-fix.log", "prestart-fix.log"],
     "Check 4 in the first log was stopped after 11 minutes: with two templates and two DispVMs at once, the "
     "nested lab ran out of CPU and the templates never finished booting. The second log is the same check "
     "with one template at a time."),
    ("Two targets whose names share the first 21 characters: main, then this PR",
     ["parallel-main.log", "parallel-fix.log"], None),
    ("Management DispVM that can't start (QubesOS/qubes-issues#10243)",
     ["startfail-main.log", "startfail-fix.log", "newqubesd.log", "startfail-main-newqubesd.log",
      "startfail-fix-newqubesd.log", "reqrefused-fix.log"],
     "The first two runs use 4.3.2's qubesd, which keeps a disposable whose start failed. The next three use "
     "the same qubesd with one line changed so that it removes such a disposable, as qubesd on main does "
     "(the diff is in the log); the file was restored afterwards. The last run is a target that can't start."),
]

parts = []
for summary, names, note in BLOCKS:
    text = []
    for name in names:
        log = (raw / "logs" / name).read_text(errors="replace").rstrip("\n")
        text.append(log.replace(LANE_PATH, "/root/test"))
    body = "\n\n".join(text).replace("```", "'''")
    lead = f"{note}\n\n" if note else ""
    parts.append(f"<details><summary>{summary}</summary>\n\n{lead}```\n{body}\n```\n\n</details>")

out.write_text("\n\n".join(parts) + "\n")
print(out, len(out.read_text()), "characters")
