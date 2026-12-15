# EXP-U27-expire-after-suspend-pr: held (judge JQ-EXP-U27-ver, senpi child st_01a2740c, 2026-12-14)

Status: held until EXP-U27-PR-GEMINI-REVIEW confirms the kind and priority; then post the final texts unchanged (orchestrator, about 10:30 UTC). That line is now the last line of `JUDGE-QUEUE/held/EXP-U27-expire-after-suspend-pr.md`, which stays the record a later judge works from. This session pushed, signed and opened nothing, and made no clone.

- Texts to post: `st_01a27402/final/pr-title.txt` ("api/internal: drop expired firewall rules on resume [sec:low]") and `st_01a27402/final/pr-body.md` (250 visible words above 4 balanced folds, last line "Written with AI assistance."). The commit is the verifier's d66a54e6 (unsigned, bundle in `EXP-U27-ver/finding-01/patch/`), to be signed with key C639016166787AC6 keeping message and author.
- The visible part of that body covers what the brief asks: the security grounds in the first two sentences, "Independent of #999; either can merge first", a before / with the fix / stock again table, the 30 s left with the fix, one regression line, the unit test, the proof link and the untested scope.
- Commit review: `st_01a27402/review-commit.md`. This session's own read agrees (below).

## Independent checks by this session

Priority call: `[sec:low]`, the same as the verifier and st_01a27402.
- Grounds: software in a firewalled qube that holds a temporary "Allow full access for N min" rule when the system suspends keeps network access that the dom0 policy no longer grants, for up to the time the rule had left, while `qvm-firewall` and Qube Settings show the rule as ended. The Qubes docs ("Data leaks") say the firewall "can fully protect against leaks of type 3" (non-malicious software); that holds again only after the window. Default setup (Qube Settings and a lid-close suspend). Shown live with captured packets.
- Why low: bounded by the rule's remaining time (5 minutes by default), it needs a suspend while a temporary rule is active, and the qube gets no more awake network time than the user granted. Not QSB material: the same page says firewalling is not meant to stop malicious software.
- Only Anthropic-family models have judged it so far (Opus finder, Fable verifier, two Opus judges). `completion()` in this harness only takes the session's own model tiers and the brief barred subagents, so this session could not add the Gemini review.

Duplicates: none.
- 12 GitHub searches at 10:2x UTC: qubes-core-admin PRs for suspend, resume firewall, expire and SuspendPost; qubes-issues for suspend firewall, firewall expire resume, "full access" suspend, temporary firewall rule suspend and expire suspend; org-wide PRs for firewall suspend; items we created since 09:30 UTC (none). Also our `docs/submissions.md` (05:45 UTC) and the fork's branches (only #999's `fix/firewall-expire-reload`).
- Nearest items, none covering it: #999 (ours, open), qubes-issues#1173 (closed 2015, where today's timer comes from), core-admin#722 (merged 2025, netvm setup after unpause), core-admin#921 (open, doesn't touch `qubes/api/internal.py`), qubes-issues#7418 (closed, R4.0, another cause).

#999 doesn't cover the after-suspend case. Its head cbb0d313 has no suspend or resume code and still schedules the expiry with `loop.call_later()` from a wall-clock difference, a delay that doesn't count suspended time. The verifier's new test fails on #999's head (`checks/build.log`, arm 4). So this stays a separate PR, and the same commit applies with or without #999.

Commit d66a54e6 against `main` e4f81ba1 (still the head of `main` at 10:2x UTC):
- The two `isinstance` lines open every other loop of `suspend_pre` and `suspend_post`. Every `LocalVM` that passes them is a `QubesVM` (`class QubesVM(NetVMMixin, LocalVM)`; `AdminVM(LocalVM)` is skipped first; `RemoteVM` is a `BaseVM`), so `vm.firewall` exists for each.
- The broad `except` has a precedent in `suspend_pre` (line 378), and it was exercised live with the final build: a truncated `firewall.xml` logged `Failed to expire firewall rules` and the resume went on (`runs/final-patched-labB/journal-qubesd-firewall.txt`).
- `test_002_suspend_post_expire_firewall_rules` fits the file's numbering (test_000, test_001, test_010, test_011).

Proof claims checked against the published README at a66993cb: rule A stayed in the firewall qube's QubesDB 191.4 s, 0.9 s and 187.1 s after the wake-up (stock, with the fix, stock again), with 1829 UDP + 366 SYN, 17 UDP + 4 SYN and 417 UDP + 83 SYN that only rule A allowed. The window left with the fix (last packet 25.6 s after the wake-up) and "not run on real hardware" are stated. The README's "Check it yourself" commands (`qubesdb-multiread -d`, `qvm-firewall --reload`) are the ones the lab's tools ran. The published folder has no internal host names.

## Note for whoever posts it

One fold title shows the test build's release string `4.3.53-3.u27v`, and the verbatim log lines carry it too. It's harmless, and the text stays unchanged as the orchestrator asked.
