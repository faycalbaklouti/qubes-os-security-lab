Each qubesd start reads the metadata of all installed packages 20 times. Most come from building the Admin API method lists at import and from get_entry_point_one(), which reads again for each name it hasn't seen. Repeatedly parsing every package's entry points costs about 0.1 s per start regardless of qube count.

qubesd now caches each entry point group per process, as get_entry_point_one() has cached names since b02b513c. All readers share the cache, and get_entry_point_one() filters by name. Startup takes 4 reads instead of 20.

New VM classes, device classes and pool drivers now require a qubesd restart. Extensions and Admin API methods already require it, and updating qubes-core-dom0 restarts qubesd.

<details><summary><strong>Testing and verification</strong></summary>

Medians in ms, with min-max:

| | before | this PR |
|---|---|---|
| R4.4, qubesd restart until the Admin API answers, 316 qubes | 2901 (2790-3293) | 2874 (2665-3557) |
| R4.4, import of qubesd and load of qubes.xml, 316 qubes | 1136 (1084-1247) | 1028 (980-1089) |
| R4.4, same, 116 qubes | 456 (427-496) | 355 (331-382) |
| R4.4, same, 16 qubes | 322 (306-352) | 226 (214-256) |
| R4.3, import of qubesd and load of qubes.xml, 316 qubes | 2405 (2372-2620) | 2311 (2276-2791) |
| R4.3, same, 116 qubes | 612 (601-761) | 516 (509-824) |
| R4.3, same, 16 qubes | 308 (293-653) | 214 (195-706) |

On R4.4, "before" is main fb2b66d8. On R4.3 it is release4.3 d092db8b with b02b513c cherry-picked, because release4.3 doesn't have that cache yet, and "this PR" is that tree with this change on top. 50 runs per arm in each row. The restart difference is within lab noise: round medians differ by -42 to +121 ms. Without libvirt and systemd, import and load show the 0.1 s saving.

R4.4 ran nested in QEMU/KVM: Qubes OS 4.4 from the devel weekly ISO of 6 Dec, updated from current-testing, with 8 vCPUs, 16 GiB and KSM off on the host and in dom0. I built qubes-core-dom0 from main and from this branch with the repository's spec and installed each with rpm. The dom0 had 316 qubes: 300 halted AppVMs behind sys-firewall, plus the 16 qubes of the image, 4 of them running. A restart is `systemctl restart qubesd`, then `qvm-ls --raw-list` until it succeeds. Each of 5 rounds rotated the arms, with 1 untimed and 10 timed restarts per arm. Before each run, dom0 load was 0.4 to 1.0.

For the import and load runs, a fresh process imports qubes.tools.qubesd and loads a copy of qubes.xml in offline mode, with the arm's code on PYTHONPATH. That is what qubesd does before it opens its sockets. The arms take turns and the order rotates. R4.4 used the same lab dom0, on copies of its qubes.xml with 16, 116 and 316 qubes. R4.3 ran on bare metal: Qubes OS 4.3.2 with Xen 4.19.6 on an AMD Ryzen 7 9700X, KSM off in dom0. Its qubes.xml copies held clones of one AppVM behind one firewall qube.

With each package installed in the lab, qvm-ls, admin.vm.List, admin.vmclass.List, admin.deviceclass.List and admin.pool.ListDrivers give the same output as on main. So do the list of 123 Admin API methods and the qubes.xml that qubesd writes on stop. `qvm-prefs sys-net netvm sys-firewall` is refused on both. One qube started, ran a command and shut down, and the qubesd journal has no tracebacks.

test_002_entry_points_read_once fails on main with only the test commit, passes with the fix and fails again on revert. In the CI container, the whole unit suite fails the same 139 tests on main and on the branch. Main failed one more, a disk usage test that changed while three suites shared one disk. black, pylint (10.00/10) and mypy give the same results as on main.

Untested: restarting qubesd on bare metal and installing a package with a new entry point while qubesd runs.

Full logs and method: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7c3e0fffdab8cf3d16a800cf906b8740be109658/proofs/QubesOS__qubes-core-admin__entry-points-once/README.md

</details>

<details><summary>Restart, R4.4 lab, 316 qubes</summary>

`summarize2.py` on the restart results; stock is main, ep is this branch:

```text
| arm | restarts | median (min-max) ms | dom0 load before a run |
| stock | 50 | 2901 (2790-3293) | 0.52-0.81 |
| ep | 50 | 2874 (2665-3557) | 0.49-0.81 |
```

</details>

<details><summary>Import of qubesd and load of qubes.xml</summary>

`summarize2.py` on the runs; the import of qubes.api.admin and the load both read less:

R4.4 lab, main and this branch:

```text
| qubes | arm | runs | import + load ms | import ms | load ms | entry point reads | sorts | get_vms_connected_to |
| 316 | main | 50 | 1136 (1084-1247) | 171 | 957 | 20 | 3772 | 306 |
| 316 | ep | 50 | 1028 (980-1089) | 123 | 904 | 4 | 3772 | 306 |
| 16 | main | 50 | 322 (306-352) | 170 | 151 | 20 | 172 | 6 |
| 16 | ep | 50 | 226 (214-256) | 123 | 101 | 4 | 172 | 6 |
```

R4.3 bare metal, release4.3 with b02b513c, and with this change:

```text
| qubes | arm | runs | import + load ms | import ms | load ms | entry point reads | sorts | get_vms_connected_to |
| 316 | cache43 | 50 | 2405 (2372-2620) | 174 | 2231 | 18 | 4102 | 313 |
| 316 | ep43 | 50 | 2311 (2276-2791) | 119 | 2185 | 4 | 4102 | 313 |
```

</details>

<details><summary>Unit tests</summary>

`pytest qubes/tests/init.py::TC_41_Utils_EntryPoint` in the CI container:

```text
== arm main + test commit only (8c9c72d8):
E           AssertionError: Expected 'entry_points' to be called once. Called 2 times.
1 failed, 2 passed in 0.37s
== arm fix (af882cdb):
3 passed in 0.20s
== arm reverted (fix commit reverted):
E           AssertionError: Expected 'entry_points' to be called once. Called 2 times.
1 failed, 2 passed in 0.34s
```

</details>

Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022.

Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests, GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text, and nothing was checked by hand.
