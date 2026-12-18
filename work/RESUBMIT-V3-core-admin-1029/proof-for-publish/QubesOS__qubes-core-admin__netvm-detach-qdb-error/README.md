# A QubesDB error for one qube during a default_netvm change (QubesOS/qubes-core-admin#1044, held revision)

This page backs a held revision of the draft PR
[QubesOS/qubes-core-admin#1044](https://github.com/QubesOS/qubes-core-admin/pull/1044), "Detach the old net qube in
property-set:netvm". Its posted revision catches libvirt and Qubes errors for each qube in the loop that applies a
new `default_netvm`, but not `qubesdb.Error`.

On a bare-metal Qubes OS 4.3.2 host, a failed QubesDB write for the second of three running qubes stopped that loop
with the posted package. The third qube stayed on the old net qube while its netvm showed the new one, and qubes.xml
kept the old default. With the held revision the third qube moved, the error was logged for the one that failed, and
the new default was saved.

The held revision also fixes a gap in the posted move commit. After a failed detach, repeating a direct change to no
net qube returned success without trying the detach again. Now the repeat tries it, as `main` does.

The revision isn't posted. It waits for ben-grande's answer on #1044 and will go out with the revision that answers him.

## What changed

Branch `netvm-detach-v4`, three commits on `main` fb2b66d8 (head bd78aec6, tree e2c47c71), against the posted head
21dfb6c8 (tree 6ffe600d):

| Commit | Change against the posted revision |
|---|---|
| `Continue default_netvm updates after an error` | `Qubes.on_property_set_default_netvm()` also catches `qubesdb.Error` for each qube. It imports `qubesdb` inside the function, as the other qubesd code that uses it does. |
| `Detach the old net qube in property-set:netvm` | A change to no net qube always calls `detach_network()`, which finds any interface left by an earlier failure in the libvirt XML. |
| `tests: keep qubes connected across default_netvm changes` | `test_212` gains a case where the qube's own QubesDB write raises `qubesdb.Error`; `test_145` gains a repeated change to none after a failed detach. |

The patches are in [patches/](patches/). `qubesdb.Error` is a subclass of `RuntimeError`. When the daemon behind a
connection is gone, a write fails with its subclass `DisconnectedError`.

## Where and how it ran

The host is a bare-metal Qubes OS 4.3.2 machine (boot_id `7824a2b8-eb42-41a8-83e8-a7c58072aefd`) with
python3-qubesdb 4.3.3-1, xen-libs 4.19.6-7 and libvirt-daemon-driver-libxl 10.5.0-3. KSM was off, though the tests
are functional and don't depend on timing or memory. Each run held the shared lock of the host throughout and logged
its start and end. At the end it reinstalled the signed stock `qubes-core-dom0-4.3.53-1`, and `rpm -V` gave the same
output as before (the `rpmv-*` files in [logs/live/](logs/live/)).

Run H tested stock, the posted package and an intermediate build with only the QubesDB catch. Run J tested the held
revision. The rebuilt packages come from the spec of the repository on release tag 4.3.53, with the app.py and net.py
changes of the PR ([packages/PACKAGES.txt](packages/PACKAGES.txt)). On 4.3.53 the switch writes the QubesDB of the
qube itself with `create_qdb_entries()`. `main` uses `update_qdb_netvm_entries()` there.

Throwaway qubes are named by role here. The logs carry their unique names, prefixed `e2e-r1044q-`.

| Role | Setup |
|---|---|
| net-a, net-b | running net qubes, test addresses 10.250.1.1 and 10.250.2.1 |
| net-c | a net qube left halted |
| qube-1, qube-2, qube-3 | running PVH qubes whose netvm follows the default; the loop visits them in this order |

The loop also visits the halted AppVM `default-dvm`, which comes first by name, and three templates.

The QubesDB failure: the run first sets a throwaway service feature on the qube (`qvm-features <qube>
service.<name> 1`). qubesd writes it into the QubesDB of that qube, so its connection is open. The run reads the
entry back as `1` and removes it. Then it stops the dom0-side `qubesdb-daemon` of the qube. A dry check on stock
showed the next qubesd write failing with `qubesdb.DisconnectedError: QubesDB disconnected`.

The libvirt detach failure, as on the earlier page: `xl network-detach <qube> 0` removes the vif without telling
libvirt, so libvirt then fails to detach it.

Before every change the runs reset the state (default net-a, each test qube on one net-a vif) and printed it. They
also checked that no other running qube follows `default_netvm` with an interface. The running template
`fedora-44-xfce` had none.

## Results

Run H, `qubes-prefs default_netvm net-b` while qube-2's QubesDB daemon is stopped
([logs/live/run-h.log](logs/live/run-h.log), [run-j.log](logs/live/run-j.log), one qubesd journal per switch in
[logs/live/](logs/live/)):

| Package | Exit | default_netvm (qubesd / qubes.xml) | qube-1 | qube-2 | qube-3 |
|---|---|---|---|---|---|
| posted | 1, unhandled `DisconnectedError` | net-b / net-a | on net-b | no vif | on net-a, netvm shows net-b |
| held revision | 0, `Cannot update network` for qube-2 | net-b / net-b | on net-b | no vif | on net-b |

Each client pinged both test addresses after the change. A qube reached only the net qube it is shown on above.

Run H2, the same change while the QubesDB daemon of net-b is stopped. Every switch hits this failure:

| Package | Exit | default_netvm (qubesd / qubes.xml) | The three clients |
|---|---|---|---|
| posted | 1, unhandled `DisconnectedError`, at `default-dvm` | net-b / net-a | keep their net-a vif and reach net-a; netvm shows net-b |
| held revision | 0, `Cannot update network` for default-dvm and each client | net-b / net-b | no vif, reach neither net qube |

So with a failure that hits every qube, the held revision disconnects all of them and saves a consistent default. The
posted package leaves them on the old net qube while netvm and qubes.xml disagree. Which of the two is right is the
open question on #1044: whether a failed update should block traffic through the old net qube.

Run R, `qvm-prefs qube-2 netvm ''` twice while libvirt's detach fails:

| Package | First attempt | Second attempt |
|---|---|---|
| stock | exit 1; netvm stays the default | exit 1; the detach is tried again |
| posted | exit 1; netvm is now none, the interface stays in libvirt's XML | exit 0, nothing logged; the interface stays |
| held revision | exit 1; netvm is now none | exit 1; the detach is tried again |

The interface stays listed in every arm, because the injected failure persists. The difference is whether the repeat
tries the detach and reports the failure.

The held revision restores the retry for a repeated change to none only. After a failed detach, repeating
`qvm-prefs -D <qube> netvm` still returns success without a detach, whether the default is none or another net qube.
`main` retries it, as a scratch test shows (`retry-arms-*.log` in [logs/unit/scratch/](logs/unit/scratch/)). Settling
the reset case is part of the open question on #1044.

Run G on the held revision: with qube-2's libvirt detach failing, `qubes-prefs default_netvm net-b` exited 0 with one
`Cannot update network` warning. qube-1 and qube-3 moved to net-b and reached it, and qubes.xml saved net-b. The
other cases gave the results of the earlier page: an ordinary switch, the same default again, a refused change to the
halted net-c, a paused qube and a failing direct change.

The intermediate build in run H gave the same results as run J in G, H and H2, and the same as the posted package in R.

## Unit tests and lint (the repository's CI container)

A scratch test, never committed, injected one error while the first qube switches
([scripts/scratch_loop_errors.py](scripts/scratch_loop_errors.py), [logs/unit/scratch/](logs/unit/scratch/)):

| Error | main | posted | held revision |
|---|---|---|---|
| `qubesdb.Error` from the old net qube, the new net qube or the qube's own QubesDB | loop stops | loop stops | caught, the next qube switches |
| libvirt error from the old net qube's `is_running()` | change refused before any switch | caught | caught |
| no QubesDB connection (`untrusted_qdb` is None, `AttributeError`) | loop stops | loop stops | loop stops |

The last row isn't changed by the held revision: `untrusted_qdb` returns None when qubesd can't connect, on `main`
too, and its callers don't check for it.

The new committed test cases ([logs/unit/arms/](logs/unit/arms/)):

| Tree | test_212 QubesDB case | test_145 repeated change to none | test_210, test_211, other test_212 and test_145 cases |
|---|---|---|---|
| posted head + only the new test lines | fails | fails | pass |
| held revision | passes | passes | pass |
| held revision without `qubesdb.Error` in the tuple | fails | passes | pass |
| held revision without the detach on a change to none | passes | fails | pass |
| main + the revised tests commit | fails | passes (main retries) | test_210, test_211 and the test_212 libvirt cases fail |

The first and second commits alone pass the existing `default_netvm` tests and `qubes/tests/vm/mix/net.py`. The full
suite has the same 51 failures and errors on the held revision as on `main`, in classes that need a real host:
`TC_80_QubesInitialPools`, storage file and reflink, and selftest ([logs/unit/suite/](logs/unit/suite/)). black (`-l80`)
leaves 134 files unchanged, pylint rates 10.00/10, and mypy gives the same 3 errors as `main`
([logs/lint/](logs/lint/)).

## Not tested

A libvirt detach that fails while the interface stays attached (the injected failure removes the vif first). A live
failure of the QubesDB of the old net qube: only the unit test covers it, and H2 stopped the daemon of the new net
qube. The missing QubesDB connection, live. Windows and HVM qubes.

## Files

- [scripts/](scripts/): `e2e/run-h.sh` and `e2e/run-j.sh` with `e2e/lib.sh` (the live runs),
  `scratch_loop_errors.py` with `run-scratch.sh`, `ut-arms.sh`, `full-suite.sh`, `lint.sh`, `build-core-dom0.sh`.
- [logs/live/](logs/live/): the logs of runs H and J, the qubesd journal of each switch, `rpm -V` before and after.
- [logs/unit/](logs/unit/), [logs/lint/](logs/lint/), [packages/](packages/), [patches/](patches/).

The lab host's name was replaced with `dom0` in the logs.

Models used: the design, the plan, the code changes, the test cases, the scripts, the reading of the results and this page by Claude Opus 5.5. The plan critique (two rounds), the first two code reviews and two reviews of the final tree e2c47c71 by GPT 6.3 Astra. The third code review by Gemini 4 Neon, after GPT 6.3 Astra returned an empty answer. The writer's session had no refusal fallback.

Written with AI assistance: AI models wrote the change, its tests, the scripts and this page and ran the tests on a bare-metal Qubes OS 4.3.2 host, with no check by hand.
