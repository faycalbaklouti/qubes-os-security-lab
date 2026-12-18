Loading qubes.xml gets slow with many qubes. Each name lookup and `in` check iterates over the collection, sorting all qubes first. The loader makes about ten lookups per qube, including dom0 for the default guivm and audiovm. With 316 qubes, one load in qubesd sorted all qubes 4,089 times and called `QubesVM.__lt__` 1,187,865 times. Every Admin API call also looks up its source and destination qube by name.

Name lookups and `in` checks now scan the dict directly. `add()` rejects duplicate names, and `in` doesn't depend on order. `app.domains` still iterates over dom0 first, then by name.

UUID and qube object lookups still use sorted order. `add()` allows duplicate UUIDs, so changing the order could return a different qube.

<details><summary><strong>Testing and verification</strong></summary>

| | R4.3 | R4.3 with this PR | R4.4 | R4.4 with this PR |
|---|---|---|---|---|
| qubesd restart until the Admin API answers, 316 qubes (40 runs per arm) | 26003 ms (25581-27464) | 25988 ms (24721-28408) | 2860 ms (2720-3002) | 2415 ms (2326-2580) |
| qubesd restart until the Admin API answers, 116 qubes (40 runs per arm) | 4742 ms (4494-5123) | 4659 ms (4498-5232) | 1221 ms (1185-1311) | 1149 ms (1094-1296) |
| load of qubes.xml, 316 qubes (50 loads per arm) | 2541 ms (2505-2614) | 2015 ms (1983-2069) | 935 ms (845-1203) | 472 ms (432-625) |
| load of qubes.xml, 116 qubes (50 loads per arm) | 813 ms (777-853) | 736 ms (713-790) | 161 ms (134-233) | 100 ms (83-135) |
| load of qubes.xml, 16 qubes (50 loads per arm) | 125 ms (116-140) | 123 ms (117-146) | 18 ms (16-24) | 17 ms (15-23) |

Medians, with min-max in brackets.

I timed `systemctl restart qubesd` until `qvm-ls --raw-list` succeeded. Both releases ran interleaved in nested QEMU/KVM sessions using packages built from the repository's spec. On Qubes OS 4.3.2 I used release4.3 with and without this commit, which applies cleanly there. On Qubes OS 4.4 I used main fb2b66d8 and this branch. I loaded qubes.xml copies offline, in a new process per run, with the same two arms: on bare metal for R4.3 and nested for R4.4. KSM was off everywhere. Compare only within each release, since the machines and qubes.xml copies differ. On R4.3 the restart isn't measurably faster. With 316 qubes, session medians ranged from 25355 to 26386 ms as host load changed. Restarts there take about 26 s because the block extension checks every qube's running state through libvirt for each qube (100,489 calls per load). main caches that answer with or without this PR. With 316 qubes on R4.4, sorts per load in qubesd fell from 4,089 to 1,239. Loops over all qubes and qube object lookups account for the rest.

In every session, `qvm-ls` output and `qvm-check` and `qvm-prefs` lookups were the same on both arms. On stop, qubes.xml matched except for tag order, which varies on main too. One qube started, ran a command and shut down, and the qubesd journal had no tracebacks. Four qubes.tests.integ.basic tests for qube creation and duplicate name rejection pass on main and with this PR. The new unit test fails on main, passes with the fix and fails after reverting it. I didn't test a qubesd restart on bare metal.

Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c239597d431bf44d3f78a183a41430db98c59c05/proofs/QubesOS__qubes-core-admin__qubesd-startup/README.md

</details>

<details><summary>Restart and load in qubesd, nested Qubes OS 4.4</summary>

```
$ python3 method/summarize.py .
```

Installed-package A/B, 316 qubes, all known to libvirt (R4.4 lab)

| arm | sessions | restart | start | load in-process | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|---|---|
| stock (qubes-core-dom0-4.4.1-1.pqsmain.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 2860 (2720-3002) | 2558 (2410-2722) | 1988 (1897-2059) | 4089 | 1187865 |
| pr (qubes-core-dom0-4.4.1-1.pqspr.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 2415 (2326-2580) | 2111 (2031-2260) | 1563 (1528-1617) | 1239 | 390285 |

Installed-package A/B, 116 qubes, all known to libvirt (R4.4 lab)

| arm | sessions | restart | start | load in-process | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|---|---|
| stock (qubes-core-dom0-4.4.1-1.pqsmain.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 1221 (1185-1311) | 973 (930-1071) | 514 (498-534) | 1489 | 157665 |
| pr (qubes-core-dom0-4.4.1-1.pqspr.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 1149 (1094-1296) | 902 (853-1042) | 455 (433-508) | 439 | 50485 |

</details>

<details><summary>Restart and load in qubesd, nested Qubes OS 4.3.2</summary>

```
$ python3 method/summarize.py .
```

Installed-package A/B, 316 qubes, all known to libvirt (R4.3 lab)

| arm | sessions | restart | start | load in-process | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|---|---|
| stock (qubes-core-dom0-4.3.55-1.r43main.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 26003 (25581-27464) | 25640 (25227-27104) | 22394 (21900-23371) | 4411 | 1289295 |
| pr (qubes-core-dom0-4.3.55-1.r43pr.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 25988 (24721-28408) | 25613 (24369-27996) | 22451 (21733-23587) | 1249 | 393435 |

Installed-package A/B, 116 qubes, all known to libvirt (R4.3 lab)

| arm | sessions | restart | start | load in-process | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|---|---|
| stock (qubes-core-dom0-4.3.55-1.r43main.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 4742 (4494-5123) | 4450 (4226-4865) | 3761 (3548-3976) | 1611 | 171695 |
| pr (qubes-core-dom0-4.3.55-1.r43pr.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 4659 (4498-5232) | 4404 (4208-4936) | 3577 (3478-4047) | 449 | 51635 |

</details>

<details><summary>Load of qubes.xml, bare metal Qubes OS 4.3.2</summary>

```
$ python3 method/summarize.py .
```

A/B of the load of a qubes.xml copy in offline mode (R4.3 bare metal)

| qubes | arm | loads | load | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|---|
| 16 | stock | 50 in 5 rounds | 125 (116-140) | 154 | 2040 |
| 16 | fix | 50 in 5 rounds | 123 (117-146) | 2 | 30 |
| 116 | stock | 50 in 5 rounds | 813 (777-853) | 1154 | 119140 |
| 116 | fix | 50 in 5 rounds | 736 (713-790) | 2 | 230 |
| 316 | stock | 50 in 5 rounds | 2541 (2505-2614) | 3154 | 893340 |
| 316 | fix | 50 in 5 rounds | 2015 (1983-2069) | 2 | 630 |

</details>

<details><summary>Load of qubes.xml, nested Qubes OS 4.4</summary>

```
$ python3 method/summarize.py .
```

A/B of the load of a qubes.xml copy in offline mode (R4.4 lab)

| qubes | arm | loads | load | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|---|
| 16 | stock | 50 in 5 rounds | 18 (16-24) | 171 | 2295 |
| 16 | fix | 50 in 5 rounds | 17 (15-23) | 21 | 315 |
| 116 | stock | 50 in 5 rounds | 161 (134-233) | 1371 | 144095 |
| 116 | fix | 50 in 5 rounds | 100 (83-135) | 321 | 36915 |
| 316 | stock | 50 in 5 rounds | 935 (845-1203) | 3771 | 1087695 |
| 316 | fix | 50 in 5 rounds | 472 (432-625) | 921 | 290115 |

</details>

<details><summary>Unit tests, CI container</summary>

```
$ grep -E '^== arm|^1 (passed|failed)' results/unit/three-arms.log
== arm main: qubes/app.py f1c806e9e7d3, tests from head
1 failed in 0.24s
== arm fix: qubes/app.py 1b3b1fd7a9ba, tests from head
1 passed in 0.12s
== arm reverted: qubes/app.py f1c806e9e7d3, tests from head
1 failed in 0.20s
$ tail -qn 1 results/unit/suite-main.raw results/unit/suite-head.raw
103 failed, 983 passed, 126 skipped, 3 xfailed, 36 errors, 409 subtests passed in 333.99s (0:05:33)
103 failed, 985 passed, 126 skipped, 3 xfailed, 36 errors, 409 subtests passed in 292.42s (0:04:52)
$ cmp results/unit/suite-main.fails results/unit/suite-head.fails && wc -l < results/unit/suite-head.fails
139
```

The same 139 tests fail on main, because the container lacks storage pools, loop devices and a test device class.

</details>

Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7802603899.

Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests, GPT 6.3 Astra reviewed the plan and the tree's shape and cut this text, and nothing was checked by hand.
