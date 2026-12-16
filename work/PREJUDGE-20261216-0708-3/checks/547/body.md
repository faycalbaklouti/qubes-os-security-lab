If a later qube is still in use, `qvm-remove` crashes with an AssertionError traceback instead of reporting where it is used. The first removal clears the qube list cache. The dependency check recreates the dom0 object. Reading its class calls `admin.vm.List`, which returns all qubes on dom0. `QubesVM.klass` asserted that this reply has exactly one line.

`klass` now reads the requested qube's class from its own line.

If policy hides dom0 from `admin.vm.List`, reading dom0's class now raises KeyError instead of AssertionError.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with the fix backported onto qubes-core-admin-client 4.3.36 (the same code change; main does not install on R4.3). Before, `qvm-remove t1 t2` with t2 as default_template removed t1 and then printed the AssertionError traceback; after, it removed t1 and printed "VM t2 cannot be removed. It is in use as: - global property default_template". Creating and removing an unused qube, removing a single in-use qube, qvm-ls and `qvm-prefs dom0 klass` gave the same output before and after. The new unit test fails on main and with the fix reverted, and passes on the branch; pylint and run-tests in the CI image give the same results on main and on each commit. I ran only unit tests on main and did no bare-metal testing. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-admin-client__547-rework/README.md

</details>

<details><summary>Before and after: qvm-remove t1 t2, t2 is default_template</summary>

4.3.36:
```
$ qvm-remove t1 t2
...
AssertionError
```

4.3.36 with this fix:
```
$ qvm-remove t1 t2
VM t2 cannot be removed. It is in use as:
 - global property default_template
qvm-remove: error: Domain is in use: 't2';  see 'journalctl -u qubesd -e' in dom0 for details
```

</details>

Fixes QubesOS/qubes-issues#10926

Written with AI assistance: a user reported the crash, and AI models found the cause, wrote the fix, the test and this description, and ran the tests in a Qubes OS 4.3.2 lab and in the CI container, with no step checked by hand.
