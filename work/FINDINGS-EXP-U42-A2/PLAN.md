# PLAN: FINDINGS-EXP-U42-A2 (publish audit EXP-U42 in our tracker)

Problem: audit EXP-U42 (UEFI installs of R4.3.2, `xen.efi`, the unified Xen image) has six confirmed `bug:low` findings, four observations, five unsupported claims of the working notes, three repeated earlier findings and a set of clean checks, and none of it is in the tracker yet. Lane FINDINGS-EXP-U42 wrote the pages and ran nine council rounds on lanes4, then got stranded there with one blocking point of round 9 open and no answers to that round.

## Options

1. Write every page again from the sources. It gives one author for all text, but throws away nine rounds of critique, all of them answered through round 8, and it risks new factual slips in about 100 KB of prose that critics have spot-checked against the logs many times.
2. Keep the round-9 text (`FINDINGS-EXP-U42/tmp-apply/docs.patch`, which applies cleanly to tracker HEAD `f5f888ed`), answer every round-9 point, re-check the changed sentences against the raw logs, bring the page up to the current tracker state, and run this lane's own council on the result.
3. Option 2, plus advisory pages. Not possible: no finding is a security issue (finder and verifier agree), and AGENTS.md section 4 puts only security findings in `advisories/`.

Choice: option 2. The tracker's own pages for earlier audits (`docs/audits/exp-u4x-*.md`) follow the same shape: verdict first, a findings table, observations, refuted claims, clean checks, method. Maintainers asked that non-security bugs found by code reading stay out of their queue (qubes-devel msg06016), so the pages say all six stay here.

## What the reader needs first, and where things go

- Audit notes page: the verdict (six `bug:low`, no security issue) and the one check a user can run, then a table with each finding, how it was shown, its verdict and where it went.
- Proof READMEs: what was shown first, then setup with versions and KSM state, reproduction, the decisive log lines, what was not tested, files, models.
- Raw logs and scripts stay byte for byte, apart from the scrubbed lab names already in place.

## Changes in this lane

- Round 9, blocking (Gemini 4 Neon): finding 4 row says the reverted run of the custom-directory test was booted. It wasn't: the row will say boots before and after, and a hash check for the reverted run.
- Round 9, non-blocking: the 242 s timeout without the unpublished emergency-mode detail; the 16E-4 reproduction step as the script ran it (UTF-16LE options file, `efibootmgr -@`); two missing rows in the install page's Files table; the cleft and the three-identifier step on the install page; agentless passives; the volume-group sentence; "The one fault"; the dracut parent paragraph that claimed a reverted arm in the parent; "The Qubes GRUB 2.06-8"; a note that the kickstart rerun booted the ISO.
- qubes-issues#8206: the tracker's gate (`check_index.py` `inventory_numbers()`) now lets proofs and audit notes cite related upstream issues, so the reference becomes a link if the gate passes with it.
- The findings table gets "where it went" in the verdict column, as the brief asks.
- Re-checked today: no queue item or submission covers any finding; qubes-issues#11406, #11407, qubes-anaconda#43 and qubes-core-admin-linux#255 are open; the xen-efi-install PR item is still held.

## Council

One prose round with `council.py --item FINDINGS-EXP-U42-A2 --kind prose` on one Markdown file with all new pages and the three added parent paragraphs, the context file and the round-9 answers. Cuts that remove a required fact of a proof page (setup, KSM state, untested scope, evidence tier) are restored with the reason in RESPONSES.md. At most three rounds.

Author of this revision: anthropic/claude-opus-5-5 (the writer gate's choice while Fable 5.2 access is constrained).
