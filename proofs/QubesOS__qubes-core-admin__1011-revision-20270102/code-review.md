VERDICT: PASS

QubesOS/qubes-core-admin#1011, round 3. Shape: ship. No findings.
The revised test checks the important parts of the error without requiring
the whole sentence, as @ben-grande requested.

| Revision | Commit | Tree |
|---|---|---|
| HEAD | `cfca373095f2f5ee5448e92178fe376b33bcc445` | `0fee486ee3896ac057e25c2b6fb84a47023dfe6f` |
| HEAD~1 | `923082c07ede59f9fa87cccbedf19531433a6d89` | `5fa9f2d83ea040f9c469f00f7015c2cd1a35e9ad` |

The first commit is unchanged. Its OpenPGP `gpgsig` header is present;
I did not verify the signature cryptographically. HEAD is unsigned, pending
signing. The worktree is clean and `git diff --check` passes.

## Code and shape

`git diff 923082c07ede..HEAD` adds only the 32-line test in
`qubes/tests/vm/mix/net.py`. Compared with the previous fork tip
`50b3bd5b39f3cb8ac11905f71155e312e548de29`, only the exception assertions
in `test_190_start_with_ip_in_use` changed (lines 418-426, +4/-6).

Both address families still require `QubesVMError`. Three `assertIn` checks
look for `IP address already in use`, the NetVM name (`str(vm.netvm)`),
and `qvm-ls --prefs {!s}={!s}` formatted with the current `ip` or `ip6`
property and its address. `assertNotIn(other.name, str(error.exception))`
still excludes the other qube's name. The surrounding wording, punctuation
and order can change.

The test reuses `get_vm` and `setup_netvms`, follows the file's `.format()`
style and fits in 80 columns. `on_domain_pre_start` in
`qubes/vm/mix/net.py:765-789` remains the sole owner of the conflict check.
The revision adds no helper, duplicates no detection logic and leaves the
other cases unchanged. Nothing to remove.

## Verification

I inspected `FIX_REPORT.md`, `verify-logs/verify.sh` and the saved logs.
I did not rerun pytest, the mutations, Black, pylint or mypy.

| Check | Result |
|---|---|
| pytest, `net.py` and `qubesvm.py`, HEAD | 118 passed, 8 skipped |
| Same modules, base and first commit | 117 passed, 8 skipped on each |
| New test on unfixed `origin/main` (`8e45f31d198d5e70a991e77ab38395ea60424ada`) | Failed at line 418: `QubesVMError not raised` |
| New test alone on HEAD | Passed |
| Mutated conflict phrase, NetVM name or command | Each failed at the corresponding assertion. The unmodified control passed. |
| Black `-l80` | Test file unchanged |
| pylint | 10.00/10 for both network modules |
| mypy `--exclude tests/` | Exit 1 on both base and HEAD. The logs are byte-identical: four pre-existing errors in four untouched files. |

The pytest runs share an event loop deprecation warning.

I reran `style-check --kind shape` against local `origin/main` and
`style-check --kind commit-msg` for both commits. The shape check and HEAD
message each had 0 failures and 0 warnings. The parent message had 0 failures
and one warning: the checker mistook the literal `--prefs` option for punctuation.

No repository changes or external posts.
