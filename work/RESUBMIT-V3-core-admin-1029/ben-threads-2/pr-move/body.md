Setting the default net qube to its current value disconnects the running qubes that use it. `property-pre-set:netvm` detaches each of them, and `property-reset:netvm` then skips the reattachment because the old and new values match.

A refused change has a similar problem. If a qube refuses a default_netvm change in its pre-set handler, the qubes handled before it stay disconnected, and a paused one keeps a deferred change. No handler refuses that way today, but as ben-grande said in #1029, one might in the future.

Move the detachment and the deferred change to `property-set:netvm`, so the pre-set handler only checks the new value. The old vif is now detached right before the new net qube is attached, and a paused qube records its deferred change at the same point. A deferred change to no net qube fires `property-set:netvm` too. `detach_network()` takes the interface from the libvirt domain, so it no longer needs the netvm property.

This is a draft because of one side effect. A libvirt error while detaching now comes after the new value is stored, so the qube keeps its old vif while netvm shows the new one. Retrying a switch to another net qube detaches again, but retrying a removal, a reset to the default or a default_netvm change doesn't. Should a failed detach in `property-set:netvm` be reported as an error, as a failed attach is today, or should it fail closed and disconnect the qube?

<details><summary><strong>Testing and verification</strong></summary>

On bare-metal Qubes OS 4.3.2, I rebuilt qubes-core-dom0 4.3.53 with this change, installed it, then the signed package again. A running qube followed the default net qube, and `qubes-prefs default_netvm` was set to its current value. With the signed package the qube lost its vif and its ping failed. With the change the vif stayed and the ping worked. With the signed package again it failed the same way.

With the change, a running qube also moved from the inherited net qube to an explicit one and to none. Paused changes to none and to another net qube took effect on resume, and an HVM with the PV network driver moved to another net qube. The network integration tests 000, 001 (paused qubes) and 110 to 114 pass with the change, run from a 4.3.53 tree with the change on `PYTHONPATH` and qubesd stopped.

In the repository's CI container, the new test_210 (same default value) and test_211 (a refused change after a running and a paused qube) fail on main and with the fix reverted, and pass with the fix. Restoring only the early deferred write makes test_211 fail alone. The full unit suite has the same failures as main, none in the touched modules, and black, pylint and mypy report the same as on main.

A failing detach was tested only in a unit-level experiment with mocked calls. During a default_netvm change, running templates whose netvm is at its default get one extra `detach_network()` call, which returns without detaching.

Full logs and scripts: PROOF_URL

</details>

<details><summary>Installed package: default_netvm set to its current value</summary>

```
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
$ python3 -m qubes.tests.run -v qubes.tests.integ.network/VmNetworking_fedora-44-xfce/test_000 …/test_110 …/test_111
Ran 3 tests in 108.903s
OK
$ python3 -m qubes.tests.run -v qubes.tests.integ.network/VmNetworking_fedora-44-xfce/test_001
Ran 6 tests in 252.804s
OK
$ python3 -m qubes.tests.run -v qubes.tests.integ.network/VmNetworking_fedora-44-xfce/test_112 …/test_113 …/test_114
Ran 3 tests in 177.099s
OK
```

</details>

<details><summary>Unit tests</summary>

```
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

Written with AI assistance: Claude Opus 5.5 wrote the change, its tests and this text, GPT 6.3 Astra reviewed the change and trimmed the text, and scripts ran the tests on a bare-metal Qubes OS 4.3.2 host with no check by hand.
