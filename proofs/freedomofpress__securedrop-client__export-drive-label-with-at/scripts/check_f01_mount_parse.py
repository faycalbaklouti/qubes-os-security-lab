#!/usr/bin/python3
# Feed udisks 2.10-style "Mounted ... at ..." lines to pexpect with the exact
# expected_mount patterns from upstream export/securedrop_export/disk/cli.py.
import ast, sys, pexpect
SRC = sys.argv[1]
tree = ast.parse(open(SRC).read())
pats = None
for node in ast.walk(tree):
    if isinstance(node, ast.AnnAssign) and getattr(node.target, "id", "") == "expected_mount":
        pats = [e.value for e in node.value.elts if isinstance(e, ast.Constant)]
print("patterns from", SRC, "=", pats)
for label in ["SDEXPORT", "USB at .", "Work at Home", "Backup at Desktop"]:
    line = f"Mounted /dev/dm-0 at /media/user/{label}"
    child = pexpect.spawn("printf", ["%s\\n", line])
    idx = child.expect(pats + [pexpect.EOF, pexpect.TIMEOUT], timeout=5)
    got = child.match.group(1).decode("utf-8").strip() if idx == 0 else None
    print(f"label={label!r:22} index={idx} parsed_mountpoint={got!r} absolute={bool(got and got.startswith('/'))}")
