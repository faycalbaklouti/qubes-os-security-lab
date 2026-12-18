Loading qubes.xml gets slow with many qubes, because every lookup of a qube by name sorts all qubes first. `app.domains[name]` and `name in app.domains` iterate over the collection, and iterating sorts it with `__lt__`. Each call is cheap, but there are many of them. Loading qubes.xml makes about ten such lookups per qube, for example to find dom0 as each qube's default guivm and audiovm. With 316 qubes, one load in qubesd sorted all qubes 4,089 times and called `QubesVM.__lt__` 1,187,865 times. Every Admin API call also looks up its source and destination qube by name.

With this change, lookups by name and `in` checks scan the dict directly. Names are unique, because `add()` refuses a second qube with the same name. The answer of `in` doesn't depend on the order. Iterating over `app.domains` still gives the same order (dom0 first, then by name).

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

I timed `systemctl restart qubesd` until `qvm-ls --raw-list` succeeded. This ran on Qubes OS 4.4 nested in QEMU/KVM, with packages built from main fb2b66d8 and from this branch, in interleaved sessions. On bare metal (Qubes OS 4.3.2), I loaded copies of qubes.xml with 16, 116 and 316 qubes in offline mode. That used release4.3 with and without this commit, which applies cleanly there. With 316 qubes, one load in qubesd now sorts the qubes 1,239 times instead of 4,089. The remaining sorts come from loops over all qubes and from lookups by qube object.

With 316 qubes, `qvm-ls` output and `qvm-check` and `qvm-prefs` lookups were the same on both arms. qubes.xml as written on stop was also the same, apart from the order of tags, which changes between runs of main too. One qube started, ran a command and shut down, and the qubesd journal had no tracebacks. Four integration tests in qubes.tests.integ.basic create qubes and refuse a taken name, and they pass on main and with this PR. The new unit test fails on main and passes with the fix. I didn't test a qubesd restart on bare metal.

Proof page: PROOF_URL

</details>

<details><summary>Restart, nested Qubes OS 4.4</summary>

```
$ python3 summarize.py <proof folder>
316 qubes  main     2860 ms (2720-3002)  40 runs
316 qubes  this PR  2415 ms (2326-2580)  40 runs
116 qubes  main     1221 ms (1185-1311)  40 runs
116 qubes  this PR  1149 ms (1094-1296)  40 runs
```

</details>

<details><summary>Load of qubes.xml, bare metal Qubes OS 4.3.2</summary>

```
$ python3 summarize.py <proof folder>
316 qubes  main     2541 ms (2505-2614)  50 loads
316 qubes  this PR  2015 ms (1983-2069)  50 loads
116 qubes  main      813 ms (777-853)    50 loads
116 qubes  this PR   736 ms (713-790)    50 loads
 16 qubes  main      125 ms (116-140)    50 loads
 16 qubes  this PR   123 ms (117-146)    50 loads
```

</details>

<details><summary>Unit tests</summary>

```
$ python3 -m pytest qubes/tests/app.py -k test_010_getitem_contains_without_sorting
main:      AssertionError, FAILED
fix:       1 passed
reverted:  FAILED

$ python3 -m pytest qubes/tests
main:      103 failed, 983 passed, 126 skipped, 3 xfailed, 36 errors
this PR:   103 failed, 985 passed, the same 139 failing tests
```

The 139 tests fail on main too, because the CI container has no pools, loop devices or entry points.

</details>

---

Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7802603899.

Claude Opus 5.5 wrote the code, the tests and this text, and ran the benchmarks and the tests. GPT 6.3 Astra reviewed the plan and the shape of the tree. Nothing was checked by hand.
