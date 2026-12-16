# RESUBMIT-V3-core-agent-windows lane notes

Writer model: see "Model record" in SUMMARY.md (the model this session actually runs on is read from the transcript).

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council qubes-maintainer-review 2026-12-16T00:42:59Z
guide read: qubes-core-agent-windows 2026-12-16T00:42:59Z (references/repos/qubes-core-agent-windows.md and families/windows.md)

## Lane host and model (checked 2026-12-16T01:56:11Z)

- Runs on aws2; writer model claude-opus-5-5 for every assistant message of this lane (out.jsonl), writer gate fell back from Fable 5.2 at 00:40 UTC (family.note).
- No subagents started; council.py and prose_writer.py only.

## Duplicate check (16 Dec 00:5x UTC)

- JUDGE-QUEUE items, claimed, done, held: no revision, body edit or reply item for #19, #20 or #21 by anyone; only SEC-KIND-SWEEP (held) and SEC-KIND-XFAM (done, title and grounds, 14 Dec) touch #20 and #21.
- The earlier rework lane RESUBMIT-CODE-core-agent-windows (15 Dec) never queued anything; its #20 rewrite and proof are reused here; its #21 rework is not pushed (see PR-21/DECISION.md).
- tracker docs/submissions.md rows for the three PRs only. No other open PR on these files.

## PR #20

- Owner: wWinMain() (open-url.c). Duplication base -> head: `_strnicmp(` 0 -> 3 (one condition, three schemes), `QioReadUntilEof(` 1 -> 1, `ShellExecuteA(` 1 -> 1.
- shortstat vs 02d51a15: posted 1 file +72 -10; revision +33 -6 (feeff706, tree 8e31a0db).
- style-check: commit-msg 0/0; shape 0 failures, WARN size 39 lines: the first-line extraction, the two length refusals, the scheme allow-list and the character check in the one function that reads the request are all needed, and omeg approved each of them; pr-body 0/0; proof README (--kind issue) 0 failures, WARN S6 on the one-line "Models used" list, which the checker requires as a single line.
- Review triage: shape round (GPT 6.3 Astra) ship, five non-blocking points, all (a) no change or proof-text fix (RESPONSES.md).

## PR #21

- No tree ships; comment queued (reply.txt: style-check --kind comment 0 failures, 0 warnings).

## PR #19

- Owner: PipeClientThread() (qrexec-agent.c). Duplication base -> head: size-then-string read 2 -> 1 (ReadClientString), `QpsDisconnectClient(` 1 -> 2 (one per path: before forwarding, and the release in cleanup).
- shortstat vs 02d51a15: posted +134 -27; revision +131 -28 (b4d92080, tree eb976ca2). Dropped hunk: request-field termination (tracker note).
- style-check: commit-msg 0/0; shape 0 failures, WARN size 159 lines: the reason is in PR-19/DECISION.md (the client's token, two identity checks, the name spelled as qrexec-wrapper compares it, string checks for the name it compares, the release on the new refusal paths, and the file's Doxygen comments).
- Round-1 triage: B1 (a) kept the release hunk (no new branch); B2 (d) rejected a SID-based wrapper change (outside this PR; limit stated); B3 (a) discriminating cases in the live run.
- Build host: the EWDK build VM left running by lane RESUBMIT-CODE-core-agent-windows (lab host, port 22449), in its own folder C:\rv3 with its own artifacts copy; the earlier C:\rc tree was left as it was.
- Live run: perf3bm, throwaway qube e2e-rv3w-win cloned from e2e-u33f-win-snap; no dom0 package, policy or global change; arms logged in /root/e2e/RV3W/runs/.
- Harness fixes during the run (not results): the first stock run hung at a bare `wait` (it also waited for the tee of the log), rerun in place; qubes-guid has to be started by hand right after qvm-start on this host.

## State at 2026-12-16T01:58:20Z (for a resume)

- Queued: RESUBMIT-V3-core-agent-windows-PR-20-revision (pr-revision), RESUBMIT-V3-core-agent-windows-PR-21-comment (comment).
- PR #19: commit b4d92080 (tree eb976ca2) built (EWDK, 0 warnings; build19/); live arms running on perf3bm in /root/e2e/RV3W (runs/1-stock.log done; arms 2-upstream, 3-pr19, 4-upstream-again, 5-stock-again running in sequence). Next: read the arms, finish proof19/README.md, council round 2 (patch) and round 3 (shape) on tree eb976ca2, body via prose_writer.py, queue pr-revision.
- To clean up at the end: qvm-remove e2e-rv3w-win on perf3bm (and its qubes-guid), SWAP.log END line; C:\rv3 in the build VM.

## Resumed session (16 Dec, from 02:37 UTC)

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council qubes-maintainer-review 2026-12-16T02:56:44Z
guide read: qubes-core-agent-windows 2026-12-16T02:56:44Z (references/repos/qubes-core-agent-windows.md and families/windows.md)
- Model: claude-opus-5-5 (PI_MODEL of this session).
- State found: #20 and #21 items queued; #19 patch round 2 blocking (2 points), five arms of tree 6bc95868 done; qube e2e-rv3w-win still running on perf3bm; EWDK build VM up on the lab host.

## State at the end of the resumed session (16 Dec 03:39 UTC)

- #20: queued item updated (title_file, council record); body rewritten: FACTS.md testing part cut to five facts, prose_writer.py fourth draft (claude-opus-5-5, text at 03:05; the session stayed open because the writer had started a kernel, ended by hand at 03:26 after the text was captured), prose round 2 clean (GPT 6.3 Astra, 7 cuts); body.md = cut text minus the two sentences about the approved version's size the reader would skip. style-check pr-body 0 failures, 1 WARN W11 (answered in SUMMARY.md). Bundle verified (feeff706, tree 8e31a0db, identity, no trailer).
- #21: queued comment unchanged; style-check comment 0/0; aws copy identical.
- #19: commit 1ee326f7 (tree 3c528710), +105 -30 (round 2 tree 6bc95868 +121 -30). Owner PipeClientThread(); duplication base -> head: size-then-string read 2 -> 1, QpsDisconnectClient( 1 -> 1, user-name decision 0 -> 1. Round-2 triage: blocking 1 (a) wording in the message and Doxygen; blocking 2 (a) check removed after the live test (case I: write refused by Windows with 1346 on every build; case H: own identification token passed on under the client's name); non-blocking: comparison and log removed (a), ReadClientString comment (a), rest kept. EWDK Release and Debug 0 warnings (agent 8d82be6e). Five arms 03:08-03:20 UTC on perf3bm (KSM run=0), nine cases each, normal use in every arm; client 10 (case I) freed only with this commit. Shape round 3 ship, TREE recorded. Body: prose_writer.py second draft (the first split the five testing facts into eight sentences), prose round 1 clean (15 cuts); body.md = cut text minus three reader-skipped sentences and one stray leading space. style-check: commit-msg 0/0, shape 0 failures 1 WARN size, pr-body 0 failures 1 WARN T1, proof README 0 failures 1 WARN S6 (model line).
- Cleanup: e2e-rv3w-win removed on perf3bm, SWAP.log END 03:37:49 UTC; C:\rv3 removed from the build VM (C:\rc kept).

## Hold-fix session (16 Dec, from 06:17 UTC)

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication 2026-12-16T06:22Z
guide read: qubes-core-agent-windows 2026-12-16T06:22Z (references/repos/qubes-core-agent-windows.md)
- Model: claude-opus-5-5 (PI_MODEL of this session). No VM, lab or build started; nothing to clean up.
- PR-21 comment: its round-2 RESPONSES.md had been written at 04:50 UTC and the item updated at 04:51 UTC; no newer hold; unchanged.
- PR-19: wrote COUNCIL/RESUBMIT-V3-core-agent-windows-PR-19-body/round-1/RESPONSES.md (copy PR-19/body-round-1-RESPONSES.md); no text change (body.md sha256 76820e5e...).
- PR-20: open-url.c written again from main in work/pr20-v3 (commit ab69bc76, tree 8e31a0db, identical to the reviewed and tested tree); new bundle (sha256 527e552d...); proof README with a per-step model table; PROOF_URL put back in body.md and push.md for a new publication. Details in PR-20/DECISION.md, "Hold fix". Duplication counts unchanged (`_strnicmp(` 0 -> 3, `QioReadUntilEof(` 1 -> 1, `ShellExecuteA(` 1 -> 1).
- Render check of the proof README skipped: /srv/lanes/tools/render_md.py fails on aws2 (no module mdit_py_plugins).


## Hold fix session (16 Dec, from 10:00 UTC)

skills loaded: qubes-description-quality qubes-submission-council (read) 2026-12-16T10:03Z
- Model: claude-opus-5-5. PR-20 switched to a pr-body-edit item (RESUBMIT-V3-core-agent-windows-PR-20-body) on the approved head 5c563688 per ORCHESTRATOR-DECISIONS.md; details in SUMMARY.md. No VM or lab started.

## Hold fix session (16 Dec, from 11:02 UTC)

skills loaded: qubes-submission-council qubes-description-quality 2026-12-16T11:05Z
- Model: claude-opus-5-5. PR-20 body hold answered (FACTS.md corrected, plan round r2-plan, prose_writer, prose rounds r2 1 and 2, item updated 11:22:03Z). Scratch copies in aws2 /srv/lanes/RESUBMIT-V3-core-agent-windows/r2/. Pre-change copies on aws: PR-20-body/{FACTS,PLAN,body}.pre-r2.md, queue-item.pre-r2.json. No VM or lab started.
