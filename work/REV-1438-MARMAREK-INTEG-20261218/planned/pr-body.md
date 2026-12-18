The kernel defers freeing a grant until the other qube unmaps it. Unpatched kernels count the entry after dropping the list lock, so the reclaim timer can free it and decrement the counter first. If that empties the list, the counter reads -1 and the kernel warns. This panics qubes with kernel.warn_limit=1, such as Whonix qubes.

The test requested in QubesOS/qubes-linux-kernel#1438 starts two qubes without a net qube. One frees 16384 grants that the other still maps just before the reclaim timer runs. dom0 caps the freeing qube at 5% of a CPU, so that Xen can deschedule it between listing a grant and counting it. After three minutes, the test fails if the freeing qube's kernel log contains the warning. Both qubes run a new program from tests-data.

The test fails on the current 6.18 and 7.3 VM kernels, so it should merge only after the test kernels get the fix from QubesOS/qubes-linux-kernel#1438.

<details><summary><strong>Testing and verification</strong></summary>

I ran the test with qubes.tests.run on bare-metal Qubes OS 4.3.2 (Intel, Xen 4.19.6). I ran this branch's files on the 4.3.53 test harness with a wrapper that sets the VM kernel. The proof page describes the two required harness changes. Each run took just over three minutes:

| Kernel in the test qubes | Test result | Warnings in the freeing qube |
|---|---|---|
| 7.3.9-1 (no fix) | failed 5 of 5 | 85 in 794 cycles |
| 7.3.9-104 (this fix) | passed 5 of 5 | 0 in 800 cycles |
| 6.18.66-2 (no fix) | failed 5 of 5 | 38 in 792 cycles |

Each cycle frees 16384 grants. 7.3.9-104 is 7.3.9-1 plus the patch from QubesOS/qubes-linux-kernel#1438. The existing test_020_custom_persist still passes. I didn't test on openQA's workers, nested virtualization, AMD CPUs or templates other than fedora-44-xfce. The test skips when kernel.kptr_restrict=2, as on Whonix and Kicksecure templates.

Full logs and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/710ac069dcd2f3aaed6436944e2fe725eb6d6600/proofs/QubesOS__qubes-core-admin__gnttab-deferred-integ-test/README.md

</details>

<details><summary>7.3.9-1, without the fix (first of five runs)</summary>

```
  Free grants that another qube still maps while the kernel's grant ... FAIL
AssertionError: Lists differ: ['[   15.441516] WARNING: drivers/xen/gran[2039 chars]749'] != []
First list contains 17 additional elements.
First extra element 0:
'[   15.441516] WARNING: drivers/xen/grant-table.c:546 at gnttab_handle_deferred+0x2db/0x310, CPU#0: xen-balloon/38'
Ran 1 test in 202.661s
FAILED (failures=1)
```

</details>

<details><summary>7.3.9-104, with the fix (first of five runs)</summary>

```
  Free grants that another qube still maps while the kernel's grant ... ok
Ran 1 test in 194.637s
OK
```

</details>

<details><summary>6.18.66-2, without the fix (first of five runs)</summary>

```
  Free grants that another qube still maps while the kernel's grant ... FAIL
AssertionError: Lists differ: ['[   12.625784] WARNING: CPU: 0 PID: 759 [619 chars]320'] != []
First list contains 6 additional elements.
First extra element 0:
'[   12.625784] WARNING: CPU: 0 PID: 759 at drivers/xen/grant-table.c:545 gnttab_handle_deferred+0x2f0/0x320'
Ran 1 test in 195.084s
FAILED (failures=1)
```

</details>

<details><summary>test_020_custom_persist on main and with this commit</summary>

```
qubes.tests.integ.misc/TC_06_AppVM_fedora-44-xfce/test_020_custom_persist ... ok
Ran 1 test in 19.205s
OK
qubes.tests.integ.misc/TC_06_AppVM_fedora-44-xfce/test_020_custom_persist ... ok
Ran 1 test in 19.361s
OK
```

The first run used misc.py from main, the second from this commit.

</details>

Related to QubesOS/qubes-linux-kernel#1438

Written with AI assistance: Claude Opus 5.5 wrote the test and this description and ran every test run, GPT 6.3 Astra and Gemini 4 Neon reviewed the test, GPT 6.3 Astra reviewed this description, and nothing was checked by hand.
