# Responses to council round 1 (plan), RESUBMIT-V3-builderv2-PR-272-plan

Critic: GPT 6.3 Astra (1 blocking, 8 non-blocking points). Author: Claude Opus 5.5 (lane RESUBMIT-V3-builderv2, 16 Dec 2026).

`git diff --shortstat 12fc331` is the same before and after this round: `2 files changed, 47 insertions(+), 1 deletion(-)` (final tree `02489d356a5b8b83d60e70a7b597a241e9e5987c`). No code changed in answer to this round.

## Blocking

1. **The old proof is treated as sufficient: reproduce on current upstream, test the fix-only commit, confirm the final tree is the tested one.** Accepted, and done as checks. No code change.
   - Current upstream: upstream `main` is `da52b9d` (`git ls-remote`, 16 Dec 02:38 UTC). `git diff --stat 12fc331 da52b9d` is `example-configs/qubes-os-main.yml | 2 ++` and nothing else. The script is the same file on both (sha256 `7cc54462c784a4a3`). The new test, applied on `da52b9d`, fails there: `1 failed`, `test_update_rpmbuildinfo_rejects_file_outside_directory` (lane log `ci/test_scripts-272-upstream.log`). So the failure reproduces on current upstream, and the branch stays on `12fc331`, where the PR is mergeable.
   - Fix-only commit `2230c94` (tree `8b79ced5`), run as CI runs it: `./run-tests.sh tests/test_scripts.py` gives 20 passed; CI's `pytest` job targets give 11 failed and 182 passed, the same 11 executor tests that fail on `12fc331` in this container (they need Docker or a Qubes disposable); lint output is identical to `12fc331` (logs `ci/test_scripts-272-1.log`, `ci/pytest-272-1.log`, `ci/lint-272-1.log`).
   - Final commit `372000e` (tree `02489d35`): `tests/test_scripts.py` 21 passed; CI targets 11 failed (the same 11) and 183 passed; lint identical. With the script reverted the new test fails (`ci/test_scripts-272-revert.log`).
   - Same tree as tested: the end-to-end proof's `logs/phase2-sign.log` records the revision's script sha256 `f7a42deecddd20e4` and test sha256 `5410c42c4910ae69`. The final tree has exactly these two files (computed with `git show rv3/272:<path> | sha256sum`), and the fix-only commit has the same script. The end-to-end cases run only the script, so they cover both commits.

## Non-blocking

- Validation in `update-rpmbuildinfo`, one extraction, a separate check loop before the gpg pipe, the empty-section guard: accepted, this is the design.
- Compatibility boundary: accepted. FACTS.md says that `.`, empty names, dotfiles and listed-but-missing packages behave as on `main`, and that symlinks are left to copy-out. The proof README says it under "Not covered".
- The diagnostic prints an untrusted name: checked. The sign plugin runs the script with `self.executor.run(cmd)`; `LocalExecutor.run()` calls `self.execute()`, which streams stdout and stderr through `Executor._read_stream()`, and that calls `sanitize_line()` on every line (`qubesbuilder/executors/__init__.py:118-147`). The name stays in the message.
- The test exercises the real script and a real signature: accepted, as is. The fix commit comes first, then the `tests:` commit. The judge signs both.
- "`main` signs it with rc=0" is ambiguous: accepted. FACTS.md says "On `main`, signing succeeds and includes two of the six listed packages; the missing one isn't signed."
- The `../../home/user/secret` sentence: accepted. FACTS.md says "the signing script can sign the digest and size of a readable host file outside the build directory", and the verification part says the harness added the extra lines to a real buildinfo; no build in a compromised disposable was run.
- Title and tag: accepted. `sign_rpm: validate filenames in update-rpmbuildinfo [bug:low]` stays (kind sweep of 14 Dec with its cross-family check; qubes-issues#11390 is `P: minor`, no `security` label). `Fixes QubesOS/qubes-issues#11390` is the last line of the fix commit and of the PR text.
- The CI outcome: accepted. FACTS.md gives the numbers per commit (above) and says the failures are the same tests on `12fc331`. The verification goes in the bold Testing and verification fold, the decisive lines in plain folds below it.

## Choice

B, unchanged code, two commits: the fix, then its test.
