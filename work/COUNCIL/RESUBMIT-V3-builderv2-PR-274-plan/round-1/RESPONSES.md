# Responses to council round 1 (plan), RESUBMIT-V3-builderv2-PR-274-plan

Critic: GPT 6.3 Astra (3 blocking, 10 non-blocking). Author: Claude Opus 5.5.

`git diff --shortstat 12fc331` is the same before and after this round: `2 files changed, 58 insertions(+), 11 deletions(-)` (final tree `e3435757`). No code changed in answer to this round.

## Blocking

1. **Read-only top-level directories now fail on their first copy-out.** Rejected, outcome (d): only a hypothetical caller reaches it. Evidence:
   - No plugin copies out such a directory. Every directory a plugin copies out is created inside the disposable by the builder's own scripts or tools, with the default mode:
     - `fetch` copies `source_dir`, a git clone;
     - `chroot_rpm` and `installer` copy `cache/mock/<nva>` and its `dnf_cache`, made by mock;
     - `chroot_deb` copies `cache/aptcache`, made by `mkdir -p`;
     - `installer` copies `installer/work` and `installer/yum/installer/rpm`;
     - `template` copies `build/appmenus`;
     - `build_windows` copies output whose sender sends every directory with mode 0755.
     Everything else they copy out is a file, and renaming a file needs only write access to the two parent directories. (Read at `12fc331`: `git grep -n "copy_out = \[" -- qubesbuilder/plugins`, each list read in full.)
   - On `main` such a directory already can't be built twice. The second copy-out's `shutil.rmtree()` of the older copy raises `PermissionError`, which escapes `copy_out()` and leaves the disposable running. This was recorded live: case "directory sent with mode 0555, twice" in `regress-stock.log`. With the change, the first copy-out of it fails with `ExecutorError` and the disposable is removed (`regress-with-change.log`).
   - Keeping the first copy working would need a chmod-and-restore step around the rename, written for no caller (C3.2). The behaviour goes into FACTS.md as a limit, in the testing fold.
2. **Old base, and proof from earlier trees.** Accepted in part.
   - Accepted: each commit was checked on its own, as `.gitlab-ci.yml` runs the checks, on `12fc331` and each of the three commits. Lint ran in `fedora:40` (black 26.12.0 at `-l80`, mypy 1.15.0, ShellCheck 0.10.0). CI's `pytest` targets ran through `./run-tests.sh` in `qubesos-ci:latest` as `gitlab-runner`. The lint findings are identical on all four trees. pytest: `12fc331` has 11 failures from the environment (no Docker, no `qvm-*` tools). Each commit adds only its new Qubes tests to those environment failures, and everything else passes. Logs are in the lane's `ci/`. The final tree `e3435757` is recorded for the shape round.
   - Rejected: rebasing and repeating the live runs.
     - Since `12fc331`, upstream changed only 2 lines of `example-configs/qubes-os-main.yml`: `git diff --stat 12fc331 da52b9d -- . ':(exclude)example-configs'` is empty. So every file the change touches or its tests run is byte-identical on current upstream. Rebasing would change no tested file, and the PR is mergeable.
     - The final tree `e3435757` is the tree on which CI's pytest targets ran live: 201 passed. "`main` plus the tests" gave 200 passed and 1 failed, the extra-entry test.
     - The fetch scenario and the regression cases ran on `c6ac5c3d`, whose `qubes.py` is the same blob `cc7c4fd3`.
     - Each intermediate commit's Qubes results follow from those runs, and each test starts its own disposable. Commit 1 is `main`'s code plus the unwritable-destination test, which passed in "`main` plus the tests". Commit 2 is the fix plus that test, which passed "with the change".
     - The lane brief says a commit split alone needs no new end-to-end run.
3. **The unwritable-destination test doesn't check cleanup, and root bypasses the permission.** Rejected. Evidence:
   - The test checks `copy_out()`'s side of the contract: this filesystem error comes back as an `ExecutorError`. What happens after an `ExecutorError` is `LinuxQubesExecutor.run()`'s generic `except (subprocess.CalledProcessError, ExecutorError)` branch, which calls `cleanup()`. `test_qubes_clean_on_error` already tests that branch. Copying its 8-line cleanup check into the new test would repeat that test (C3.7).
   - The mutation arm shows the test catches the regression it exists for: with the `except OSError` branch removed it fails with `PermissionError` (live, `unit-arms.log`).
   - The runner is unprivileged. CI's `.pytest` jobs install with `sudo dnf install` and clean `~/pytest-of-user/` with `sudo rm` (`.gitlab-ci.yml`, `.pytest` `before_script`). The live arms ran as the builder qube's `user`. As root, the copy-out would succeed, so the test would fail rather than pass. It can't hide a regression.

## Non-blocking

- Owner and scope (B over A and D): accepted. This is the design already.
- Exact-name check and replacement order: accepted. FACTS.md states, in the fold, that a source symlink with another basename now fails, and keeps it apart from the read-only-directory limit.
- Error translation: accepted for FACTS.md's "why this design":
  - the `try` also covers starting `qrexec-client-vm`, so an `OSError` there now cleans up the disposable too (on `main` it escaped raw);
  - the call sits inside the `with` block because the staging directory must exist while the unpacker writes and go away afterwards;
  - checking `dst` after unpacking would be too late, because extra entries would already be in the shared directory.
- Tests and commit order: B2 accepted. Both new tests build `LinuxQubesExecutor` directly, as `test_qubes_clean_on_error` and `test_qubes_on_error_noclean` do: the `executor` fixture is parametrized over three backends, and these tests are Qubes-only. That explains the repeated construction under C3.7.
- Title and security scope: accepted. The grounds say what was shown (another component's source changed after its verified fetch) and claim no general bypass of signature verification.
- The four wording points on the plan: accepted. They are applied in FACTS.md, since PLAN.md is internal.
- PR presentation: accepted. FACTS.md places verification, the Windows limit and the proof link in the bold Testing and verification fold above plain trace folds, and the body ends with the disclosure. The proof page lists the model for each step.

## Choice

B2, unchanged code, three commits.
