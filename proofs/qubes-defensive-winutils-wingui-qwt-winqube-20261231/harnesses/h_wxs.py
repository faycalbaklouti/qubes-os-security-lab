#!/usr/bin/env python3
"""Source-bound test for the install sequence in Package.wxs of qubes-installer-qubes-os-windows-tools.

  h_wxs.py PACKAGE_WXS CASE

The file is parsed as XML. The cases look at the Custom element of the install helper in InstallExecuteSequence and
evaluate its Condition for an installation and for an uninstall, with the part of the Windows Installer condition
language that the conditions of this file use: properties, "NOT", "AND" and the comparison "~=". Nothing here
builds or runs an MSI.
"""
import re
import sys
import xml.etree.ElementTree as ET

NS = {"w": "http://wixtoolset.org/schemas/v4/wxs"}


def evaluate(condition, properties):
    """Evaluate a condition that has NOT, AND, a property or a property ~= "VALUE" comparison."""
    if condition is None:
        return True
    tokens = re.findall(r'~=|"[^"]*"|\(|\)|[A-Za-z_]+|\S', condition)
    pos = 0

    def peek():
        return tokens[pos] if pos < len(tokens) else None

    def take():
        nonlocal pos
        pos += 1
        return tokens[pos - 1]

    def primary():
        tok = take()
        if tok == "(":
            value = disjunction()
            assert take() == ")"
            return value
        if tok == "NOT":
            return not primary()
        if peek() == "~=":
            take()
            literal = take().strip('"')
            return properties.get(tok, "").lower() == literal.lower()
        return bool(properties.get(tok))

    def conjunction():
        value = primary()
        while peek() == "AND":
            take()
            value = primary() and value
        return value

    def disjunction():
        value = conjunction()
        while peek() == "OR":
            take()
            value = conjunction() or value
        return value

    return disjunction()


def helper_condition(path):
    root = ET.parse(path).getroot()
    elements = [e for e in root.iter("{%s}Custom" % NS["w"]) if e.get("Action") == "RunInstallHelper"]
    assert len(elements) == 1, "expected one RunInstallHelper element, found %d" % len(elements)
    return elements[0].get("Condition")


def check(text, ok):
    print("  %-66s %s" % (text, "ok" if ok else "FAILED"))
    return ok


def main():
    path, case = sys.argv[1], sys.argv[2]
    print("[%s] case %s" % (__import__("os").environ.get("VARIANT", "fix"), case))
    condition = helper_condition(path)
    results = []
    if case == "skipped_on_uninstall":
        results.append(check("the install helper is skipped when the product is removed",
                             not evaluate(condition, {"REMOVE": "ALL"})))
    elif case == "runs_on_install":
        results.append(check("the install helper runs for a first installation", evaluate(condition, {})))
    elif case == "runs_on_repair":
        results.append(check("the install helper runs for a repair, where Installed is set",
                             evaluate(condition, {"Installed": "1"})))
    elif case == "other_actions_keep_conditions":
        root = ET.parse(path).getroot()
        conditions = {e.get("Action"): e.get("Condition")
                      for e in root.iter("{%s}Custom" % NS["w"]) if e.get("Action") != "RunInstallHelper"}
        results.append(check("PreparePrivateImg is still conditioned on a new installation",
                             conditions.get("PreparePrivateImg") == "NOT Installed"))
        results.append(check("PrepareAutologon keeps its condition",
                             conditions.get("PrepareAutologon") == "(&Autologon=3) AND NOT (!Autologon=3)"))
    else:
        sys.exit("unknown case " + case)
    print("  => %s" % ("PASS" if all(results) else "FAIL"))
    sys.exit(0 if all(results) else 1)


main()
