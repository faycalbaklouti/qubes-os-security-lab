# RESUBMIT-V3-core-agent-windows: summary

Lane: bring our open PRs QubesOS/qubes-core-agent-windows#20, #21 and #19 to the standards of 15 Dec 2026. Writer: Claude Opus 5.5 (the writer gate fell back from Fable 5.2; every assistant message of both transcripts is `claude-opus-5-5`). The first run ended at 02:30 UTC on provider errors (502); this session resumed from its files at 02:37 UTC.

| PR | keep or rewrite | commits | diff before -> after (vs `main` 02d51a15) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #20 `[sec:mid]` | rewrite (the earlier lane's Opus rewrite of the Gemini-written approved commit; message reworded); body rewritten on 16 Dec so the testing fold has five sentences | 1 (`ab69bc76`, written again in this lane on 16 Dec, tree `8e31a0db`, shape round `ship`) | +72 -10 -> +33 -6 | no unit tests in the repository; EWDK Release and Debug 0 warnings; live: stock, this commit, stock again, 22 requests plus normal use | `proof-for-publish/QubesOS__qubes-core-agent-windows__20-rewrite/` | `JUDGE-QUEUE/items/RESUBMIT-V3-core-agent-windows-PR-20-revision.json` (pr-revision, no reply: nobody asked for a change after omeg's approval) |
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

## Hold fix, 16 Dec 06:31Z (Claude Opus 5.5)

- PR-19 revision: the body's prose round 1 now has its RESPONSES.md (`COUNCIL/RESUBMIT-V3-core-agent-windows-PR-19-body/round-1/RESPONSES.md`, copy `PR-19/body-round-1-RESPONSES.md`). It records the 15 cuts taken, the three reader-quoted deletions, the kept behaviour-change sentence, the leading-space fix, and reader answers 5 and 7. The answer that refused requests don't block later ones cites the run with this commit: client 8 refused and freed, then client 9's request taken. No text change (body.md sha256 `76820e5e...`). Item updated in place.
- PR-20 revision: this session wrote the open-url.c change again from `main`, and it came out as tree `8e31a0db`, byte-identical to the reviewed and tested tree. So the shape round and the end-to-end proof still apply, and no new lab run was needed. New commit `ab69bc76` (same message), new bundle (sha256 `527e552d...`). The proof README got a per-step model table in a fold (style-check `--kind issue` 0/0), and the folder must be published again, so body.md and push.md say PROOF_URL again. The item got a `models` record with one key per step. Superseded files are in `PR-20/superseded-20261216/`. Left for the orchestrator, as the item's notes say: accepting that the force-push voids omeg's approval of 10 Dec.
- PR-21 comment: already answered at 04:51 UTC and being judged again since 06:13 UTC; not touched.
- Render check skipped: `/srv/lanes/tools/render_md.py` fails on aws2 because the module `mdit_py_plugins` is missing.
- No VM, lab or build was started in this session.

## Hold fix, 16 Dec 04:51Z

- PR-21 comment: the pre-judge held it only because council round 2 had no RESPONSES.md. That file is now written (COUNCIL/RESUBMIT-V3-core-agent-windows-PR-21/round-2/RESPONSES.md, copy in PR-21/round-2-RESPONSES.md). Reader answer 5 is recorded in PR-21/DECISION.md under Next revision. reply.txt is unchanged (sha256 96b01260...). The item file was updated in place so it gets judged again. Written by Claude Opus 5.5.

## Hold fix, 16 Dec 10:2x UTC (Claude Opus 5.5)

Current state per PR:

| PR | keep or rewrite | commits | diff vs `main` | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #20 `[sec:mid]` | keep omeg's approved head (orchestrator, 16 Dec 09:42Z); body only | unchanged (1, `5c563688`); nothing pushed | +72 -10 (unchanged) | existing live proof of this head (12 Dec: stock and this head, normal use) | `proof-for-publish/QubesOS__qubes-core-agent-windows__20/` (tracker 65c536021 copy, README fixed to 0 FAIL) | `RESUBMIT-V3-core-agent-windows-PR-20-body` (pr-body-edit, new) |
| #21 `[sec:mid]` | unchanged; comment posted 07:28Z | 2, `c37142d9` | +110 -26 | none new | none new | `RESUBMIT-V3-core-agent-windows-PR-21-comment` (done) |
| #19 `[bug:low]` | rewrite, pushed 08:17Z as `f4d2d685` (tree `3c528710`) | 1 | +134 -27 -> +105 -30 | five live arms (earlier session) | `proof-for-publish/QubesOS__qubes-core-agent-windows__19-rev/` | `RESUBMIT-V3-core-agent-windows-PR-19-revision` (done) |

- PR-20: as the orchestrator decided, the approved commit stays and nothing is pushed. The pr-revision item `RESUBMIT-V3-core-agent-windows-PR-20-revision` stays held, and I didn't touch its file, so it won't be judged again. The new item `RESUBMIT-V3-core-agent-windows-PR-20-body` is a pr-body-edit with pr_head_seen `5c563688` and no title_file (title unchanged). Its record: `PR-20-body/PLAN.md`, a plan round (round 1, GPT 6.3 Astra, 3 blocking points, all accepted in RESPONSES.md), FACTS.md, prose_writer.py (claude-opus-5-5), and a cut-only prose round on the title and the body (round 2, GPT 6.3 Astra, clean, RESPONSES.md). body.md is the cut text minus two sentences the reader skimmed (sha256 `81154f6f...`). style-check pr-body: 0 FAIL, 4 WARN, each answered in round-2/RESPONSES.md.
- PR-20 council folders: the two body rounds of the superseded revision moved to `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-20-revision-body/`, and `MOVED.md` in the item's folder says so.
- PR-20 defect check: I read head `5c563688` in full and found no defect users would hit, so there is no FACTS-defect.md. One cosmetic point stays: a request with a NUL byte is logged as "empty or oversized URL request".
- PR-20 proof: the body links PROOF_URL. The folder is the tracker's page for head `5c563688`, with two README changes for style-check `--kind issue` (from 3 FAIL to 0): I removed a KSM sentence that backs no timing claim and added a short "Who did what" with the disclosure sentence. The per-step models are in the item's `models` record for models_step.py.
- PR-21 and PR-19: their hold answers were written earlier today, and both items have been posted since (done records 07:28Z and 08:17Z). Nothing changed.
- No VM, lab or build was started in this session.
- Models in this session: every step by Claude Opus 5.5 (PI_MODEL claude-opus-5-5; prose_writer.py also claude-opus-5-5); critiques, cuts and reader tests by GPT 6.3 Astra.

## Hold fix, 16 Dec 11:0x-11:22 UTC (Claude Opus 5.5)

| PR | keep or rewrite | commits | diff vs `main` | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #20 `[sec:mid]` | keep omeg's approved head; body only | unchanged (1, `5c563688`, still the head in the 10:33Z snapshot); nothing pushed | +72 -10 (unchanged) | existing live proof of this head (12 Dec) | tracker permalink `56781a77` (published), linked directly | `RESUBMIT-V3-core-agent-windows-PR-20-body` (pr-body-edit, updated in place 11:22:03Z) |
| #21 `[sec:mid]` | unchanged | 2, `c37142d9` | +110 -26 | none new | none new | `RESUBMIT-V3-core-agent-windows-PR-21-comment` (done 07:28Z) |
| #19 `[bug:low]` | rewrite, pushed 08:17Z | 1 (`f4d2d685`, tree `3c528710`) | +134 -27 -> +105 -30 | five live arms | `proof-for-publish/QubesOS__qubes-core-agent-windows__19-rev/` | `RESUBMIT-V3-core-agent-windows-PR-19-revision` (done) |

- PR-20 body hold (pre-judge round 1). Point 1: the body said Calculator and cmd.exe "both ran as Administrator". The before screenshot (checked again in this session) shows only the command prompt, titled `Administrator: C:\Windows\System32\cmd.exe`, and the run logs record no account at all. FACTS.md now says only that the command prompt's title starts with `Administrator:` and nothing about Calculator's account, and the body says the same. Point 2: the testing fold now calls the quoted request and the over-4096-byte request two https requests that were refused. All six refused requests were checked against `pr20-after-pr20-gui/run.log` (exit 87 each).
- Record: PLAN.md hold-fix section; plan round `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-20-body-r2-plan/round-1` (GPT 6.3 Astra, 5 blocking points: 4 accepted, and 1 accepted in part, since publishing a per-step model list on the proof page stays with the orchestrator); prose_writer.py (claude-opus-5-5, clean context); cut-only prose rounds `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-20-body-r2/round-1` (title and body, clean) and `round-2` (body, clean), with RESPONSES.md in each. Round 2 was needed because round 1 cut the "what was shown" clause of the security grounds, which was restored. body.md is round 2's cut text with that same clause and the word "letter" restored, sha256 `3c8a3afa...`.
- style-check pr-body: 0 FAIL, 3 WARN. The lead names `qubes.OpenURL`, the permission itself. W11 line 1 names the two requests and the window title that were shown. W11 line 5 is the exact scheme allow-list. The answers are in round-2/RESPONSES.md.
- The body now links the published proof permalink and screenshots at `56781a77` directly, so `proof_placeholders_replaced` is gone from the item. The earlier PR-20-body prose round 2 reviewed the superseded text and is listed under `council_superseded`.
- For the orchestrator: the published proof page has "Who did what" but no per-step model table. The item's `models` key has one key per step, updated for this fix.
- Models in this session: every step by Claude Opus 5.5 (PI_MODEL claude-opus-5-5; prose_writer.py also claude-opus-5-5). The plan critique, cuts and reader tests are by GPT 6.3 Astra. No VM, lab or build was started, and there is nothing to clean up.
