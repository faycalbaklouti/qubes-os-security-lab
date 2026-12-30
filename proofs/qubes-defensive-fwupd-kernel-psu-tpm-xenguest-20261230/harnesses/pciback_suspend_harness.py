#!/usr/bin/env python3
"""Checks xen-pciback-pm-suspend.patch: every hunk is as long as its header says
(so the patch still applies) and xen_pcibk_suspend_noirq(), cut out of the added
lines, copes with a device without driver data.

Usage: pciback_suspend_harness.py PATH-TO-xen-pciback-pm-suspend.patch
"""
import os
import re
import subprocess
import sys
import tempfile

patch = open(sys.argv[1]).read().split("\n")
failures = 0


def check(what, ok):
    global failures
    print(("ok: " if ok else "FAIL: ") + what)
    failures += not ok


# hunk lengths
hunks = [i for i, line in enumerate(patch) if line.startswith("@@ ")]
for n, start in enumerate(hunks):
    m = re.match(r"@@ -\d+(?:,(\d+))? \+\d+(?:,(\d+))? @@", patch[start])
    old, new = int(m.group(1) or 1), int(m.group(2) or 1)
    end = hunks[n + 1] if n + 1 < len(hunks) else len(patch)
    body = []
    for line in patch[start + 1:end]:
        if line.startswith("diff --git") or line == "-- ":
            break
        body.append(line)
    while body and body[-1] == "":
        body.pop()
    got_old = sum(1 for l in body if l[:1] in (" ", "-"))
    got_new = sum(1 for l in body if l[:1] in (" ", "+"))
    check(f"hunk {n + 1} has {old} old and {new} new lines", (got_old, got_new) == (old, new))

# the function that the patch adds
func, inside = [], False
for line in patch:
    if line.startswith("+static int xen_pcibk_suspend_noirq"):
        inside = True
    if inside:
        func.append(line[1:])
        if line == "+}":
            break
source = r"""
#include <stdio.h>
#include <stdlib.h>
struct device { int unused; };
struct xen_pcibk_dev_data { unsigned int pm_suspend:1, pm_suspend_force:1; };
struct pci_dev {
    struct device dev; int skip_bus_pm; int current_state;
    struct xen_pcibk_dev_data *drvdata;
};
static int saved, prepared;
#define to_pci_dev(d) ((struct pci_dev *)(d))
#define pci_get_drvdata(p) ((p)->drvdata)
#define pci_info(p, ...) do { } while (0)
#define pci_err(p, ...) do { } while (0)
__attribute__((unused)) static void pci_save_state(struct pci_dev *p) { saved++; }
__attribute__((unused)) static int pci_power_manageable(struct pci_dev *p) { return 1; }
__attribute__((unused)) static int pci_prepare_to_sleep(struct pci_dev *p) { prepared++; return 0; }
__attribute__((unused)) static const char *pci_power_name(int s) { return "D3hot"; }
""" + "\n".join(func) + r"""
int main(void)
{
    struct pci_dev nodata = { 0 };
    struct xen_pcibk_dev_data opt_in = { .pm_suspend = 1 }, opt_out = { 0 };
    struct pci_dev with = { .drvdata = &opt_in }, without = { .drvdata = &opt_out };

    if (xen_pcibk_suspend_noirq(&nodata.dev) != 0 || prepared != 0)
        return 1;
    if (xen_pcibk_suspend_noirq(&without.dev) != 0 || prepared != 0)
        return 2;
    if (xen_pcibk_suspend_noirq(&with.dev) != 0 || prepared != 1)
        return 3;
    return saved == 3 ? 0 : 4;
}
"""
check("the patch adds xen_pcibk_suspend_noirq()", bool(func))
with tempfile.TemporaryDirectory() as tmp:
    c, exe = os.path.join(tmp, "t.c"), os.path.join(tmp, "t")
    open(c, "w").write(source)
    cc = subprocess.run(["gcc", "-g", "-Wall", "-Wextra", "-Werror", "-Wno-unused-parameter",
                         "-fsanitize=address,undefined", c, "-o", exe], capture_output=True, text=True)
    check("the function compiles", cc.returncode == 0)
    if cc.returncode == 0:
        run = subprocess.run([exe], capture_output=True, text=True)
        check("a device without driver data, with opt-out and with opt-in", run.returncode == 0)
sys.exit(1 if failures else 0)
