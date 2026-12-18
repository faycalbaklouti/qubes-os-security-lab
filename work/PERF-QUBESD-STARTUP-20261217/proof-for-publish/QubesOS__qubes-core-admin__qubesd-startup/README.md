# qubesd start: look up qubes by name without sorting them

ben-grande asked on [QubesOS/qubes-core-admin#855](https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7802603899)
why a qubesd restart takes so long. He asked for a pull request that speeds up the start, and whether the `__lt__` of
the qube classes is slow when looping `app.domains`. This page holds the measurements, the change and its tests.

## Result

`__lt__` itself is cheap, but qubesd calls it far too often. Every lookup of a qube by name sorts all qubes first, and
so does every `in` check on `app.domains`. Loading qubes.xml makes about ten such lookups per qube. With 316 qubes, one
load in qubesd called `QubesVM.__lt__` 1,187,865 times. The change scans the collection's dict in these two cases.
That leaves 390,285 calls, from loops over all qubes and from lookups by qube object.

| | main | with the change |
|---|---|---|
| qubesd restart until the Admin API answers, 316 qubes (R4.4, nested) | 2860 ms (2720-3002) | 2415 ms (2326-2580) |
| qubesd restart until the Admin API answers, 116 qubes (R4.4, nested) | 1221 ms (1185-1311) | 1149 ms (1094-1296) |
| load of qubes.xml, 316 qubes (bare metal) | 2541 ms (2505-2614) | 2015 ms (1983-2069) |
| load of qubes.xml, 116 qubes (bare metal) | 813 ms (777-853) | 736 ms (713-790) |
| load of qubes.xml, 16 qubes (bare metal) | 125 ms (116-140) | 123 ms (117-146) |

The values are medians, with the minimum and maximum in brackets. Each arm had 40 restarts or 50 loads. The restarts
ran with the packages installed. The bare-metal loads ran the code in a new process for each run. The change matters
with many qubes: with 16 qubes, it saves about 2 ms.

## The change

Three commits on `main` fb2b66d8. The head is `2e8bd66073a801a0364441485155b39d954ec2c1`, and its tree is
`12a7c7a700e7b0fb700ef17fb63f81c75d287e11`. The series is in `review/round-2/series.patch`.

| commit | what it does |
|---|---|
| `03d729bf` tests: cover lookups by name with two qubes | passes on main |
| `1eadd688` Look up qubes by name without sorting them | `qubes/app.py` +5 -2 |
| `2e8bd660` tests: check that lookups by name don't sort the qubes | fails on main |

Lookups by name and `in` checks iterated over the collection, and iterating sorts it. Both now scan
`self._dict.values()`. Names are unique, because `add()` refuses a second qube with the same name. The result of `in`
doesn't depend on the order. Lookups by UUID or by qube object still sort. `add()` doesn't refuse a duplicate UUID,
so a scan in another order could return another qube. Iterating over `app.domains` keeps its order: dom0 first, then
by name.

`release4.3` has the same code, and the fix commit applies to it cleanly. The bare-metal runs used that.

## Where a restart's time goes on main

These runs used the installed qubes-core-dom0 4.4.1-1.99 in the R4.4 lab, before any change. A restart is
`systemctl restart qubesd`, then `qvm-ls --raw-list` until it succeeds. The table splits it in three. "Stop" ends
when the old qubesd has saved qubes.xml and exited. "Start" runs from the new process to its `READY=1`. "First
answer" is the first `qvm-ls` that succeeds. Each scene had 20 timed restarts after 3 untimed ones. "Load" is the load
of a copy of qubes.xml in a separate process, 10 runs. All values are medians in ms, with the range in brackets.

| scene | restart | stop | start | first answer | load |
|---|---|---|---|---|---|
| 16 qubes | 701 (661-778) | 92 (74-118) | 470 (447-509) | 132 (123-149) | 73 (68-76) |
| 116 qubes, 100 never started | 4105 (3966-4958) | 126 (112-150) | 3809 (3677-4594) | 162 (157-247) | 3064 (3015-3151) |
| 116 qubes, all known to libvirt | 1251 (1189-1288) | 114 (106-127) | 986 (935-1034) | 136 (131-159) | 517 (498-535) |
| 316 qubes, all known to libvirt | 2841 (2750-3041) | 160 (147-174) | 2528 (2440-2722) | 143 (134-153) | 1973 (1914-2003) |

The added qubes are halted AppVMs, made with `qvm-create`. libvirt knows a qube only after its first start. For the
last two scenes, `method/define-qubes.py` defined every qube in libvirt the way qubesd does on a first start, without
starting them.

One qubesd start in each scene ran under cProfile (`results/lab/profile-*.txt`). This is where the time goes:

- Qubes unknown to libvirt make the block extension's `domain-load` handler the largest cost. For every qube, it
  calls `get_device_attachments()`, which checks whether each qube is running. For an unknown qube, each check is a
  libvirt lookup that fails. With 116 qubes, one start made 12,699 such lookups. The handler took 4.0 of the 5.1 s
  load under the profiler. That handler is the code #855 changes, so this change leaves it alone.
- With all qubes known, sorting is the largest cost. One start with 316 qubes sorted 4,094 times, which took 3.1 of
  the 6.1 s load under the profiler. Lookups by name and `in` checks made 2,850 of the 4,089 sorts of one load, and
  the change removes them. The other 1,239 come from loops over all qubes and from lookups by qube object.
- qubesd scans the entry points of all installed Python packages 20 times per start. The decorators of the Admin API
  methods for device and VM classes scan 10 times, `qubes.utils.get_entry_point_one()` 8 times for different names,
  and the extensions twice. Each scan takes 5.9 ms on this dom0, which has 135 packages (`method/ep_cost.py`). Reading
  them once could save about 0.1 s per start. That saving isn't measured.
- `import qubes.tools.qubesd` takes 0.24-0.27 s. The stop, with its save of qubes.xml, takes 0.09-0.16 s.

## Results with the change

### Installed packages in the R4.4 lab

`method/build-core-dom0.sh` built qubes-core-dom0 from main fb2b66d8 and from this branch with the repository's spec.
Four interleaved sessions measured them: main, this branch, main, this branch (`method/ab-run.sh`). Each session
installed its package with `rpm -U` and ran 20 timed restarts after 3 untimed ones. It then ran 10 loads of a copy of
qubes.xml and the behaviour checks below (`method/session-ab.sh`). At the end it put the original package back, and
`rpm -V` showed only a changed mode of `/var/run/qubes`. The 316-qube sessions came first. Then `method/to116.sh`
removed 200 qubes and ran the same four sessions with 116 qubes.

Medians in ms, with the range in brackets. Each arm had 40 restarts and 20 loads, from its two sessions. The counts
are for one load, and they were the same in every load of an arm.

| qubes | arm | restart | start | load | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|---|---|
| 316 | main | 2860 (2720-3002) | 2558 (2410-2722) | 1988 (1897-2059) | 4089 | 1187865 |
| 316 | this branch | 2415 (2326-2580) | 2111 (2031-2260) | 1563 (1528-1617) | 1239 | 390285 |
| 116 | main | 1221 (1185-1311) | 973 (930-1071) | 514 (498-534) | 1489 | 157665 |
| 116 | this branch | 1149 (1094-1296) | 902 (853-1042) | 455 (433-508) | 439 | 50485 |

The numbers come from `python3 method/summarize.py .`, which reads every sample in `results/`. A lookup by name with
316 qubes took 182-186 us on main and 39-41 us with the change. One loop over all qubes took 141-155 us in both
(`loops_us` in `results/lab/inproc-*.json`).

The package of the branch came from `e906ab5a`, which has the same tree as the head. Only the message of the fix
commit changed after the build.

### Load of qubes.xml on bare metal

A bare-metal Qubes OS 4.3.2 dom0 loaded copies of qubes.xml with 16, 116 and 316 qubes in offline mode
(`method/bm-ab.sh`). One arm ran the code of release4.3 at d092db8b, and the other arm ran it with the fix commit,
both from `PYTHONPATH`. Each copy is the host's qubes.xml plus clones of one AppVM. `method/synth-store.py` writes them in the
order qubesd writes qubes.xml. Each size ran 5 rounds of 10 loads per arm, with the arms alternating and a new
process for each run. Nothing on the host changed: no package, no qubesd restart, no new qube. KSM was off. The host
ran other work at the same time, with a load average of about 2 on 6 CPUs. That affects both arms alike.

Medians in ms, with the range in brackets, of 50 loads per arm and size:

| qubes | arm | load | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|
| 16 | release4.3 | 125 (116-140) | 154 | 2040 |
| 16 | with the fix | 123 (117-146) | 2 | 30 |
| 116 | release4.3 | 813 (777-853) | 1154 | 119140 |
| 116 | with the fix | 736 (713-790) | 2 | 230 |
| 316 | release4.3 | 2541 (2505-2614) | 3154 | 893340 |
| 316 | with the fix | 2015 (1983-2069) | 2 | 630 |

In offline mode the two loops of `load()` itself are the only sorts left.

An earlier attempt appended the clones after the host's qubes, which is not the order qubesd writes. Sorting such a
copy costs more, so it showed a larger gain: 931 to 737 ms with 116 qubes. Its files are in
`results/bare-metal/attempt-2-store-not-in-save-order/`, and this page doesn't use them. The first attempt stopped
before any load, because of an error in the copy script.

### Behaviour

In each of the four sessions with 316 qubes, and again in the four with 116:

- `qvm-ls --raw-data --fields NAME,CLASS,LABEL,TEMPLATE,NETVM` printed the same lines for all qubes.
- qubes.xml as qubesd writes it on stop was the same after sorting each qube's tags (`method/xml-canon.py`,
  `results/lab/xml-canon*.txt`). The tags come from a set, so their order already differs between two runs of main.
- `qvm-check` and `qvm-prefs` printed the same for seven names, including missing ones.
- One qube started, ran a command over qrexec and shut down.
- The qubesd journal of the session has no traceback.

The files are in `results/lab/checks-*/`.

### Integration tests

With each package installed and qubesd stopped, `method/integ.sh` ran four tests of `qubes.tests.integ.basic` with
116 qubes. Two create qubes, and two check that a second qube with a taken name is refused:

| test | main | with the change |
|---|---|---|
| `TC_00_Basic/test_000_qubes_create` | ok | ok |
| `TC_00_Basic/test_100_qvm_create` | ok | ok |
| `TC_01_Properties/test_020_name_conflict_app` | ok | ok |
| `TC_01_Properties/test_021_name_conflict_template` | ok | ok |

No test qube was left afterwards (`results/lab/integ*.log`).

### Unit tests and lint

The tests ran in the repository's CI container image, on main and on the head (`results/unit/`). The image has
Fedora 45, Python 3.15.2, pytest 9.1.1, black 26.12.0, pylint 4.2.0 and mypy 2.4.1.

- `test_010_getitem_contains_without_sorting` fails with main's `qubes/app.py`. It passes with the fix and fails again
  with the fix reverted (`three-arms.log`).
- `TC_30_VMCollection` passes at every commit.
- The whole suite without the integration tests gave 103 failed, 983 passed, 126 skipped, 3 xfailed and 36 errors on
  main. The head gave 103 failed, 985 passed, 126 skipped, 3 xfailed and 36 errors. The same 139 tests fail on both
  (`suite-*.fails`). They need storage pools, loop devices and a test device class that the container lacks.
- black is clean on both, and pylint rates both 10.00/10. mypy reports the same 3 errors on both (`lint-*.log`).

## Environment

- R4.4 lab: Qubes OS 4.4 from the signed weekly ISO Qubes-devel.202612061907, updated from current-testing. dom0 had 8
  vCPUs and 16 GiB. It ran in QEMU/KVM on an Intel Xeon 6975P-C host with 32 CPUs. KSM was off on the host and in
  dom0, and the guest memory wasn't mergeable. dom0 had qubes-core-dom0 4.4.1-1.99, python3 3.13.9, xen-hypervisor
  4.22.0-1.18 and libvirt-daemon-driver-libxl 12.8.0-2.6, with boot_id `744a8e9c-d44b-4c5a-8c98-4ddb9b68f25f`. dom0,
  sys-net, sys-firewall and sys-usb were running, with one paused preloaded disposable. The host ran another test VM
  at the same time. Its load average was 1.4-4.1 during the 316-qube sessions.
- Bare metal: Qubes OS 4.3.2 on an Intel Xeon E-2386G, 6 CPUs in dom0, KSM off. dom0 had qubes-core-dom0 4.3.53-1,
  python3 3.13.9 and Xen 4.19.6, with boot_id `7824a2b8-eb42-41a8-83e8-a7c58072aefd`.

Times measured under nested virtualization can differ on hardware. The call counts don't.

## How to reproduce

In dom0, copy qubes.xml to `/tmp/qubes.xml`, then measure the load and its call counts:

```sh
python3 method/inproc.py --store /tmp/qubes.xml --label main --out /tmp/res --runs 10
```

The restart timing runs as root and restarts qubesd for each run:
`python3 method/restart.py --label main --out /tmp/res`.

## Not tested

A qubesd restart on bare metal. The bare-metal check is the load of qubes.xml, in offline mode, with the R4.3 code.
R4.4 on bare metal.

## Files

- `method/`: the scripts in their last version. Some gained an option or a variant after an earlier run, and their
  defaults do what that run did.
- `results/lab/`: the sessions, every restart and load sample, the profiles, the prototype comparison and the
  behaviour checks.
- `results/bare-metal/`: the A/B logs and every load sample.
- `results/unit/`: the three arms, the suite on main and on the head, and lint.
- `review/`: the plan and its review, and the review of the tree's shape.

Written with AI assistance: Claude Opus 5.5 (anthropic/claude-opus-5-5) checked for duplicate work, measured and profiled qubesd, wrote the plan, the fix, its tests and the commit messages, built the packages, ran the benchmarks, the integration and unit tests and the behaviour checks, wrote this page and wrote the PR text and the reply on #855, GPT 6.3 Astra (openai/gpt-6.3-astra) reviewed the plan and the shape of tree 12a7c7a7 and cut the PR text and the reply, no Gemini model took part, and nothing was checked by hand.
