# PR 544: decision

Keep the code, new commit layout, new title; queued as pr-revision (commits change).

- Owner: DAEMONLauncher.on_domain_spawn(); the two changed lines make its guard require the guivm service, as on_domain_start() does. marmarek agreed with this diagnosis in QubesOS/qubes-issues#10534. A policy-side notify=no rule would only hide the call. Code byte-identical to the posted commit 9b36a8a3.
- Commits: test_044 (GUI qube schedules the stubdomain qubes-guid; passes on main), the fix, test_043 (audio-only; fails on main). Tests reuse self.launcher and now assert what ensure_future received (council round 1 found that the old test_044 couldn't catch a coroutine that is created but never scheduled).
- Title: "qvm-start-daemon: skip GUI checks in audio-only qubes [bug:low]" (the fix commit's subject; posted title said "skip stubdom GUI on audio-only spawn").
- Diff against the base: posted 2 files changed, 61 insertions(+), 2 deletions(-); revision 2 files changed, 65 insertions(+), 2 deletions(-) (code unchanged, test lines +3).
- Final tree 9b6534d2e73bbbe617ddc56a038ec62ce7d42058, shape round "ship".
- No new live run: the shipped code is unchanged; the 12 Dec bare-metal run of the identical 4.3.36 backport stays the live proof.

Earlier rework lanes (RESUBMIT-CODE-core-admin-client-w2a for 543/544, -w2b for 545/547/548) ran on another aws2 host whose transcripts are not readable here, so none of their code is reused: every changed line was written in this lane (Claude Opus 5.5, lane RESUBMIT-V3-core-admin-client-2, transcript /srv/lanes/RESUBMIT-V3-core-admin-client-2/out.jsonl). Code kept from the posted PR head was written by Claude Opus 5.5 (RESUBMIT-ATTRIB/attribution.json). Maintainer comments: none that ask for anything (only marmarek's "PipelineRetry" on #544, a CI retrigger), so no reply is queued.
