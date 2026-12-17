Reapplying the default net qube disconnects running qubes that inherit it. `property-pre-set:netvm` detaches them, but `property-reset:netvm` skips reattachment because the values match.

If a pre-set handler refuses a `default_netvm` change, earlier running qubes stay disconnected and paused ones keep a deferred change. Today, handlers can refuse only before the first detach. ben-grande raised the later case in #1029.

Pre-set now only checks the new value. `property-set:netvm` detaches the old vif just before attaching the new net qube, or defers the change for a paused qube. Deferred removals also fire `property-set:netvm`. `detach_network()` now gets the interface from the libvirt domain instead of `netvm`.

A libvirt error for one qube no longer ends the loop that applies a new `default_netvm`. A new first commit catches it for each qube, logs it on the qube's log and goes on with the others, as `on_domain_started_net()` does for attach errors when a net qube starts. Without it, the qubes after the failing one keep their old interface (or none, on main), and the Admin API call fails before qubes.xml is saved. With it, the call returns and the new default is saved. A direct `netvm` change still returns the error to its caller.

Draft because a failed libvirt detach now leaves `netvm` changed but the old vif attached. The qube whose detach failed can keep its old interface, also on a change to none, and reapplying the default doesn't retry the detach. One point is still open: whether a failed detach should also block that qube's traffic through the old net qube.

#1042 conflicts in `property-pre-set:netvm` (`qubes/vm/mix/net.py`). Once either merges, I'll rebase the other.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2. I installed four builds of qubes-core-dom0 4.3.53 in turn: the signed stock package, a rebuild from the repository's spec with the two posted commits, a rebuild with all three commits, and the stock package again.

Two net qubes, net-a and net-b, were running. Three running qubes followed the default net qube net-a. To make the libvirt detach of qube-2 fail, I first removed its vif with `xl network-detach`. libvirt then still lists an interface that libxl no longer has, so `virsh detach-device` fails at once with "An error occurred, but the cause is unknown". Then I ran `qubes-prefs default_netvm net-b`.

On stock, the change was refused (exit 1) and the default stayed net-a. qube-1 was left without a vif. With the posted commits, the command also exited 1. qube-1 moved to net-b, but qube-3 kept its vif on net-a while its netvm showed net-b, and qubes.xml kept net-a. With all three commits, the command exited 0. qube-1 and qube-3 moved to net-b and could reach it. qube-2 got one "Cannot update network" warning, and qubes.xml saved net-b. Stock installed again behaved like stock.

Reapplying the same default on stock removed the vifs of all three running qubes. On the posted commits and with all three commits, none of them lost its vif.

With all three commits, I also checked these cases, each from a reset state. An ordinary switch moved all three qubes to net-b, and setting the same default again left every vif in place. A change to a halted net qube was refused and nothing changed. A paused qube kept its vif until it was unpaused, then moved. A direct `qvm-prefs <qube> netvm` whose detach fails exited 1. The posted commits gave the same results.

In the repository's CI container, test_212 fails on the posted head and with the new commit reverted, and passes with it. It injects a libvirt error on detach, then on attach, for one of two running qubes. On main with only the new commit, its attach case passes and its detach case fails. test_210 and test_211 behave as before. The full unit suite has the same 51 failures and errors as main, in the storage, initial-pool and extra-test classes. black, pylint (10.00/10) and mypy give the same results as on main.

I didn't test live a detach that fails while the interface is still attached, because the injected failure removed the interface first. In this run qube-2 had no vif, and restarting it connects it to net-b. A running template whose netvm is at its default gets one extra `detach_network()` call during a `default_netvm` change. It finds no interface and returns: the host's running template had none in its libvirt XML before each switch.

Full logs are on the proof page: PROOF_URL

</details>

<details><summary>Stock 4.3.53: change refused, qube-1 left without a vif</summary>

```
$ qubes-prefs default_netvm net-b
qubes-prefs: error: Failed to access 'default_netvm' property
exit code 1
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.property.Set' dest=b'dom0' arg=b'default_netvm' len(untrusted_payload)=15
libvirt.libvirtError: An error occurred, but the cause is unknown
default_netvm in qubesd: [- net-a]; in qubes.xml: [<property name="default_netvm">net-a</property>]
domids: net-a=1212 net-b=1213
qube-1: netvm=[D net-a] state=Running vifs=[] libvirt-interfaces=0 deferred-netvm-original=[]
qube-2: netvm=[D net-a] state=Running vifs=[] libvirt-interfaces=1 deferred-netvm-original=[]
qube-3: netvm=[D net-a] state=Running vifs=[backend=1212 state=4 ] libvirt-interfaces=1 deferred-netvm-original=[]
ping 10.250.2.1 from qube-1: exit 2
ping 10.250.2.1 from qube-3: exit 1
```

</details>

<details><summary>Posted commits: the loop stops, qube-3 stays on net-a</summary>

```
$ qubes-prefs default_netvm net-b
qubes-prefs: error: Failed to access 'default_netvm' property
exit code 1
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.property.Set' dest=b'dom0' arg=b'default_netvm' len(untrusted_payload)=15
libvirt.libvirtError: An error occurred, but the cause is unknown
default_netvm in qubesd: [- net-b]; in qubes.xml: [<property name="default_netvm">net-a</property>]
domids: net-a=1212 net-b=1213
qube-1: netvm=[D net-b] state=Running vifs=[backend=1213 state=4 ] libvirt-interfaces=1 deferred-netvm-original=[]
qube-2: netvm=[D net-b] state=Running vifs=[] libvirt-interfaces=1 deferred-netvm-original=[]
qube-3: netvm=[D net-b] state=Running vifs=[backend=1212 state=4 ] libvirt-interfaces=1 deferred-netvm-original=[]
ping 10.250.2.1 from qube-1: exit 0
ping 10.250.2.1 from qube-3: exit 1
```

</details>

<details><summary>All three commits: the loop goes on, the default is saved</summary>

```
$ qubes-prefs default_netvm net-b
exit code 0
WARNING: vm.qube-2: Cannot update network
libvirt.libvirtError: An error occurred, but the cause is unknown
default_netvm in qubesd: [- net-b]; in qubes.xml: [<property name="default_netvm">net-b</property>]
domids: net-a=1212 net-b=1213
qube-1: netvm=[D net-b] state=Running vifs=[backend=1213 state=4 ] libvirt-interfaces=1 deferred-netvm-original=[]
qube-2: netvm=[D net-b] state=Running vifs=[] libvirt-interfaces=1 deferred-netvm-original=[]
qube-3: netvm=[D net-b] state=Running vifs=[backend=1213 state=4 ] libvirt-interfaces=1 deferred-netvm-original=[]
ping 10.250.2.1 from qube-1: exit 0
ping 10.250.2.1 from qube-3: exit 0
```

</details>

<details><summary>Unit tests</summary>

```
$ python3 -m pytest -v qubes/tests/app.py::TC_90_Qubes::test_208_default_netvm_change qubes/tests/app.py::TC_90_Qubes::test_209_default_netvm_reset qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_set_same qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused qubes/tests/app.py::TC_90_Qubes::test_212_default_netvm_change_network_error qubes/tests/vm/mix/net.py
== posted head + tests commit
SUBFAILED[detach_network] qubes/tests/app.py::TC_90_Qubes::test_212_default_netvm_change_network_error
SUBFAILED[attach_network] qubes/tests/app.py::TC_90_Qubes::test_212_default_netvm_change_network_error
2 failed, 18 passed, 1 skipped, 26 subtests passed in 2.84s
== this branch
18 passed, 1 skipped, 28 subtests passed in 2.58s
== this branch, first commit reverted
SUBFAILED[detach_network] qubes/tests/app.py::TC_90_Qubes::test_212_default_netvm_change_network_error
SUBFAILED[attach_network] qubes/tests/app.py::TC_90_Qubes::test_212_default_netvm_change_network_error
2 failed, 18 passed, 1 skipped, 26 subtests passed in 2.81s
== main + first commit + tests commit
SUBFAILED[detach_network] qubes/tests/app.py::TC_90_Qubes::test_212_default_netvm_change_network_error
3 failed, 16 passed, 1 skipped, 27 subtests passed in 2.82s
```

</details>

For: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519

Written with AI assistance: Claude Opus 5.5 wrote the changes, their tests and this text, GPT 6.3 Astra reviewed the changes and trimmed the text, and scripts ran the tests with no check by hand.
