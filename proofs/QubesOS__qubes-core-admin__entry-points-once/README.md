# qubesd start: read each entry point group once

ben-grande asked on [QubesOS/qubes-core-admin#1046](https://github.com/QubesOS/qubes-core-admin/pull/1046#issuecomment-7837353740)
for more changes that speed up the start of qubesd, each in its own pull request. On
[#855](https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022) he agreed that reading the
installed packages' entry points once is worth it if it saves about 0.1 s. This page holds the measurements, the change
and its tests. The pull request is [QubesOS/qubes-core-admin#1050](https://github.com/QubesOS/qubes-core-admin/pull/1050).

## Result

Each qubesd start read the metadata of all installed packages 20 times. With the change it reads each of its four
entry point groups once.

| | before | with the change |
|---|---|---|
| R4.4, qubesd restart until the Admin API answers, 316 qubes | 2901 ms (2790-3293) | 2874 ms (2665-3557) |
| R4.4, import of qubesd and load of qubes.xml, 316 qubes | 1136 ms (1084-1247) | 1028 ms (980-1089) |
| R4.4, import of qubesd and load of qubes.xml, 116 qubes | 456 ms (427-496) | 355 ms (331-382) |
| R4.4, import of qubesd and load of qubes.xml, 16 qubes | 322 ms (306-352) | 226 ms (214-256) |
| R4.3, import of qubesd and load of qubes.xml, 316 qubes | 2405 ms (2372-2620) | 2311 ms (2276-2791) |
| R4.3, import of qubesd and load of qubes.xml, 116 qubes | 612 ms (601-761) | 516 ms (509-824) |
| R4.3, import of qubesd and load of qubes.xml, 16 qubes | 308 ms (293-653) | 214 ms (195-706) |

The values are medians of 50 runs per arm, with the minimum and maximum in brackets. "Before" is `main` fb2b66d8 on
R4.4. On R4.3 it is `release4.3` d092db8b with [b02b513c](https://github.com/QubesOS/qubes-core-admin/commit/b02b513c900ab074c902b4de9ac9af82b107d716)
cherry-picked, because `release4.3` doesn't have that cache yet. Plain `release4.3` reads entry points 331 times
while it loads 316 qubes, and takes 4600 ms (4516-4957) there.

The restart difference is within the noise of the nested lab: the medians of the five rounds differ by -42 to +121 ms.
The import and load runs measure the same start without libvirt and systemd, and show about 0.1 s at every size.

| entry point reads | before | with the change |
|---|---|---|
| one qubesd start, R4.4, 316 qubes (cProfile call count) | 20 | 4 |
| import of qubesd and load, R4.3, any size | 18 | 4 |

## The change

Two commits on `main` fb2b66d8. The head is `af882cdb4ce865d71d7bd74a98ef4f337efdf205`, and its tree is
`af23c83d4b5c61fe638c9f0e7eff7ca4a85f438c`. The series is in `series.patch`.

| commit | what it does |
|---|---|
| `34a2a472` Read each entry point group once | `qubes.utils.get_entry_points(group)` reads a group once per process; every reader uses it |
| `af882cdb` tests: check that an entry point group is read once | fails on `main` with only the test applied |

`get_entry_point_one()` already kept the names it found (b02b513c), but each new name read all packages again, and the
Admin API method lists read them at import. Now one cached reader serves every place that reads entry points: `get_entry_point_one()`, the Admin API method lists,
the AdminExtension, the extension loader, and the listings of VM classes, device classes and pool drivers. A package
that adds an entry point is seen after a qubesd restart. Its qubesd extension and its Admin API methods already need
that restart. Every package that adds an entry point also adds an extension: core-admin itself, qubes-usb-proxy-dom0,
qubes-gui-daemon and qubes-core-admin-addon-bridge-device. Updating qubes-core-dom0 restarts qubesd. The test helper
`substitute_entry_points` now patches the cached reader, and `TC_41_Utils_EntryPoint` clears both caches around each
test.

## How it was tested

**R4.4 restarts.** This ran on Qubes OS 4.4 nested in QEMU/KVM, with 8 vCPUs and 16 GiB. The image is the R4.4 devel
weekly ISO of 6 December, updated from current-testing. KSM was off on the host and in dom0, and the guest RAM was not
mergeable. dom0 ran qubes-core-dom0 4.4.1, Python 3.13.9, Xen 4.22.0 and libvirt 12.8.0. The packages were built from
`main` and from the branch with the repository's spec and installed with rpm. There were five rounds. In each round
every arm got one untimed and ten timed restarts, and the order of the arms rotated. Each timed run is
`systemctl restart qubesd`, then `qvm-ls --raw-list` until it succeeds. The lab had 316 qubes: 300 halted AppVMs
behind sys-firewall, known to libvirt, and the 16 qubes of the image, 4 of them running. The dom0 load before each run
was between 0.4 and 1.0.

**Import and load.** A fresh process imports `qubes.tools.qubesd`, which imports the Admin API modules, and then loads
a copy of qubes.xml in offline mode, with the code of the arm on PYTHONPATH. This is what qubesd does before it opens
its sockets. Every round runs each arm once, with the order rotated. On R4.4 this ran in the same lab dom0, on copies of
its qubes.xml with 16, 116 and 316 qubes. On R4.3 it ran on bare metal: Qubes OS 4.3.2 with Xen 4.19.6, an AMD Ryzen 7
9700X and KSM off in dom0. There the copies of qubes.xml hold clones of one AppVM behind one firewall qube. The R4.3 arms are `release4.3` d092db8b with b02b513c cherry-picked, and the same with the change on top.
Another test lane replaced qubes-core-dom0 packages on that machine during the run. One of 750 runs printed no result
while a package was replaced, and it is left out.

**Behaviour.** With each package installed in the lab, the outputs of `qvm-ls`, admin.vm.List, admin.vmclass.List,
admin.deviceclass.List and admin.pool.ListDrivers are identical. So are the 123 Admin API methods and qubes.xml as
qubesd writes it on stop, with the tags of each qube sorted. `qvm-prefs sys-net netvm sys-firewall` is refused on
both. One qube started, ran a command and shut down, and the qubesd journal had no tracebacks.

**Unit tests.** The new test fails on `main` with only the test commit applied ("Expected 'entry_points' to be called
once. Called 2 times."). It passes with the change and fails again with the change reverted. The whole unit suite in
the CI container fails the same 139 tests on `main` and on the branch. `main` failed one more,
`TC_03_FilePool.test_004_usage`, which compares disk usage and changed while three suites shared one disk. black,
pylint (10.00/10) and mypy give the same results as on `main`.

**Not tested.** A qubesd restart on bare metal, and a package that adds an entry point installed while qubesd runs.

## Files

- `series.patch` and `TREE.txt` hold the commits and the tree hash.
- `results/lab/ab-main4/` holds the R4.4 restarts, one JSON file per round and arm, and the behaviour checks of each
  arm.
- `results/lab/inproc/bm-ab.log` and `results/bare-metal/bm-ab.log` hold the import and load runs on R4.4 and R4.3,
  one line per run.
- `results/profile/` holds the profile tables of one qubesd start with 316 qubes, on `main` and with #1046.
- `results/unit/` holds the three arms, the unit suite and lint.
- `review/` holds the plan and each review round, with the answers to every point.
- `method/` holds the scripts. `summarize2.py results/lab results/lab/inproc/bm-ab.log results/bare-metal/bm-ab.log`
  prints the tables above.

Written with AI assistance: Claude Opus 5.5 (anthropic/claude-opus-5-5) profiled qubesd, checked for duplicate work, wrote the plan, the change, its tests, the commit messages and this page, built the packages, ran the benchmarks, the unit tests and the behaviour checks and, in a separate run, wrote the pull request text, GPT 6.3 Astra (openai/gpt-6.3-astra) reviewed the plan and the shape of the final tree and cut the pull request text, no Gemini model took part, and nothing was checked by hand.
