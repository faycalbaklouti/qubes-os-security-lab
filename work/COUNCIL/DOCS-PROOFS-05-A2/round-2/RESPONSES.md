# DOCS-PROOFS-05-A2, round 2: answers (author Claude Opus 5.5)

Round 2 ran on `docs.patch` sha256 `e6b59310adfa301d0e9cce99e4fce087ca79b0b5fac0fa8be6c4f935a2fa23db` (the round 1 outcomes applied). Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points, 36 cuts, all found in the text.

## Cuts

All 36 cuts were applied as written, with exact string replacement on the README sources: "The PR head tested is" -> "Tested PR head:" on the ten pages that had it, the `traces.md` sentence on eight pages, "Raw logs: ... is the raw output." on three, the log-name and Windows-qube sentences on two each, and the others once. None of them removes a fact the page needs: the deleted sentences repeat a table cell (#706 sha256 match, #88 daemon hashes), a later section (forwarding "RPM was not rebuilt", l4proto "applied to the installed file") or the sentence before the results table (#256 reverted build). The #19 sentence on why "not started" is the expected result stays in a shorter form ("It no longer runs as SYSTEM or another user."), so the round 1 reason for keeping it still holds.

One cut was taken back after the check pass: "exceeds about 4 KiB in length." -> "exceeds about 4 KiB." on #261. Ending the sentence on "KiB." made the sentence detector merge it with the next one and raise a long-sentence warning, so the earlier wording stays.

## Reader

- Answer 5, #262, "not root-only as the PR text says": changed to "not root-only as the PR text of that head said". The PR text of the earlier head made that claim; the current revision leaves the file mode alone, as the status paragraph says.
- Answer 5, #263, how the tree of the 16 December split was tested on 14 December: the status now says that the final tree `ce404c67` of the two commits is the tree of the single commit of 15 December, and that this tree was tested end to end on 14 December. Sources: `263-v3` ("two commits with the same final tree as before, `ce404c673990...`"), the done note of the 15 December push (head `ff1fdbdf`, tree `ce404c67`).
- Answer 5, forwarding versus assume-yes: both reasons are real and both pages give the one recorded for their item. The forwarding fix was held on 14 December under the stop on new non-security submissions (held note `EXP-U27-ver-forwarding-waits-for-firewall-pr`). The assume-yes record (13 December) stays in the tracker under the qubes-devel steer for bugs found only by code analysis with no user report. No change.
- Answer 6, skimmed sentences: kept for the reasons of round 1. The KSM sentences state the KSM state, which every proof must give, and the publication checker requires the timing or memory clause. The `traces.md` sentences say where the folded traces are. The window-title, cleanup, model and disclosure lines are kept as in round 1.
- Answer 7: proof pages have no Testing and verification fold.

## Changes after the round, before the answers above

- forwarding: the list under the must-keep table rewritten without two parentheses per sentence ("Normal boot, in `f2-final-none`: ... in 45.9 seconds. The first allowed packet came 2.3 s after `qvm-start` returned, against 2.9 s with stock." and the same for the other two items). Same numbers.
- #256: the per-test list rewritten the same way ("`test_trigger_service_handler_killed` fails on `main` plus the test, with `TimeoutError: timed out` after 10 s. It passes with the PR in 0.36 s and fails with the fix reverted, again with `TimeoutError`."). Same facts.

These two edits and the two reader fixes above are new text, so round 3 reviews them.
