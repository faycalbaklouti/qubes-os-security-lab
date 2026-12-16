# qubes-core-admin#999: the three commits, tested one by one

[QubesOS/qubes-core-admin#999](https://github.com/QubesOS/qubes-core-admin/pull/999) fixes [QubesOS/qubes-issues#11319](https://github.com/QubesOS/qubes-issues/issues/11319): a temporary firewall rule stays in force in the net qube after it expires, if qubesd restarts before the expiry or if a disposable inherits the rule from its disposable template. This page covers the split of the PR into three commits on 16 Dec 2026. The live test of the fix is on [its own page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/README.md) and still applies: the two files that qubesd runs did not change.

## The commits

| Commit | What it changes |
|---|---|
| `tests: run the expiry timer in test_006_auto_expire_rules` | The existing expiry test gets a real expiry time and runs its timer. It passes with and without the fix. |
| `firewall: schedule rule expiry on load and clone` | The fix: `qubes/firewall.py` and `qubes/vm/mix/net.py`, unchanged from the PR's earlier single commit. |
| `tests: firewall rule expiry after load and clone` | Four new tests, and the expiry test checks the firewall's own rule list again. These fail without the fix. |

After the last commit the tree is `66e8a93b8dc23cb6823d4fa5112b6f765243a8ed`, the same tree as the earlier single commit `31f22512`. The base is `main` at `54618967`. The five commits on `main` since then don't touch these files.

## Each commit with the repository's CI commands

The commands are the ones the repository's CI file runs: the unit tests, then pylint, mypy and black. They ran in a Fedora 41 container with Python 3.13.9, pytest 8.3.4, pylint 4.2.0, mypy 1.16.0 and black 26.12.0.

| Run | Unit tests | pylint, mypy, black |
|---|---|---|
| `main` 54618967 | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| first commit | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| second commit | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| third commit | 14 failed, 1076 passed, 126 skipped, 3 xfailed, 36 errors | all pass |

The failures and errors are the same 50 test IDs in all four runs (`ci/*/failed-ids.txt`). They are storage and pool tests that need `mkfs` tools, loop devices or LVM, which the container lacks. None of them tests the firewall.

The third commit ran as `4eeeea73`. The commit on the branch is `645f3835`, the same tree with a reworded commit message.

## The new tests fail without the fix

Only the two touched test modules ran, `qubes/tests/firewall.py` and `qubes/tests/vm/mix/net.py`:

| Arm | Code | Result |
|---|---|---|
| 1 | the code of `main` with the final tests | 5 failed, 65 passed |
| 2 | the final tree | 70 passed |
| 3 | the final tree with the fix commit reverted | 5 failed, 65 passed |

Each arm also had 1 skipped test and 2 expected failures. Arms 1 and 3 fail on the same five tests:

- `test_006_auto_expire_rules`
- `test_008_load_auto_expire_rules`
- `test_009_clone_auto_expire_rules`
- `test_010_auto_expire_removed_vm`
- `test_190_domain_load_firewall_broken`

The tests of the first commit pass on the code of `main` too (66 passed).

## The live test, in brief

On bare-metal Qubes OS 4.3.2, the fix ran as a backport to 4.3.53, built as an RPM. Its two production files add and remove the same lines as the commit for `main` ([backport-equivalence.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/backport-equivalence.txt)). Case A restarted qubesd 97 s before a 100 s rule expired. 8 s after the expiry, the net qube's QubesDB showed this with the stock package ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/live/1-before-stock.txt)):

```text
      0000 = action=accept proto=icmp
      0001 = action=drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
```

And this with the fix ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/live/2-after-patched.txt)):

```text
      0000 = action=drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0
```

Case B used a named disposable whose disposable template had a 150 s rule. It gave the same result: the accept rule and 3 of 3 pings with the stock package, only the drop rule and 0 of 3 with the fix. The stock package installed again brought the stale rule back. The page of the live test has the regression checks, the 10-minute run and the limits of the test.

## Files

Each folder in `ci/` holds one run:

- `env.txt` has the commit and tree, the time of the run and the container image.
- `exit-codes.txt` has the exit code of each command.
- `tests-summary.txt` has the short test summary of a whole-suite run.
- `tests.log` has the full output of an arm run.
- `failed-ids.txt` lists the tests that failed or errored.
- `versions.txt` lists the tool versions.
- Three more files hold the output of pylint, mypy and black.

Written with AI assistance: AI models found the bug, wrote the patch and this page and ran the tests, with no check by hand.
