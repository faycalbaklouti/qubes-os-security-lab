# QubesOS/qubes-core-admin#1017: live test of the revision

Without the fix, a qube can read a feature that a policy rule denies it by argument, when the policy allows
the method for other arguments. It only has to add some text after a second `+`. With the fix the same calls end with `ProtocolError`, and a third run without the fix
gives the answers of the first run again.

PR: https://github.com/QubesOS/qubes-core-admin/pull/1017. The branch has two commits on `main`. The fix comes
first, "Reject unknown CheckWithTemplate options" (`787840e7`). Then the test follows, "tests: check the
CheckWithTemplate option suffix" (`7088c12a`). Final tree: `f2dd29ee47c9d58b83cb3c1a2d1b3641d6c2f415`.

## What was run

On 14 Dec 2026 three packages were installed in turn on a Qubes OS 4.3.2 dom0, and the same script ran after
each one.

| Run | Package | Built from |
|---|---|---|
| 1 and 3 | `qubes-core-dom0-4.4.1-1.base.fc41` | `main` at `d6f47cb4` |
| 2 | `qubes-core-dom0-4.4.1-1.pr1017.fc41` | the same with the fix |

The option parser is on the main branch but not on the 4.3 branch, so the test used a build of main. In run 2 the installed Admin API
file is byte for byte the one in the fix commit (sha256 `4042e0e4...`). In runs 1 and 3 it is the file of the
base (sha256 `c89eefce...`), which is the same on both bases. The run logs name the one commit of 14 Dec
(`fa0f7488`). It had the same tree that the branch has now in two commits.

A management qube calls both methods on an app qube with `qrexec-client-vm test-app <method>+<argument>`. The
policy for the test denies the feature `test-secret` by argument and allows everything else:

```
admin.vm.feature.CheckWithTemplate            +test-secret           test-mgmt  test-app  deny
admin.vm.feature.CheckWithTemplate            +test-secret+deferred  test-mgmt  test-app  deny
admin.vm.feature.CheckWithTemplate            *                      test-mgmt  test-app  allow target=dom0
```

The file has the same three lines for `admin.vm.feature.CheckWithTemplateAndAdminVM`. The app qube runs on the
Fedora template, and its template was changed to the Debian one, which takes effect at its next start. So the
plain form reads the Fedora template and `+deferred` reads the Debian one.

## Results

Both methods answered alike in every run.

| Argument | Without the fix (runs 1 and 3) | With the fix (run 2) |
|---|---|---|
| `test-public` | `from-active-template` | `from-active-template` |
| `test-public+deferred` | `from-deferred-template` | `from-deferred-template` |
| `test-secret`, `test-secret+deferred` | Request refused | Request refused |
| `test-secret+x` | `secret-from-active-template` | `ProtocolError`, "Option must match: deferred" |
| `test-secret+` | `secret-from-active-template` | `ProtocolError` |
| `test-secret+deferred+x` | `secret-from-active-template` | `ProtocolError` |
| `test-missing`, `test-missing+deferred` | `QubesFeatureNotFoundError` | `QubesFeatureNotFoundError` |
| `test-missing+x` | `QubesFeatureNotFoundError` | `ProtocolError` |

The caller sees the answer in the table. With the fix, qubesd logs each invalid option as
`failed call ... due to ProtocolError('Option must match: deferred')`.

## Normal use

These checks gave the same result in all three runs. Queries from dom0 returned the feature with and without
`+deferred`. `qvm-features` and `qvm-ls` worked. The management qube shut down, started again and ran a
command. The qubesd journal had no "unhandled exception" line.

## Unit tests and CI on the split commits

On 16 Dec the repository's CI commands ran on each commit in a Fedora 41 container
(`raw/unit-and-ci-16dec.txt`):

- The new test fails on the base ("ProtocolError not raised") and passes with the fix. It fails again with
  the fix reverted, and it passes on the branch merged into `main` at `fb2b66d8`.
- black, pylint (10.00/10) and mypy pass on both commits.
- The full suite fails in the same 50 tests on the base and on both commits. They are storage tests that need
  loop devices, LVM or sudo in the container.

The unit test results from 14 Dec on the one-commit version are in `raw/unit-arms-14dec.txt` and `raw/ci-14dec.txt`.

## Which branches have the bug

The option parser came with commit `c62902d2` ("Query features from active and deferred template", 15 Oct
2026), the first commit on main that adds it. That commit is on the main branch, and the 4.3 branch doesn't have it. On 4.3 both handlers look up the
whole argument as the feature name, so "+test-secret+x" asks for a feature named "test-secret+x". Qubes OS 4.3
isn't affected.

The fix refuses an unknown option through `self.enforce()`. The shutdown handler on main already refuses options
other than "force" and "wait" this way. These commands ran on 16 Dec 2026 against upstream main at fb2b66d8 and
release4.3 at d092db8b. The raw file listed under Files has their full output and the code of each handler:

```
$ git branch -r --contains c62902d2
  origin/HEAD -> origin/main
  origin/main
  origin/main-staging
  origin/master
$ git grep -n _get_template_feature_options origin/release4.3 -- qubes/api/admin.py; echo $?
1
```

## Environment

- Qubes OS 4.3.2 in a nested KVM guest with Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41 and 14 GiB of
  memory. KSM is on in the KVM host and off in dom0. The test doesn't depend on timing or memory.
- Stock packages before and after: qubes-core-dom0 4.3.53-1.fc41, python3-qubesadmin 4.3.36,
  qubes-core-qrexec-dom0 4.3.15.
- The packages were built with `rpmbuild` from the repository's own spec in a Fedora 41 container.
- After the test the signed stock package went back. `rpm -V qubes-core-dom0` reports only the mode of
  `/var/run/qubes`, as before the test. The test qubes, features and policy file were removed.

## Not covered

- `main` at `fb2b66d8` as a whole wasn't installed. None of its commits since the tested base touches the changed
  file.
- The client code that asks for deferred features wasn't run. The calls went through `qrexec-client-vm`,
  which is the path the fix changes.

## Files

- `raw/00-setup.log` and the three run logs `raw/01-base.log`, `raw/02-with-commit.log`, `raw/03-base-again.log`.
- `raw/package-swaps.txt`: every package change in dom0 during the test, with checksums, and the return to
  the stock package. The swaps to `pr1014` belong to another PR's test in the same session.
- `raw/unit-and-ci-16dec.txt`, `raw/unit-arms-14dec.txt`, `raw/ci-14dec.txt`: unit tests and CI commands.
- `raw/upstream-refs-16dec.txt`: the git commands behind "Which branches have the bug".
- `scripts/`: the scripts as they ran.

Written with AI assistance: an AI model ran the tests and wrote this page from their logs.
