skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council qubes-maintainer-review 2026-12-18T07:22:56Z
guide read: qubes-core-admin 2026-12-18T07:22:56Z
model: Claude Opus 5.5 (anthropic/claude-opus-5-5, PI_MODEL)

## Owner note (C1.2), 2026-12-18T08:30:31.873Z
1. Owner: the guest kernel owns the state (the deferred grant list and counter in drivers/xen/grant-table.c). The test only drives two qubes and reads the freeing qube's kernel log. In core-admin the test belongs to the integration suite, in misc.py's template-independent class TC_06_AnyOS_Misc.
2. Reused: SystemTestCase (test copy of qubes.xml, make_vm_name, remove_test_vms cleanup), TC_06_AnyOS_Misc.setUp (default template), create_remote_file, QubesVM.run and run_for_stdio, xid, libvirt_domain, the tests-data install (Makefile `cp -r tests-data`, one %files line), dispvm.py's pattern of a tests-data program written into a qube.
3. Siblings: TC_10_RemoteVMMixin creates its two qubes inside the test; vm_qrexec_gui test_010 stops its `vm.run()` process in `finally`; dispvm.py _get_open_script reads /usr/share/qubes/tests-data.
4. Places changed: qubes/tests/integ/misc.py (one method), tests-data/free-mapped-grants (new), rpm_spec/core-dom0.spec.in (+1 %files line).

## Duplication counts (C3.7)
- `asyncio.gather(`: 36 places on base, 39 on head (integ tests and tests-data)
- `create_on_disk()`: 104 places on base, 105 on head (integ tests and tests-data)
- `create_remote_file(`: 20 places on base, 21 on head (integ tests and tests-data)
- `setSchedulerParameters`: 0 places on base, 2 on head (integ tests and tests-data)
- `contextlib.suppress`: 6 places on base, 7 on head (integ tests and tests-data)
- `tests-data/`: 1 places on base, 2 on head (integ tests and tests-data)
- `skipTest(`: 61 places on base, 62 on head (integ tests and tests-data)
The growth is the new test's own two qubes, the one helper copy loop and the cap set and reset. No second place computes what an existing helper does. The grant and map roles share one file so the protocol constants exist once.

## Progress
- Plan council round 1 (GPT 6.3 Astra): 5 blocking, 6 non-blocking, all answered (round-1/RESPONSES.md); choice A.
- Commit c9635c41 (tree ff47d80b), black -l80 and pylint clean, style-check commit-msg 0/0.
- Branch RPM built in a Fedora 41 container (rpmbuild ok); payload misc.py and helper equal the git blobs (96b33f6d, e0a67b10); discovery checked on perf3bm with the payload's own harness and with the 4.3.53 tree.
- perf3bm session: LOCK taken by unit e2e-rev1438-lock; kernels 7.3.9-1 (signatures OK) and 7.3.9-104 added; default_kernel unchanged 6.18.66-2.
- Calibration cal618-1 (60 s, 6.18.66-2): failed on 1 warning in 52 cycles (timer during 50 frees); harness cleanup crashed on default_netvm None (host without a default net qube), qubes removed by the next setUp; the kit's tree now guards that line.
- CI on base and head: black and pylint identical and clean; mypy the same 3 errors (files outside the change).

## Progress (2026-12-18T09:21:45.162Z)
- Patch council: round 2 (GPT 6.3 Astra) 4 blocking, round 3 (Gemini 4 Neon; GPT returned a preamble only) 2 blocking, third patch round as REV-1438-MARMAREK-INTEG-PATCH round 1 (GPT 6.3 Astra) 2 blocking; every point answered in the round's RESPONSES.md. council.py counts the plan round in REV-1438-MARMAREK-INTEG's cap of 3, so the third patch round (the brief allows three) ran under its own item.
- Shape review (GPT 6.3 Astra): round 1 ship (tree 2ff84113), round 2 ship (tree 7ad3a99c, final). Final commit 5dea2d7d, tree 7ad3a99c1be148e4a95beef3f5f8f19aafd3cc15; RPM payload equals the commit's blobs (misc.py e3cf5a04, helper 9732f6dd).
- CI on 5dea2d7d: black and pylint clean, mypy the same 3 errors as main (files outside the change), unit tests in a Fedora 41 container the same FAILED/ERROR set as main (1067 passed, 19 failed, 36 errors, storage tests without root and loop devices).
- Incident (perf3bm, 08:38:06-08:38:09Z): during the noguard-base-020 window the test process (pid 269795) served the qubesd sockets with its copy of qubes.xml and carried out EXP-INPUT-DIV-XORG-X11-20261218's qvm-remove of e2e-x11-obs and e2e-x11-vic (volumes deleted, real qubes.xml unchanged). Repaired at 09:14:56Z through the real qubesd (qvm-remove -f, rc 0, nothing left), with notes in SWAP.log for that lane. Since then the test process serves its API sockets in /run/e2e-rev1438 (kit e2e_run.py), so calls to the real sockets fail while qubesd is stopped instead of reaching the test copy.
- Other host events, all logged in SWAP.log: a runner hung in setUp while removing the qube the unguarded baseline run left (09:00:42-09:07), released by SIGINT and stopped; leftovers removed by kit/cleanup-leftovers.sh (09:10:09Z, 09:17:4xZ); one window started with stale test files at 09:17:05Z and was stopped at 09:17:14Z (qubesd down about 35 s); runset.sh now checks the files against the commit's blob hashes first.
- Final run set (all windows on tree 7ad3a99c files) started 09:20:37Z.

## Final state (2026-12-18T10:57:12Z)
- Run set on tree 7ad3a99c (18 windows, 09:21-10:39Z): 7.3.9-1 failed 5/5 (85 warnings in 794 cycles), 7.3.9-104 passed 5/5 (0 in 800), 6.18.66-2 failed 5/5 (38 in 792); test_020_custom_persist ok on main and head; teardown run clean. Host restored (SWAP.log END 10:40:00Z), folder removed (logs/host-run-folder.tgz).
- Texts: PR body by prose_writer (claude-opus-5-5), PRBODY round 1 clean (GPT 6.3 Astra cuts taken), style-check 0 FAIL / 1 WARN (S6 disclosure); reply by prose_writer (claude-opus-5-5), REPLY round 1 clean, style-check 0/0.
- Queued: JUDGE-QUEUE/items/REV-1438-MARMAREK-INTEG-pr.json and REV-1438-MARMAREK-INTEG-reply.json (priority maintainer; reply depends_on the PR, fill_links CORE_ADMIN_PR_URL). Proof: proof-for-publish/QubesOS__qubes-core-admin__gnttab-deferred-integ-test (161 files, README 753d5d14).
skills loaded: qubes-description-quality clear-human-communication 2026-12-18T11:05:25Z (resume: README placeholder fix)
