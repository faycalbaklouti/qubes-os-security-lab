# QubesOS/qubes-core-admin#1017: live test of the revision

PR: https://github.com/QubesOS/qubes-core-admin/pull/1017. Tested on 14 Dec 2026: the commit "Reject unknown
CheckWithTemplate options" (`fa0f7488`, tree `f2dd29ee47c9d58b83cb3c1a2d1b3641d6c2f415`). It replaces the
earlier commit of the PR.

Result: without the commit, a qube can read a feature that a policy rule denies by argument. It only has to
add some text after a second `+`. With the commit the same calls end with `ProtocolError`. The third run,
without the commit again, gives the answers of the first run.

## What was run

Three packages were installed in turn on a Qubes OS 4.3.2 dom0. The same script ran after each one.

| Run | Package | Built from |
|---|---|---|
| 1 and 3 | `qubes-core-dom0-4.4.1-1.base.fc41` | `main` at `d6f47cb4`, the PR's base when it was opened |
| 2 | `qubes-core-dom0-4.4.1-1.pr1017.fc41` | the same with the commit cherry-picked |

The option parser exists only on `main`, so the test needs a `main` build. The one changed source file is
byte-identical in the tested package and in the commit on today's `main` (`54618967`). That file doesn't
differ between the two bases either.

A management qube calls both methods on an application qube with
`qrexec-client-vm test-app <method>+<argument>`. The policy for the test denies the feature `test-secret` by
argument and allows everything else:

```
admin.vm.feature.CheckWithTemplate            +test-secret           test-mgmt  test-app  deny
admin.vm.feature.CheckWithTemplate            +test-secret+deferred  test-mgmt  test-app  deny
admin.vm.feature.CheckWithTemplate            *                      test-mgmt  test-app  allow target=dom0
```

The file has the same three lines for `admin.vm.feature.CheckWithTemplateAndAdminVM`.

The application qube runs on the Fedora template, and a change to the Debian template waits for its next
start. So the plain form reads a feature from the Fedora template and `+deferred` reads it from the Debian
one.

## Results

Both methods answered alike in every run.

| Argument | Without the commit (runs 1 and 3) | With the commit (run 2) |
|---|---|---|
| `test-public` | `from-active-template` | `from-active-template` |
| `test-public+deferred` | `from-deferred-template` | `from-deferred-template` |
| `test-secret` | Request refused | Request refused |
| `test-secret+deferred` | Request refused | Request refused |
| `test-secret+x` | `secret-from-active-template` | `ProtocolError`, "Option must match: deferred" |
| `test-secret+` | `secret-from-active-template` | `ProtocolError` |
| `test-secret+deferred+x` | `secret-from-active-template` | `ProtocolError` |
| `test-missing`, `test-missing+deferred` | `QubesFeatureNotFoundError` | `QubesFeatureNotFoundError` |
| `test-missing+x` | `QubesFeatureNotFoundError` | `ProtocolError` |

With the commit, qubesd logs each rejected call as
`failed call ... due to ProtocolError('Option must match: deferred')`.

## Must keep working

These checks gave the same result in all three runs:

- `qubesd-query` from dom0 returns the feature, with and without `+deferred`.
- `qvm-features` and `qvm-ls` work.
- The management qube shuts down, starts again and runs a command.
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
  `/var/run/qubes`, as it did before the test. The test qubes, features and policy file were removed.

## Unit tests and CI

The new unit test passes with the commit. It fails with the source file from `main` ("ProtocolError not
raised") and passes again with the commit. Two mutations of the fix make it fail (`raw/unit-arms.txt`).

black, pylint and mypy give the same result as on `main`: pylint rates the code 10.00/10 with no message. The
full unit suite fails only in tests that also fail on `main` in this container. Those are storage tests that
need loop devices, LVM or sudo. The output is in `raw/ci.txt`.

## Not covered

- Today's `main` as a whole wasn't installed. It is 12 commits ahead of the tested base, and none of them
  touches the changed file.
- The client code that asks for deferred features wasn't run. The calls were made with `qrexec-client-vm`,
  which is the path the commit changes.

## Files

- `raw/00-setup.log` and the three run logs next to it.
- `raw/package-swaps.txt`: every package change in dom0 during the test, with checksums, and the return to
  the stock package. The swaps to `pr1014` belong to the test of #1014, which ran in the same session.
- `scripts/`: the scripts as they ran. The published copies give the working directories and the test
  container neutral names. Nothing else was changed.
- `traces.md`: the three runs as folds for the PR text.

Models used: patch by Claude Fable 5.2, verification by Claude Fable 5.2, text by Claude Fable 5.2.

Written with AI assistance.
