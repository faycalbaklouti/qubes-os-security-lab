# RESUBMIT-V3-core-agent-windows: summary

Lane: bring our open PRs QubesOS/qubes-core-agent-windows#20, #21 and #19 to the standards of 15 Dec 2026. Writer: Claude Opus 5.5 (the writer gate fell back from Fable 5.2; every assistant message of both transcripts is `claude-opus-5-5`). The first run ended at 02:30 UTC on provider errors (502); this session resumed from its files at 02:37 UTC.

| PR | keep or rewrite | commits | diff before -> after (vs `main` 02d51a15) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #20 `[sec:mid]` | rewrite (the earlier lane's Opus rewrite of the Gemini-written approved commit; message reworded); body rewritten on 16 Dec so the testing fold has five sentences | 1 (`feeff706`, tree `8e31a0db`, shape round `ship`) | +72 -10 -> +33 -6 | no unit tests in the repository; EWDK Release and Debug 0 warnings; live: stock, this commit, stock again, 22 requests plus normal use | `proof-for-publish/QubesOS__qubes-core-agent-windows__20-rewrite/` | `JUDGE-QUEUE/items/RESUBMIT-V3-core-agent-windows-PR-20-revision.json` (pr-revision, no reply: nobody asked for a change after omeg's approval) |
| #21 `[sec:mid]` | no revision yet (recorded reason): omeg's 14 Dec design needs his choice of where the handler list is built, and the UAC result decides it | unchanged (2, head `c37142d9`); no tree ships, so no shape round | +110 -26 (unchanged) | none new (no tree ships) | none new | `JUDGE-QUEUE/items/RESUBMIT-V3-core-agent-windows-PR-21-comment.json` (comment answering omeg's 14 Dec comment with one design question) |
| #19 `[bug:low]` | rewrite: Gemini-derived parts rewritten, one unrelated hunk dropped, the identification-level check removed after a live test showed it guards nothing, new message | 1 (`1ee326f7`, tree `3c528710`, shape round 3 `ship`) | +134 -27 -> +105 -30 | no unit tests in the repository; EWDK Release and Debug 0 warnings; live: five arms (stock, `main` + windows-utils#11, this commit, `main` again, stock again), nine cases each, normal use in every arm | `proof-for-publish/QubesOS__qubes-core-agent-windows__19-rev/` | `JUDGE-QUEUE/items/RESUBMIT-V3-core-agent-windows-PR-19-revision.json` (pr-revision, no reply: no comment on the PR) |

## Proof folders to publish

- `proof-for-publish/QubesOS__qubes-core-agent-windows__20-rewrite/` (for #20; unchanged this session).
- `proof-for-publish/QubesOS__qubes-core-agent-windows__19-rev/` (for #19; replaced this session with the run of tree `3c528710`; README by Claude Opus 5.5; host names, boot IDs and lab paths scrubbed, 0 left).

## What changed in this session

- #20: the body of the queued item had seven sentences in its testing fold (rule: three to five). The fact sheet's testing part was cut to five facts, prose_writer.py wrote a fourth draft, and prose round 2 (cut-only, GPT 6.3 Astra) is clean. The item now names `title_file` and its council record. Code, commit, bundle and shape round are unchanged (bundle verified: head `feeff706`, tree `8e31a0db`, our identity, no trailer).
- #21: the queued comment was checked against the current rules (style-check 0 failures, 0 warnings; reply round 2 clean; identical on both hosts); unchanged.
- #19: patch round 2 had two blocking points. (1) The commit message and a Doxygen comment promised the client's own account while the agent passes a name: both reworded, the domain-account limit stated. (2) The identification-level refusal had no live test: a new test client showed that a standard user holding SYSTEM's identification token can't write the request while impersonating it (Windows refuses with error 1346), so the check guarded nothing and was removed; the case-insensitive comparison and its log line went too. New build, five new arms, shape round 3 `ship`, body via prose_writer.py and prose round 1 clean.

## Checks and WARN answers

- #20 body (`style-check --kind pr-body`): 0 failures, 1 WARN W11 (the three scheme prefixes `http://`, `https://`, `ftp://` in one sentence): they are the exact allow-list the code checks, and the sentence is the prose round's text. Commit message 0/0; shape 0 failures, WARN size 39 lines (reason in PR-20/DECISION.md: the first-line extraction, the two length refusals, the scheme allow-list and the character check in the one function that reads the request).
- #21 comment (`--kind comment`): 0 failures, 0 warnings.
- #19 body: 0 failures, 1 WARN T1 (opens with "In a Windows qube,"): the frame names where the bug lives, and the sentence is the prose round's cut text, so reordering it would be a rewrite after the round. Commit message 0 failures, 0 warnings. Shape 0 failures, WARN size 135 changed lines (reason in PR-19/DECISION.md: the token and its SYSTEM check, the name taken as qrexec-wrapper compares it, the `(null)` refusal, the string checks that replace two copies of the read, the release on the refusal paths, and the file's Doxygen comments). Proof README (`--kind issue`): 0 failures, 1 WARN S6 on the one-line "Models used" list, which the checker accepts only as one line (same as the #20 proof README).

## Model record

See `MODEL-RECORD.md` (per PR and step, from the transcripts and the council records). Summary: patches, commit messages, fact sheets, decisions, proof READMEs and bodies by Claude Opus 5.5 (bodies through prose_writer.py in a clean context); every review, cut and reader test by GPT 6.3 Astra; the replaced first commits of #19 and #20 were partly or wholly written by Gemini 4 Carbon; the finding models of qubes-issues#11362 and #11363 are not recorded.

## Cleanup

- perf3bm: throwaway qube `e2e-rv3w-win` removed, its qubes-guid gone, `SWAP.log` END line written 03:37:49 UTC; no dom0 package, policy or global setting was changed. The harness folder `/root/e2e/RV3W` stays as the run's record.
- Build VM (lane RESUBMIT-CODE-core-agent-windows, still running for that lane): this lane's `C:\rv3` folder removed; that lane's `C:\rc` left as it was.

## Notes for the orchestrator

- #19 requires QubesOS/qubes-windows-utils#11, which lane RESUBMIT-V3-windows-utils queued as `RESUBMIT-V3-windows-utils-PR-11` (comment-only code change), so the DLL code tested here is what ships.
- Possible pre-existing issue, not part of any PR and not tested: `update-time.bat` passes three `|`-separated arguments where qrexec-client-vm reads four (read from the code only; tracker material at most).

## Hold fix, 16 Dec 04:51Z

- PR-21 comment: the pre-judge held it only because council round 2 had no RESPONSES.md. That file is now written (COUNCIL/RESUBMIT-V3-core-agent-windows-PR-21/round-2/RESPONSES.md, copy in PR-21/round-2-RESPONSES.md). Reader answer 5 is recorded in PR-21/DECISION.md under Next revision. reply.txt is unchanged (sha256 96b01260...). The item file was updated in place so it gets judged again. Written by Claude Opus 5.5.
