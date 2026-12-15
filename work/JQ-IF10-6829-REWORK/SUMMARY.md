# JQ-IF10-6829-REWORK: judge for IF10-6829-pr-v2

Status: done (2026-12-14T03:56:41Z). No subagents, no Matrix posts.

| Item | Decision | Result |
|---|---|---|
| IF10-6829-pr-v2 (QubesOS/qubes-core-admin, Related to QubesOS/qubes-issues#6829) | posted | https://github.com/QubesOS/qubes-core-admin/pull/1029 `vm/net: refuse netvm change while an HVM's emulated NIC is in use [sec:mid]`, signed `639dab77` |

Full record (gates, priority call, linkage, body changes): `JUDGE-QUEUE/done/IF10-6829-pr-v2.md`. It supersedes `JUDGE-QUEUE/held/IF10-6829-pr.md`, whose two defects the rework fixed.

## Verified after posting (API, 03:55-03:57 UTC)

Title as above; body identical to `pr-body-posted.md` (37,493 characters), last line "Written with AI assistance."; head `639dab77fb273c6e889cbef09beca2af23e4404c`, tree `2ddc1091` (the lane's tested tree), base main e4f81ba1, MERGEABLE; GitHub signature verification valid; `policy/qubesos/code-signing` success ("Signed with C639016166787AC6"); maintainer-tag pending (normal). The GitHub markdown renderer shows the table, 4 folds, 4 code blocks, the list, auto-linked #10459 and #6829, and working proof and log permalinks (HTTP 200). GitLab pipeline 3193844313 and the Read the Docs build were still running at 03:56 UTC.

## Files here

- `pr-title.txt`, `pr-body-posted.md`: what was posted.
- `judge-unit.full.log`: the judge's unit re-run on current main e4f81ba1 merged with the commit (aws2, Fedora 41 container): new tests fail without the change, pass with it; wider suites 626 vs 624 passed, same 5 environment failures.
- `scripts/`: `run.sh`, `judge-unit.sh`, `Containerfile.f41` (that re-run), `cmp-raw.sh` (published lab scripts vs the raw as-run copies).

## Cleanup

The local clone and scratch dir `/tmp/opencode/JQ-IF10-6829-REWORK` are deleted after the push, and so are the aws2 work dir `~/jq-if10-6829-rework` and the podman image `localhost/jq-if10rw-f41`; the base fedora:41 image on aws2 was already there and stays.

## Follow-ups for the orchestrator

- qubes-core-admin#1006 (ben's review answered and split) now conflicts with main since upstream's qmemman commits of 13 Dec: it needs a rebase, which ben's "reviewed PRs first" makes the next core-admin task.
- IF7-9855-pr-v2-spaced is still unclaimed. With #1029 opened 2026-12-14 03:55 UTC, the next free core-admin slot under one new PR per 24 h is 2026-12-15 03:55 UTC.
- Check `continuous-integration/pullrequest` on #1029 once it finishes; compare any red job with other PRs' pipelines before blaming the change.
- Matrix note is the orchestrator's call. Plain facts for it: #1029 makes qubesd refuse a netvm change while a running HVM still uses its emulated network card (such qubes otherwise keep using the old net qube, even with netvm set to none); it is a stopgap related to QubesOS/qubes-issues#6829, whose real fix (moving the stubdomain's vif) is still upstream work.
- Tracker-only items from the lane stay in the tracker: a libxl detach failure during a default_netvm change leaves the qubes already detached offline (stock); re-setting default_netvm to its current value detaches without re-attaching (stock, code reading).
