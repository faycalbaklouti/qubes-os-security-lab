#!/usr/bin/python3
import subprocess
import sys

checkout = sys.argv[1]
sys.path.insert(0, checkout)
from qubesbuilder.cli.cli_list_deps import is_safe_dep

head = subprocess.check_output(
    ["git", "-C", checkout, "rev-parse", "HEAD"], text=True
).strip()
print(f"qubes-builderv2 {head}, Python {sys.version.split()[0]}")
for dep in (
    "--nogpgcheck",
    "-oAPT::Get::AllowUnauthenticated",
    "https://attacker.invalid/x-1-1.fc41.x86_64.rpm",
    "python3:any",
    "gcc >= 11",
    "gcc; rm -rf /",
    "../../etc/shadow",
):
    print(f"is_safe_dep({dep!r}) = {is_safe_dep(dep)}")
