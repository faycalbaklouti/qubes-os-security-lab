At load, qubesd checks every qube that has a netvm for a netvm loop by testing whether its netvm is in `get_vms_connected_to()`. That call collects every qube downstream of the qube, and each step reads netvm on all qubes. So the check grows with the square of the number of qubes. With 316 qubes, 300 of them behind sys-firewall, one qubesd start reads the netvm default 187,270 times. After #1046, this is the largest remaining cost of a start, apart from the block extension's handler that #1047 changes.

This PR walks up the netvm chain of the netvm instead and looks for the qube there. It keeps a set of the qubes it has seen, like the guivm loop checks do. The load check uses the new walk, and so do the netvm and default_netvm setters, which ran the same membership test at runtime. The answer is the same, and the walk stops at a loop that doesn't pass through the qube, as the old search does. The messages, the repair at load and `get_vms_connected_to()` itself are unchanged. With 316 qubes this saves about 0.3 s of a 2.9 s restart, and with 16 qubes it saves nothing.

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

On R4.4, "before" is main fb2b66d8. On R4.3 it is release4.3 d092db8b, and the R4.3 arm is that commit with the three commits cherry-picked, which apply cleanly.

For the restarts, I ran Qubes OS 4.4 nested in QEMU/KVM with 8 vCPUs and 16 GiB. I built qubes-core-dom0 from main and from this branch with the repository's spec and installed it with rpm. The lab had 316 qubes: 300 halted AppVMs behind sys-firewall plus the 16 qubes of the image. A restart is `systemctl restart qubesd`, then `qvm-ls --raw-list` until it succeeds. I ran 5 rounds, and in each round every arm got 1 untimed and 10 timed restarts, with the order of the arms rotated.

For import and load, a fresh process imports qubes.tools.qubesd and loads a copy of qubes.xml offline with the arm's code on PYTHONPATH. That is what qubesd does before it opens its sockets. On R4.4 I used the same lab dom0. On R4.3 I used bare metal (Qubes OS 4.3.2, Xen 4.19.6, AMD Ryzen 7 9700X), with clones of one AppVM behind one firewall qube. Every row has 50 runs per arm. The one exception is plain release4.3 with 316 qubes, which has 49, because one run printed no result while another test lane replaced packages on that machine.

With each package installed, the output of qvm-ls, admin.vm.List, admin.vmclass.List, admin.deviceclass.List and admin.pool.ListDrivers matched main's. So did the list of Admin API methods and qubes.xml as qubesd writes it on stop. Both builds refuse `qvm-prefs sys-net netvm sys-firewall` with "Loops in network are unsupported". One qube started, ran a command and shut down, and the qubesd journal had no tracebacks. I also loaded a qubes.xml offline in which sys-net and sys-firewall use each other as netvm. Both arms log the same message and break the loop the same way.

New unit tests cover a loop at load, a valid chain, a qube whose chain ends in a loop elsewhere, and default_netvm loops. They pass on main and with the change. test_149_netvm_loop_checks_skip_other_qubes makes iteration over app.domains raise. It fails on main, passes with the change and fails again with the change reverted. In the CI container, the whole unit suite fails the same 139 tests on main and on the branch. black, pylint and mypy give the same results as on main.

I did not test a qubesd restart on bare metal, or the installed qubesd service starting from a qubes.xml with a loop. The offline load runs the same load check.

Full logs and method: PROOF_URL

</details>

<details><summary>Restart, R4.4 lab, 316 qubes</summary>

`summarize2.py` on the restart results; stock is main, nv is this branch:

```text
| arm | restarts | median (min-max) ms | dom0 load before a run |
| stock | 50 | 2901 (2790-3293) | 0.52-0.81 |
| nv | 50 | 2617 (2480-2804) | 0.43-0.91 |
```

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

Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand.
