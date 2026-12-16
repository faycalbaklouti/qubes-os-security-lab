If it has fixed test alongside upload failure on the same result, upload failure was skipped.

For: https://github.com/QubesOS/qubes-core-admin/pull/742

---

https://github.com/QubesOS/qubes-core-admin/pull/742#issuecomment-3430886977
```
python3 utils/github_reporting.py --package-list utils/github_package_mapping.json --latest --build 2025102219-4.3 --flavor pull-requests --version 4.3 --compare-to-build 2025081011-4.3 --show-results-only --verbose --db-path /tmp/db
```

```
 diff /tmp/report.old /tmp/report.new
```
```diff
18a19,26
> ## Upload failures
> * system_tests_dispvm
>   * system_tests: [wait_serial](https://openqa.qubes-os.org/tests/157264#step/system_tests/28) (wait serial expected)
>  `# wait_serial expected: qr/Tcmnz-\d+-/...`
>
>   * system_tests: [Failed](https://openqa.qubes-os.org/tests/157264#step/system_tests/29) (test died + timed out)
>  `# Test died: command 'testfunc qubes.tests.integ.dispvm' timed out ...`
>
```
