#!/usr/bin/python3
"""mutate.py <name>: undo one part of the qubes-manager#487 revision in the
current checkout, for the test arms. Exits 1 if the change does not apply
exactly as expected, so that a mutant can never be a silent no-op."""
import sys

S = "qubesmanager/settings.py"
D = "qubesmanager/device_list.py"

MUTANTS = {
    # the line that sets the option again when the user selects a device again
    "m1": [(S, 'current_assignment.options["no-strict-reset"] = True', "pass", 1)],
    # store False instead of removing the option
    "no-pop": [(
        S,
        '                    if dev in self.new_strict_reset_list:\n'
        '                        current_assignment.options["no-strict-reset"] = True\n'
        '                    else:\n'
        '                        current_assignment.options.pop("no-strict-reset", None)\n',
        '                    current_assignment.options["no-strict-reset"] = (\n'
        '                        dev in self.new_strict_reset_list\n'
        '                    )\n',
        1,
    )],
    # forget what was applied
    "no-record": [(
        S,
        "            self.current_strict_reset_list = self.new_strict_reset_list.copy()\n\n",
        "",
        1,
    )],
    # read the stored value by truthiness, as main does
    "no-readrule": [(
        S,
        '            # the values qubesd takes as "on"\n'
        '            value = str(assignment.options.get("no-strict-reset", "")).lower()\n'
        '            if value in ("1", "yes", "true", "on"):\n',
        '            if assignment.options.get("no-strict-reset", False):\n',
        1,
    )],
    # keep the choice by port, as the PR's first commit does
    "by-port": [
        (S, "self.current_strict_reset_list.append(assignment.device)",
         "self.current_strict_reset_list.append(assignment.port_id)", 1),
        (S, "dev in self.new_strict_reset_list", "dev.port_id in self.new_strict_reset_list", 3),
        (S, "dev in self.current_strict_reset_list", "dev.port_id in self.current_strict_reset_list", 1),
        (D, "dev = self.dev_list.selected_list.item(i).dev",
         "dev = self.dev_list.selected_list.item(i).dev.port_id", 1),
    ],
    # a strict-reset dialog that lists nothing
    "empty": [(D, "for i in range(self.dev_list.selected_list.count()):",
               "for i in range(0):", 1)],
}

name = sys.argv[1]
for path, old, new, count in MUTANTS[name]:
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    found = text.count(old)
    if found != count:
        sys.exit(f"mutant {name}: expected {count} of {old!r} in {path}, found {found}")
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text.replace(old, new))
print(f"mutant {name}: applied")
