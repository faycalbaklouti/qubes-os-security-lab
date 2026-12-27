# Reject template repository names not enabled in dom0

Template downloads trust the repository name the UpdateVM returns from the template search query. When the UpdateVM reports a disabled repository that has a GPG key path in `/etc/qubes/repo-templates/*.repo`, dom0 imports that key into the `rpmkeys` trust set used to verify the downloaded template RPM. An untrusted UpdateVM could therefore make dom0 trust a key for a repository the user had disabled, such as `qubes-templates-community` (`enabled = 0` by default).

This folder holds the patches, logs, and review for `QubesOS/qubes-core-admin-client`.

| Item | Value |
|---|---|
| Repository | `QubesOS/qubes-core-admin-client` |
| Base commit | `e25f8150ed9631953c43d79fd1939bcd8ce3d510` |
| Fix commit | `4c058885bdf38e80785afde449e67d39b88e1cc2` |
| Test commit | `27df8d61457967d163a11593878411ae3e09bd84` |
| `HEAD^{tree}` | `94e795333ef1bdd17dcf0ed622d63473d6b3ffb4` |
| OpenPGP signing key | `C639016166787AC6` |

## What changes

- The repoquery helper computes the enabled repository set for dom0 from the repo files and the `--repoid`, `--enablerepo` and `--disablerepo` flags, then raises `ConnectionError` for any reported repository outside it.
- `get_enabled_repos()` splits option values on commas and whitespace like DNF4 and DNF5, subtracts excluded patterns even when a repo selector is given, and returns an empty set for an empty `repo_files` list.
- The shared config reader reads repo files in UTF-8 without interpolation for both the enabled-set and key lookups. The key lookup also expands `${releasever}`.

## Live test on Qubes OS 4.3.2 dom0

Packages: `qubes-core-admin-client-4.3.35-1`, `python3-qubesadmin-4.3.35-1`, `qubes-repo-templates-4.3.2-1`. Memory deduplication was off. Commit `4c058885bdf3` was overlaid directly in dom0, without an RPM rebuild, and `main` was not run live in dom0.

| Step | Result |
|---|---|
| Before, disabled repo returned with `--disablerepo` and `--repoid` | listed (`rc=0`) |
| Before, `rpmkeys` arguments during `qvm-template download` | imported the disabled repo key |
| After, same command | rejected as not enabled (`rc=1`) |
| After, default stock config, unknown repo | rejected as not enabled (`rc=1`) |
| After, enabled `qubes-templates-itl` repo | listed (`rc=0`) |
| After, explicit `--enablerepo=qubes-templates-community` | listed (`rc=0`) |

The unmodified-package run used a throwaway UpdateVM that returned `qubes-templates-community` despite `--disablerepo=qubes-templates-community --repoid=qubes-templates-itl`. Dom0 sent those flags to the UpdateVM and still passed `/etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community` to `rpmkeys --import`. In a separate run with a throwaway repo file (`--repo-files=/tmp/ta-test.repo`) that defines a disabled repo and its throwaway key, `qvm-template download` returned 0 for a dummy RPM signed only by that throwaway key. `qvm-template install` uses the same download and verification path, and this 1913-byte dummy RPM has no template to install.

Logs: [live-qubes-4.3.2.log](live-qubes-4.3.2.log) and [live-rpmkeys-import.log](live-rpmkeys-import.log).

<details><summary>Live Qubes OS 4.3.2 decisive lines</summary>

```text
=== STEP 2: BEFORE (unmodified python3-qubesadmin-4.3.35-1) ===
--- 2a: UpdateVM returns disabled qubes-templates-community despite --disablerepo & --repoid ---
Available Templates
ta-demo-tpl  0:4.3.0-202612270000  qubes-templates-community
BEFORE_DISABLED_LIST_RC=0
=== STEP 4: AFTER (patched with 4c058885bdf3) ===
--- 4a: UpdateVM returns disabled qubes-templates-community with --disablerepo & --repoid ---
ERROR: qrexec call 'qubes.TemplateSearch' failed: repository 'qubes-templates-community' is not enabled.
AFTER_DISABLED_REPOID_RC=1
--- 4b: UpdateVM returns disabled qubes-templates-community under default stock repo config ---
ERROR: qrexec call 'qubes.TemplateSearch' failed: repository 'qubes-templates-community' is not enabled.
AFTER_DISABLED_DEFAULT_RC=1
--- 4c: UpdateVM returns unknown repo name ---
ERROR: qrexec call 'qubes.TemplateSearch' failed: repository 'ta-unknown-repo' is not enabled.
AFTER_UNKNOWN_REPO_RC=1
=== STEP 5: NORMAL-USE REGRESSION CHECKS (patched with 4c058885bdf3) ===
--- 5a: UpdateVM returns enabled qubes-templates-itl ---
Available Templates
ta-demo-tpl  0:4.3.0-202612270000  qubes-templates-itl
AFTER_NORM_ITL_RC=0
--- 5b: User explicitly passes --enablerepo=qubes-templates-community ---
Available Templates
ta-demo-tpl  0:4.3.0-202612270000  qubes-templates-community
AFTER_NORM_ENABLEREPO_RC=0
FINAL_DOM0_RC=0
```

</details>

<details><summary>Disabled repository key import before the fix</summary>

```text
--- Stock /etc/qubes/repo-templates/qubes-templates.repo [qubes-templates-community] section ---
[qubes-templates-community]
enabled = 0
gpgkey = file:///etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-$releasever-templates-community
--- Case A (STOCK /etc/qubes/repo-templates/qubes-templates.repo): ta-updvm returns reponame=qubes-templates-community despite --disablerepo=qubes-templates-community --repoid=qubes-templates-itl ---
CASE_A_RPMKEYS_TRACE:
[TRACE rpmkeys argv] --dbpath=/tmp/tmpakxwsuqh --import /etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community
CASE_A_DOM0_SENT_TO_UPDVM:
--disablerepo=qubes-templates-community
--repoid=qubes-templates-itl
--- Case C (END-TO-END EXIT 0 ACCEPTANCE via --repo-files=/tmp/ta-test.repo): ta-updvm returns disabled ta-disabled-repo and serves RPM signed ONLY by disabled repo key ---
CASE_C_RC=0
CASE_C_RPMKEYS_TRACE:
[TRACE rpmkeys argv] --dbpath=/tmp/tmp98_hspe3 --define=_pkgverify_level all --define=_pkgverify_flags 0x0 --checksig -
```

</details>

## Unit and lint checks

Run on the build host with `PYTHONPATH=test-packages`.

| Suite | Result |
|---|---|
| `qubesadmin.tests.tools.qvm_template` on HEAD | 138 tests, `OK (skipped=2)` |
| Same suite on Commit 1 alone | 126 tests, `OK (skipped=2)` |
| Base code with Commit 2 tests | 9 failures, 3 errors |
| `pylint` on both touched files | `10.00/10` |

Logs: [tests.log](tests.log) and [pylint.log](pylint.log).

<details><summary>Unit test decisive lines</summary>

```text
=== ARM 1: HEAD (27df8d614579) ===
Ran 138 tests in 0.137s
OK (skipped=2)
=== ARM 2: Commit 1 alone (4c058885bdf3) ===
Ran 126 tests in 0.102s
OK (skipped=2)
=== ARM 3: base code with Commit 2 tests ===
Ran 138 tests in 0.127s
FAILED (failures=9, errors=3, skipped=2)
=== PYLINT: both touched files (HEAD) ===
cmd: PYTHONPATH=test-packages:. python3 -m pylint --extension-pkg-whitelist=rpm,lxml --enable=useless-suppression qubesadmin/tools/qvm_template.py qubesadmin/tests/tools/qvm_template.py
qubesadmin/tools/qvm_template.py:319:0: I0021: Useless suppression of 'inherit-non-class' (useless-suppression)
qubesadmin/tools/qvm_template.py:499:0: I0021: Useless suppression of 'consider-using-with' (useless-suppression)
qubesadmin/tests/tools/qvm_template.py:1253:0: I0021: Useless suppression of 'unused-variable' (useless-suppression)
Your code has been rated at 10.00/10
```

</details>

## Code review

An independent cross-family review of tree `94e795333ef1bdd17dcf0ed622d63473d6b3ffb4` verified that applying both patches onto the base commit reproduces the same trees. It checked the option pattern handling, the empty `repo_files` case, repo file parsing, and all four round-1 blockers. Verdict: `SHIP`. See [code-review-r2.md](code-review-r2.md).

## Patches

- [0001-qvm-template-reject-reponames-not-enabled-in-dom0.patch](0001-qvm-template-reject-reponames-not-enabled-in-dom0.patch): fix commit
- [0002-tests-cover-qvm-template-rejected-reponames.patch](0002-tests-cover-qvm-template-rejected-reponames.patch): test commit

## Files

| File | Contents |
|---|---|
| [live-qubes-4.3.2.log](live-qubes-4.3.2.log) | Live dom0 run, before and after |
| [live-rpmkeys-import.log](live-rpmkeys-import.log) | Live run showing the disabled key import |
| [tests.log](tests.log) | Unit test and pylint runs: HEAD, Commit 1, base with new tests |
| [pylint.log](pylint.log) | Full `pylint` output on both touched files |
| [code-review-r2.md](code-review-r2.md) | Independent code review |
| [pr-title.txt](pr-title.txt) | PR title |
| [pr-body.md](pr-body.md) | PR description |
| [issue-title.txt](issue-title.txt) | Issue title |
| [issue-body.md](issue-body.md) | Issue description |
| [style-check-pr.log](style-check-pr.log) | `style-check` output for the PR body |
| [style-check-issue.log](style-check-issue.log) | `style-check` output for the issue |
| [style-check-proof.log](style-check-proof.log) | `style-check` output for this README |
| [render-md.log](render-md.log) | `render_md.py --check` output for this README |
| [render-md-review.log](render-md-review.log) | `render_md.py --check` output for the code review |

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Code and tests | Claude Sonnet 5.6 |
| PR, issue, and proof text | Claude Sonnet 5.6 |
| Independent review | Gemini 4 Neon |

</details>

Written with AI assistance: code, tests, and text written by Claude Sonnet 5.6 and reviewed by Gemini 4 Neon, without manual checks by hand.
