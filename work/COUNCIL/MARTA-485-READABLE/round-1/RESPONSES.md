# Responses, round 1 (plan), MARTA-485-READABLE

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (3 blocking, 9 non-blocking).

## Blocking

1. Screenshots removed (choose B). Accepted. marmarta asked for screenshots on a GUI PR before (QubesOS/qubes-desktop-linux-manager#366), and D2.6/D2.7 put the pair in the Testing fold. The body keeps the existing pair: `10996-before-05-crashed.png` (Qube Manager gone, `ValueError` in its terminal) and `10996-after-04-manager-still-running.png`. Each one sits directly under the sentence it shows, inside the bold fold, so no extra caption sentence is needed and the default view doesn't grow. The other screenshots and the table stay on the proof page.

2. "RPM of 4.3.25 plus this commit" and the commit identity. Accepted. I checked the trees on the lab host: I fetched the IF3 bundle and the PR keep bundle into a shared clone of qubes-manager, and `63ea5bd2bb8a` (the commit the proof page names) and `1ad8f72cc02a` (the PR head) both have tree `8c730e3f8af4bee4dfa0c0834a099cf25fc90270` (record in `/srv/lanes/MARTA-485-READABLE/tree-check.txt`). The proof page itself records that `f2bb5a4` differs from `63ea5bd` only in its subject ("0-line diff"). The Testing fold now says "With the fix applied to 4.3.25", which is what the proof page describes: the RPM was built from `release4.3` (= v4.3.25-1) plus the commit.

3. Trace folds byte for byte against D2.5/D6.8. Accepted in part, and the conflict goes to the orchestrator. The brief asks for both "keep the existing plain trace folds unchanged" and style-check "0 FAIL". The unchanged folds give 11 FAILs: 9 for the lab qube names `e2e-if3-a/b/c` and 2 for one lane label, `## KSM at L0: on (nested lab, mem-merge=on); dom0 xl info:`. A body with a FAIL can't be posted, so both conditions can't hold at once. I make the smallest edit that clears the FAILs and keep everything else byte for byte:
   - The four test qube names become placeholders in angle brackets: `<qube-a>`, `<qube-b>`, `<qube-c>` (the new name of `<qube-b>` after the rename check), and `<qube-d>` for `e2e-if3.dot`. The checker misses that last name, but it is the same kind of lab name. The folds already use this convention (`## host: <lab-host>`), so the substitution is visible where it happens, not silent.
   - The lane label becomes `## dom0 xl info:`. Lines starting with `##` are the lane's section labels, not log output (the 13 Dec judge record: "only the lane's `##` section labels and "(empty)" for a 0-byte log are not log lines").
   - The full original logs stay at the existing proof permalink.
   I don't cut the folds to excerpts, because the brief excludes it and the user hasn't decided that rule yet: PROSE-GUIDE.md, dated 16 Dec, says "Nothing here is wired in yet", and its section 8, item 1 is still listed as a decision for the user. The queue item notes and SUMMARY.md put this conflict and the exact fold diff (`fold-edits.diff`) in front of the judge, so they can decide before posting. Other D6.8 leftovers that the checker passes (`/root/completion-20261212/IF3/...` paths, the `if3` release tag in the test RPM's file name, `ci.sh`, the full `qvm-ls` usage text) stay verbatim under the brief, and SUMMARY.md lists them.

## Non-blocking

1. Description-only scope. Agreed, no change.
2. Lead with the recognisable failure. Accepted: "Qube Manager can show the same error twice and then crash when you start or restart several qubes at once and one of them fails." I use "start or restart" because the live test used Start/Resume and the report used restarts.
3. Cause sentence. Accepted in substance: "The message box runs a nested event loop, so when another thread finishes, `clear_threads()` handles the same thread a second time." That maps directly onto the two symptoms in the first sentence (the error twice, then the crash).
4. Settings wording. Accepted: the two methods differ beyond the order (Settings has `thread_closes` and only warnings). "As the issue proposes, remove the finished thread from the list before showing its message, in both Qube Manager and Qube Settings." This replaces the "same method" claim.
5. Verification placement and scope. Agreed: the bold fold comes first, keeps scripted input, the virtual machine, stock vs fixed, the three regression checks, and separates the induced memory failure and the unit-test-only Settings path.
6. Unit-test sentence. Accepted: "both new unit tests failed without the fix and passed with it"; totals and the exception text stay in the unit-test fold.
7. Evidence and references. Accepted. The CI pipeline number is not on the proof page, so the plan now drops it (X) instead of listing it as proof-page-only. One proof permalink, in the Testing fold.
8. Disclosure. Agreed: `Fixes` line, then the `Models used:` line with no internal review terms, then `Written with AI assistance.`
9. Word count and the #482 citation. Accepted. #482 comes from PROSE-GUIDE.md Appendix A, not from the repository guide, and the plan now cites it that way. Readability is judged by whether Marta can follow the failure, cause and fix in one read, not by length.
