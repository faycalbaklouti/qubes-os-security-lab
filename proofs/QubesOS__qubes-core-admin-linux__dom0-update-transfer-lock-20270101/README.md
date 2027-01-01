# qubes-dom0-update: keep the transfer lock across keyring removal

A compromised UpdateVM can keep a dom0 update transfer running after the update that started it failed or was interrupted. The next update run then starts a second transfer beside it. The transfer locks the `keyring.asc` file, and `qubes-dom0-update` deletes that file without the lock. The patch locks the `/var/lib/qubes/updates` directory instead. Before the patch, 3 of 17 tests fail. After it, all 17 pass.

Only the unreleased development branch is affected, through commits `07d3c73` and `1405ac1`. The shipped Qubes OS 4.3.2 packages are not.

## Results

| Run | Tree | Result |
|---|---|---|
| Before | base `1405ac16d327` plus the new tests | 3 failed, 14 passed |
| After | fixed head `63563d57d8d3` | 17 passed, none skipped |
| Repeat | `test_receive_updates.py`, 8 runs | 2 passed in every run |
| Regression | whole `vmupdate/tests` on a host without `dnf5` | 47 passed, 15 skipped |
| Lint | `black -l80`, `pylint`, `mypy` on the test files | clean, `pylint` 10.00/10 |
| Shell | `bash -n`, `shellcheck` | syntax clean, same 14 `shellcheck` findings in `qubes-dom0-update` before and after |

The three failing tests show the bug:

| Test | Before the fix |
|---|---|
| `test_no_parallel_transfer_after_keyring_replaced` | the second transfer runs and exits 0, where 1 is expected |
| `test_keys_from_opened_keyring` | the keys come from the replaced file (`other keys`), not the opened one |
| `test_keyring_replaced_not_rewritten` | the export rewrites the file a transfer already opened |

A check with the real `flock` showed the new protocol. While a stand-in transfer held the directory lock, the keyring removal waited and the file stayed. After the transfer ended, the removal deleted it, and a second removal did nothing. A check with the real `rpmkeys` showed that `--import -- /dev/stdin` reads keys from an opened descriptor. The environment was Fedora 45 with Python 3.15.3, RPM 6.1.0 and `flock` from util-linux 2.42.4.

## Commits

| Role | Commit | Tree |
|---|---|---|
| Base | `1405ac16d3270b9dc404c3c68374df01b3c9e84e` | `5fc5641d20f4f28db1c42e8658ca2fa303e26686` |
| Fix | `328249d67553f9ac2aa98f0b6c23a678e9676c47` | `97b3e54c7e0bae7ff7dee63f7387597255f4feb4` |
| Tests, head | `63563d57d8d34c69ea0c70d357115bd8ce10ef5b` | `65277841f45ca970f7ca8e5117c4d3a6a1ad9e53` |

A cross-family review of tree `65277841f45c` found no blocking points. The fix adds 25 lines and removes 17 in three files.

## Not tested

- A live Qubes OS dom0 run of `qubes-dom0-update` with a real UpdateVM transfer. The unit tests mock the external commands and use real `flock` and subprocess isolation.
- Rejection of a package signed by a disabled repository's key in a live run.
- The shipped Qubes OS 4.3.2 packages, which do not contain `07d3c73`.
- Any Qubes OS release other than the unreleased `main` branch.

For this reason the PR is opened as a draft.

## Files

- [`0001-dom0-update-keep-the-transfer-lock-across-keyring-re.patch`](0001-dom0-update-keep-the-transfer-lock-across-keyring-re.patch): the fix.
- [`0002-dom0-update-test-the-transfer-lock-and-keyring-expor.patch`](0002-dom0-update-test-the-transfer-lock-and-keyring-expor.patch): the tests.
- [`verification.log`](verification.log): the full before and after runs.
- [`trees.json`](trees.json): the commits and trees above.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery | Gemini 4 Carbon |
| Patch, tests, this page, the issue, the PR body and the chat note | Claude Sonnet 5.5 |
| Patch review, priority rating and issue text review | GPT-6.3 Astra |
| PR text review | Gemini 4 Neon (after GPT-6.3 Astra timed out) |

</details>

Written with AI assistance: the AI found the flaw, wrote and tested the patches and this page, and reviewed them. Nothing was checked by hand.
