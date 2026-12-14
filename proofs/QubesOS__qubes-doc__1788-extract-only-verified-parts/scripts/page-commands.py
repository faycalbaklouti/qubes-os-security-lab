#!/usr/bin/python3
"""Print one step's console commands from backup-emergency-restore-v4.rst as a shell script.

usage: page-commands.py RSTFILE STEP [OLD=NEW ...]
Takes the first ".. code:: console" block of step STEP under "Emergency recovery
instructions", drops the prompt and the example output, and applies the given literal
replacements (a real backup has another directory name than the example's "vm123/").
After each command it adds an echo of that command's exit status, so the log shows the
status of the extraction itself and not of a later command.
"""
import re
import sys

path, step, subs = sys.argv[1], sys.argv[2], [s.split("=", 1) for s in sys.argv[3:]]
lines = open(path, encoding="utf-8").read().split("\n")
section = lines.index("Emergency recovery instructions")
start = next(i for i in range(section, len(lines)) if lines[i].startswith(step + ". "))
block = next(i for i in range(start, len(lines)) if lines[i].strip() == ".. code:: console")
commands, current = [], None
for l in lines[block + 2:]:
    m = re.match(r"\s*\[user@restore ~\]\$ (.*)", l)
    if m:
        current = [m.group(1)]
        commands.append(current)
    elif current is not None and current[-1].endswith("\\"):
        current.append(l.strip())
    elif l.strip() == "" and commands:
        break
    else:
        current = None
for n, command in enumerate(commands, 1):
    text = "\n".join(command)
    for old, new in subs:
        text = text.replace(old, new)
    print(text)
    label = "step %s exit status" % step if "tar -xv" in text else "step %s command %d exit status" % (step, n)
    print('echo "[%s $?]"' % label)
