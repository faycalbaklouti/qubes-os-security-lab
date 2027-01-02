# qvm-template: reinstall keeps the features that the old template requested

A compromised template keeps its boot modes through a qvm-template reinstall, upgrade or downgrade, so the new template and the qubes based on it start with them. The template can set `boot-mode.*` features in dom0 through `qubes.FeaturesRequest`, such as a root default user and a kernel option. Shown on Qubes OS 4.3.2: a qube based on the reinstalled template had root as its default user and `mitigations=off` on its kernel command line. With the fix, the same step removes the features that a template can request and keeps the rest.

## Live result on Qubes OS 4.3.2

Both live runs used `qubes-core-admin-client-4.3.35-1.fc41` in dom0.

The earlier run used the stock packages and a real request. A scratch template asked dom0 for five boot mode features itself. The post-install step started the template and left all five in place. A qube based on the template then reported `uid=0(root)` and had `mitigations=off qubes_qsb050_persist=1` on its kernel command line.

The second run set the features from dom0 in place of a request. It ran the post-install step with `--skip-start` on a scratch template with an empty root image. The installed `qvm_template_postprocess.py` was the stock file, then the fixed file, then the stock file again. The table shows what stayed.

| Features set before the step | Stock | With the fix |
|---|---|---|
| `boot-mode.*`, `os`, `gui` and `supported-rpc.*` | stay | removed |
| `apparmor` 1, `audio-model` ich6, `timezone` localtime | stay | removed |
| `apparmor` empty, `audio-model` ac97, `timezone` 3600 | stay | stay |
| `anon-timezone`, `service.custom-admin`, `vm-config.admin-opt` | stay | stay |

With the stock file put back, every feature stayed again. The log has the SHA-256 of the installed module in each state:

```text
74b1e2d5eb89768e8a5926ac9a88da28bf34adcb8d3abff311770da8c39981f8  stock, and stock again
bab12d516442a514bf397db4833677c2e2c3706c7028a719cf7384b37eef221c  with the fix
```

The stock hash is the SHA-256 of `qubesadmin/tools/qvm_template_postprocess.py` at the `v4.3.35` tag. The fixed hash is the same file with the source hunks of the first patch applied: applying them to that tag gives the same SHA-256. After the runs, `rpm -V` showed no content change in the installed package, and no scratch qube was left.

## Files

- [`0001-qvm-template-reset-requested-features-on-reinstall.patch`](0001-qvm-template-reset-requested-features-on-reinstall.patch): the fix. It adds 35 lines to the module and 10 to the man page. It also adds 6 lines to the existing tests, which now expect the call that lists the features.
- [`0002-tests-reinstall-resets-features-the-old-template-req.patch`](0002-tests-reinstall-resets-features-the-old-template-req.patch): three new tests, 99 lines added in one file.
- [`live-qubes-4.3.2-full.log`](live-qubes-4.3.2-full.log): the full log of the second run, unedited. Its SHA-256 is `db322a171e09b17ccfbb14195658bfac777c0b3079fc7d1acc57f808610ae280`. The excerpts of this run in the issue and the pull request are copied from it with the CRLF line endings removed.
- [`live-before-4.3.2.log`](live-before-4.3.2.log): the log of the earlier run on the stock packages. The excerpts of that run in the issue and the pull request are copied from it.
- [`code-review.md`](code-review.md): the independent code review of the final tree, verdict PASS.

## Commits

- `e25f8150ed96`: the base, `main`.
- `ee58948c46c9`: qvm-template: reset requested features on reinstall.
- `934723ede76c`: tests: reinstall resets features the old template requested.

The tree to ship is `25b3ae855dca`, the tree of the second commit. Both patches, applied with `git am` to a fresh checkout of the base, give these trees. The full object IDs:

```text
e25f8150ed9631953c43d79fd1939bcd8ce3d510  base, tree ededa56114dba30594aa56cba25cf0c890939c7d
ee58948c46c9fbe36c9fcff456f6a5deb116134f  fix, tree 4ee62a36cc1004892ff97a1c8dd9dc536948768b
934723ede76c033e7a04c768f9ed3a84584d8785  tests, tree 25b3ae855dcad1fc680bc0e8d8fd275be6fbbd0d
```

## Tests

| Run | Result |
|---|---|
| Live Qubes OS 4.3.2, second run: stock, fixed, stock again | features stay, then go (administrator values stay), then stay again |
| Live Qubes OS 4.3.2, earlier run on the stock packages | boot modes survive the post-install step, and a qube based on the template has root as its default user and `mitigations=off` |
| Changed test module on the final tree | 22 passed, against 19 on `main` |
| The test commit on `main` without the fix | `test_006`, `test_007` and `test_024` fail |
| Whole client suite, `main` and the final tree | 910 and 913 tests, the same two import errors of `integ.py` and `integ_selftest.py` in both, no other change |
| 18 deliberate breakages of the fix | 17 make a test fail. Dropping the `list()` snapshot does not, because the unit tests run with the client cache off |
| `pylint` on `qubesadmin`, `main` and the fix | 10.00/10 on both |
| Man page build with `make -C doc man` | builds without Sphinx warnings |
| Both patches on the base with `git am` | apply, and the trees above result |
| Fix commit on `release4.3`, backport check only | applies with line offsets, and its test module passes there (20 tests) after small changes to the new tests |

The test-commit-only run, the 18 breakages and `pylint` ran on an earlier tree that differs from the final one only in a paragraph of the man page. Both Python files are byte-identical in the two trees.

An independent reviewer from another model family read the final tree and passed it (`code-review.md`). It checked the three value checks against the dom0 handlers and confirmed that both Python files are byte-identical to the ones that an earlier review approved. It found nothing to remove. It did not run the full suite or a live install.

## Not tested

- No run used `qvm-template reinstall` itself with a package from a repository. Both live runs called `qvm-template-postprocess` directly. That is the step that a reinstall, upgrade or downgrade with `qvm-template` runs.
- The fixed run used `--skip-start`, an empty root image and a copy of the changed module in the installed package. A boot after the fixed reinstall was not run.
- Whonix and Kicksecure templates advertise their own boot modes. They were not exercised.
- GitLab CI was not run. The unit tests ran with Python 3.12.3 on an Ubuntu host.
- No unit test pins the `list()` snapshot of the feature names.
- The rest of the `release4.3` suite was not run, and nothing was committed there.

## Left out on purpose

- Properties that the Windows handler sets for a Windows template, such as `maxmem` and `qrexec_timeout`. A value set by an administrator looks like one set by the template, so the client can't tell them apart. The proper fix is on the dom0 side.
- The `whonix-updatevm` tag and `gui-events-max-delay`, which dom0 writes for Whonix qubes.
- State that dom0 derived onto qubes while the template was compromised. A template reinstall does not revisit those qubes.
- Listed features without a value check, like `gui` and `qrexec`, go even when an administrator set them. The man page says so.

## Reproduce the unit tests

Run these as a normal user, because `test_010_import_appmenus` fails as root on `main` too. The tests need no Qubes OS system. The live steps are in the issue under Steps to reproduce. Running these commands against a local clone gave the expected results below.

```sh
git clone https://github.com/QubesOS/qubes-core-admin-client
cd qubes-core-admin-client
git checkout e25f8150ed9631953c43d79fd1939bcd8ce3d510
git apply 0002-tests-reinstall-resets-features-the-old-template-req.patch
PYTHONPATH=test-packages python3 -m unittest qubesadmin.tests.tools.qvm_template_postprocess
# expected: FAILED (failures=1, errors=2), the three new tests
git checkout -- .
git apply 0001-qvm-template-reset-requested-features-on-reinstall.patch
git apply 0002-tests-reinstall-resets-features-the-old-template-req.patch
PYTHONPATH=test-packages python3 -m unittest qubesadmin.tests.tools.qvm_template_postprocess
# expected: Ran 22 tests ... OK
```

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding | Gemini 4 Neon |
| Verification of the finding | Gemini 4 Carbon |
| Fix, tests, commit messages and fix report, three rounds | Claude Sonnet 5.5 (each session fell back from Sonnet 5.6 before its first edit) |
| Code and final-tree review, three rounds, PASS in the third | GPT 6.3 Astra |
| Live runs on Qubes OS 4.3.2 | Scripted shell runs. The records kept for this page do not name the model that started them. |
| Issue, pull request and this page | Claude Sonnet 5.5 (the session fell back from Sonnet 5.6 before it wrote any of this text) |

</details>

Written with AI assistance: the AI found the bug, wrote the fix and the tests, ran the live tests and wrote this page, with no manual check.
