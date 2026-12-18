Each qubesd start reads the metadata of all installed packages 20 times, through `importlib.metadata.entry_points()`. Ten of the reads build the Admin API method lists when qubes.api.admin is imported. Two more list the AdminExtension handlers and the extensions. `get_entry_point_one()` reads again for each class, pool driver or device bus name it hasn't seen yet. Each read parses the entry points of every installed package again, so together they cost about 0.1 s per start, however many qubes there are.

This PR reads each group once per process and keeps it, the same way `get_entry_point_one()` keeps the names it found since b02b513c. `get_entry_point_one()` now filters that group by name, and every other reader uses it. A start now reads 4 times instead of 20, once per group.

One thing behaves differently: a package that adds a VM class, device class or pool driver is seen only after a qubesd restart. Its extension and its Admin API methods already need that restart, and updating qubes-core-dom0 restarts qubesd.

<details><summary><strong>Testing and verification</strong></summary>

Medians in ms (min-max), 50 runs per arm:

| | before | this PR |
|---|---|---|
| R4.4, qubesd restart until the Admin API answers, 316 qubes | 2901 (2790-3293) | 2874 (2665-3557) |
| R4.4, import of qubesd and load of qubes.xml, 316 qubes | 1136 (1084-1247) | 1028 (980-1089) |
| R4.4, same, 116 qubes | 456 (427-496) | 355 (331-382) |
| R4.4, same, 16 qubes | 322 (306-352) | 226 (214-256) |
| R4.3, import of qubesd and load of qubes.xml, 316 qubes | 2405 (2372-2620) | 2311 (2276-2791) |
| R4.3, same, 116 qubes | 612 (601-761) | 516 (509-824) |
| R4.3, same, 16 qubes | 308 (293-653) | 214 (195-706) |

On R4.4, I built qubes-core-dom0 from main (fb2b66d8) and from this branch and installed each in a nested lab dom0. On R4.3, I ran on bare metal and compared against release4.3 with b02b513c cherry-picked, because release4.3 doesn't have that cache yet. The restart difference is within the lab's noise, so the import and load runs are the clearer number: they run the same code without libvirt and systemd. In the lab, qvm-ls, admin.vm.List, admin.vmclass.List, admin.deviceclass.List, admin.pool.ListDrivers, the list of 123 Admin API methods and the qubes.xml written on stop are the same before and after. One qube also started, ran a command and shut down. I didn't test a restart on bare metal, or installing a package that adds an entry point while qubesd runs. Full logs are at PROOF_URL.

</details>

<details><summary>Restart, R4.4 lab</summary>

`systemctl restart qubesd`, then `qvm-ls --raw-list` until it succeeds. 5 rounds per arm, each with 1 untimed and 10 timed restarts. The arms took turns and the order rotated each round. 316 qubes known to libvirt, 4 running.

- main: 2901 ms median (2790-3293)
- this PR: 2874 ms median (2665-3557)
- per-round medians differ by -42 to +121 ms

</details>

<details><summary>Import of qubesd and load of qubes.xml</summary>

Each run is a fresh process that imports qubes.tools.qubesd and loads a copy of qubes.xml in offline mode, with the arm's code on PYTHONPATH. Runs are interleaved and the order rotates each round.

- R4.4, 316 qubes: main 1136 ms, this PR 1028 ms
- R4.3, 316 qubes: release4.3 + b02b513c 2311 ms → wait

</details>

<details><summary>Unit tests</summary>

The new test, `qubes.tests.init.TC_41_Utils_EntryPoint.test_002_entry_points_read_once`:

- main with only the test commit: fails, `Expected 'entry_points' to be called once. Called 2 times.`
- with the fix: passes
- with the fix reverted: fails again

The unit suite in the CI container fails the same 139 tests as main. black passes, pylint gives 10.00, and mypy reports the same 3 errors as main.

</details>

Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022.

Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand.
