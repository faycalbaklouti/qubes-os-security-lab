#!/usr/bin/env python3
import re
import subprocess
import sys

syms = sys.argv[1]
nm = subprocess.check_output(["nm", syms], text=True)
addrs = {}
for line in nm.splitlines():
    parts = line.split()
    if len(parts) == 3 and parts[2] in ("default_xen_spec_ctrl", "default_scf", "stack_base"):
        addrs[parts[2]] = parts[0]

gdb_out = subprocess.check_output(
    [
        "gdb",
        "-batch",
        syms,
        "-ex",
        "p/d sizeof(struct cpu_info)",
        "-ex",
        "p/d &((struct cpu_info *)0)->processor_id",
        "-ex",
        "p/d &((struct cpu_info *)0)->shadow_spec_ctrl",
        "-ex",
        "p/d &((struct cpu_info *)0)->xen_spec_ctrl",
        "-ex",
        "p/d &((struct cpu_info *)0)->last_spec_ctrl",
        "-ex",
        "p/d &((struct cpu_info *)0)->scf",
    ],
    text=True,
)
nums = [int(m.group(1)) for m in re.finditer(r"=\s*(\d+)", gdb_out)]
print(addrs["default_xen_spec_ctrl"], addrs["default_scf"], addrs["stack_base"], *nums)
