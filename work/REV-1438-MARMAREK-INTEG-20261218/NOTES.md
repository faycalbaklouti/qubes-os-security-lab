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
