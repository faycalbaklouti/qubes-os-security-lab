# Round 3 (patch) responses

Author: anthropic/claude-opus-5-5, then ai-gateway-anthropic/claude-opus-5-5 (same model on another route after a provider failure). Critics: openai/gpt-6.3-astra (2 blocking), gemini/gemini-4-carbon (1 blocking), gemini/gemini-4-neon (0).

Diff judged: commit 007cbeb6, tree 05078d1a, 2 files changed, 52 insertions(+), 34 deletions(-).
Diff after this round: commit a8b47668, tree 556e3130, 2 files changed, 76 insertions(+), 39 deletions(-). `qubes_proxy.py` is +33/-39 (+20/-26 with `git diff -w`; the rest is the creation block de-indented once the lookup's `if` is gone); non-test code is 6 lines shorter than main. The growth is the new unit test (Carbon NB1, 21 lines).

## openai/gpt-6.3-astra

- B1, cleanup of a temp dir the run may not have created: accepted, fixed in the owner (outcome a). `run()` now uses `contextlib.ExitStack`. Each cleanup is registered right after its setup step succeeded: `kill()` and its log line after the DispVM started, policy removal after the rules were added, temp-dir and tar removal after `mkdir()`. They run in reverse order and a failing one doesn't skip the others. `mkdir()` again comes after the policy step, as on main, so a failed `mkdir()` can't make `rmtree()` hide its error or remove a directory the run didn't create. Policy removal still runs before `kill()` (`check_tag()` looks the DispVM up for management-qube callers), and a failed policy removal no longer skips the file cleanup. `ExitStack` is standard library and already used in this repository (`tests/qubes/test_module_dom0_update_units.py`); with it the play body keeps its indentation. Scratch check with `qubesadmin` stubbed, main and branch `qubes_proxy.py`: policy setup fails -> main: `kill` 0 calls; branch: `kill` 1 call, no policy removal. A later step and the policy removal both fail -> main: `kill` 0 calls, temp dir and tar left; branch: `kill` 1 call, temp dir and tar removed, the removal error raised with the step's error as its context.
- B2, a DispVM whose configuration fails before `start()`: rejected (outcome d), recorded as a tracker note. In dom0, where the reuse can be exploited (`check_tag()` returns early only for dom0), setting a feature or a property on a DispVM that dom0 just created doesn't fail short of a qubesd error. In a management qube it fails only when the qube's policy denies `admin.vm.feature.Set` or `admin.vm.property.Set` on the qubes it creates; every run then stops at that step until the policy is fixed, and the halted DispVM is never started or used again. Removing it from a management qube needs `admin.vm.Remove`, which the README grants only in its optional general section (README.md, "And to remove created ones"), not in the Proxy Plugin section, so in the same misconfigured setups the removal would fail too and replace the real error. On main the same failure leaves `disp-mgmt-<target>` halted, and the next run starts it as it is, without `internal`, `gui` or `netvm` set; the branch no longer reuses it. It can't be reproduced on the built package without a mock or a deliberately broken policy (C3.8 d).
- NB1-NB4: agreed, unchanged.
- NB5 (S4, S6, T2), sentence 2: rewritten as one subject with two short predicates, "The strategy gave that qube qrexec rules to run commands as root in the target and sent it the play with the target's variables." The checker reports no warning.
- NB6 (W1, S3, T7): accepted, "An attacker who prepares a backup can include a qube with that name, even if the user restores the backup with qvm-backup-restore --paranoid-mode."
- NB7 (W8, T7): accepted, "named disp-mgmt- plus up to 12 characters of the target name, a hyphen and 8 random hex digits (31 characters at most)".
- NB8 (S6, T7): accepted, "undo each step that succeeded once the DispVM has started, in reverse order, even when a later step fails".
- CHOICE: followed (A, per-resource cleanup, (i) for failed starts).

## gemini/gemini-4-carbon

- B1, unwind each acquired resource on its own: accepted, fixed with the exit stack Carbon proposed (see GPT B1). The three cases: (1) a failed policy removal no longer skips the temp-dir and tar removal, which now run first; (2) when adding the rules fails, removal isn't attempted, so the helper's second error doesn't replace the first, and no temp dir exists yet; (3) a failed `mkdir()` leads to policy removal and `kill()`, with no `rmtree()` of a missing directory.
- NB1, a test for the failure path: accepted. `test_executor_stops_mgmt_dispvm_when_policy_setup_fails` in `tests/qubes/test_proxy.py`, in-process like `test_executor_loader_comes_from_variable_manager`: policy setup raises, the test asserts the error propagates, `kill()` is called once and policy removal isn't called. Scratch run: fails on main, passes on the branch; the lab runs it with 1.4.3, main, the branch and the revert. The removal-failure path gets no separate test: it is the exit stack's own guarantee, not a behaviour the commit message names (C4.3).
- NB2-NB5, commit message: fixed as listed under GPT NB6-NB8; the negated relative clause is gone. The `S11` flag on `--paranoid-mode` was a checker false positive on a command-line option; after rewrapping, the checker reports none.
- CHOICE: followed.

## gemini/gemini-4-neon

- NB1, temp dir and `rmtree()`: fixed as GPT B1; an existence check isn't needed because `rmtree()` is registered only after `mkdir()` succeeded.
- NB2, hyphen and "up to 12 characters": fixed.
- NB3, negated relative clause: removed.
- NB4, paragraph 3 wording: rewritten.
- CHOICE: followed.
