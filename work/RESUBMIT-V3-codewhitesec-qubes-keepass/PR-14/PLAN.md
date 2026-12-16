# PLAN: codewhitesec/qubes-keepass#14 "Find the focused window on Xfce [bug:mid]"

## Problem
On Xfce, the default Qubes desktop, `qubes-keepass-dom0.sh` does nothing (user report #10, 2024). xfwm4 sets `_NET_ACTIVE_WINDOW` on the root window with two values (`window id # 0x58001a8, 0x0`), so `get_id` keeps the last word (`0x0`), finds no `_QUBES_VMNAME` and never calls `qvm-run`. i3 sets one value and works.

The open PR's 3-line fix has no known author (attribution: patch unknown, no transcript), so this lane writes the code again (Claude Opus 5.5) and brings the PR to the 15 Dec standards: tests in their own commits where tests exist, a body written by prose_writer from FACTS.md, and the one-sentence disclosure.

## Code options (owner: `get_id()`, the one place that turns the root property into a window id)
A. Parse the first id with bash parameter expansion: `ID=${ID#*# }` then `echo ${ID%%,*}`, plus a one-line comment showing both formats. This is the same idiom `get_xprop()` uses in this file (`${VALUE#*\"}`, `${VALUE%\"*}`). Diff +3/-1. The tree is byte-identical to the current PR head (b6f631d), so the real-dom0 end-to-end proof already published still holds for it.
B. Ask xprop for only the first value: `xprop -root 32x ' $0' _NET_ACTIVE_WINDOW` and keep `echo ${ID##* }`. Diff +1/-1, no comment needed. It relies on xprop's format-string syntax, which appears nowhere else in the repository, and changes the tree, so the end-to-end proof on real Xfce (vault, KeePassXC, rofi, clipboard) must be run again.
C. `xdotool getactivewindow`: adds a dom0 dependency the README doesn't list. Rejected (C3.2).

Container check, this lane (Fedora 44: xfwm4 4.20.0, i3 4.25.1, xprop 1.2.8 on Xvfb, qvm-check/qvm-run stubbed; wm-check-options.log):

| | xfwm4 (`window id # 0xa0000c, 0x0`) | i3 (`window id # 0x60000c`) |
|---|---|---|
| stock | `ID=0x0`, no qvm-run | `ID=0x60000c`, qvm-run for `work` |
| A | `ID=0xa0000c`, qvm-run for `work` | same as stock |
| B | `ID=0xa0000c`, qvm-run for `work` | same as stock |

Option A, written again in this lane from base cd22a38, gives tree b6f631db44fa, byte-identical to the current PR head's tree.

Recommendation: A. It is what the maintainer writes in the same file. It is two lines larger than B but needs no knowledge of xprop's format strings. The proof for its exact tree exists on real hardware. B is two insertions smaller and avoids parsing xprop's default display text, but it costs a new end-to-end run for the same behaviour.

## Tests and commits
The repository has no tests, no test runner and no CI (8 files: two scripts, ini, theme, README, CHANGELOG, DISCLAIMER). Adding a bats or shell-test harness would be new machinery nobody asked for (C3.2), so there is no test commit. Verification stays end to end on real Qubes OS (published proof) plus this lane's container check. One commit: `Find the focused window on Xfce`, imperative, capitalised, short prose body, like the maintainer's `Unbind secondary clipboard binding` (41c2c66). It ends with `Fixes #10`. CHANGELOG.md is not touched: the maintainer's release commits own it (C2.8).

Re-authoring the commit in this lane changes the commit, not the tree, so the item is `pr-revision` (new head, same tree, new body).

## Text options (body)
T1. Short, like the maintainer's merged PR bodies (#12: 3 sentences, what breaks, why, what the commit does). Visible: symptom on Xfce, cause (two values, last word taken), the change. Then the bold Testing and verification fold (3-5 sentences: real Qubes OS 4.3.2 Xfce dom0, before nothing happens, after the vault's rofi prompt opens and Return puts the password in the app qube's clipboard, i3 checked only under Xvfb, proof link), then two plain folds with the decisive lines only (the `get_id` trace line and the result line, stock and patched). Then `Fixes #10` and the disclosure.
T2. The current body (about 300 visible words, a results table and a screenshot visible). Too long for this repo (maintainer bodies are 1-3 sentences) and mixes testing into the visible text (M15).

Recommendation: T1. The maintainer's own bodies (#12, #4, #6) are one to three plain sentences. The one screenshot moves into the Testing fold or is left to the proof page.

## Title
Keep `Find the focused window on Xfce [bug:mid]` (commit subject plus tag). Kind `bug`: no security claim, it's a functional failure on the default desktop. Priority `mid`: the script does nothing on the default Qubes desktop and a user reported it (#10), but it's a community tool and nothing is lost.

## Decision
Round 1 (GPT 6.3 Astra) chose A and T1. Taken, with its corrections: three plain folds (Xfce before, Xfce after, i3 regression) quoting the `get_id` line and whether `qvm-run` was reached; the direct-invocation and exit-124 limits in the Testing fold; the before/after full-screen pair in the Testing fold; a new proof folder recording that the tested patch on cd22a38 gives tree b6f631db44fa, plus the Fedora 44 container re-check; the commit message leads with the symptom. Kept against the critic: the code comment (changing it would change the tested tree). Answers in round-1/RESPONSES.md.
