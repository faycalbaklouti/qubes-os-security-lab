# qubesd start: check for netvm loops by walking up the netvm chain

ben-grande asked on [QubesOS/qubes-core-admin#1046](https://github.com/QubesOS/qubes-core-admin/pull/1046#issuecomment-7837353740)
for more changes that speed up the start of qubesd, each in its own pull request, also where a cheap method is called
many times. This page holds the measurements, the change and its tests. The pull request is
[QubesOS/qubes-core-admin#1049](https://github.com/QubesOS/qubes-core-admin/pull/1049).

## Result

At load, qubesd checks every qube that has a netvm for a netvm loop. On `main` the check collects every qube
downstream of the qube, and it reads the netvm of all qubes for each step. With 316 qubes, one start reads the netvm
default 187,270 times (`results/profile/tables-main.md`), and this check is the largest cost of a start that #1046 leaves, apart from the block extension's handler that #1047
changes. With the change the check walks up the netvm chain instead.

| | before | with the change |
|---|---|---|
| R4.4, qubesd restart until the Admin API answers, 316 qubes | 2901 ms (2790-3293) | 2617 ms (2480-2804) |
| R4.4, import of qubesd and load of qubes.xml, 316 qubes | 1136 ms (1084-1247) | 857 ms (817-975) |
| R4.4, import of qubesd and load of qubes.xml, 116 qubes | 456 ms (427-496) | 415 ms (395-498) |
| R4.4, import of qubesd and load of qubes.xml, 16 qubes | 322 ms (306-352) | 324 ms (307-364) |
| R4.3, import of qubesd and load of qubes.xml, 316 qubes | 4600 ms (4516-4957) | 3885 ms (3815-4198) |
| R4.3, import of qubesd and load of qubes.xml, 116 qubes | 1394 ms (1371-1471) | 1305 ms (1282-1374) |
| R4.3, import of qubesd and load of qubes.xml, 16 qubes | 398 ms (383-832) | 399 ms (379-900) |

The values are medians of 50 runs per arm (49 for the R4.3 `release4.3` arm with 316 qubes), with the minimum and
maximum in brackets. "Before" is `main` fb2b66d8 on R4.4 and `release4.3` d092db8b on R4.3. The cost grows with the
square of the number of qubes, so with 16 qubes there is nothing to gain.

| one qubesd start, R4.4, 316 qubes (cProfile) | before | with the change |
|---|---|---|
| `get_vms_connected_to()` calls | 306 (1.43 s under the profiler) | 0 |
| `connected_vms()` calls | 916 | 0 |
| `is_connected_to()` calls | 0 | 306 (3 ms) |
| sorts of the collection | 4,094 | 3,177 |

## The change

Three commits on `main` fb2b66d8. The head is `c1ae1db1201564fd2c54444b36f5939a99c00013`, and its tree is
`2b2ce247b1ef0e3c5691dfdc0a17eefc654ff572`. The series is in `series.patch`.

| commit | what it does |
|---|---|
| `57bfe691` tests: cover netvm loop checks at load | passes on `main` |
| `ba67ded5` Check for netvm loops by walking up the netvm chain | one helper for the three loop checks |
| `c1ae1db1` tests: check that netvm loop checks skip other qubes | fails on `main` |

A new helper, `is_connected_to(vm, netvm)` in `qubes/vm/mix/net.py`, walks up the netvm chain of a qube. It keeps a
set of the qubes it has seen and tells whether the chain reaches the given net qube. That is the same question as `vm in
get_vms_connected_to(netvm)`, but it follows one chain instead of reading every qube for each step. The walk stops at
a loop that doesn't pass through the qube, as the old search does. The domain-load check, the netvm setter and the
default_netvm setter use it, the same way the guivm loop checks use `GUI.displays_itself()`
([1f590d4d](https://github.com/QubesOS/qubes-core-admin/commit/1f590d4d)). The messages, the repair at load (the netvm
is set to none) and `get_vms_connected_to()` itself are unchanged.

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
9700X and KSM off in dom0. There the copies of qubes.xml hold clones of one AppVM behind one firewall qube. The R4.3 arm is `release4.3` d092db8b with the three commits cherry-picked, which apply cleanly.
Another test lane replaced qubes-core-dom0 packages on that machine during the run. One of 750 runs printed no result
while a package was replaced, and it is left out.

**Behaviour.** With each package installed in the lab, the outputs of `qvm-ls` (with the netvm of every qube),
admin.vm.List, admin.vmclass.List, admin.deviceclass.List and admin.pool.ListDrivers are identical. So are the 123
Admin API methods and qubes.xml as qubesd writes it on stop, with the tags of each qube sorted.
`qvm-prefs sys-net netvm sys-firewall` is refused with "Loops in network are unsupported" on both. One qube started,
ran a command and shut down, and the qubesd journal had no tracebacks. In a copy of qubes.xml, sys-net got sys-firewall as its netvm, which makes a loop with sys-firewall's own netvm, sys-net. Loaded offline with the code of each arm, it logs "netvm loop detected on 'sys-firewall', breaking the connection" on both. Afterwards sys-firewall has no netvm and sys-net keeps sys-firewall (`results/lab/loop/`).

**Unit tests.** New tests in `TC_00_NetVMMixin` check that the load check breaks a loop and keeps a valid chain. They
also check that it leaves a qube alone whose chain ends in a loop elsewhere. In `TC_90_Qubes`, default_netvm can't be
set to a qube that would loop through a qube using the default netvm, and another net qube is accepted. These tests
pass on `main` and with the change. The last test makes iteration over `app.domains` raise. It fails with the code of
`main`, passes with the change and fails again with the change reverted. The whole unit suite in the CI container
fails the same 139 tests on `main` and on the branch. `main` failed one more, `TC_03_FilePool.test_004_usage`, which
compares disk usage and changed while three suites shared one disk. black, pylint (10.00/10) and mypy give the same
results as on `main`.

**Not tested.** A qubesd restart on bare metal.

## Files

- `series.patch` and `TREE.txt` hold the commits and the tree hash.
- `results/lab/ab-main4/` holds the R4.4 restarts, one JSON file per round and arm, and the behaviour checks of each
  arm.
- `results/lab/inproc/bm-ab.log` and `results/bare-metal/bm-ab.log` hold the import and load runs on R4.4 and R4.3,
  one line per run.
- `results/lab/loop/` holds the load of qubes.xml with a netvm loop, and the diff of that copy of qubes.xml.
- `results/profile/` holds the profile tables of one qubesd start with 316 qubes, on `main` and with #1046.
- `results/unit/` holds the three arms, the unit suite and lint.
- `review/` holds the plan and each review round, with the answers to every point.
- `method/` holds the scripts. `summarize2.py results/lab results/lab/inproc/bm-ab.log results/bare-metal/bm-ab.log`
  prints the tables above.

Written with AI assistance: Claude Opus 5.5 (anthropic/claude-opus-5-5) profiled qubesd, checked for duplicate work, wrote the plan, the change, its tests, the commit messages and this page, built the packages, ran the benchmarks, the unit tests and the behaviour checks and, in a separate run, wrote the pull request text, GPT 6.3 Astra (openai/gpt-6.3-astra) reviewed the plan and the shape of the final tree and cut the pull request text, no Gemini model took part, and nothing was checked by hand.
