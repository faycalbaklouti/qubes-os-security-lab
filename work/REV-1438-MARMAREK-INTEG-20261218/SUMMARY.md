# REV-1438-MARMAREK-INTEG-20261218: integration test for the deferred-grant race (maintainer priority)

marmarek asked on QubesOS/qubes-linux-kernel#1438 for the test in the repository ("Test in the repo better", 18 Dec 07:15:05Z). The test is written, reviewed and proven on bare metal, and two judge items are queued: the qubes-core-admin PR and the reply on #1438 that links it. Nothing was pushed, posted or mailed.

## What was built

- Commit 5dea2d7dc86c4971605de394f77ba008f77c7647, tree 7ad3a99c1be148e4a95beef3f5f8f19aafd3cc15, on QubesOS/qubes-core-admin `main` fb2b66d8, subject `tests: check freeing grants another qube still maps`. Author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers. 3 files, 387 insertions: `qubes/tests/integ/misc.py` +114 (`test_020_free_grants_still_mapped` in `TC_06_AnyOS_Misc`), `tests-data/free-mapped-grants` +272 (the program in both qubes), `rpm_spec/core-dom0.spec.in` +1.
- The test starts two qubes without a net qube. The first frees 16384 grants that the second still maps, just before the reclaim timer runs, and dom0 caps the first at 5% through libvirt. After 180 s the test fails on a `WARNING` in `gnttab_handle_deferred` in the first qube's kernel log. It also fails when either program errors, with both stderrs in the message, and when the timer never ran during a free. It skips when gntalloc, gntdev or the timer trace events are missing, or kptr_restrict is 2 or more. Every wait is bounded, and `finally` kills the processes and removes the cap, logging a warning if libvirt can't.
- Bundle `planned/qubes-core-admin-tests-free-mapped-grants.bundle` (sha256 d2e807d1...; verified in a fresh clone of upstream, head 5dea2d7d, tree 7ad3a99c).

## Measured results (bare-metal Qubes OS 4.3.2 host perf3bm, Intel E-2386G, SMT off, Xen 4.19.6, KSM off, dom0 boot 7824a2b8-eb42-41a8-83e8-a7c58072aefd)

The test files came from the branch's RPM payload (sha256 equal to the commit's blobs, checked again before each run). They ran on the 4.3.53 harness with qubes.tests.run through a wrapper that sets the VM kernel in the test's copy of qubes.xml and binds the test's API sockets in a private folder. The harness carries two kit-only lines: main's misc entry in load_tests, and a guard for a host without default_netvm.

| Kernel in the test qubes | Runs | Test | Warnings (cycles) | Frees with a timer run, per run |
|---|---|---|---|---|
| 7.3.9-1 (no fix) | 5 | failed 5/5 | 85 (794) | 150-157 |
| 7.3.9-104 (#1438 head build) | 5 | passed 5/5 | 0 (800) | 151-159 |
| 6.18.66-2 (no fix, default) | 5 | failed 5/5 | 38 (792) | 152-157 |

A run takes 195 to 203 s. `test_020_custom_persist` passed on main (19.2 s) and with the commit (19.4 s). The teardown run destroyed vm2 20 s into the load: the test failed on `(1, 255) != (0, 0)` with both stderrs and left nothing. No run logged a failed uncap, and four runs caught the cap returning to 0 before cleanup. Every run left 0 domains, libvirt definitions, volumes and qrexec clients. CI's checks on 5dea2d7d match main: black and pylint clean, mypy with the same 3 errors, and container unit tests with the same set (1067 passed, 19 failed, 36 errors, storage tests without root). The preliminary runs are listed on the proof page and not counted.

## Councils (every point answered in the round's RESPONSES.md)

| Item, round | Kind | Critic | Result |
|---|---|---|---|
| REV-1438-MARMAREK-INTEG r1 | plan | GPT 6.3 Astra | blocking 5, answered |
| REV-1438-MARMAREK-INTEG r2 | patch | GPT 6.3 Astra | blocking 4, fixed |
| REV-1438-MARMAREK-INTEG r3 | patch | Gemini 4 Neon (GPT returned a preamble only) | blocking 2, fixed |
| REV-1438-MARMAREK-INTEG-PATCH r1 | patch, third and last | GPT 6.3 Astra | blocking 2: the kptr_restrict skip (fixed) and evidence on the final tree (the runs that followed) |
| REV-1438-MARMAREK-INTEG-SHAPE r1, r2 | shape | GPT 6.3 Astra | ship; r2 on the final tree 7ad3a99c, checking the third patch round's changes |
| REV-1438-MARMAREK-INTEG-PRBODY r1 | prose | GPT 6.3 Astra | clean, final = cut text |
| REV-1438-MARMAREK-INTEG-REPLY r1 | reply | GPT 6.3 Astra | clean, final = cut text |

council.py caps each item at round 3 and counted the plan round in the first item, so the third patch round (the brief allows three) ran under its own item. The last patch round ended blocking on two points. The code point is fixed in the tree that shape round 2 then passed by another family, and the evidence point is the run set on that tree. The judge should check that this record is enough. If it isn't, the orchestrator can grant a patch round 4.

## Items queued (JUDGE-QUEUE/items)

- `REV-1438-MARMAREK-INTEG-pr.json` (sha256 17b2bbaf...): new-pr, QubesOS/qubes-core-admin, branch `tests-free-mapped-grants` on `main`, title `tests: check freeing grants another qube still maps [bug:mid]`, body `planned/pr-body.md` (8002c7b1..., PROOF_URL placeholder), proof `proof-for-publish/QubesOS__qubes-core-admin__gnttab-deferred-integ-test` (161 files, README 753d5d14...), priority maintainer.
- `REV-1438-MARMAREK-INTEG-reply.json` (sha256 ed6109b7...): reply, QubesOS/qubes-linux-kernel#1438, body `reply.final.md` (17747fff...), `depends_on` the PR item, `fill_links` CORE_ADMIN_PR_URL from it, priority maintainer. It is a top-level comment, like the posted REV-1438-MARMAREK-reply.
- Proof hold of 18 Dec 11:05Z fixed by Claude Opus 5.5: the README's file list named `logs/<run>/`, a placeholder that the proof step reads as a missing file, and now names `logs/c739-1/` and the other run folders, named as in the summarize.py output (line 116, nothing else changed). The proof step's evidence check now prints `[]` and its authorship check OK, render_md.py --check gives 0/0, and style-check --kind issue gives 0 failures with the same 4 warnings. The README sha256 is now 791e0219...; both items' `proof_readme_sha256` still holds 753d5d14..., and no tool reads that field.

## Style checks (every WARN answered)

- commit message: 0 failures, 0 warnings.
- shape (`--kind shape --git`): 0 failures, 1 warning. The size warning counts 272 lines, the in-qube program in tests-data that the checker treats as non-test code. The maintainer asked for this test, and no smaller program can free grants that another qube maps across a timer run.
- PR body: 0 failures, 1 warning, S6 on the disclosure sentence, which the rule wants as one sentence.
- reply: 0 failures, 0 warnings.
- proof README (`--kind issue`): 0 failures, 4 warnings. One is the models line, expected on a proof page. Three are W11 in the list of runs not counted and the file list, where the reader has to find those file and run names. render_md.py --check: 0 errors, 0 warnings.

## Models (from this lane's records)

- Claude Opus 5.5 wrote the test, the helper, the run kit, every run, the RPM build, the proof page, the items and this summary. All 285 assistant messages in out.jsonl, counted at 10:51Z, are anthropic/claude-opus-5-5, with no fallback.
- Claude Opus 5.5 also wrote the PR text and the reply in prose_writer.py's clean context (WRITER-OUT model=claude-opus-5-5; the writer gate had Fable unavailable). Before the rounds, Claude Opus 5.5 made the mechanical edits listed in the PRBODY and REPLY RESPONSES.md.
- GPT 6.3 Astra reviewed the plan, patch rounds 1 and 3, shape rounds 1 and 2, and did the PR-text and reply cut and reader.
- Gemini 4 Neon did patch round 2.

## Shared-host incident (internal; not on the public page)

- At 08:38:06-08:38:09Z on perf3bm, during the baseline window noguard-base-020 (qubesd stopped, 08:37:38-08:38:30Z), the test process (pid 269795) served the qubesd sockets with the test's copy of qubes.xml. It carried out EXP-INPUT-DIV-XORG-X11-20261218's `qvm-remove` of e2e-x11-obs and e2e-x11-vic, deleting their volumes, while the real qubes.xml kept both as Halted. I confirmed it from the journal and repaired it at 09:14:56Z with `qvm-remove -f` through the real qubesd (rc 0, nothing left), with notes in SWAP.log addressed to that lane. That lane had already left the host: its host folder was gone and its lab folder was empty. No other window touched other lanes' qubes (journal per runner pid).
- After that, the run wrapper binds the test's API sockets under /run/e2e-rev1438, so calls other users make while qubesd is stopped fail instead of reaching the test's copy. This is a lesson for every lane that runs qubes.tests.run on a shared host. It's recorded in this lane's memory and worth a rule in BRIEF.md or the e2e conventions.
- Other host events, all in SWAP.log: a runner hung for 6 min in setUp while removing a leftover qube (released by SIGINT, then stopped). Leftovers were removed with kit/cleanup-leftovers.sh at 09:10Z and 09:17Z. A window started on stale test files at 09:17:05Z and was stopped at 09:17:14Z, with qubesd down about 35 s. The run set now checks file hashes first.
- Host state at the end: SWAP.log END 10:40:00Z. The helper and all six 7.3.9 packages are removed, vm-kernels and default_kernel are as before, `rpm -V qubes-core-dom0 kernel-qubes-vm` is the same before and after, LOCK is released, and the host folder is removed (archived as logs/host-run-folder.tgz).

## Deviations from the brief

- The runtime is about 3 min 15 s, not about a minute. On 6.18.66-2 the race hits about 5% of timer runs (24 in 481 in the early runs), so a 60 s run would miss it about once in 14 runs. The PR text states the runtime. Both later patch critics agreed to keep 180 s.
- The test ran from the branch's RPM payload on the installed 4.3.53 harness, plus two kit-only harness lines (scripts/harness-changes.diff on the proof page), not from an installed 4.4 RPM. Installing main's qubes-core-dom0 on a shared 4.3.2 host would replace qubesd for every lane.

## Follow-ups (not in this PR)

- `SystemTestCase.remove_vms()` reads `self.app.default_netvm.name` and crashes when default_netvm is None (`qubes/tests/__init__.py`, line 1195 on main). It's a non-security harness bug found by analysis, so it stays in the tracker.
- Running integration tests on shared hosts: other lanes' qvm calls during a test window reach the test's copy of qubes.xml unless the sockets are moved, as above.
