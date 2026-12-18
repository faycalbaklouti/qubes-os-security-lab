# qubesd start: sort qubes by a key instead of comparisons

ben-grande asked on [QubesOS/qubes-core-admin#855](https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022)
for the sort key we proposed there, as its own pull request. He set one condition for dropping the extra sort in
admin.vm.List: tests that check its order, so that it keeps working. This page holds the measurements, the change and
its tests. The pull request is [QubesOS/qubes-core-admin#1051](https://github.com/QubesOS/qubes-core-admin/pull/1051).

## Result

Every loop over `app.domains` sorted all qubes, and each comparison called `__lt__`, which reads both names again.
One qubesd start with 316 qubes sorts the collection 4,094 times and called the qubes' `__lt__` 2,375,419 times. With
the change the sorts use a key that reads each name once, and the qubes' `__lt__` is not called at all.

| | before | with the change |
|---|---|---|
| R4.4, qubesd restart until the Admin API answers, 316 qubes | 2901 ms (2790-3293) | 2508 ms (2344-2772) |
| R4.4, same, both arms with #1046 | 2414 ms (2322-2549) | 2295 ms (2182-2391) |
| R4.4, import of qubesd and load of qubes.xml, 316 qubes | 1136 ms (1084-1247) | 831 ms (803-926) |
| R4.4, import of qubesd and load of qubes.xml, 116 qubes | 456 ms (427-496) | 411 ms (393-471) |
| R4.4, import of qubesd and load of qubes.xml, 16 qubes | 322 ms (306-352) | 324 ms (310-357) |
| R4.4, import of qubesd and load of qubes.xml, 316 qubes, both arms with #1046 | 749 ms (725-801) | 678 ms (652-733) |
| R4.3, import of qubesd and load of qubes.xml, 316 qubes | 4600 ms (4516-4957) | 3767 ms (3712-4014) |
| R4.3, import of qubesd and load of qubes.xml, 116 qubes | 1394 ms (1371-1471) | 1289 ms (1277-1378) |
| R4.3, import of qubesd and load of qubes.xml, 16 qubes | 398 ms (383-832) | 400 ms (382-756) |

The values are medians of 50 runs per arm (49 for the R4.3 `release4.3` arm with 316 qubes), with the minimum and
maximum in brackets. "Before" is `main` fb2b66d8 on R4.4 and `release4.3` d092db8b on R4.3. The rows with #1046 show
what remains once that pull request is merged: #1046 removes the sorts of the lookups by name, so the loops are left.

| one qubesd start, R4.4, 316 qubes (cProfile) | before | with the change |
|---|---|---|
| sorts of the collection | 4,094 | 4,094 |
| `__lt__` calls of the qube classes | 2,375,419 | 0 |
| `sort_key` reads | 0 | 1,193,532 |
| time in `VMCollection.vms()` under the profiler | 3.29 s | 1.37 s |

## The change

Three commits on `main` fb2b66d8. The head is `94482949020b72d459638bd7da11f1e4c21d7115`, and its tree is
`cd15dcee21f5c88c4714e8beb0e838685f9c7f4d`. The series is in `series.patch`.

| commit | what it does |
|---|---|
| `254257db` tests: check the order of listed qubes | passes on `main` |
| `31cad7d5` Sort qubes by a key instead of comparisons | one sort key; `vms()` sorts with it; admin.vm.List keeps the order |
| `94482949` tests: sort a remote qube named before dom0 after it | fails on `main` |

The order, dom0 first and then the other qubes by name, is now written once, as a `sort_key` property. It is
`(1, name)` on `BaseVM` and `(0, name)` on `AdminVM`. The collection sorts with that key, and `BaseVM.__lt__` compares
the keys. The `__lt__` methods of `QubesVM` and `AdminVM` go. admin.vm.List keeps the order of the filtered
collection instead of sorting it again, because the policy filters only drop qubes. Two tests check that order. The
collection test adds qubes out of name order. The admin.vm.List test creates qubes out of order, filters out a qube
between the listed ones and lists a qube named before dom0. Six Admin API test mocks of a qube gave only `__lt__`, and
they now give its `sort_key`.

One order changes. A remote qube named before "dom0" compared as both smaller and larger than dom0, because
`RemoteVM` used `BaseVM.__lt__`, which compares names only. On `main`, with a remote qube `backup`, `app.domains`
lists it before dom0. Sorting the same qubes from another input order puts it after dom0. It now comes after dom0 in
every case. The assert of `AdminVM.__lt__` against two AdminVM objects goes with it. A collection can't hold two of
them, because their qid is fixed at 0 and `add()` refuses a second qube with the same qid.

## How it was tested

**R4.4 restarts.** This ran on Qubes OS 4.4 nested in QEMU/KVM, with 8 vCPUs and 16 GiB. The image is the R4.4 devel
weekly ISO of 6 December, updated from current-testing. KSM was off on the host and in dom0, and the guest RAM was not
mergeable. dom0 ran qubes-core-dom0 4.4.1, Python 3.13.9, Xen 4.22.0 and libvirt 12.8.0. The packages were built from
`main` and from the branch with the repository's spec and installed with rpm. There were five rounds. In each round
every arm got one untimed and ten timed restarts, and the order of the arms rotated. Each timed run is
`systemctl restart qubesd`, then `qvm-ls --raw-list` until it succeeds. The lab had 316 qubes: 300 halted AppVMs
behind sys-firewall, known to libvirt, and the 16 qubes of the image, 4 of them running. The dom0 load before each run
was between 0.3 and 1.1.

**Import and load.** A fresh process imports `qubes.tools.qubesd`, which imports the Admin API modules, and then loads
a copy of qubes.xml in offline mode, with the code of the arm on PYTHONPATH. This is what qubesd does before it opens
its sockets. Every round runs each arm once, with the order rotated. On R4.4 this ran in the same lab dom0, on copies of
its qubes.xml with 16, 116 and 316 qubes. On R4.3 it ran on bare metal: Qubes OS 4.3.2 with Xen 4.19.6, an AMD Ryzen 7
9700X and KSM off in dom0. There the copies of qubes.xml hold clones of one AppVM behind one firewall qube. The R4.3 arm is `release4.3` d092db8b with the three commits cherry-picked, which apply cleanly.
Another test lane replaced qubes-core-dom0 packages on that machine during the run. One of 750 runs printed no result
while a package was replaced, and it is left out.

**Behaviour.** With each package installed in the lab, the outputs of `qvm-ls`, admin.vm.List (content and order),
admin.vmclass.List, admin.deviceclass.List and admin.pool.ListDrivers are identical. So are the 123 Admin API methods
and qubes.xml as qubesd writes it on stop, with the tags of each qube sorted. `qvm-prefs sys-net netvm sys-firewall`
is refused on both. One qube started, ran a command and shut down, and the qubesd journal had no tracebacks. The
package of the restart runs was built before one unused import was removed from the change. A package of the final head
passed the same checks afterwards, with 10 restarts at 2478 ms (2460-2538). The lab has no remote qubes, so the unit tests cover that
case.

**Unit tests.** `test_120_remotevm_sorted_after_dom0` fails with the code of `main`, passes with the change and fails
again with the change reverted. The whole unit suite in the CI container fails the same 139 tests on `main` and on the
branch. `main` failed one more, `TC_03_FilePool.test_004_usage`, which compares disk usage and changed while three
suites shared one disk. black, pylint (10.00/10) and mypy give the same results as on `main`.

**Not tested.** A qubesd restart on bare metal, and a system with remote qubes outside the unit tests.

## Files

- `series.patch` and `TREE.txt` hold the commits and the tree hash.
- `results/lab/ab-main4/` holds the R4.4 restarts, one JSON file per round and arm, and the behaviour checks of each
  arm. `results/lab/ab-on1046/` holds the two arms with #1046, and `results/lab/ab-sk2/` the package of the final head.
- `results/lab/inproc/bm-ab.log` and `results/bare-metal/bm-ab.log` hold the import and load runs on R4.4 and R4.3,
  one line per run.
- `results/profile/` holds the profile tables of one qubesd start with 316 qubes, on `main` and with #1046.
- `results/unit/` holds the three arms, a rerun of the `main` arm that names the failing test, the unit suite and lint.
- `review/` holds the plan and each review round, with the answers to every point.
- `method/` holds the scripts. `summarize2.py results/lab results/lab/inproc/bm-ab.log results/bare-metal/bm-ab.log`
  prints the tables above.

Written with AI assistance: Claude Opus 5.5 (anthropic/claude-opus-5-5) profiled qubesd, checked for duplicate work, wrote the plan, the change, its tests, the commit messages and this page, built the packages, ran the benchmarks, the unit tests and the behaviour checks and, in a separate run, wrote the pull request text, GPT 6.3 Astra (openai/gpt-6.3-astra) reviewed the plan and the shape of the final tree and cut the pull request text, no Gemini model took part, and nothing was checked by hand.
