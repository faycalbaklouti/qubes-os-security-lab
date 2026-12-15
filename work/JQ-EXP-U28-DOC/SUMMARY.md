# JQ-EXP-U28-DOC: judge for the three EXP-U28 qubes-doc items

14 Dec 2026, 11:26 to 12:20 UTC. Lab host boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725; bare-metal test host boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da. Judge model: anthropic/claude-opus-5-5 (reasoning max); no subagents, no Matrix posts.

## Result per item

| Item | Result | Where | Visible words |
|---|---|---|---|
| EXP-U28-qubes-doc-connecttcp-single-port | posted, [sec:low] | https://github.com/QubesOS/qubes-doc/pull/1787 | 148 (75 outside the grounds paragraph, 69 in it) |
| EXP-U28-qubes-doc-emergency-restore-verify-first | posted, [sec:low] | https://github.com/QubesOS/qubes-doc/pull/1788 | 139 (72 outside, 63 in it) |
| EXP-U28-qubes-doc-verify-iso-validity | held, tracker only | JUDGE-QUEUE/held/EXP-U28-qubes-doc-verify-iso-validity.md | not drafted (no submission) |

Records: JUDGE-QUEUE/done/ for the two PRs, JUDGE-QUEUE/held/ for the third.

## The council rule

The user's rule of 14 Dec (multi-model critique, "the council", before any generated code or prose is sent) reached this judge after both PRs were open (opened about 12:09 and 12:10 UTC). Following the rule, nothing more was changed on them: no edit, comment, push or close. A council run can review the posted texts (planned/pr01-body.md, planned/pr02-body.md, the commits on faycalbaklouti/qubes-doc branches doc-connecttcp-port and doc-emergency-restore-verify) and decide on any in-place revision.

## What was checked and done

- Read VERDICT.md, the queue items, the planned bodies, the patches, EXP-U28-ver/SUMMARY.md and the published proofs. qubes-doc main was still 43dfee9c.
- Duplicate gate at 11:34 UTC (logs/10-dup-check-1.json) and right before opening (logs/11-dup-check-2.json): no PR or issue by us or anyone for either change.
- The planned traces failed D6 row 9 (lab qube names e2e-doc-*, "ARM" labels, our tool names inside folds), and the emergency-restore patch needed the review's two step 8 fixes, so both checks were re-run with the page's own names:
  - ConnectTCP on bare-metal Qubes OS 4.3.2 (KSM off, under /root/e2e/LOCK after EXP-U38-ver released it): logs/30-connecttcp-run2.txt (final), logs/30-connecttcp.txt (first run, same results).
  - New backups on the same host (logs/31-backups.txt), restored in a Debian 13 container on the lab host: logs/40-restore.txt (40 step 8 runs, page and changed on each flip, the full three-state run, the dash/bash check) and logs/41-step6.txt (16 step 6 runs).
- Patches: firewall.rst as the lane's 0001 with the review's more precise sentence; backup-emergency-restore-v4.rst with step 6 as in v2 and step 8 split into a verification block (counting the parts) plus the page's unchanged extraction block. Both build with Sphinx 8.1.3 -W, 0 warnings (logs/21-build.txt); the Read the Docs check passed on both PRs.
- Proofs published: tracker c27db46c (ConnectTCP) and 879bed70 (emergency restore); every number in the PR texts appears on those READMEs (checked through the API).
- Commits signed with C639016166787AC6, verified by GitHub, author faycalbaklouti noreply, trees equal to the built trees. Public actions logged in ACTIONS.md: the qubes-doc fork and the two PRs.

## Things that went wrong on the way (no public effect)

- The first Sphinx script printed "exit 0" for builds that never ran (no venv, no python); caught by reading the log, re-run with a fresh venv and real exit codes.
- A launch line backgrounded a whole command chain over ssh, which held a JS cell until it was killed; the JS kernel restarted. That cell had already started a second ConnectTCP run, and I started another before checking: two identical runs back to back under the lock, the later one is the published log.
- The first restore run printed a garbled versions line; I stopped it, which left one bit flipped in the uncompressed backup. The file was copied again from the original and matched its recorded sha256 before the final run. The first step 6 run printed blanks for "does not parse"; re-run with the same seeds (logs/41-step6-first.txt kept).

## Cleanup

Local clone and scratch removed. perf2bm: no test qube or policy file left (also in its SWAP.log), /root/e2e/doc-run removed. Lab host: backup files and restored images removed from restore/; logs, scripts and trials kept; the qubes-doc clone, venv and Sphinx outputs stay in this lane dir for a later rebuild.

## For the orchestrator

- The old proof folder proofs/QubesOS__qubes-doc__security-pages-4.3.2 (f2f893d3) still holds the lane's runs for items 01 and 02; the PRs link the new folders.
- Suggested status note (not posted): "Finished: two qubes-doc security fixes are up for review, QubesOS/qubes-doc#1787 (the firewall page's single-port qubes.ConnectTCP recipe opened every localhost port of the target qube) and QubesOS/qubes-doc#1788 (the emergency restore steps extracted backup data before scrypt verified it), each re-tested end to end on Qubes OS 4.3.2 with the proof linked. A third doc item stays in our tracker after a second review rated it hardening, not security."
