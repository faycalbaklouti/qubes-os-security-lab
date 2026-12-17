# A default_netvm change that hits a libvirt error for one qube (QubesOS/qubes-core-admin#1044)

This page backs the revision of the draft PR
[QubesOS/qubes-core-admin#1044](https://github.com/QubesOS/qubes-core-admin/pull/1044), "Detach the old net qube in
property-set:netvm", made after ben-grande's
[review comment](https://github.com/QubesOS/qubes-core-admin/pull/1044#issuecomment-7821201640): a failed
`detach_network()` could still break the loop that applies a new `default_netvm`.

On a bare-metal Qubes OS 4.3.2 host, a libvirt detach error for one of three running qubes stopped that loop with the
posted commits: the qube after it stayed on the old net qube while its netvm showed the new one, and qubes.xml kept
the old default. With the new first commit, the other two qubes moved, the error was logged for the one that failed,
and the new default was saved.

## What changed

The PR branch `netvm-detach-on-set` has three commits on `main` fb2b66d8 (head 3aa7b55d, tree 6ffe600d):

| Commit | What it does |
|---|---|
| `Continue default_netvm updates after an attach error` (new) | `Qubes.on_property_set_default_netvm()` catches `QubesException` and `libvirtError` for each qube, logs `Cannot update network` with the traceback on that qube's log, and goes on with the others, as `on_domain_started_net()` does for attach errors. |
| `Detach the old net qube in property-set:netvm` (as posted) | `property-pre-set:netvm` only checks the new value; `property-set:netvm` detaches the old interface just before the attach, or defers the change for a paused qube. |
| `tests: keep qubes connected across default_netvm changes` (posted, plus `test_212`) | `test_210` (same default), `test_211` (a refused change), `test_212` (a libvirt error on detach, then on attach, for one of two running qubes). |

The patches are in [patches/](patches/). The packages for the live run were built on the 4.3.53 source the dom0 runs
(the commits applied to `v4.3.53`); [build/trees.txt](build/trees.txt) lists both package trees, which differ only
in the new commit.

## Where and how it ran

The host is a bare-metal Qubes OS 4.3.2 machine (boot_id `7824a2b8-eb42-41a8-83e8-a7c58072aefd`) with xen-libs
4.19.6-7 and libvirt-daemon-driver-libxl 10.5.0-3. KSM was off, though the tests are functional and don't depend on
timing or memory. The run held the host's shared lock throughout and logged its start and end. It reinstalled the
stock `qubes-core-dom0-4.3.53-1` at the end, with `rpm -V` the same as before
([logs/live/rpmv-before-g.txt](logs/live/rpmv-before-g.txt), [rpmv-after-g.txt](logs/live/rpmv-after-g.txt)).

Throwaway qubes are named by role here. The logs carry their unique names, prefixed `e2e-r1044t-` and ending in
`neta`, `netb`, `netc`, `q1`, `q2` and `q3`.

| Role | Setup |
|---|---|
| net-a, net-b | running net qubes (`provides_network`, no uplink), test addresses 10.250.1.1 and 10.250.2.1 |
| net-c | a net qube left halted |
| qube-1, qube-2, qube-3 | running PVH qubes whose netvm follows the default (`D`); the loop visits them in this order |

How the failure was made: before each change, `xl network-detach qube-2 0` removed qube-2's vif behind libvirt's
back. libvirt still lists the interface, so its detach fails at once inside `libxl_mac_to_device_nic()` ("An error
occurred, but the cause is unknown"). A dry check before the arms confirmed it: after `xl network-detach`, qube-2 had
no vif, libvirt listed one interface, `virsh detach-device` failed after 0.0 s, and qube-1 and qube-3 kept their
vifs. Restarting qube-2 clears the stale libvirt record. So in this run the failed qube has no vif afterwards; a
detach that fails while the interface stays attached wasn't shown live.

Before every change the run reset the state (default net-a, each test qube back to the default netvm, each with one
vif on net-a, restarting it if not) and printed it. It also checked that no other running or paused qube follows
`default_netvm`; the one it found, the running template fedora-44-xfce (its default netvm is None), had no ethernet
interface in its libvirt XML before each switch, so the loop's extra `detach_network()` call for it finds nothing.

## Results

Change `qubes-prefs default_netvm net-b` while qube-2's detach fails ([logs/live/run-g.log](logs/live/run-g.log)):

| Package | Exit | default_netvm (qubesd / qubes.xml) | qube-1 | qube-3 | Journal |
|---|---|---|---|---|---|
| stock 4.3.53-1 | 1 | net-a / net-a | no vif (detached in pre-set) | vif on net-a | unhandled `libvirtError` |
| posted commits (.r1029) | 1 | net-b / net-a | vif on net-b, ping 0 | vif on net-a while netvm shows net-b, ping to net-b 1 | unhandled `libvirtError` |
| all three commits (.r1044) | 0 | net-b / net-b | vif on net-b, ping 0 | vif on net-b, ping 0 | `Cannot update network` warning for qube-2 |
| stock again | 1 | net-a / net-a | no vif | vif on net-a | unhandled `libvirtError` |

Reapplying the same default (`qubes-prefs default_netvm net-a` while it is net-a): on stock all three running qubes
lost their vif; with the posted commits and with all three commits none did.

Other cases, each from a reset state, on the posted commits and on all three commits, with the same result on both:

| Case | Result |
|---|---|
| ordinary switch to net-b | exit 0, all three on net-b, ping 0 |
| same default again | exit 0, every vif stays on net-a, ping 0 |
| change to the halted net-c | exit 1 "Cannot dynamically attach to stopped qube", nothing changes |
| qube-3 paused during a switch to net-b | qube-3 keeps its vif on net-a with `deferred-netvm-original` net-a; after unpause it is on net-b, the feature is gone, ping 0 |
| `qvm-prefs qube-2 netvm net-b` while its detach fails | exit 1 "Failed to access 'netvm' property" (the error still reaches the caller) |

## Unit tests and lint (the repository's CI container)

`python3 -m pytest -v` on `TC_90_Qubes` test_208 to test_212 and `qubes/tests/vm/mix/net.py`
([logs/unit/](logs/unit/)):

| Tree | test_212 detach case | test_212 attach case | test_210, test_211 |
|---|---|---|---|
| posted head + tests commit | fails | fails | pass |
| this branch | passes | passes | pass (18 passed, 28 subtests) |
| this branch, commit 1 reverted | fails | fails | pass |
| main + commit 1 + tests commit | fails | passes | fail (need commit 2) |
| main + tests commit | fails | fails | fail |

The full suite on this branch has the same 51 failures and errors as on `main`
([full-suite-main.fails](logs/unit/full-suite-main.fails), [full-suite-revision.fails](logs/unit/full-suite-revision.fails)):
storage (file and reflink), initial-pool and extra-test classes that need a real host. black (`-l80`) leaves 134
files unchanged, pylint rates 10.00/10, and mypy gives the same 3 errors as `main` ([checks/](checks/)).
A first run of the unit arms used a wrong logger-name assertion in `test_212`; it is kept in
[logs/unit/superseded-run1/](logs/unit/superseded-run1/).

## Superseded live run

[logs/live/superseded-run-f/run-f.log](logs/live/superseded-run-f/run-f.log) is an earlier run of the same script.
Its stock and posted-commits arms match run G, but its reset didn't return qube-2 to the default netvm after the
direct-set case, so in its last two arms qube-2 no longer followed the default and the loop never tried its detach.
Run G fixed the reset; only run G is used above.

## Not tested

A detach that fails while the interface stays attached (the injected failure removes it first). Windows and HVM
qubes (the code path is the same for every qube in the loop). The template case beyond the one running template on
the host.

## Files

- [scripts/](scripts/): `run-g.sh` with `lib.sh` (the live run), `ut-arms.sh`, `ut.sh`, `lint.sh`,
  `build-core-dom0.sh`; [scripts/superseded-run-f/](scripts/superseded-run-f/) has run F's script and its earlier `lib.sh`.
- [logs/live/](logs/live/): run G, the dry check's interface XML, `rpm -V` before and after.
- [logs/unit/](logs/unit/), [checks/](checks/), [patches/](patches/), [build/](build/).

Models used: the design, the plan, the new commit, test_212, the scripts, the reading of the results and this page by Claude Opus 5.5, the posted move commit and its tests by Claude Opus 5.5 (earlier on 17 Dec), the plan critique (three rounds), the code reviews (two rounds, then one of the final tree 6ffe600d) and the cut-only rounds of the PR text and the reply by GPT 6.3 Astra, and the drafts of the PR text and the reply by Claude Opus 5.5. No refusal fallback answered any step.

Written with AI assistance: AI models wrote the change, its tests, the scripts and this page and ran the tests on a bare-metal Qubes OS 4.3.2 host, with no check by hand.

<!-- models: QubesOS/qubes-core-admin#1044 -->
## Models used for each step of QubesOS/qubes-core-admin#1044

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| request | ben-grande, #1044 issue comment 7821201640 (17 Dec 21:15 UTC) |
| design, PLAN.md, the new commit and test 212 (code and commit messages), live and unit scripts, reading the runs, proof README, fact sheets, queue items | anthropic/claude-opus-5-5 (all 169+ assistant messages of session 01a285de; no refusal or availability fallback after the start) |
| plan critique rounds 1-3, patch rounds 1-2, shape round on tree 6ffe600d | openai/gpt-6.3-astra |
| PR text and reply drafts (prose writer.py, writer gate) | anthropic/claude-opus-5-5 |
| cut-only and reader rounds: PR text rounds 1-2, reply rounds 1-2 | openai/gpt-6.3-astra |
| posted move commit and its tests (17 Dec, unchanged content) | anthropic/claude-opus-5-5, reviewed by openai/gpt-6.3-astra |
| live runs on the bare-metal host | scripts (run-g.sh, lib.sh) by anthropic/claude-opus-5-5, run by the host |
<!-- /models: QubesOS/qubes-core-admin#1044 -->
