# Context for council item RESUBMIT-CODE-core-admin-client-546, patch round

## PR state (snapshot 15 Dec 13:08 UTC)

QubesOS/qubes-core-admin-client#546 is open with one commit 1657a8a on base 9bd168a. Comments: marmarek "PipelineRetry" and Codecov; no review and no request from a maintainer. Upstream main is e0746d6 (our #540 in the same function merged as 1d5b0d3). The revision replaces the PR's only commit; it is the artifact of this round (format-patch file).

## Plan and decision

PLAN.md (option A: keep the one walk in extract_rpm(), make it fail closed with os.walk(onerror=errors.append), refuse with the function's message + return False convention) and DECISION.md are in this lane: plan rounds 1 (GPT 6.3 Astra blocking on two points, both fixed; both Gemini critics timed out) and 2 (critics still queued when this round started).

## Diff size

PR head 1657a8a vs 9bd168a: 2 files changed, 46 insertions(+) (code 14, test 32). Revision vs main e0746d6: 2 files changed, 46 insertions(+) (code 20, test 26). style-check --kind shape on the branch: 0 failures, 0 warnings (20 changed non-test code lines; 21 test code lines for 10 non-test lines). style-check --kind commit-msg: 0 failures, 0 warnings (subject 60 characters; the PR head's 62-character subject fails this repository's limit of 61).

## Unit arms in the CI image (qubesos-ci + the job's packages: Fedora 45, Python 3.15.2, pylint 4.2.0), as gitlab-runner and as root

```text
=== base: qvm_template.py from main e0746d6, test from the revision
  test_012_extract_rpm_symlink (test_012) (dir_mode='0o755') ... FAIL
  test_012_extract_rpm_symlink (test_012) (dir_mode='0o300') ... FAIL
======================================================================
======================================================================
Ran 1 test in 0.004s
FAILED (failures=2)
  test_012_extract_rpm_symlink (test_012) (dir_mode='0o755') ... FAIL
  test_012_extract_rpm_symlink (test_012) (dir_mode='0o300') ... FAIL
======================================================================
======================================================================
Ran 1 test in 0.004s
FAILED (failures=2)
=== revision a672091
test_012_extract_rpm_symlink (test_012) ... ok
Ran 1 test in 0.003s
OK
test_012_extract_rpm_symlink (test_012) ... ok
Ran 1 test in 0.003s
OK
=== revision with the fix reverted
  test_012_extract_rpm_symlink (test_012) (dir_mode='0o755') ... FAIL
  test_012_extract_rpm_symlink (test_012) (dir_mode='0o300') ... FAIL
======================================================================
======================================================================
Ran 1 test in 0.004s
FAILED (failures=2)
  test_012_extract_rpm_symlink (test_012) (dir_mode='0o755') ... FAIL
  test_012_extract_rpm_symlink (test_012) (dir_mode='0o300') ... FAIL
======================================================================
======================================================================
Ran 1 test in 0.004s
FAILED (failures=2)
=== qvm_template.py from the PR head 1657a8a, test from the revision
  test_012_extract_rpm_symlink (test_012) (dir_mode='0o300') ... FAIL
======================================================================
Ran 1 test in 0.003s
FAILED (failures=1)
test_012_extract_rpm_symlink (test_012) ... ok
Ran 1 test in 0.003s
OK
```

## CI's commands (checks:tests and checks:pylint) on main e0746d6 and on the revision a6720915

```text
$ python3 -m build --no-isolation
exit status: 0
!!
Successfully built qubesadmin-4.4.3.tar.gz and qubesadmin-4.4.3-py3-none-any.whl
$ ENABLE_SLOW_TESTS=1 USER=gitlab-runner xvfb-run ./run-tests
exit status: 1
ERROR: test_300_r4_no_space (backup.backupcompatibility.TC_10_BackupCompatibility.test_300_r4_no_space)
ERROR: test_300_r4_no_space (backup.backupcompatibility.TC_11_BackupCompatibilityIntoLVM.test_300_r4_no_space)
Ran 893 tests in 110.691s
FAILED (errors=2, skipped=5, expected failures=2)
$ PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin
exit status: 0
Your code has been rated at 10.00/10

$ python3 -m build --no-isolation
exit status: 0
!!
Successfully built qubesadmin-4.4.3.tar.gz and qubesadmin-4.4.3-py3-none-any.whl
$ ENABLE_SLOW_TESTS=1 USER=gitlab-runner xvfb-run ./run-tests
exit status: 1
ERROR: test_300_r4_no_space (backup.backupcompatibility.TC_10_BackupCompatibility.test_300_r4_no_space)
ERROR: test_300_r4_no_space (backup.backupcompatibility.TC_11_BackupCompatibilityIntoLVM.test_300_r4_no_space)
Ran 894 tests in 110.679s
FAILED (errors=2, skipped=5, expected failures=2)
$ PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin
exit status: 0
Your code has been rated at 10.00/10
```

The two test_300_r4_no_space errors are the same on main: the test runs `sudo mount -t tmpfs`, which the unprivileged container doesn't allow.

## Live run on Qubes OS 4.3.2 (Xen 4.19.6, python3-qubesadmin 4.3.36-1.fc41, newest in r4.3 current and current-testing), as the dom0 user with qvm-template install --nogpgcheck --skip-start

| Package | stock 4.3.36 | main e0746d6 | PR head 1657a8a | revision tree a6720915 | 4.3.36-1.rcac546 RPM (release4.3 + 7504e49) | stock reinstalled |
|---|---|---|---|---|---|---|
| link-part00: root.img.part.00 -> canary-a (1856 bytes) | cut to 512 | cut to 512 | refused, unchanged | refused, unchanged | refused, unchanged | cut to 512 |
| link-rootimg: root.img -> canary-b (1 MiB) | TemplateVM created, root volume first MiB == canary-b | same | refused, no qube | refused, no qube | refused, no qube | not run |
| hidden-dir: as link-part00 inside a 0300 template directory | cut to 512 | cut to 512 | cut to 512 | refused (listing error), unchanged | refused, unchanged | cut to 512 |
| normal-split / normal-flat | installed, root sha256 == built image | not run | not run | installed, same | installed, same | not run |

Revision output for the hidden-dir package:

```text
Installing template 't546-hidden-dir'...
Failed to check package '/home/user/t546/rpms/qubes-template-t546-hidden-dir-1.0-1.noarch.rpm': [Errno 13] Permission denied: '/var/tmp/tmp_cpxfrkc/var/lib/qubes/vm-templates/t546-hidden-dir'
ERROR: Failed to extract t546-hidden-dir template
```

## Real templates

The newest package of each of the 18 current templates in the r4.3 templates-itl and templates-community repositories (Debian 12 and 13, Fedora 42 to 44, Kicksecure 18, Whonix 18): every entry is a regular file or a directory; the template directory is drwxrws--- and the app menu directories drwxrwxr-x, so the owner can list every directory and the new rule refuses none of them.

## Full logs

Proof folder README and logs: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin-client/proof-for-publish/QubesOS__qubes-core-admin-client__546-r2/ (README.md, logs/run.log, logs/unit-arms.log, logs/ci-job-*.log, logs/real-templates.log).
