The netvm loop check at load takes time that grows with the square of the number of qubes. For each qube with a netvm, qubesd looks for its netvm in `get_vms_connected_to()`. That call collects all downstream qubes and reads every qube's netvm at each step. With 316 qubes (300 behind sys-firewall), qubesd reads the netvm default 187,270 times per start.

The check now walks up the netvm chain from the netvm and looks for the qube there, keeping a set of visited qubes as the guivm loop checks do. The load check and the netvm and default_netvm setters all replace the same membership test with this walk. Like the old search, the walk stops at a loop that excludes the qube. With 316 qubes, this saves about 0.3 s of a 2.9 s restart. With 16 qubes, loading qubes.xml takes as long as before.

<details><summary><strong>Testing and verification</strong></summary>

Medians in ms, with min-max:

| | before | this PR |
|---|---|---|
| R4.4, qubesd restart until the Admin API answers, 316 qubes | 2901 (2790-3293) | 2617 (2480-2804) |
| R4.4, import of qubesd and load of qubes.xml, 316 qubes | 1136 (1084-1247) | 857 (817-975) |
| R4.4, same, 116 qubes | 456 (427-496) | 415 (395-498) |
| R4.4, same, 16 qubes | 322 (306-352) | 324 (307-364) |
| R4.3, import of qubesd and load of qubes.xml, 316 qubes | 4600 (4516-4957) | 3885 (3815-4198) |
| R4.3, same, 116 qubes | 1394 (1371-1471) | 1305 (1282-1374) |
| R4.3, same, 16 qubes | 398 (383-832) | 399 (379-900) |

On R4.4, "before" is main fb2b66d8. On R4.3 it is release4.3 d092db8b, onto which all three commits cherry-pick cleanly.

For the restarts, I ran Qubes OS 4.4 nested in QEMU/KVM with 8 vCPUs and 16 GiB, and KSM off on the host and in dom0. I built qubes-core-dom0 from main and from this branch with the repository's spec and installed it with rpm. The lab had 316 qubes: 300 halted AppVMs behind sys-firewall plus the 16 qubes of the image, 4 of them running. A restart is `systemctl restart qubesd`, then `qvm-ls --raw-list` until it succeeds. Each of 5 rounds gave each arm 1 untimed and 10 timed restarts, rotating the arm order.

For import and load, a fresh process imports qubes.tools.qubesd and loads a copy of qubes.xml offline with the arm's code on PYTHONPATH. That is what qubesd does before it opens its sockets. On R4.4 I used the same lab dom0. On R4.3 I used bare metal (Qubes OS 4.3.2, Xen 4.19.6, AMD Ryzen 7 9700X, KSM off in dom0), with clones of one AppVM behind one firewall qube. Each row has 50 runs per arm except plain release4.3 with 316 qubes (49). One run printed no result during a concurrent package replacement.

With each package installed, the output of qvm-ls, admin.vm.List, admin.vmclass.List, admin.deviceclass.List and admin.pool.ListDrivers matched main's. So did the list of Admin API methods and qubes.xml as qubesd writes it on stop. Both builds refuse `qvm-prefs sys-net netvm sys-firewall` with "Loops in network are unsupported". One qube started, ran a command and shut down, and the qubesd journal had no tracebacks. Loading a mutual sys-net and sys-firewall netvm loop offline produced the same message and repair on both arms.

New unit tests cover a loop at load, a valid chain, a qube whose chain ends in a loop elsewhere, and default_netvm loops. They pass on main and with the change. test_149_netvm_loop_checks_skip_other_qubes makes iteration over app.domains raise. It fails on main, passes with the change and fails again with the change reverted. In the CI container, the whole unit suite fails the same 139 tests on main and on the branch. Main failed one more, a disk usage test that changed while three suites shared one disk. black, pylint and mypy give the same results as on main.

I didn't test bare-metal restarts or an installed qubesd starting with a netvm loop. The offline load runs the same check.

Full logs and method: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7c3e0fffdab8cf3d16a800cf906b8740be109658/proofs/QubesOS__qubes-core-admin__netvm-loop-walk/README.md

</details>

<details><summary>Restart, R4.4 lab, 316 qubes</summary>

`summarize2.py` on the restart results; stock is main, nv is this branch:

| arm | restarts | median (min-max) ms | dom0 load before a run |
|---|---|---|---|
| stock | 50 | 2901 (2790-3293) | 0.52-0.81 |
| nv | 50 | 2617 (2480-2804) | 0.43-0.91 |

</details>

<details><summary>Call counts, one qubesd start with 316 qubes</summary>

cProfile of one start. main:

```text
qubes/app.py:791(vms) calls=4094 cumtime=3.293
qubes/app.py:885(get_vms_connected_to) calls=306 cumtime=1.428
qubes/vm/mix/net.py:258(connected_vms) calls=916 cumtime=1.039
```

this branch, where get_vms_connected_to() and connected_vms() are not called at all:

```text
qubes/app.py:792(vms) calls=3177 cumtime=2.386
qubes/vm/mix/net.py:69(is_connected_to) calls=306 cumtime=0.003
```

</details>

<details><summary>Loop at load</summary>

Offline load of the copy of qubes.xml with the loop, with the code of main and of this branch:

```text
== main fb2b66d8a11b8d11ded97decce978ce9b18c6f28
ERROR vm.DispVM.sys-firewall: netvm loop detected on 'sys-firewall', breaking the connection
sys-net netvm after load: sys-firewall
sys-firewall netvm after load: None
== nv c1ae1db1201564fd2c54444b36f5939a99c00013
ERROR vm.DispVM.sys-firewall: netvm loop detected on 'sys-firewall', breaking the connection
sys-net netvm after load: sys-firewall
sys-firewall netvm after load: None
```

</details>

<details><summary>Unit tests</summary>

`pytest qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_149_netvm_loop_checks_skip_other_qubes` in the CI container:

```text
== arm main (non-test files of the fix: qubes/app.py qubes/vm/mix/net.py ): 1 failed in 0.35s
== arm fix (non-test files of the fix: qubes/app.py qubes/vm/mix/net.py ): 1 passed in 0.25s
== arm reverted (non-test files of the fix: qubes/app.py qubes/vm/mix/net.py ): 1 failed in 0.32s
```

</details>

Asked for in https://github.com/QubesOS/qubes-core-admin/pull/1046#issuecomment-7837353740.

Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests, GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text, and nothing was checked by hand.
