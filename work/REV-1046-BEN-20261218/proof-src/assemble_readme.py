#!/usr/bin/python3
import pathlib
import sys

P = pathlib.Path("/srv/lanes/REV-1046-BEN-20261218/work/proof")
fills = dict(line.split("=", 1) for line in (P / "fills.txt").read_text().split("\n@@\n") if "=" in line)
old = (P / "README.published.md").read_text()
head = (P / "README.template.md").read_text()
new_sections = (P / "sections-new.md").read_text()
r43_section, r44_section = new_sections.split("### Load of qubes.xml in the R4.4 lab")
r44_section = "### Load of qubes.xml in the R4.4 lab" + r44_section


def cut(text, start, end):
    i, j = text.index(start), text.index(end)
    return text[:i], text[i:j], text[j:]


_, _, rest = cut(old, "# qubesd start", "## Where a restart's time goes on main")
text = head.rstrip("\n") + "\n\n" + rest

before, r44lab, after = cut(text, "### Installed packages in the R4.4 lab", "### Load of qubes.xml on bare metal")
text = before + r44lab + r43_section.rstrip("\n") + "\n\n" + after
text = text.replace("### Load of qubes.xml on bare metal\n", "### Load of qubes.xml on bare metal (R4.3)\n", 1)

before, bm, after = cut(text, "### Load of qubes.xml on bare metal (R4.3)", "### Behaviour")
text = before + bm + r44_section.rstrip("\n") + "\n\n" + after

replacements = [
    ("In each of the four sessions with 316 qubes, and again in the four with 116:",
     "In each of the four sessions with 316 qubes, and again in the four with 116, in both labs:"),
    ("(`method/xml-canon.py`,\n  `results/lab/xml-canon*.txt`). The tags come from a set, so their order already differs between two runs of main.",
     "(`method/xml-canon.py`,\n  and `xml-canon*.txt` in both lab folders). The tags come from a set, so their order already differs between two\n"
     "  runs of main."),
    ("The files are in `results/lab/checks-*/`.",
     "The files are in `results/lab/checks-*/` and `results/lab-r43/checks-*/`."),
    ("- Bare metal: Qubes OS 4.3.2 on an Intel Xeon E-2386G,",
     fills["R43_ENV"].strip("\n") + "\n- R4.4 lab, load A/B: " + fills["R44_LOAD_ENV"].strip("\n") +
     "\n- Bare metal: Qubes OS 4.3.2 on an Intel Xeon E-2386G,"),
    ("The restart timing runs as root and restarts qubesd for each run:\n`python3 method/restart.py --label main --out /tmp/res`.",
     "The restart timing runs as root and restarts qubesd for each run:\n`python3 method/restart.py --label main --out /tmp/res`.\n\n"
     "For the offline A/B, put the two trees under `<dir>/stock/qubes` and `<dir>/fix/qubes` with `synth-store.py` and\n"
     "`inproc.py` beside them, then run `SIZES=\"16 116 316\" bash method/bm-ab.sh <dir> 5` as root in dom0."),
    ("- `results/bare-metal/`: the A/B logs and every load sample.",
     "- `results/bare-metal/`: the A/B logs and every load sample.\n"
     "- `results/lab-r43/`: the R4.3 lab's setup and dom0 update logs, the sessions, every restart and load sample and the\n"
     "  behaviour checks.\n"
     "- `results/lab-r44-load/`: the offline A/B log of the R4.4 lab, every load sample and the load of the host during\n"
     "  the run."),
    ("(`suite-*.fails`). They need storage pools, loop devices and a test device class that the container lacks.\n",
     "(`suite-*.fails`). They need storage pools, loop devices and a test device class that the container lacks.\n"
     "- The whole output of both runs is in `suite-main.log` and `suite-head.log`. The PR text names them `suite-main.raw`\n"
     "  and `suite-head.raw`, their names on the build host, and the tracker doesn't publish files with that extension.\n"),
    ("A qubesd restart on bare metal. The bare-metal check is the load of qubes.xml, in offline mode, with the R4.3 code.\n"
     "R4.4 on bare metal.",
     "A qubesd restart on bare metal, on either release. The bare-metal check is the load of qubes.xml, in offline mode,\n"
     "with the R4.3 code. R4.4 on bare metal. The integration tests ran only in the R4.4 lab."),
    ("- `method/`: the scripts in their last version. Some gained an option or a variant after an earlier run, and their\n"
     "  defaults do what that run did.",
     "- `method/`: the scripts in their last version. Some gained an option or a variant after an earlier run, and their\n"
     "  defaults do what that run did. `method/r43/` holds the R4.3 lab's copies of the session scripts and its build,\n"
     "  setup and after-reboot steps. `method/pr-parts.py` prints the table and the folds of the PR text from `results/`."),
]
for a, b in replacements:
    assert text.count(a) == 1, a
    text = text.replace(a, b)

lines = text.rstrip("\n").split("\n")
assert lines[-1].startswith("Written with AI assistance:"), lines[-1]
lines[-1] = fills["DISCLOSURE"].strip("\n")
text = "\n".join(lines) + "\n"

for key in ("RESULT_TABLE", "R43_LAB_TABLE", "R43_SPREAD_PARAGRAPH"):
    assert text.count("{{%s}}" % key) + text.count(key) >= 1, key
    text = text.replace("{{%s}}" % key, fills[key].strip("\n")).replace(key, fills[key].strip("\n"))
leftover = [t for t in ("{{", "R43_", "R44_LOAD_ENV") if t in text]
assert not leftover, leftover
(P / "README.md").write_text(text)
print("WROTE", P / "README.md", len(text.splitlines()), "lines")
