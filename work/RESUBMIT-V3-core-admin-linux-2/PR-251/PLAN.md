# PLAN: QubesOS/qubes-core-admin-linux#251, "dracut: honour repeated rd.qubes.hide_pci options [bug:mid]"

Written by Claude Opus 5.5 (the writer gate's model while Fable 5.2 is constrained), 16 Dec 2026, to bring the PR to the 15 Dec standards. Covers the code and the text.

## Problem
With `rd.qubes.hide_pci=` given more than once on the dom0 kernel command line, the cmdline hook `qubes-pciback.sh` reads it with `getarg`, which returns only the last occurrence. Devices listed in earlier occurrences stay bound to dom0 drivers, without a warning (QubesOS/qubes-issues#11359, our issue). The PR: one commit f2ca1b27 on a2ff2c3, 1 file, 4 insertions and 1 deletion; no review, no comment.

Two things break the rules. The commit message carries `Co-authored-by: sisyphus-dev-ai` (style-check FAIL, code skill C5.3). And the code's recorded author is Claude Opus 5.5 in a workstation session whose transcript is not on aws2; the attribution record says the diff may come from an earlier patch file. So this lane wrote the four lines again: commit 0001b679 on a2ff2c3, tree 5ba87bf2, byte-identical to the tree of the PR head.

## Owner note (C1.2)
1. Owner: the cmdline hook, the only reader of `rd.qubes.hide_pci`.
2. Helpers: dracut's `getargs` (one line per occurrence, and the option name for an occurrence without a value), the hook's existing comma split and its two validity checks; `grep` is already installed by module-setup.sh.
3. Siblings: `rd.qubes.dom0_usb` keeps `getarg`; nobody reported it given twice.
4. Places changed: the one `manual_pcidevs=` assignment. C3.7 count: the option is read in 1 place on the base and 1 on the head.

## Options
A. The same code in a new commit without the trailer, message in the present tense (kind `pr-revision`). The tree doesn't change, so the 12 Dec dom0 reboot (stock and PR) and the 15 Dec dracut 103 no-hostonly harness (stock, PR, revert), both on tree 5ba87bf2, still hold.
B. `getargs ... | grep ... | tr '\n' ,`: needs `tr` in the initramfs, which module-setup.sh doesn't install, and leaves a trailing comma.
C. Also accept a repeated `rd.qubes.dom0_usb`: a second change nobody asked for.
D. Withdraw: the bug came from code analysis (C0.2). Against it: the PR and its issue are open since 10 Dec, the user asked to bring submitted PRs to the standard, and the fix is four lines for a silent failure of a setting meant to keep devices away from dom0.

## Maintainers' preference (evidence)
- dracut's own helpers in dracut modules ([#85](https://github.com/QubesOS/qubes-core-admin-linux/pull/85)); amend and force-push for message fixes ([#237](https://github.com/QubesOS/qubes-core-admin-linux/pull/237); gui-agent-linux [#259](https://github.com/QubesOS/qubes-gui-agent-linux/pull/259): "I prefer amending commit with such fix + force-push").
- No rebase: `git diff --stat a2ff2c3 main -- dracut/` is empty and the PR is mergeable, so the diff on GitHub stays the same.

## Tests
The repository has no unit tests for dracut hooks (guide, section 3), so there is no test commit. The evidence stays the two runs above. shellcheck reports the same single note on the base and the head (SC1091, info: it doesn't follow the sourced dracut library).

## Text plan
- Visible: the symptom without code names; the cause (`getarg` returns the last occurrence); the change (all occurrences, a bare option still ignored); the behaviour change that matters for merging (an invalid value in an earlier occurrence now stops the boot, as a single invalid option already does).
- Testing fold: three to five sentences, the decisive lines of the 12 Dec logs (stock: 00:1f.2 still on `ahci`; PR: 00:1f.2 and 00:1f.3 on `pciback`), and one proof link: a new proof README written in this lane that quotes and links the logs of both runs.
- Trailer: `Fixes QubesOS/qubes-issues#11359`, then the disclosure sentence.

## Choice
A.

## Council round 1 (GPT 6.3 Astra): 4 blocking points, answered
COUNCIL/RESUBMIT-V3-core-admin-linux-2-PR-251/round-1/RESPONSES.md. A new harness run on this lane's tree (dracut 103, stock, this commit, reverted) shows that dracut's `getargs` can't tell a bare option from the literal value `rd.qubes.hide_pci`, and that an invalid value in an earlier occurrence is ignored on stock and checked with the change. The commit message now states both. Tree unchanged (5ba87bf2).
