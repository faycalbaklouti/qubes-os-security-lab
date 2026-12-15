# PLAN: body of QubesOS/qubes-anaconda-addon#30

Problem: the body now on the PR (485 visible words) was written before the 14 Dec rules. It opens with a function name, mixes the security grounds into the mechanism, lists local pylint/black runs and five untested items in view, rewrote the log lines as `$ command` lines that never ran, and has no `Models used:` line. The code stays as it is (pr-keep, tree 51f5b225), so only the body is written again, from FACTS.md and the final diff; the title keeps `[sec:mid]`, the same tag as QubesOS/qubes-issues#11408.

Reader: the installer maintainer (marmarek added the box in 5574ba8 and tests installer PRs by hand: "Pull request tests do not include installer, so I do that manually.", https://github.com/QubesOS/qubes-anaconda-addon/pull/23). First they need what the user sees, then why it is a security issue, then the one-line cause, then how it was verified.

## Options

A. The commit body plus one verification sentence and the trailer (D2.1 one-commit form), about 70 visible words.
   + Closest to the repository's norm (merged PRs: median 11.5 visible words, p75 31.5, no headings, no folds; guide section 6).
   - No security grounds in the first lines (D4.1 requires them for a `sec` item), no behaviour-change note (D2.3), no evidence a maintainer can check without opening the proof; the commit body names `apply()` in its first sentence (D2.1.1).
B. A short regenerated body, in D2.1 order:
   1. What breaks, no code names: the graphical initial setup ignores unticking the box; dom0 still accepts sys-usb's keyboard.
   2. `Security grounds:` attacker (a compromised sys-usb), boundary (keystrokes dom0 takes as the user's), precondition and how common (USB keyboard detected, sys-usb created by default, box unticked as its label advises when a non-USB keyboard is available), what was shown (dom0's qrexec policy decision on a fresh 4.3.2 install), and the one untested item a reviewer would assume (no keystrokes typed into a dom0 window).
   3. Cause and fix in two sentences, then the one user-visible behaviour change (a greyed-out box saves as off, like the mouse box) and one clause that #27 changes the same greyed-out boxes and merges cleanly.
   4. Verification: two sentences, the 3-row table from FACTS V2 (the one example, D1.3), one sentence that sys-usb and dom0 worked in all runs, one limitation (installed systems keep `allow`; initial setup runs once), the proof link.
   5. Three folds (before, after, box left ticked), each with the first-boot excerpt (log 30/31/32: package, policy, GRUB line, enabled tops, the `top.enable` journal lines) and the complete reboot check (log 44/45/46), verbatim with their headers, links to each log and script.
   6. `Fixes QubesOS/qubes-issues#11408`, the model line, `Written with AI assistance.`
   About 230-280 visible words.
   + Meets D4.1, D2.3, D2.6 and D6; every claim sits in the text, a fold or the linked proof page.
   - Still far above the repository's merged-PR sizes, which are maintainers' own non-security PRs.
C. Option B without the table, pointing to the folds. Shorter, but the before/after then lives only inside folds, and the visible text no longer stands on its own (D2.6).

Also considered: a setup-screen screenshot pair. The screen looks the same before and after the fix (the bug is what dom0 gets afterwards), so the pair shows nothing a reviewer needs; QubesOS/qubes-issues#11408 already carries the stock screenshot. Not included.

## Maintainers' preference, with evidence

- Plain paragraphs, no headings, no bold-label lists (guide section 6: 0/26 headings; installer family: 1/122 headings).
- Short and filtered: "AI-assisted is one thing, but unfiltered LLM output is another" (marmarek, status room, 14 Dec); "very verbose descriptions, even on changes that are very simple" (https://github.com/QubesOS/qubes-core-admin/pull/905). So no local lint runs, no list of untested items, no account of how the runs were driven.
- A security fix the project merged states the effect and why it matters in its own words, in its commit message ("This made it possible for the malicious VM to hide the border in some cases", https://github.com/QubesOS/qubes-gui-daemon/pull/189); the D4.1 form puts this first.
- Manual installer testing: the exact screen, box and state let the maintainer repeat the run.

Choice: B.

## Facts left out, and why

- S2 (ticking with no keyboard detected is ignored too): the cause sentence states it ("kept its start value whatever the user chose: on when a USB keyboard is detected, off otherwise"); no live run covers it.
- X3 (Salt pillar no longer left enabled when sys-usb is not created): code reading only, not run; follows the same rule as the mouse.
- W3 (the text-mode setup has no keyboard box, and a kickstart `%addon` sets the option without this screen, so neither is affected) and L1 (real hardware, UEFI and the kickstart path not tested): the diff touches only the graphical screen's save step, so they don't change the merge decision; both stay on the proof page ("Not covered").
- V4 (no emulated IOMMU at first boot, "Setup networking" failed the same way in all runs), V5 package hashes, L2 (YubiKey, updated dom0): on the proof page.
- V6 CI (GitHub shows it), V7 pylint/black (CI runs neither, D2.5), V8 internal harness (unpublished), W2 YubiKey detail, W4 history of 5574ba8, how the runs were driven (P only per FACTS).
- The first-boot logs' file-hash lines: their path carries an internal mount name, and the package line identifies the build; the hashes stay on the proof page.

## Model line

One plain line, steps and model names only. Finding stays unknown (attribution.json names no finder). The patch is the 12 Dec commit by Claude Opus 5.5; the code lane's byte-identical rewrite by Claude Fable 5.2 counts as a review of it, not a new patch. The review models come from the records: Claude Opus 5.5 (the 14 Dec security-grounds edit), Claude Fable 5.2 and Claude Opus 5.5 (the code lane's transcripts), GPT 6.3 Astra and Gemini 4 Neon (the shape round and this council's valid critiques). The text model is the one that writes the final text, checked against this session's transcript.

## Decision after round 1 (council RESUBMIT-PROSE-anaconda-addon-30, round-1/RESPONSES.md)

Option B's order with Gemini 4 Neon's amended C for the results: the three outcomes in three short sentences instead of a table (no PR in this repository has a table or an image, STYLE-PROSE-PRS/data/pr_features.csv), each fact once. Security grounds in QSB form: the compromised sys-usb as subject, what it controls (the keyboard input it forwards to dom0), the effect with "could", the precondition with the USB-disk exception and "non-default", the label quoted and linked to its line on main, then what was shown and the untested typing. No #27 clause. Folds cut from the published logs with `...` for skipped lines, the mount point cut from the hash lines, the reboot checks complete, the "Setup networking" failure stated in each fold, plus a CI fold with the GitLab API record. No screenshot (the screen is the same before and after; see RESPONSES.md, GPT B2). Model line: "finding by an unknown model".
