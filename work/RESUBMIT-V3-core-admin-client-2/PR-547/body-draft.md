`qvm-remove A B` crashes with an AssertionError traceback when removing A succeeds and B is still in use, instead of printing where B is used. The first removal drops the qube list cache, `vm_dependencies()` then gets a fresh dom0 object as the value of `default_guivm`, and `QubesVM.klass` reads its class from `admin.vm.List`. On dom0 that call lists all the qubes, and `klass` asserted the reply has exactly one line.

`klass` now takes the qube's own line from the reply, parsed the same way `refresh_cache()` does, so dom0 gets its class from dom0's line. Other qubes still get a one-line reply, so nothing changes for them. The second commit adds a unit test with a two-line reply.

One limitation: a qube whose policy hides dom0 from `admin.vm.List` now gets a KeyError on dom0's klass where it got an AssertionError before.

Fixes QubesOS/qubes-issues#10926

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with the fix backported onto qubes-core-admin-client 4.3.36 (the same code change; main does not install on R4.3). Before, `qvm-remove t1 t2` with t2 as default_template removed t1 and then printed the AssertionError traceback; after, it removed t1 and printed "VM t2 cannot be removed. It is in use as: - global property default_template". Creating and removing an unused qube, removing a single in-use qube, qvm-ls and `qvm-prefs dom0 klass` gave the same output before and after. The new unit test fails on main and with the fix reverted, and passes on the branch; pylint and run-tests in the CI image give the same results on main and on each commit. I did not test on bare metal, and main itself only through the unit tests. Full logs: PROOF_URL

</details>
