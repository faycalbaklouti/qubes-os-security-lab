The kernel defers freeing a grant until the other qube unmaps it. Unpatched kernels count the entry after dropping the list lock, so the reclaim timer can free it and decrement the counter first. If that empties the list, the counter reads -1 and the kernel warns. This panics qubes with kernel.warn_limit=1, such as Whonix qubes.

The test requested in QubesOS/qubes-linux-kernel#1438 starts two qubes without a net qube. One frees 16384 grants that the other still maps just before the reclaim timer runs. dom0 caps the freeing qube at 5% of a CPU, so that Xen can deschedule it between listing a grant and counting it. After three minutes, the test fails if the freeing qube's kernel log contains the warning. Both qubes run a new program from tests-data.

The test fails on the current 6.18 and 7.3 VM kernels, so it should merge only after the test kernels get the fix from QubesOS/qubes-linux-kernel#1438.

[collapsed: Testing and verification]

[collapsed: 7.3.9-1, without the fix (first of five runs)]

[collapsed: 7.3.9-104, with the fix (first of five runs)]

[collapsed: 6.18.66-2, without the fix (first of five runs)]

[collapsed: test_020_custom_persist on main and with this commit]

Related to QubesOS/qubes-linux-kernel#1438

Written with AI assistance: Claude Opus 5.5 wrote the test and this description and ran every test run, GPT 6.3 Astra and Gemini 4 Neon reviewed the test, GPT 6.3 Astra reviewed this description, and nothing was checked by hand.
