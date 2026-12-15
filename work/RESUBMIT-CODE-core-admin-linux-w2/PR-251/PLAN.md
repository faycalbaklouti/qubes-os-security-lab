# PLAN: QubesOS/qubes-core-admin-linux#251, "dracut: honour repeated rd.qubes.hide_pci options [bug:mid]"

Written by Claude Opus 5.5 as the code author, applying the rules of 14 Dec 2026 (Fable 5.2 unavailable, writer gate chose Opus 5.5).

## Problem
With `rd.qubes.hide_pci=` given more than once on the dom0 kernel command line, `qubes-pciback.sh` reads it with `getarg`, which returns only the last occurrence, so devices listed in earlier occurrences stay bound to dom0 drivers without a warning (QubesOS/qubes-issues#11359, open, labels "needs diagnosis" and "pr submitted"; still so on main 2532b67). The PR is one commit f2ca1b27 on a2ff2c3 (4 insertions, 1 deletion, merges cleanly with main); its message carries `Co-authored-by: sisyphus-dev-ai`, which the rules forbid on any commit (qubes-code-quality C5.3). No review; no comment.

## Owner note (C1.2)
1. Owner: the cmdline hook `dracut/modules.d/90qubes-pciback/qubes-pciback.sh`, the only reader of `rd.qubes.hide_pci`.
2. Existing helpers: dracut's `getargs`. In dracut 103 (dom0, Fedora 41) `getargs` in `modules.d/99base/dracut-lib.sh` runs `dracut-getargs`, whose `getargs()` (`src/util/util.c`) prints one line per occurrence and the key itself for an occurrence without a value. The script's comma split `${manual_pcidevs//,/ }` and its two validity checks stay as they are. `module-setup.sh` installs `grep` and `awk` into the initramfs.
3. Sibling options: `rd.qubes.dom0_usb` (getarg) and `rd.qubes.hide_all_usb` (getargbool) are untouched; nobody reported a repeated `rd.qubes.dom0_usb`.
4. Places this patch changes: the one `manual_pcidevs=` assignment (2 code lines, 2 comment lines).

## Options
A. Keep the code and the tree (5ba87bf2); amend only the commit message to drop the trailer. The 12 Dec proof (RPMs built from this tree, `dracut -f --hostonly` and a dom0 reboot in a nested 4.3.2 lab; dracut 103 and 107 initramfs harness with 11 command lines) was made on this same tree.
B. One-line form, e.g. `... | grep -vxF rd.qubes.hide_pci | tr '\n' ,`: needs `tr` in the initramfs, which module-setup.sh does not install; same size, more risk.
C. Also accept repeated `rd.qubes.dom0_usb`: a second change nobody asked for (C1.6, C3.3).

## Maintainers' preference (evidence)
A. The repository guide asks for dracut's own helpers in dracut modules ([#85](https://github.com/QubesOS/qubes-core-admin-linux/pull/85)) and for the smallest fix of the cause; the diff is 5 changed lines and `style-check --kind shape` reports 0 warnings. Message fixes go in by amending and force-pushing ([#237](https://github.com/QubesOS/qubes-core-admin-linux/pull/237): squashed fixups; [gui-agent-linux #259](https://github.com/QubesOS/qubes-gui-agent-linux/pull/259): "I prefer amending commit with such fix + force-push").

## Must keep working
Single option; a single comma-separated list; no option; a bare `rd.qubes.hide_pci` (ignored, as now); `rd.qubes.dom0_usb`; `rd.qubes.hide_all_usb`; hostonly and no-hostonly initramfs; dracut 103 as in dom0.

## Commit message
Subject and body unchanged; the trailer removed; `Fixes QubesOS/qubes-issues#11359` stays the last line. `style-check --kind commit-msg`: the trailer is the only finding (FAIL), no warning otherwise. No rebase: the base stays a2ff2c3 and the tree stays 5ba87bf2, so the PR diff on GitHub does not change.

## Choice
A, unless the council finds a reason against it.
