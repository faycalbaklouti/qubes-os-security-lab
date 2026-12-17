#!/usr/bin/env python3
"""Test-only arm: stop clearing RFLAGS.IF on FRED SYSENTER.

Used only to show that the observed IF=0 depends on this one line. It is not
a patch for submission.
"""
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
src = path.read_text()
old = "regs->eflags &= ~(X86_EFLAGS_VM | X86_EFLAGS_IF);"
new = "regs->eflags &= ~X86_EFLAGS_VM;"
if src.count(old) != 1:
    sys.exit(f"expected exactly one '{old}' in {path}, found {src.count(old)}")
path.write_text(src.replace(old, new))
print(f"{path}: replaced '{old}' with '{new}'")
