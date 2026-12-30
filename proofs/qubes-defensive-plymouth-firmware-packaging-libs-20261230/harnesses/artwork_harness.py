#!/usr/bin/env python3
"""Checks plymouth/qubes-dark/qubes-dark.script in REPO_DIR.

There is no Plymouth script interpreter in the scratch environment, so this
reads the script text: it cuts out the body of each function by matching braces
and checks what the callbacks do with the typed disk password. It is a source
check, not a boot of the theme.
"""
import os
import re
import sys

path = os.path.join(os.environ["REPO_DIR"], "plymouth/qubes-dark/qubes-dark.script")
text = open(path, encoding="utf-8").read()
failed = 0


def body(name):
    m = re.search(r"^fun\s+%s\s*\([^)]*\)\s*\{" % re.escape(name), text, re.M)
    if not m:
        return None
    depth, i = 1, m.end()
    while depth:
        depth += {"{": 1, "}": -1}.get(text[i], 0)
        i += 1
    return text[m.end():i - 1]


def check(label, ok, detail=""):
    global failed
    print("    %s   %s" % ("ok  " if ok else "FAIL", label))
    if not ok:
        failed += 1
        if detail:
            print("         " + detail)


def clears_password(fn):
    """fn assigns "" to global.plaintext_password, directly or by a call that does"""
    b = body(fn)
    if b is None:
        return False
    if re.search(r'global\.plaintext_password\s*=\s*"";', b):
        return True
    for callee in re.findall(r"\b(\w+)\s*\(\s*\)\s*;", b):
        if callee != fn and clears_password(callee):
            return True
    return False


check("display_normal_callback forgets the typed password", clears_password("display_normal_callback"),
      "the callback that runs after the unlock leaves global.plaintext_password set")
check("quit_callback forgets the typed password", clears_password("quit_callback"),
      "the callback that runs at the end of the boot splash leaves global.plaintext_password set")

kb = body("keyboard_input_callback") or ""
guard = re.search(r'global\.status\s*!=\s*"password"\s*\)\s*return;|global\.status\s*==\s*"password"', kb)
first_f8 = kb.find("global.show_plaintext_password = 1")
check("F1, F2 and F8 do nothing when no password prompt is shown",
      bool(guard) and 0 <= guard.start() < first_f8,
      "keyboard_input_callback acts on the keys in every state")

print("    %d checks failed" % failed if failed else "    all checks passed")
sys.exit(1 if failed else 0)
