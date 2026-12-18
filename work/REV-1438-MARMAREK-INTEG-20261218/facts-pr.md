# Facts for the PR body (QubesOS/qubes-core-admin)

Title (fixed, the commit subject plus the tag of QubesOS/qubes-linux-kernel#1438): tests: check freeing grants another qube still maps [bug:mid]

## Reader and context

- The reader is marmarek, the maintainer who merges qubes-core-admin and qubes-linux-kernel. He asked for this test on QubesOS/qubes-linux-kernel#1438 ("Test in the repo better") after our reply there said the race needs two qubes, a program in them, a CPU cap set from dom0 and kernel tracing in one qube. He knows grant tables, the integration tests and openQA; don't explain basics.
- QubesOS/qubes-linux-kernel#1438 ("Fix race in Xen deferred grant accounting [bug:mid]") moves the counter increment in gnttab_add_deferred() under the list lock.

## What breaks (visible)

- When a qube frees a grant that another qube still maps, the kernel puts the grant on a deferred list, and a reclaim timer frees it once the other qube unmaps it. Kernels without the fix count the entry only after dropping the list lock, so the timer can free it and decrement the counter first. If that empties the list, the counter reads -1 and the kernel warns. This panics qubes with kernel.warn_limit=1, such as Whonix qubes.

## What the change does (visible)

- A new test in the integration tests' misc module (test_020_free_grants_still_mapped in TC_06_AnyOS_Misc, run once with the default template). It starts two qubes without a net qube. One frees 16384 grants that the other still maps, just before the reclaim timer runs. dom0 caps the freeing qube at 5% of a CPU, so that Xen can deschedule it between listing a grant and counting it. After three minutes of this the test fails if the freeing qube's kernel log has the warning.
- The program that runs in both qubes is a new file in tests-data, packaged with the other test data.
- It fails on kernels without the fix from QubesOS/qubes-linux-kernel#1438, which today means the current 6.18 and 7.3 VM kernels, so it belongs after that fix reaches the kernels the tests run on. (A limitation that decides when to merge: keep it visible, one sentence.)
- A run takes a little over three minutes (195 to 203 s in these runs), three of them load.

## Testing and verification (bold fold, not visible text)

- Bare-metal Qubes OS 4.3.2, Intel, Xen 4.19.6, KSM off, qubes-core-dom0 4.3.53. The test ran with the repository's runner, qubes.tests.run, through a small wrapper that sets the VM kernel in the test's copy of qubes.xml (on the proof page). It ran the files from the branch's RPM payload on the 4.3.53 test harness, with qubesd stopped for each run. The harness needed the misc line of main's load_tests and a guard for a host without a default net qube; both are on the proof page.
- The test qubes ran each kernel in turn: the official 7.3.9-1, 7.3.9-104 built from the #1438 branch head (the same source and configuration plus the patch), and the default 6.18.66-2. The 7.3.9-1 and 7.3.9-104 runs alternated.
- Results, five runs per kernel (this table belongs in the fold):

  | Kernel in the test qubes | Test result | Warnings in the freeing qube |
  |---|---|---|
  | 7.3.9-1 (no fix) | failed 5 of 5 | 85 in 794 cycles |
  | 7.3.9-104 (this fix) | passed 5 of 5 | 0 in 800 cycles |
  | 6.18.66-2 (no fix) | failed 5 of 5 | 38 in 792 cycles |

  A cycle is one free of the 16384 grants, aimed at one timer run. In every run the timer ran during at least 150 of the 157 to 161 frees.
- Regression: misc.py's test_020_custom_persist passed on main and with this commit. A run that destroyed the mapping qube 20 s into the load failed on the exit-status check, with both programs' error output in the message, and left no qube, volume or qrexec client behind.
- CI's checks on the commit: black and pylint clean, mypy with the same 3 errors as main, unit tests with the same results as main.
- Not tested: openQA's workers, nested virtualization, AMD CPUs, templates other than fedora-44-xfce. The test skips when gntalloc, gntdev or the timer trace events are missing, or when kernel.kptr_restrict=2 hides kernel addresses, which Whonix and Kicksecure templates set.
- Full logs and scripts: PROOF_URL

## Decisive lines (plain folds, one per arm)

Quote these verbatim in plain folds below the Testing and verification fold, one fold each. Each run was `E2E_KERNEL=<kernel> python3 e2e_run.py -v qubes.tests.integ.misc/TC_06_AnyOS_Misc/test_020_free_grants_still_mapped` in dom0 with qubesd stopped; e2e_run.py (on the proof page) calls qubes.tests.run's main() after setting the VM kernel in the test's copy of qubes.xml.

Fold "7.3.9-1, without the fix (first of five runs)":
```
  Free grants that another qube still maps while the kernel's grant ... FAIL
AssertionError: Lists differ: ['[   15.441516] WARNING: drivers/xen/gran[2039 chars]749'] != []
First list contains 17 additional elements.
First extra element 0:
'[   15.441516] WARNING: drivers/xen/grant-table.c:546 at gnttab_handle_deferred+0x2db/0x310, CPU#0: xen-balloon/38'
Ran 1 test in 202.661s
FAILED (failures=1)
```

Fold "7.3.9-104, with the fix (first of five runs)":
```
  Free grants that another qube still maps while the kernel's grant ... ok
Ran 1 test in 194.637s
OK
```

Fold "6.18.66-2, without the fix (first of five runs)":
```
  Free grants that another qube still maps while the kernel's grant ... FAIL
AssertionError: Lists differ: ['[   12.625784] WARNING: CPU: 0 PID: 759 [619 chars]320'] != []
First list contains 6 additional elements.
First extra element 0:
'[   12.625784] WARNING: CPU: 0 PID: 759 at drivers/xen/grant-table.c:545 gnttab_handle_deferred+0x2f0/0x320'
Ran 1 test in 195.084s
FAILED (failures=1)
```

Fold "test_020_custom_persist on main and with this commit":
```
qubes.tests.integ.misc/TC_06_AppVM_fedora-44-xfce/test_020_custom_persist ... ok
Ran 1 test in 19.205s
OK
qubes.tests.integ.misc/TC_06_AppVM_fedora-44-xfce/test_020_custom_persist ... ok
Ran 1 test in 19.361s
OK
```
(the first three lines are main's misc.py, the last three this commit's)

## Trailer

- Related to QubesOS/qubes-linux-kernel#1438
- Last line, exactly: Written with AI assistance: Claude Opus 5.5 wrote the test and this description and ran every test run, GPT 6.3 Astra and Gemini 4 Neon reviewed the test, GPT 6.3 Astra reviewed this description, and nothing was checked by hand.
