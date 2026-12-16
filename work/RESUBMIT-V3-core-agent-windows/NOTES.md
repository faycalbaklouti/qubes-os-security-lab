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
