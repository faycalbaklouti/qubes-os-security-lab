# qrexec: validate the user name given by policy

An attacker can run any shell command as root in another qube if they control a qube that may replace one delegated policy include file, although that file covers only one service. The rule needs only `user=root:sh;#`. On Qubes OS 4.3.2 the run below showed a root shell with the stock packages and a refused call with the fix. This folder holds the patches, the full log of that run and the review behind the pull request for `QubesOS/qubes-core-qrexec` and its issue in `QubesOS/qubes-issues`.

| Phase | Files in dom0 | Result |
|---|---|---|
| 1 | Stock 4.3.15 | `RCE_AS_root_UID_0`, exit code 0 |
| 2 | Patched daemon, stock parser | `Request refused`, exit code 126 |
| 3 | Patched daemon and parser | `user=root:sh;#`, `user=../../evil` and `user=` rejected, call refused, normal calls still work |
| 4 | Stock files restored | `RCE_AS_root_UID_0`, exit code 0 |

## Commits

The fix and its tests are two commits on top of `main`. The review covers the tree of the second commit. The commits are unsigned here. A signed commit has another hash but the same tree.

| | Commit | Tree |
|---|---|---|
| Base (`main`) | `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` | `91aeb9e1215c33073f19b513241135b1c946d93f` |
| Fix | `293afcd4e0f944cec205c6e5c58d28961e9938f0` | `b8c2a363282e25857d6489db644a646c3ffdf057` |
| Tests | `9bc1c3d004067287397446ea66735054cef5f0ab` | `821133a61a98b3134440465fa112ccc182b5cd78` |

## Files

- [0001-Validate-the-user-name-given-by-policy.patch](0001-Validate-the-user-name-given-by-policy.patch) is the fix. It changes the policy parser, the daemon and two documentation files.
- [0002-tests-cover-invalid-user-names-in-policy.patch](0002-tests-cover-invalid-user-names-in-policy.patch) adds the tests for the parser, the admin API and the daemon.
- [live-qubes-4.3.2-full.log](live-qubes-4.3.2-full.log) is the raw log of the live run, with color codes.
- [code-review.md](code-review.md) is the written result of the review of the final tree.

To check the log and print it without color codes:

```
sha256sum live-qubes-4.3.2-full.log
sed 's/\x1b\[[0-9;]*m//g' live-qubes-4.3.2-full.log
```

The checksum is `4404b38e24aa062c417a6f2896d062675c7b641a575f5c7d8f169710b6619c41`.

## Live run on Qubes OS 4.3.2

The log records Qubes OS 4.3.2 (R4.3) and version 4.3.15-1.fc41 of three qrexec packages, listed in the first quote below. The test qubes used the `fedora-44-xfce` template. Each phase runs three checks. Check 1 calls a service whose policy rule has `user=root:sh;#`. Check 2 runs the policy parser on five rule variants. Check 3 is the normal-use check, with a valid `user=user` and with no `user=`.

Phase 2 replaces only `/usr/sbin/qrexec-daemon`. Phase 3 also replaces the policy parser and restarts the policy daemon. Phase 4 restores both stock files. Their checksums match the ones recorded at the top of the log. The cleanup at the end of the log prints `RPM_V_CONTENT_CLEAN` and reports that no test qube remained.

<details><summary>Decisive lines of the live run</summary>

Each quote has the color codes of the log removed, and the log lines of each quote are named above it.

Environment (log lines 1 to 8):

```
=== ENVIRONMENT ===
Qubes release 4.3.2 (R4.3)
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64
a6f5ca9908311597aa83e09c650f577d53133439b52199078ad65279eb9174b4  /usr/sbin/qrexec-daemon
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
TEMPLATE=fedora-44-xfce
```

Phase 1, stock packages (log lines 9 to 18):

```
=== PHASE: BEFORE_STOCK_4.3.15 ===
[1] Policy with user=root:sh;# (colon injection -> arbitrary root shell in target):
RCE_AS_root_UID_0
RC=0
[2] Policy parser direct check on user=root:sh;#, user=../../evil, user=, user=user, omitted:
PARSED_OK: 'user=root:sh;#' user= 'root:sh;#'
PARSED_OK: 'user=../../evil' user= '../../evil'
PARSED_OK: 'user=' user= ''
PARSED_OK: 'user=user' user= 'user'
PARSED_OK: 'allow' user= None
```

Phase 2, patched daemon with the stock parser (log lines 25 to 28):

```
2f74bb528b70d64b711015c38c5bddb095c5d121d2128e0013978a11fed1729e  /usr/sbin/qrexec-daemon
[D1] Patched qrexec-daemon rejecting colon-injected user= from stock policy daemon:
Request refused
RC=126
```

Phase 3, patched daemon and parser (log lines 36 to 45):

```
=== PHASE: AFTER_BOTH_PATCHED_4.3.15 ===
[1] Policy with user=root:sh;# (colon injection -> arbitrary root shell in target):
RC=126
Request refused
[2] Policy parser direct check on user=root:sh;#, user=../../evil, user=, user=user, omitted:
REJECTED : 'user=root:sh;#' test:1: user 'root:sh;#' contains invalid characters: ('#', ':', ';')
REJECTED : 'user=../../evil' test:1: user '../../evil' contains invalid characters: ('/',)
REJECTED : 'user=' test:1: user= must not be empty
PARSED_OK: 'user=user' user= 'user'
PARSED_OK: 'allow' user= None
```

Normal use in phase 3 (log lines 46 to 50):

```
[3] Normal regression: valid user=user and omitted user (default):
SAFE_SERVICE:user
NORM_USER_RC=0
SAFE_SERVICE:user
NORM_DEFAULT_RC=0
```

Phase 4, stock files restored (log lines 51 to 57):

```
=== REVERSAL: RESTORING STOCK parser.py AND qrexec-daemon ===
a6f5ca9908311597aa83e09c650f577d53133439b52199078ad65279eb9174b4  /usr/sbin/qrexec-daemon
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
=== PHASE: REVERSAL_STOCK_4.3.15 ===
[1] Policy with user=root:sh;# (colon injection -> arbitrary root shell in target):
RCE_AS_root_UID_0
RC=0
```

</details>

## Tests and builds

<details><summary>Unit tests, sanitizer builds and fuzz build</summary>

The five new tests on the unfixed source. Three fail and two pass, because two of them check that valid names still work:

```
qrexec/tests/policy/admin.py::test_api_include_replace_validate_user FAILED [ 20%]
qrexec/tests/policy/parser.py::TC_10_Rule::test_025_line_user PASSED     [ 40%]
qrexec/tests/policy/parser.py::TC_10_Rule::test_031_line_invalid_user FAILED [ 60%]
qrexec/tests/socket/daemon.py::TestDaemon::test_policy_response_invalid_user FAILED [ 80%]
qrexec/tests/socket/daemon.py::TestDaemon::test_policy_response_user PASSED [100%]
E       Failed: DID NOT RAISE <class 'qrexec.policy.admin.PolicyAdminSyntaxException'>
================= 3 failed, 2 passed, 169 deselected in 0.32s ==================
```

The same tests with the fix:

```
qrexec/tests/policy/admin.py::test_api_include_replace_validate_user PASSED [ 20%]
qrexec/tests/policy/parser.py::TC_10_Rule::test_025_line_user PASSED     [ 40%]
qrexec/tests/policy/parser.py::TC_10_Rule::test_031_line_invalid_user PASSED [ 60%]
qrexec/tests/socket/daemon.py::TestDaemon::test_policy_response_invalid_user PASSED [ 80%]
qrexec/tests/socket/daemon.py::TestDaemon::test_policy_response_user PASSED [100%]
====================== 5 passed, 169 deselected in 0.34s =======================
```

The full suite on the unfixed source, then with the fix and the tests:

```
================== 5 failed, 407 passed, 4 warnings in 42.68s ==================
================== 5 failed, 412 passed, 4 warnings in 42.71s ==================
```

The full suite under clang with ASan and UBSan, on the unfixed source, then with the fix and the tests. Neither run had a sanitizer report:

```
================== 5 failed, 407 passed, 4 warnings in 45.47s ==================
================== 5 failed, 412 passed, 4 warnings in 45.12s ==================
```

The fuzz build, `make -C fuzz test`:

```
Done 100000 runs in 0 second(s)
Done 100000 runs in 0 second(s)
Done 100000 runs in 1 second(s)
make test rc=0
```

</details>

The tests ran on the exact commits on an Ubuntu host, as an unprivileged user. Five agent socket tests fail before and after the change, because that host's `/bin/sh` (dash) does not accept `read` without a variable.

## Review

A model from another family than the author reviewed the code in each round. Round 1 gave five findings. Four were fixed, and one was kept on purpose and documented. A separate review of the round-1 commits then asked for a change, because both validators still accepted an explicit empty `user=`. Round 2 makes that change. The round-2 review of the final tree passes, and a second, separate review of the same tree passes too. Its result is `code-review.md`.

The separate review of the final tree ran seven focused Python tests and eleven C parser cases. It compared the archived full-suite runs, which passed 407, 407 and 412 tests and failed the same five agent tests each time. It did not rerun the full suite and did not test on Qubes OS.

## Limits

- The log does not record the policy file layout or how the rule was written. The unit test `test_api_include_replace_validate_user` covers writing such a rule into a delegated policy include file with `policy.include.Replace`.
- The log records no commands and no source tree for the patched files. The parser messages in phase 3 are the ones that patch 1 adds, including `user= must not be empty`.
- The `user=../../evil` case is rejected by the parser in the live run. The daemon tests also refuse a name with `/`.
- The full test suite did not run on Qubes OS.
- The tests are not ported to `release4.3`. Patch 1 applies there with offsets, and patch 2 does not.
- A policy with a name outside `[A-Za-z0-9_.-]`, or with an empty `user=`, stops loading with the fix. The pull request says so.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Fix, tests and commit messages, both rounds | Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Review inside each fix round | GPT-6.3 Astra (`gpt-6.3-astra`, reasoning max) |
| Separate review of the round-1 commits, which asked for a change | GPT-6.3 Astra (`gpt-6.3-astra`) |
| Separate review of the final tree, which passes | GPT-6.3 Astra (`gpt-6.3-astra`) |
| Issue, pull request text and this page | Claude Sonnet 5.5 (`claude-sonnet-5-5`) |

Claude Sonnet 5.6 (`claude-sonnet-5-6`) was the first choice for the writing steps. In both fix rounds it returned `503` errors before it produced any output, so it wrote none of the code. It failed again during the writing of the three texts, so Claude Sonnet 5.5 wrote all three.

The live run is the log in this folder. The log does not name who started it.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the fix, the tests and this page, and GPT-6.3 Astra reviewed the fix and the tests.
