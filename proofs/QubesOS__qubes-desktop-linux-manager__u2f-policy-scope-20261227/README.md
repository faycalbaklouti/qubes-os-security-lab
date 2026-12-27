# U2F policy scope and revocation

This record covers the fix for QubesOS/qubes-issues#ISSUE_NUM and the draft PR QubesOS/qubes-desktop-linux-manager#PR_NUM. An untrusted or revoked qube can run code, register a U2F key and authenticate with the hardware token when the user enabled U2F proxy in Qubes Global Config. This crosses the qube boundary into the user's U2F credentials, and the bug was shown in tests against the saved policy files. The change stops Qubes Global Config from writing U2F registration and authentication allow rules for qubes that are not enabled, and revokes the registered-key rules of removed, recreated and disposable qubes.

The handler was tested in a Fedora 41 container with `xvfb-run`. The tests used the real handler, the real Glade file and the real qrexec policy parser. A live Qubes OS Global Config GUI check and screenshot are still pending, so the PR is a draft.

## Commits

Base `origin/main`: `29328b587ebcd80ad524d02ff3253600e35747ee`

<details><summary>Commits and trees</summary>

- `global config: scope U2F policy to enabled qubes`: commit `8cd59c5060dedc6d20f52e0bdcc4f89e072b180d`, tree `602f5bdcf2b9f80e0737cf77cbac16803e1863cb`
- `global config: test U2F policy scope and revocation`: commit `0999e33a101db952f92a1879c3ceea977a87474a`, tree `605fc5f4275c7a02052bc080f5329d85d0823227`

</details>

Both commits are authored and committed by `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, with no trailers. Commit 1 changes the U2F policy handler and the four existing save assertions in the tests. Commit 2 adds the new tests.

<details><summary>Files</summary>

- `0001-global-config-scope-U2F-policy-to-enabled-qubes.patch`
- `0002-global-config-test-U2F-policy-scope-and-revocation.patch`
- `review-r2-gemini-neon.md`

</details>

## Patch replay

`git am` of the two exported patches onto base `29328b587ebc` in a fresh clone gives the same trees as the branch. The replay commits get new hashes.

Command:

```text
git clone -q --no-hardlinks <branch repo> /var/tmp/dlm-replay
cd /var/tmp/dlm-replay
git checkout -q -b replay 29328b587ebcd80ad524d02ff3253600e35747ee
GIT_COMMITTER_NAME='faycalbaklouti' GIT_COMMITTER_EMAIL='133955468+faycalbaklouti@users.noreply.github.com' git am 0001-global-config-scope-U2F-policy-to-enabled-qubes.patch 0002-global-config-test-U2F-policy-scope-and-revocation.patch 2>&1 | tail -2
echo "branch C1 tree: $(git -C <branch repo> rev-parse HEAD~1^{tree})  C2 tree: $(git -C <branch repo> rev-parse HEAD^{tree})"
echo "replay C1 tree: $(git rev-parse HEAD~1^{tree})  C2 tree: $(git rev-parse HEAD^{tree})"
git log --format='%h %an <%ae>' 29328b587ebcd80ad524d02ff3253600e35747ee..HEAD
```

Output:

```text
Applying: global config: scope U2F policy to enabled qubes
Applying: global config: test U2F policy scope and revocation
branch C1 tree: 602f5bdcf2b9f80e0737cf77cbac16803e1863cb  C2 tree: 605fc5f4275c7a02052bc080f5329d85d0823227
replay C1 tree: 602f5bdcf2b9f80e0737cf77cbac16803e1863cb  C2 tree: 605fc5f4275c7a02052bc080f5329d85d0823227
cf43b0d faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
de9cb25 faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
```

## Tests

The tests ran in a Fedora 41 container with Python 3.13.9 and pytest 8.3.4. They used the real handler, the real Glade file and the real qrexec policy parser. They ran under `xvfb-run -a`, with bytecode writing off and the Python path pointing at the qubes-core-admin-client and qubes-core-qrexec trees. The five `test_usb_devices.py` folds all pipe through the same filter shown in the first fold.

<details><summary>Before the fix: base production with the final tests</summary>

Command:

```text
pytest qubes_config/tests/test_usb_devices.py -q -rf -p no:cacheprovider 2>&1 | grep -E "^FAILED|passed|failed" | sed -e "s#qubes_config/tests/test_usb_devices.py::##" -e "s# - .*##"
```

Output:

```text
FAILED test_u2f_save_disable
FAILED test_u2f_save_service
FAILED test_u2f_handler_save_complex
FAILED test_u2f_handler_save_complex_2
FAILED test_u2f_save_roundtrip_scoped_to_enabled_vms
FAILED test_u2f_register_some_not_inherited_by_new_vm
FAILED test_u2f_register_some_list_cleared_when_registration_disabled
FAILED test_u2f_unexpected_rule_reported[u2f.Register * fedora-35 sys-usb allow]
FAILED test_u2f_unexpected_rule_reported[u2f.Authenticate * fedora-35 sys-usb allow]
FAILED test_u2f_usb_qube_guess_ignores_register_argument_target
FAILED test_u2f_remove_vm_revokes_authenticate
FAILED test_u2f_save_without_access_to_registered_arguments
12 failed, 32 passed, 43 warnings in 6.06s
```

</details>

<details><summary>Before the fix: base with Commit 2 tests only</summary>

Command:

```text
pytest qubes_config/tests/test_usb_devices.py -q -rf -p no:cacheprovider 2>&1 | grep -E "^FAILED|passed|failed" | sed -e "s#qubes_config/tests/test_usb_devices.py::##" -e "s# - .*##"
```

Output:

```text
FAILED test_u2f_save_roundtrip_scoped_to_enabled_vms
FAILED test_u2f_register_some_not_inherited_by_new_vm
FAILED test_u2f_register_some_list_cleared_when_registration_disabled
FAILED test_u2f_unexpected_rule_reported[u2f.Register * fedora-35 sys-usb allow]
FAILED test_u2f_unexpected_rule_reported[u2f.Authenticate * fedora-35 sys-usb allow]
FAILED test_u2f_usb_qube_guess_ignores_register_argument_target
FAILED test_u2f_remove_vm_revokes_authenticate
FAILED test_u2f_save_without_access_to_registered_arguments
8 failed, 36 passed, 43 warnings in 5.98s
```

</details>

<details><summary>Commit 1 alone</summary>

Command:

```text
pytest qubes_config/tests/test_usb_devices.py -q -rf -p no:cacheprovider 2>&1 | grep -E "^FAILED|passed|failed" | sed -e "s#qubes_config/tests/test_usb_devices.py::##" -e "s# - .*##"
```

Output:

```text
29 passed, 28 warnings in 3.90s
```

</details>

<details><summary>After the fix: final tree, test_usb_devices.py</summary>

Command:

```text
pytest qubes_config/tests/test_usb_devices.py -q -rf -p no:cacheprovider 2>&1 | grep -E "^FAILED|passed|failed" | sed -e "s#qubes_config/tests/test_usb_devices.py::##" -e "s# - .*##"
```

Output:

```text
44 passed, 43 warnings in 5.23s
```

</details>

<details><summary>After the fix: final tree, whole suite</summary>

Command, with the full output saved and its exit status appended:

```text
./run-tests.sh -p no:cacheprovider > /var/tmp/full-suite.txt 2>&1; echo FULL_SUITE_EXIT=$? >> /var/tmp/full-suite.txt; tail -2 /var/tmp/full-suite.txt
```

Output:

```text
================ 463 passed, 1 skipped, 371 warnings in 55.14s =================
FULL_SUITE_EXIT=0
```

</details>

<details><summary>Fix reverted: final tests with base usb_devices.py</summary>

Command:

```text
pytest qubes_config/tests/test_usb_devices.py -q -rf -p no:cacheprovider 2>&1 | grep -E "^FAILED|passed|failed" | sed -e "s#qubes_config/tests/test_usb_devices.py::##" -e "s# - .*##"
```

Output:

```text
FAILED test_u2f_save_disable
FAILED test_u2f_save_service
FAILED test_u2f_handler_save_complex
FAILED test_u2f_handler_save_complex_2
FAILED test_u2f_save_roundtrip_scoped_to_enabled_vms
FAILED test_u2f_register_some_not_inherited_by_new_vm
FAILED test_u2f_register_some_list_cleared_when_registration_disabled
FAILED test_u2f_unexpected_rule_reported[u2f.Register * fedora-35 sys-usb allow]
FAILED test_u2f_unexpected_rule_reported[u2f.Authenticate * fedora-35 sys-usb allow]
FAILED test_u2f_usb_qube_guess_ignores_register_argument_target
FAILED test_u2f_remove_vm_revokes_authenticate
FAILED test_u2f_save_without_access_to_registered_arguments
12 failed, 32 passed, 43 warnings in 5.66s
```

</details>

<details><summary>Hash seed independence</summary>

Command, run once per seed:

```text
PYTHONHASHSEED=<seed> pytest qubes_config/tests/test_usb_devices.py -q -p no:cacheprovider 2>&1 | grep -E 'passed|failed'
```

Output, one line per seed:

```text
PYTHONHASHSEED=0: 44 passed, 43 warnings in 5.53s
PYTHONHASHSEED=1: 44 passed, 43 warnings in 5.43s
PYTHONHASHSEED=2: 44 passed, 43 warnings in 5.19s
PYTHONHASHSEED=3: 44 passed, 43 warnings in 5.11s
PYTHONHASHSEED=42: 44 passed, 43 warnings in 5.58s
PYTHONHASHSEED=1234: 44 passed, 43 warnings in 5.61s
```

</details>

## Linters and type check

Commands, run in the container against the final tree:

```text
black -l88 --diff --check --extend-exclude artifacts/ . 2>&1 | tail -2
python3 -m pylint --rcfile=.pylintrc qui qubes_config 2>&1 | grep -E "rated|: [CRWEF][0-9]+"; echo PYLINT_EXIT=${PIPESTATUS[0]}
mypy 2>&1 | tail -2
```

Output:

```text
All done! ✨ 🍰 ✨
122 files would be left unchanged.
Your code has been rated at 10.00/10
PYLINT_EXIT=0
Success: no issues found in 32 source files
```

Formatting, lint and type checks all exited 0 on the branch tree.

## What was not done

No live Qubes OS dom0 run was done for this record. All behavior was checked in the Fedora 41 container. The live Qubes Global Config GUI check and screenshot remain to be done before the PR leaves draft.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding discovery | Gemini 4 Carbon |
| Triage and verification | Gemini 4 Neon |
| Round-1 fix and tests | Claude Sonnet 5.6, Claude Sonnet 5.5 |
| Round-1 code review | Gemini 4 Neon |
| Round-2 code and tests | Claude Sonnet 5.6, Claude Sonnet 5.5 |
| Round-2 code review | Gemini 4 Neon |
| Issue, PR and proof text | Claude Sonnet 5.6 |
| Prose review | Gemini 4 Neon |

</details>

Written with AI assistance: tests, text and review by the models in the table, with no check by hand.
