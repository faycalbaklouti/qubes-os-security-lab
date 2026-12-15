<details><summary>Before: checks:pylint on PR 540 head (unchanged main test file), job 18826984056</summary>

```
2026-12-10T02:45:08.124127Z 01O $ sudo dnf install -y python3-rpm python3-xlib
2026-12-10T02:45:25.054817Z 01O $ pip3 install --quiet --group=dev .
2026-12-10T02:45:55.993148Z 01O $ export PATH="$HOME/.local/bin:$PATH"
2026-12-10T02:45:55.993197Z 01O $ PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin
2026-12-10T02:46:25.101741Z 01O qubesadmin/tests/backup/backupcompatibility.py:827:21: W1508: os.environ.get default type is builtins.bool. Expected str or None. (invalid-envvar-default)
2026-12-10T02:46:25.101746Z 01O qubesadmin/tests/backup/backupcompatibility.py:1550:21: W1508: os.environ.get default type is builtins.bool. Expected str or None. (invalid-envvar-default)
2026-12-10T02:46:25.101750Z 01O qubesadmin/tests/backup/backupcompatibility.py:1625:21: W1508: os.environ.get default type is builtins.bool. Expected str or None. (invalid-envvar-default)
2026-12-10T02:46:25.101753Z 01O qubesadmin/tests/backup/backupcompatibility.py:1702:21: W1508: os.environ.get default type is builtins.bool. Expected str or None. (invalid-envvar-default)
2026-12-10T02:46:25.101757Z 01O qubesadmin/tests/backup/backupcompatibility.py:2214:21: W1508: os.environ.get default type is builtins.bool. Expected str or None. (invalid-envvar-default)
2026-12-10T02:46:25.102161Z 01O |invalid-envvar-default |5           |
2026-12-10T02:46:25.102171Z 01O Your code has been rated at 10.00/10 -- below fail-under threshold (10)
2026-12-10T02:46:31.517194Z 00O ERROR: Job failed: exit code 4
```

</details>

<details><summary>After: checks:pylint on this PR head 25fb16d8, job 18831702611</summary>

```
$ sudo dnf install -y python3-rpm python3-xlib
$ pip3 install --quiet --group=dev .
$ export PATH="$HOME/.local/bin:$PATH"
$ PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin
Your code has been rated at 10.00/10
Job succeeded
```

</details>

<details><summary>Regression: checks:tests on this PR head (same test count as main), job 18831702612</summary>

```
Ran 892 tests in 787.668s
OK (skipped=5, expected failures=2)
Job succeeded
```

</details>

<details><summary>Note: devel:repro:host-fc41 also fails on main 9bd168a (job 18732900218); not related to this change</summary>

```
PR 542 pipeline 3178889321: devel:repro:host-fc41 failed (job 18831702629)
main 9bd168a pipeline 3166184647: devel:repro:host-fc41 failed (job 18732900218)
ERROR: Job failed: exit status 1
```

</details>
