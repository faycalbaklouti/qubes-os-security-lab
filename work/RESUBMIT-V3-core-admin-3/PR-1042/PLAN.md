# Plan: QubesOS/qubes-core-admin#1042 brought to the 15 Dec standards

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3), 16 Dec 2026.

## Problem

When a qube stops or moves to another net qube, its old net qube keeps the firewall rules qubesd published for the qube's address. The next qube that connects there with that address gets those rules until qubes-firewall has loaded its own (seconds, while it resolves `dsthost=` names or handles other qubes). The open PR (head 167f7fd1 on main fb2b66d8, opened 15 Dec 22:46 UTC, one commit, +153 -5) publishes drop-all rules for the address on shutdown and on a net qube change. It mixes the fix and its two tests in one commit, and its body (62,651 characters, eight folds with full logs, a `Models used:` line) predates the writer-card and "decisive lines only" rules.

## Code: options

1. Keep `qubes/vm/mix/net.py` and the tests byte for byte and split the commit. The code went through 16 council rounds in lane EXP-11352-F2-FABLE (shape round 15 clean on this tree 4477a14e, patch round 16 clean), and the live runs of 15 Dec tested it as a 4.3.53 RPM on bare-metal Qubes OS 4.3.2 (proof at tracker 0a6f3771).
2. Shrink further, for example drop the check for another running qube with the same address. That check is the behaviour for two qubes with one manually set IP (QubesOS/qubes-issues#11365), which the regression checks covered; dropping it would cut a running qube's rules.

Choice: 1, with a new shape round on the final tree.

## Commits: options

a. Fix (`qubes/vm/mix/net.py`, the commit's message unchanged), then a `tests:` commit with `test_147_netvm_change_firewall` and `test_181_shutdown_firewall`. Both tests need the fix (`block_in_netvm()` doesn't exist on main), and the fix commit alone passes the existing tests.
b. One commit, as now. Against the 15 Dec rule (C4.7).

Choice: a. ben-grande asked for the tests that pass before the change to come first (#1006); here no test passes on main, so the fix comes first and the tests follow it. The tree stays 4477a14e.

## Text: options

The PR is `[sec:low]`. Body, written by prose_writer.py from FACTS.md and the final diff:

A. What breaks in one sentence, then the security grounds in one short paragraph: software in a qube needs to control only its own traffic; the boundary is the qube's firewall rules, enforced in its net qube; the precondition is a running net qube that still holds less strict rules for the address (the user tightened the rules of a halted qube, or of a qube behind another net qube, or a new qube got a deleted qube's address) and a slow rule load; shown on bare-metal 4.3.2 with stock packages, 235 to 435 blocked packets passed per case, none with the fix. Then cause and fix in behaviour terms, and the one limitation that matters for merging (the old rules still apply to a qube that connects before qubes-firewall has processed the drop-all rules). Then the bold Testing fold (three to five sentences: where, before and after, regression checks, what wasn't tested, proof link) and one fold with the decisive lines (case F2-4, stock and with the fix, three lines each). `Related to QubesOS/qubes-issues#6733`, then the disclosure sentence.
B. A shorter body that leaves the counts to the proof page. Against it: a `sec` item has to say what was shown in its first lines.

Choice: A, aiming at the size of the contributors' PRs here plus the grounds.

Title: unchanged, `Block a qube's address in the netvm it leaves [sec:low]` (the fix commit's subject plus the tag).

Reply: none; nobody but the coverage bot has commented.

## Records

Proof: the live runs stay on the published page (tracker 0a6f3771). A short new proof folder records the per-commit CI runs and the three unit arms of this layout, quotes the decisive live lines and links the live proof. Models for the `models` field come from the item record of lane EXP-11352-F2-FABLE and this lane's transcript.
