Setting the default net qube to its current value disconnects the running qubes that follow it. `property-pre-set:netvm` detaches each of them, and `property-reset:netvm` then skips the reattachment because the old and new values match.

If a qube refuses a `default_netvm` change in its pre-set handler, the qubes handled before it stay disconnected, and a paused one keeps a deferred change. No handler refuses at that point today, but ben-grande noted in #1029 that one might.

The pre-set handler now only checks the new value. `property-set:netvm` detaches the old vif just before attaching the new net qube or records the deferred change for a paused qube. A deferred change to no net qube fires `property-set:netvm` too. `detach_network()` takes the interface from the libvirt domain, so it no longer needs the `netvm` property.

This is a draft because a libvirt detach error now occurs after `netvm` changes, leaving the qube on its old vif. Retrying a switch to another net qube detaches again, but retrying a removal, a reset to the default or a `default_netvm` change doesn't. Should a failed detach in `property-set:netvm` be reported as an error, as a failed attach is today, or should it fail closed and disconnect the qube?

#1042 also changes the `property-pre-set:netvm` handler in `qubes/vm/mix/net.py`, so the two conflict. Once either is merged, I'll rebase the other.

<details><summary><strong>Testing and verification</strong></summary>

On bare-metal Qubes OS 4.3.2, I rebuilt qubes-core-dom0 4.3.53 with this change, installed it, then the signed package again. A running qube followed the default net qube, and `qubes-prefs default_netvm` was set to its current value. The qube lost its vif and ping failed both times with the signed package. With the change, the vif stayed and ping worked.

With the change, a running qube also moved from the inherited net qube to an explicit one and to none. Paused changes to none and to another net qube took effect on resume, and an HVM with the PV network driver moved to another net qube. Network integration tests 000, 001 (paused qubes) and 110 to 114 pass with the patched 4.3.53 tree on `PYTHONPATH` and qubesd stopped.

In the repository's CI container, the new test_210 (same default value) and test_211 (a refused change after a running and a paused qube) fail on main and with the fix reverted, and pass with the fix. Restoring only the early deferred write makes test_211 fail alone. The full unit suite has the same failures as main, none in the touched modules, and black, pylint and mypy report the same as on main.

A failing detach was tested only in a unit-level experiment with mocked calls. During a `default_netvm` change, running templates whose netvm is at its default get one extra `detach_network()` call, which returns without detaching.

Full logs and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9d61353dce759448870c1d1c5ecf0464b07a6f76/proofs/QubesOS__qubes-core-admin__netvm-change-tests/README.md

</details>

<details><summary>Installed package: default_netvm set to its current value</summary>

```
$ qubes-prefs default_netvm net-a   # default_netvm is already net-a
### package arm stock: qubes-core-dom0-4.3.53-1.fc41.noarch
after setting default_netvm to its current value: test-pvh netvm net-a
test-pvh: []
ping 192.168.123.45 from test-pvh: exit 2
### package arm patched: qubes-core-dom0-4.3.53-1.r1029.fc41.noarch
after setting default_netvm to its current value: test-pvh netvm net-a
test-pvh: [backend=677 state=4 ]
ping 192.168.123.45 from test-pvh: exit 0
### package arm stock-again: qubes-core-dom0-4.3.53-1.fc41.noarch
after setting default_netvm to its current value: test-pvh netvm net-a
test-pvh: []
ping 192.168.123.45 from test-pvh: exit 2
```

</details>

<details><summary>Integration tests with the change</summary>

```
$ N=qubes.tests.integ.network/VmNetworking_fedora-44-xfce
$ python3 -m qubes.tests.run -v $N/test_000 $N/test_110 $N/test_111
Ran 3 tests in 108.903s
OK
$ python3 -m qubes.tests.run -v $N/test_001
Ran 6 tests in 252.804s
OK
$ python3 -m qubes.tests.run -v $N/test_112 $N/test_113 $N/test_114
Ran 3 tests in 177.099s
OK
```

</details>

<details><summary>Unit tests</summary>

```
$ python3 -m pytest -q qubes/tests/app.py::TC_90_Qubes::test_208_default_netvm_change qubes/tests/app.py::TC_90_Qubes::test_209_default_netvm_reset qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_set_same qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused qubes/tests/vm/mix/net.py
== main + tests
FAILED qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_set_same
FAILED qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused
2 failed, 15 passed, 1 skipped, 26 subtests passed in 2.07s
== fix + tests
17 passed, 1 skipped, 26 subtests passed in 2.10s
== fix reverted
FAILED qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_set_same
FAILED qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused
2 failed, 15 passed, 1 skipped, 26 subtests passed in 2.30s
== mutant: early deferred write only
FAILED qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused
1 failed, 16 passed, 1 skipped, 26 subtests passed in 2.49s
```

</details>

For: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519

Written with AI assistance: Claude Opus 5.5 wrote the change, its tests and this text, GPT 6.3 Astra reviewed the change and trimmed the text, and scripts ran the tests with no check by hand.
