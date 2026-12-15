# QubesOS/qubes-core-admin#1014: live test of the revision

PR: https://github.com/QubesOS/qubes-core-admin/pull/1014. Tested on 14 Dec 2026: the commit "Sync guivm and
audiovm tags after cloning properties" (`cd7808ed`, tree `6481b6cfc5c12111088e94703c57c7fae01bc475`). It
replaces the earlier commit of the PR.

Result: without the commit, a disposable keeps the tag of the system default GUI or audio qube when its
disposable template uses another one, or none. A policy rule for that tag then lets a GUI qube reach a
disposable that isn't assigned to it. With the commit the disposable carries only the tag of its own GUI and
audio qube, and the call is refused. The third run, without the commit again, gives the tags and answers of
the first run.

## What was run

Three packages were installed in turn on a Qubes OS 4.3.2 dom0. The same script ran after each one.

| Run | Package | Built from |
|---|---|---|
| 1 and 3 | `qubes-core-dom0-4.4.1-1.base.fc41` | `main` at `d6f47cb4`, the PR's base when it was opened |
| 2 | `qubes-core-dom0-4.4.1-1.pr1014.fc41` | the same with the commit cherry-picked |

The two changed source files are byte-identical in the tested package and in the commit on today's `main`
(`54618967`). Neither file differs between the two bases.

The script sets the GUI and audio qube of a disposable template, creates an unnamed disposable (through
`admin.vm.CreateDisposable`, the call behind `qvm-run --dispvm`) and a named one, and lists their tags. In
cases 3 and 4 a qube named `test-gui` is the system default GUI qube. A policy file with one line of the form
that the GUI domain setup ships lets it list the qubes that carry its tag:

```
admin.vm.List  *  test-gui  @tag:guivm-test-gui  allow target=dom0
```

`test-gui` then calls `admin.vm.List` on each new disposable.

## Results

The unnamed and the named disposable had the same tags in every case.

| Case | System default | Disposable template | Tags without the commit (runs 1 and 3) | Tags with the commit (run 2) |
|---|---|---|---|---|
| 1 | GUI and audio: dom0 | GUI and audio: `test-gui` | `audiovm-dom0 audiovm-test-gui guivm-dom0 guivm-test-gui` | `audiovm-test-gui guivm-test-gui` |
| 2 | GUI and audio: dom0 | GUI and audio: none | `audiovm-dom0 guivm-dom0` | none |
| 3 | GUI: `test-gui` | GUI: dom0 | `audiovm-dom0 guivm-dom0 guivm-test-gui` | `audiovm-dom0 guivm-dom0` |
| 4 | GUI: `test-gui` | GUI: none | `audiovm-dom0 guivm-test-gui` | `audiovm-dom0` |

The call from `test-gui` to the disposables of cases 3 and 4, which aren't assigned to it:

| | Without the commit | With the commit |
|---|---|---|
| `admin.vm.List` on the disposable | answered (`class=DispVM state=Halted ...`) | "Request refused" |

## Must keep working

These checks gave the same result in all three runs:

- A disposable template on the system default GUI qube: its disposables carry that qube's tag, and the call
  from that qube is answered.
- Everything on dom0: the disposables carry `audiovm-dom0 guivm-dom0`.
- `qvm-run --dispvm` starts a disposable and runs a command.
- The qubesd journal has no "unhandled exception" line.

## Environment

- Qubes OS 4.3.2 in a nested KVM guest, with Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41 and 14 GiB of
  memory. KSM is on in the KVM host and off in dom0. The test doesn't depend on timing or memory.
- Stock packages before and after the test: qubes-core-dom0 4.3.53-1.fc41, python3-qubesadmin 4.3.36,
  qubes-core-qrexec-dom0 4.3.15.
- The packages were built with `rpmbuild` from the repository's own spec in a Fedora 41 container. A control
  build of v4.3.53 made the same way has the same number of files as the official package (625). Where the
  paths match, only compiled `.pyc` files and one man page differ.
- After the test the signed stock package was put back. `rpm -V qubes-core-dom0` reports only the mode of
  `/var/run/qubes`, as it did before the test. The test qubes and the policy file were removed.

## Unit tests and CI

The two new unit tests pass with the commit. All four of their subtests fail with the two source files from
`main`, and the tests pass again with the commit (`raw/unit-arms.txt`). On `release4.3` the commit applies
without a conflict, and the tests pass with it and fail without it (`raw/release43-cherry-pick.txt`).

black, pylint and mypy give the same result as on `main`: pylint rates the code 10.00/10 with no message. The
full unit suite fails only in tests that also fail on `main` in this container. Those are storage tests that
need loop devices, LVM or sudo. The output is in `raw/ci.txt`.

## Not covered

- Windows and sound weren't exercised. `test-gui` is an ordinary qube, not a GUI domain. The test checks the
  tags that qubesd sets and one policy decision that depends on them.
- The policy file of the GUI domain setup wasn't installed. One line of the same form was used.
- Today's `main` as a whole wasn't installed. It is 12 commits ahead of the tested base, and none of them
  touches the two changed files.

## A first attempt of run 1

`raw/01-base-first-attempt.log` is an earlier start of run 1. In case 3 both calls from `test-gui` ended in a
qrexec connection timeout, right after `test-gui` had become the system default GUI qube. The script was then
changed to repeat a call that times out, and run 1 was started again. The logs show the number of tries.

## Files

- `raw/00-setup.log` and the run logs next to it.
- `raw/package-swaps.txt`: every package change in dom0 during the test, with checksums, and the return to
  the stock package. The swaps to `pr1017` belong to the test of #1017, which ran in the same session.
- `scripts/`: the scripts as they ran. The published copies give the working directories and the test
  container neutral names. Nothing else was changed.
- `traces.md`: the three runs as folds for the PR text.

Models used: patch by Claude Fable 5.2, verification by Claude Fable 5.2, text by Claude Fable 5.2.

Written with AI assistance.
