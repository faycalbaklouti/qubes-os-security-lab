Removing several qubes with one qvm-remove command crashes with an AssertionError traceback when a later qube is still in use, instead of saying where it is used. The first removal clears the qube list cache. The dependency check then creates a new dom0 object, and reading its class calls `admin.vm.List`, which on dom0 lists all the qubes. `QubesVM.klass` asserted that this reply has exactly one line.

`klass` now takes the line of the qube itself from the reply, so dom0 gets its class from its own line. Other qubes still get a one-line reply, so nothing changes for them. The second commit adds a unit test with a two-line reply.

One limitation: a qube whose policy hides dom0 from `admin.vm.List` now gets a KeyError on dom0's klass where it got an AssertionError before.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with the fix backported onto qubes-core-admin-client 4.3.36 (the same code change; main does not install on R4.3). Before, `qvm-remove t1 t2` with t2 as default_template removed t1 and then printed the AssertionError traceback; after, it removed t1 and printed "VM t2 cannot be removed. It is in use as: - global property default_template". Creating and removing an unused qube, removing a single in-use qube, qvm-ls and `qvm-prefs dom0 klass` gave the same output before and after. The new unit test fails on main and with the fix reverted, and passes on the branch; pylint and run-tests in the CI image give the same results on main and on each commit. I did not test on bare metal, and main itself only through the unit tests. Full logs: PROOF_URL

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
