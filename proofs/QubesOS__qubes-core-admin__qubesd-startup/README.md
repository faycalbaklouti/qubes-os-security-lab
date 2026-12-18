# qubesd start: look up qubes by name without sorting them

ben-grande asked on [QubesOS/qubes-core-admin#855](https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7802603899)
why a qubesd restart takes so long. He asked for a pull request that speeds up the start, and whether the `__lt__` of
the qube classes is slow when looping `app.domains`. This page holds the measurements, the change and its tests.

The pull request is [QubesOS/qubes-core-admin#1046](https://github.com/QubesOS/qubes-core-admin/pull/1046). In his
[review](https://github.com/QubesOS/qubes-core-admin/pull/1046#issuecomment-7837353740), ben-grande asked for numbers
from R4.4 next to the R4.3 ones. So this page also has the load of qubes.xml on R4.4 and the qubesd restart on R4.3.

## Result

`__lt__` itself is cheap, but qubesd calls it far too often. Every lookup of a qube by name sorts all qubes first, and
so does every `in` check on `app.domains`. Loading qubes.xml makes about ten such lookups per qube. With 316 qubes, one
load in qubesd on R4.4 called `QubesVM.__lt__` 1,187,865 times. The change scans the collection's dict in these two
cases. That leaves 390,285 calls, from loops over all qubes and from lookups by qube object.

| | R4.3 | R4.3 with this PR | R4.4 | R4.4 with this PR |
|---|---|---|---|---|
| qubesd restart until the Admin API answers, 316 qubes (40 runs per arm) | 26003 ms (25581-27464) | 25988 ms (24721-28408) | 2860 ms (2720-3002) | 2415 ms (2326-2580) |
| qubesd restart until the Admin API answers, 116 qubes (40 runs per arm) | 4742 ms (4494-5123) | 4659 ms (4498-5232) | 1221 ms (1185-1311) | 1149 ms (1094-1296) |
| load of qubes.xml, 316 qubes (50 loads per arm) | 2541 ms (2505-2614) | 2015 ms (1983-2069) | 935 ms (845-1203) | 472 ms (432-625) |
| load of qubes.xml, 116 qubes (50 loads per arm) | 813 ms (777-853) | 736 ms (713-790) | 161 ms (134-233) | 100 ms (83-135) |
| load of qubes.xml, 16 qubes (50 loads per arm) | 125 ms (116-140) | 123 ms (117-146) | 18 ms (16-24) | 17 ms (15-23) |

The values are medians, with the minimum and maximum in brackets. Each arm had 40 restarts or 50 loads. The restarts
ran with the packages installed, nested in QEMU/KVM on both releases. The loads ran the code in a new process for each
run, on bare metal for R4.3 and nested for R4.4. KSM was off everywhere. The machines and the copies of qubes.xml
differ between the releases, so compare the two columns of one release, not the releases with each other. The change
matters with many qubes: with 16 qubes, it saves 1-2 ms. On R4.3 a restart isn't measurably faster with the change,
because most of its time goes to libvirt calls from the block extension, which main caches (see the R4.3 lab below).

## The change

Three commits on `main` fb2b66d8. The head is `2e8bd66073a801a0364441485155b39d954ec2c1`, and its tree is
`12a7c7a700e7b0fb700ef17fb63f81c75d287e11`. The series is in `review/round-2/series.patch`. On the pull request the
commits are signed, so their hashes differ: there the head is `f191e17f304bcb18e9dd80d31a338938b06d11e4`, with the same
tree.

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

### Installed packages in the R4.3 lab

A new Qubes OS 4.3.2 lab ran the same A/B as the R4.4 lab, nested on the same host. `method/r43/build-core-dom0-r43.sh`
built qubes-core-dom0 with the repository's spec from release4.3 at d092db8b, and from the same commit with the fix
cherry-picked onto it. Its `qubes/app.py` is the one of the bare-metal arms below. `method/r43/setup-r43.sh` updated dom0
from current and security-testing, created halted AppVMs up to 316 qubes and defined every qube in libvirt, as in the
R4.4 lab. dom0 then rebooted into the updated Xen and kernel. The four sessions are the ones of the R4.4 lab
(`method/r43/ab-run.sh`, `method/r43/session-ab.sh`), with this lab's packages. Each session put the original package
back at the end, qubes-core-dom0 4.3.53-1 from the update, and `rpm -V` showed only the changed mode of
`/var/run/qubes`, as before the first session. Then `method/r43/to116.sh` removed 200 qubes and ran the same four
sessions with 116 qubes.

Medians in ms, with the range in brackets. Each arm had 40 restarts and 20 loads, from its two sessions. The counts
are for one load, and they were the same in every load of an arm.

| qubes | arm | restart | start | load | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|---|---|
| 316 | release4.3 | 26003 (25581-27464) | 25640 (25227-27104) | 22394 (21900-23371) | 4411 | 1289295 |
| 316 | with the fix | 25988 (24721-28408) | 25613 (24369-27996) | 22451 (21733-23587) | 1249 | 393435 |
| 116 | release4.3 | 4742 (4494-5123) | 4450 (4226-4865) | 3761 (3548-3976) | 1611 | 171695 |
| 116 | with the fix | 4659 (4498-5232) | 4404 (4208-4936) | 3577 (3478-4047) | 449 | 51635 |

With 316 qubes, the two arms don't differ beyond the run-to-run spread. The medians of single sessions were 25923
and 26054 ms for release4.3, and 26386 and 25355 ms with the fix. Other nested labs ran on the host at the same time,
and its load average changed between the sessions: 8.0 on average during the slowest session and 5.1 during the
fastest (`results/lab-r43/host-load.log`). With 116 qubes, the medians are 83 ms apart, also within the spread. So on
R4.3 a restart isn't measurably faster with the change, while the load of qubes.xml on bare metal is (below).

A restart takes much longer on R4.3, and most of it isn't sorting. Under cProfile, one load of the release4.3 arm with
316 qubes took 30.6 s (`profile_top25` in `results/lab-r43/inproc-stock-a.json`). 20.9 s of it went to the block
extension's `domain-load` handler. For every qube, `get_device_attachments()` checks whether each qube is running. On
release4.3 each check asks libvirt: one load made 100,489 such checks, which spent 18.8 s in libvirt. main caches that
answer since bec21370 ("Cache libvirt domain state"). Sorting took 3.5 s of the profile.

### Load of qubes.xml on bare metal (R4.3)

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

### Load of qubes.xml in the R4.4 lab

The R4.4 lab ran the bare-metal A/B again, with the same scripts, sizes and rounds (`method/bm-ab.sh`). One arm ran
main at fb2b66d8, and the other arm ran the head of the pull request, f191e17f, both from `PYTHONPATH`. Each copy is
the lab's qubes.xml plus clones of `vault`. Two other nested VMs ran on the host at the same time, with a load average
of 12-15 on 32 CPUs (`results/lab-r44-load/host-load.log`). That affects both arms alike.

Medians in ms, with the range in brackets, of 50 loads per arm and size:

| qubes | arm | load | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|
| 16 | main | 18 (16-24) | 171 | 2295 |
| 16 | this branch | 17 (15-23) | 21 | 315 |
| 116 | main | 161 (134-233) | 1371 | 144095 |
| 116 | this branch | 100 (83-135) | 321 | 36915 |
| 316 | main | 935 (845-1203) | 3771 | 1087695 |
| 316 | this branch | 472 (432-625) | 921 | 290115 |

In offline mode, release4.3 with the fix sorts the qubes twice per load, in the two loops of `load()` itself. main with
the change still sorts them 921 times with 316 qubes. The change is the same on both, so main loops over all qubes, or
looks qubes up by UUID or by qube object, more often during a load, and those still sort.

### Behaviour

In each of the four sessions with 316 qubes, and again in the four with 116, in both labs:

- `qvm-ls --raw-data --fields NAME,CLASS,LABEL,TEMPLATE,NETVM` printed the same lines for all qubes.
- qubes.xml as qubesd writes it on stop was the same after sorting each qube's tags (`method/xml-canon.py`,
  and `xml-canon*.txt` in both lab folders). The tags come from a set, so their order already differs between two
  runs of main.
- `qvm-check` and `qvm-prefs` printed the same for seven names, including missing ones.
- One qube started, ran a command over qrexec and shut down.
- The qubesd journal of the session has no traceback.

The files are in `results/lab/checks-*/` and `results/lab-r43/checks-*/`.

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
- The whole output of both runs is in `suite-main.log` and `suite-head.log`. The PR text names them `suite-main.raw`
  and `suite-head.raw`, their names on the build host, and the tracker doesn't publish files with that extension.
- black is clean on both, and pylint rates both 10.00/10. mypy reports the same 3 errors on both (`lint-*.log`).

## Environment

- R4.4 lab: Qubes OS 4.4 from the signed weekly ISO Qubes-devel.202612061907, updated from current-testing. dom0 had 8
  vCPUs and 16 GiB. It ran in QEMU/KVM on an Intel Xeon 6975P-C host with 32 CPUs. KSM was off on the host and in
  dom0, and the guest memory wasn't mergeable. dom0 had qubes-core-dom0 4.4.1-1.99, python3 3.13.9, xen-hypervisor
  4.22.0-1.18 and libvirt-daemon-driver-libxl 12.8.0-2.6, with boot_id `744a8e9c-d44b-4c5a-8c98-4ddb9b68f25f`. dom0,
  sys-net, sys-firewall and sys-usb were running, with one paused preloaded disposable. The host ran another test VM
  at the same time. Its load average was 1.4-4.1 during the 316-qube sessions.
- R4.3 lab: Qubes OS 4.3.2 from the signed ISO Qubes-R4.3.2-x86_64.iso, installed on 18 Dec and updated from current
  and security-testing, nested in QEMU/KVM on the same host as the R4.4 lab. The lab had 8 vCPUs and 16 GiB. KSM was
  off on the host and in dom0, and the guest memory wasn't mergeable. dom0 had qubes-core-dom0 4.3.53-1, python3 3.13.9,
  xen-hypervisor 4.19.6-9, libvirt-daemon-driver-libxl 10.5.0-3 and kernel 6.18.66-2, with boot_id
  `9b659e42-b424-400b-aa95-b5a347348bb5`. dom0, sys-net and sys-usb were running. The host's load average was 3.3-13.8
  during the sessions. sys-firewall couldn't start with 316 qubes. qubesd writes the addresses of the 309 qubes that use
  it into one QubesDB entry. That list has 3849 bytes, and QubesDB allows 3072 bytes for one value (`QDB_MAX_DATA`).
  The traceback and the count are in `results/lab-r43/connected-ips.txt`. This change doesn't touch that code, and main
  has the same code. So the lab ran without sys-firewall and
  without preloaded disposables, and the start and stop check used `vault`, which has no net qube
  (`method/r43/prep-after-reboot.sh`).
- R4.4 lab, load A/B: a new qcow2 overlay on the same R4.4 image, booted on 18 Dec with boot_id
  `b62b7ba8-d16c-466d-a859-0de1f79a10e7`, with the same 8 vCPUs, 16 GiB and packages as above. KSM was off on the host
  and in dom0. dom0, sys-net, sys-firewall and sys-usb were running. Both arms ran from `PYTHONPATH`, and no package
  changed.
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

For the offline A/B, put the two trees under `<dir>/stock/qubes` and `<dir>/fix/qubes` with `synth-store.py` and
`inproc.py` beside them, then run `SIZES="16 116 316" bash method/bm-ab.sh <dir> 5` as root in dom0.

## Not tested

A qubesd restart on bare metal, on either release. The bare-metal check is the load of qubes.xml, in offline mode,
with the R4.3 code. R4.4 on bare metal. The integration tests ran only in the R4.4 lab.

## Files

- `method/`: the scripts in their last version. Some gained an option or a variant after an earlier run, and their
  defaults do what that run did. `method/r43/` holds the R4.3 lab's copies of the session scripts and its build,
  setup and after-reboot steps. `method/pr-parts.py` prints the table and the folds of the PR text from `results/`.
- `results/lab/`: the sessions, every restart and load sample, the profiles, the prototype comparison and the
  behaviour checks.
- `results/bare-metal/`: the A/B logs and every load sample.
- `results/lab-r43/`: the R4.3 lab's setup and dom0 update logs, the sessions, every restart and load sample and the
  behaviour checks.
- `results/lab-r44-load/`: the offline A/B log of the R4.4 lab, every load sample and the load of the host during
  the run.
- `results/unit/`: the three arms, the suite on main and on the head, and lint.
- `review/`: the plan and its review, and the review of the tree's shape.

Written with AI assistance: Claude Opus 5.5 (anthropic/claude-opus-5-5) checked for duplicate work, measured and profiled qubesd, wrote the plan, the fix, its tests and the commit messages, built the packages, ran the benchmarks, the integration and unit tests and the behaviour checks, wrote this page and wrote the PR text and the reply on #855, and after the review on #1046 it ran the R4.4 loads and the R4.3 lab, updated this page and wrote the new PR text and the reply, GPT 6.3 Astra (openai/gpt-6.3-astra) reviewed the plan and the shape of tree 12a7c7a7 and cut the PR texts and the replies, no Gemini model took part, and nothing was checked by hand.
