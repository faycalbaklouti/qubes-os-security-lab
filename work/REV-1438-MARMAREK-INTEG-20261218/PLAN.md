# Plan: integration test for the deferred-grant race (QubesOS/qubes-linux-kernel#1438)

Problem. marmarek asked on qubes-linux-kernel#1438 for the race test "in the repo", that is qubes-core-admin `qubes/tests/integ/`. A qube frees grants that another qube still maps; the reclaim timer can run between the list insertion and the counter increment in `gnttab_add_deferred()`, sees -1 and warns (Whonix panics, warn_limit=1). Our reproducer (two qubes, gntalloc and gntdev, timer tracing in the freeing qube, dom0 caps it at 5% CPU) warned in 5 of 5 one-minute runs on 7.3.9-1 and 10 of 10 on 6.18.66-2, and 0 of 5 on a build of the PR branch.

## Options

A. One test method in `misc.py` `TC_06_AnyOS_Misc` (template independent, runs once with the default template). The program that runs inside the two qubes is a new `tests-data/free-mapped-grants`, read from `/usr/share/qubes/tests-data/` and written into the qubes with `run_for_stdio("cat > ...", input=...)`. One `%files` line in the spec. About 50 lines in misc.py, 150 in the helper.
B. New module `qubes/tests/integ/grant_table.py` with its own class, a `load_tests` line and a spec line, same helper. About 25 more lines of boilerplate (license header, class, registration) for one test.
C. Helper embedded as string constants in misc.py and written with `create_remote_file`. No tests-data file or spec line, but 150 lines of Python inside a string that black and pylint never see.
D. Per-template class via `create_testcases_for_templates`. The kernel under test comes from dom0, so every template runs the same kernel test again and multiplies the runtime.

## Maintainers' preference (evidence)

- misc.py was created by marmarek (9a898938, Feb 2025) for tests without a better home, and `TC_06_AnyOS_Misc` (56b3b941) already hosts template-independent tests whose VMs are created inside the test. The repository guide (C4.3): no new class or setUp when an existing one can host the test.
- A program that runs inside a qube already lives in tests-data: dispvm.py `_get_open_script()` reads `/usr/share/qubes/tests-data/dispvm-open-thunderbird-attachment` and writes it with `run_for_stdio("cat > ...")` (marmarek, e0d807ec). The spec lists that file in `%files`.
- His first suggestion was an existing module (network.py), not a new one.

Choice: A.

## Test shape

- Two AppVMs from the default template, the freeing one with one vCPU. Skip when the freeing qube lacks `/dev/xen/gntalloc` or the timer trace events, or the mapping qube lacks `/dev/xen/gntdev`.
- The helper's freeing side prints the control grant references first; the test reads that line (no polling), caps the freeing qube at 5% (libvirt `setSchedulerParameters` cap, or `xl sched-credit2 -c` if libvirt's Xen driver refuses), starts the mapping side, and removes the cap in `finally` before reading the kernel log.
- Asserts: both sides exit 0; the reclaim timer ran during at least one free (otherwise the test exercised nothing); no `WARNING` line naming `gnttab_handle_deferred` in the freeing qube's kernel log.
- Teardown: `finally` stops the qrexec processes that still run; SystemTestCase removes the qubes, which also drops the cap with the domain.
- Duration: one constant. 60 s if the measured rates allow. 6.18.66-2 warned in 14 of 271 cycles (5%), which predicts about one miss in 20 one-minute runs, so the end-to-end runs decide between 60 and 120 s, and the PR states the measured miss rate.

## Helper (`tests-data/free-mapped-grants`, Python 3, run as root)

One file with two roles that share the control-page protocol, so its constants exist once. The jiffy rate comes from the traced timer's own timeout (`jiffies + HZ`), not an assumed HZ. `select()` on `trace_pipe` waits for trace events instead of sleeping. The timed waits that aim the free 20 ms before the expiry and the unmap 0.2 ms after it are the behaviour under test. The map side busy-polls the shared page, because it must react within a fraction of a millisecond.

## Commit and checks

One commit, `tests: ...` prefix, author faycalbaklouti, no trailers, a `QubesOS/qubes-linux-kernel#1438` line. black -l80 and pylint on misc.py; the helper formatted the same way although CI doesn't lint tests-data.

## End-to-end proof

Bare-metal Qubes OS 4.3.2 (perf3bm or perf2bm), /root/e2e/LOCK, qubesd stopped only in quiet windows. The 4.3.53 source tree plus the branch's misc.py and the misc line of main's `load_tests` (4.3.53 doesn't list misc) on PYTHONPATH; the helper at its installed path, removed afterwards. Kernels: 6.18.66-2 (default), 7.3.9-1 and 7.3.9-104 (PR head) added without replacing anything; a lane-local wrapper sets the kernel in the test's own qubes.xml copy. Five runs on each kernel with the repository's runner, one run of a neighbouring misc test, then restore and `rpm -V`.

Out of scope: any change to qubes-linux-kernel or to the reproducer's published proof.

## Texts (planned 18 Dec, after shape round 2 said ship for tree 7ad3a99c)

PR body for QubesOS/qubes-core-admin, title = commit subject + `[bug:mid]` (the tag of #1438). The reader is marmarek, who asked for the test. Visible, about 60 words (the repository's contributor median is 61): the race and its effect in plain words, what the test does to hit it (two qubes, 16384 grants, the 5% cap), that it fails without the fix from #1438 and passes with it, its run time, and the one limitation that decides merge order: current kernels fail it until they carry the fix. Options: (a) all of that visible plus a results table; (b) visible what-and-why only, results in the bold Testing and verification fold (D2.6, marmarek's 15 Dec steer), decisive lines per arm in plain folds, full logs on the proof page; (c) "See commit message" plus folds. Choice (b): (a) puts test narration in visible text, against marmarek's steer, and (c) hides the merge-order limitation he needs. Last lines: `Related to QubesOS/qubes-linux-kernel#1438`, then the disclosure sentence with the models.

Reply on #1438, a top-level comment answering marmarek's "Test in the repo better": the PR link first (placeholder filled from the PR item), then one sentence of results, then the parenthesised disclosure. Options: (a) link and results; (b) link only; (c) link, results and the merge-order note. Choice (a), because he asked whether the test is reliable. The merge-order note is in the PR, and the reply doesn't repeat it.

## Decision after council round 1 (GPT 6.3 Astra)

Option A. The helper is written with `create_remote_file`, and the cap is set through libvirt only. Every wait has a deadline, and `finally` kills leftover processes and removes the cap. The texts claim only observed counts and state that the test fails on kernels without the #1438 fix. The proof uses the branch RPM's payload (file list and sha256 checked), checks discovery with the payload's harness, and runs the behaviour on the 4.3.53 harness. The 7.3.9-1 and 7.3.9-104 runs interleave, five more run on 6.18.66-2, and misc.py's template tests and CI's checks run on base and head. Answers: council round-1/RESPONSES.md.
