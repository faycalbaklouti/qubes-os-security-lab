Loading qubes.xml gets slow with many qubes, because every lookup of a qube by name sorts all qubes first. A lookup by name and an `in` check iterate over the collection, and iterating sorts it with `__lt__`. Each call is cheap, but there are many of them. Loading qubes.xml needs about ten such lookups per qube, for example to find dom0 as each qube's default guivm and audiovm. With 316 qubes, one load in qubesd sorted all qubes 4,089 times and called `QubesVM.__lt__` 1,187,865 times. Every Admin API call also looks up its source and destination qube by name.

With this change, lookups by name and `in` checks scan the dict directly. Names are unique, because `add()` refuses a second qube with the same name. The answer of `in` doesn't depend on the order. Iterating over `app.domains` keeps its order, dom0 first and then by name.

Lookups by UUID or by qube object still go through the sorted collection. `add()` doesn't refuse a duplicate UUID, so a scan in another order could return a different qube.

<details><summary><strong>Testing and verification</strong></summary>

| | main | this PR |
|---|---|---|
| qubesd restart until the Admin API answers, 316 qubes (40 runs per arm) | 2860 ms (2720-3002) | 2415 ms (2326-2580) |
| qubesd restart until the Admin API answers, 116 qubes (40 runs per arm) | 1221 ms (1185-1311) | 1149 ms (1094-1296) |
| load of qubes.xml on bare metal, 316 qubes (50 loads per arm) | 2541 ms (2505-2614) | 2015 ms (1983-2069) |
| load of qubes.xml on bare metal, 116 qubes (50 loads per arm) | 813 ms (777-853) | 736 ms (713-790) |
| load of qubes.xml on bare metal, 16 qubes (50 loads per arm) | 125 ms (116-140) | 123 ms (117-146) |

Medians, with min-max in brackets.

I timed `systemctl restart qubesd` until `qvm-ls --raw-list` succeeded. This ran on Qubes OS 4.4 nested in QEMU/KVM, with packages built from main fb2b66d8 and from this branch, in interleaved sessions. On bare metal (Qubes OS 4.3.2), I loaded copies of qubes.xml with 16, 116 and 316 qubes in offline mode. That used release4.3 with and without this commit, which applies cleanly there. KSM was off in both places. With 316 qubes, one load in qubesd now sorts the qubes 1,239 times instead of 4,089. The remaining sorts come from loops over all qubes and from lookups by qube object.

In every session, `qvm-ls` output and `qvm-check` and `qvm-prefs` lookups were the same on both arms. qubes.xml as written on stop was also the same, apart from the order of tags, which changes between runs of main too. One qube started, ran a command and shut down, and the qubesd journal had no tracebacks. Four integration tests in qubes.tests.integ.basic create qubes and refuse a taken name, and they pass on main and with this PR. The new unit test fails on main, passes with the fix and fails again with the fix reverted. I didn't test a qubesd restart on bare metal.

Proof page: PROOF_URL

</details>

<details><summary>Restart and load in qubesd, nested Qubes OS 4.4</summary>

```
$ python3 method/summarize.py .
## Installed-package A/B, 316 qubes, all known to libvirt (lab)

| arm | sessions | restart | start | load in-process | sorts per load | QubesVM.__lt__ calls per load |
|---|---|---|---|---|---|---|
| stock (qubes-core-dom0-4.4.1-1.pqsmain.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 2860 (2720-3002) | 2558 (2410-2722) | 1988 (1897-2059) | 4089 | 1187865 |
| pr (qubes-core-dom0-4.4.1-1.pqspr.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 2415 (2326-2580) | 2111 (2031-2260) | 1563 (1528-1617) | 1239 | 390285 |

## Installed-package A/B, 116 qubes, all known to libvirt (lab)

| arm | sessions | restart | start | load in-process | sorts per load | QubesVM.__lt__ calls per load |
|---|---|---|---|---|---|---|
| stock (qubes-core-dom0-4.4.1-1.pqsmain.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 1221 (1185-1311) | 973 (930-1071) | 514 (498-534) | 1489 | 157665 |
| pr (qubes-core-dom0-4.4.1-1.pqspr.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 1149 (1094-1296) | 902 (853-1042) | 455 (433-508) | 439 | 50485 |
```

</details>

<details><summary>Load of qubes.xml, bare metal Qubes OS 4.3.2</summary>

```
$ python3 method/summarize.py .
## Bare-metal A/B, load of a qubes.xml copy in offline mode

| qubes | arm | loads | load | sorts per load | QubesVM.__lt__ calls per load |
|---|---|---|---|---|---|
| 16 | stock | 50 in 5 rounds | 125 (116-140) | 154 | 2040 |
| 16 | fix | 50 in 5 rounds | 123 (117-146) | 2 | 30 |
| 116 | stock | 50 in 5 rounds | 813 (777-853) | 1154 | 119140 |
| 116 | fix | 50 in 5 rounds | 736 (713-790) | 2 | 230 |
| 316 | stock | 50 in 5 rounds | 2541 (2505-2614) | 3154 | 893340 |
| 316 | fix | 50 in 5 rounds | 2015 (1983-2069) | 2 | 630 |
```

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
