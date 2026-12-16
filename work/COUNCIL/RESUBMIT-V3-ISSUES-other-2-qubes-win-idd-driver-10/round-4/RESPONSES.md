# Responses to council round 4 (kind issue), RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10

Author: Claude Opus 5.5 (this lane; body rewritten by prose_writer.py, model claude-opus-5-5). Cutter and reader: GPT 6.3 Astra. RESULT: clean (0 open reader points). Round granted by the orchestrator (GRANT-ROUND-4, 2026-12-16T07:08Z).

Why this round: the post-judge pointed out that the earlier body said the screenshot fallback "doesn't check `_QUBES_VMNAME`". That was wrong. At 57e60883, pass 2 of dom0/15-install-window-screenshot-service.sh keeps only windows whose `_QUBES_VMNAME` is empty (`[ -z "$(owner_of "$wid")" ] || continue`), and dom0's own windows never carry one. FACTS.md was corrected, and prose_writer.py rewrote only that clause (diff against the round-3 text: item 2 only). Item 2 now reads "falls back to matching by title windows without `_QUBES_VMNAME`. Dom0 windows never carry one."

Cuts: took 3 of the 6 in full and parts of the others. Three phrases were put back because the cuts had removed required facts:
- Lead: "In tests, the management qube ..." is back to "Tests on Qubes OS 4.3.2 (main `6fc67415`) showed both: ...". The cut dropped the tested release and "what was shown" from the security grounds, as it did in round 3.
- Lead: "through qrexec calls allowed by the testbed policy" is back to "by sending qrexec calls that the testbed policy allows". The cut dropped what the attacker controls (it sends the calls), and style-check failed on security-grounds "what they control".
- Item 1: "It also allows `qubes.VMShell`" is back to "The same policy allows `qubes.VMShell`". In the cut, "It" pointed to the `admin.vm.tag.Set` rule, which is wrong: the testbed policy allows the shell, not the tag rule.

Reader answers: questions 1 to 4 restate the lead, the scope, the fix and the goal correctly. Questions 5 and 7 (what to check in PR #11, and the post-fix result) are covered by the PR and by the fold, which shows both calls refused and rc=1 on the PR head. Question 6 names the "unchanged at `57e60883`" line and the disclosure. Both stay: the first is the affected-release fact, and the second is required.

Style check (style-check.txt): 0 FAIL, 0 WARN. The INFO notes are information only.
