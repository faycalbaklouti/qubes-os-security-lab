If a later qube is still in use, `qvm-remove` crashes with an AssertionError traceback instead of reporting where it is used. The first removal clears the qube list cache. The dependency check recreates the dom0 object. Reading its class calls `admin.vm.List`, which returns all qubes on dom0. `QubesVM.klass` asserted that this reply has exactly one line.

`klass` now reads the requested qube's class from its own line.  

If policy hides dom0 from `admin.vm.List`, reading dom0's class now raises KeyError instead of AssertionError.

[collapsed: Testing and verification]

[collapsed: Before and after: qvm-remove t1 t2, t2 is default_template]

Fixes QubesOS/qubes-issues#10926

Written with AI assistance: a user reported the crash, and AI models found the cause, wrote the fix, the test and this description, and ran the tests in a Qubes OS 4.3.2 lab and in the CI container, with no step checked by hand.
