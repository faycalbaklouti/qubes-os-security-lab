# DOCS-ADV-01, part A, round 6 (prose): answers to every point

Part A covers 00a-HIGH, 01-HIGH, 02-HIGH and 04-HIGH in `advisories/01-in-qubes-threat-model-qsb/`. Round 6 had one valid critique, from GPT 6.3 Astra (3 blocking points). Gemini 4 Neon and Gemini 4 Carbon timed out at 900 s, so the round was incomplete. Every point below was checked against its source before the change. The fixes were written by Claude Opus 5.5 on 15 December 2026, between 15:45 and 16:40 UTC. `git diff --shortstat` for all 22 pages went from 3332 insertions and 994 deletions to 3334 and 993.

## GPT 6.3 Astra, blocking

1. 02-HIGH, "a `1x1` popup". Fixed. Trace 43 lines 50 to 59 record a window of `geom=200x120` with `1x1_shm_before_map`. The evidence row now says "restores the border on a popup with a `1x1` image". The Xvfb sentence says "popups with no image and popups with a `1x1` image". The cross-signoff file has "zero-image and `1x1`-image popups".
2. 04-HIGH, "A restart after the restore was not run". Fixed. `proofs/QubesOS__qubes-core-admin__1000-r2/README.md`, table "Must keep working", records `qvm-backup` and `qvm-backup-restore` with a restart: "drop before and after a qubesd restart | pass. With the signed package again there is no firewall.xml and the rule is accept after the restart." The row now says "That run did not restart `qubesd` after the restore. The test of 14 December did, as the paragraph below the table says." The paragraph below the table reads: "The live test of 14 December 2026 restarted `qubesd` after the restore. With the signed `4.3.55-1` package, the restored qube then had no `firewall.xml`. Its rule was `accept` after the restart. With that test's patched package it had `firewall.xml` and kept `drop`." The detail sits below the table because the row would be longer than 400 characters.
3. 04-HIGH, the comments inside the preserved block. Fixed without changing the block. After it: "The block is kept as it was published. Its comment about copying the template's `firewall.xml` has no command under it. The last two commands only check that `firewall.xml` exists and list the current rules. They don't copy the template's rules or restart `qubesd`. Trace 10 shows a saved `drop` rule surviving a restart."

## GPT 6.3 Astra, non-blocking

1. Effect and attacker first on all four pages. Kept.
2. Rating, bulletin, upstream fix and repository patch kept apart. Kept. 01-HIGH, as suggested: "This repository's patch prevents the observed use after free | Shown live on a booted kernel with the patch, `6.18.65-patched` (Trace 34): `W2_POINTER_MATCHES count=0`. The official kernel packages were not tested this way." Only Traces 17 and 34 contain `W2_POINTER_MATCHES`, so no trace tests the official packages.
3. Evidence tables, folds and the 00a style-check failure. Kept. The failure is the audit ID `M5-01` in two trace lines inside a verbatim block (lines 102 and 130). The lane summary reports it as a failure, not as a clean exit.
4. 00a-HIGH line 5. Accepted: "The tests didn't show how a qube would take over its stubdomain, so they didn't show a complete attack from a qube to dom0."
5. 00a-HIGH, "The hostile review gave the verdict". Accepted with the ledger's facts (`09-fourth-pass-memory-corruption-ledger.md`: `v-m5-xen` "hit a provider content filter and was completed via direct line-by-line source verification ... plus the live ... lab run"): "The model run of the hostile review was stopped by a content filter of its provider. The review was finished by direct source reading and the live run, and its verdict is `CONFIRMED_CRITICAL_GUEST_TO_HOST`."
6. 01-HIGH line 3 and the "No synergy" item. Accepted: "A compromised Linux qube can make the dom0 kernel free the structure that describes one of its virtual disks, on a default Qubes OS 4.3.2 installation." And: "The separate QubesDB leak finding doesn't help here. It leaks only residual bytes of a dom0 userspace process, `qubesdb-daemon`, and no kernel KASLR, direct-map or SLUB pointers."
7. 02-HIGH line 22. Accepted: "First, `qubes-gui-daemon` is version 4.3.18 or 4.3.19 without the patch from this page. Upstream commit `9d1dc9648e7f` has the same code." The exact package name `4.3.18-1.fc41` stays in four other places on the page.
8. 04-HIGH line 3. Accepted: "The daemon restarts at every reboot and when `qubes-core-dom0` is updated."

CHOICE: the critic's choice is the plan's option. Nothing else changes.

Written by Claude Opus 5.5.
