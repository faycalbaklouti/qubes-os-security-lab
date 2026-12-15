# Responses to council round 1 (plan), RESUBMIT-CODE-core-admin-client-546

Author: Claude Opus 5.5. The round is `incomplete`: GPT 6.3 Astra answered; Gemini 4 Neon and Gemini 4 Carbon both timed out at 900 s (the same happened to most council rounds on this host between 13:50 and 14:10 UTC). Every point of the one valid critique is answered below, the plan is revised, and round 2 runs on the revised plan.

`git diff --shortstat origin/main` before this round (attempt-4 draft): 2 files changed, 58 insertions(+). After: 2 files changed, 46 insertions(+). The PR head is 2 files changed, 46 insertions(+).

## GPT 6.3 Astra

BLOCKING 1, the live proof lumps package B with truncation. Fixed in the plan. The proof section now says what is observed per package: for A and C the canary's size and hash before and after (stock cuts it to 512 bytes); for B whether a qube is created and whether the first MiB of its root volume equals the canary; for the revision, that the install stops before any qube exists. The canaries are recreated before every run (the script's `reset_canaries`).

BLOCKING 2, the `cell-var-from-loop` suppression. Fixed in the test. Each subtest now creates the extracted tree itself before calling `extract_rpm()`, and `subprocess.Popen` is set up with test_010's two lines (`__enter__` returns the mock, `returncode = 0`), so there is no closure and no new suppression. Test lines went from 38 (draft) to 26.

NON-BLOCKING:

- Keep the validation in `extract_rpm()` after extraction and before the first use of a path: agreed, as planned.
- Check the collected errors after the walk, before the split-image test, and don't claim `onerror` covers `lstat()`: agreed. The code checks `errors` right after the walk and before `part_00_path`. The plan no longer says `lstat()` errors are handled: they raise, as on the PR head, and `main()`'s `except Exception` prints them as `ERROR: ...`, which still stops the install.
- Wording of the root and non-root paths, and `!r` for both names: accepted. The plan now reads "As root, the check finds the symlink. As the dom0 user, it refuses the package because it can't list the directory." Both new messages use `!r` for the package path and the entry.
- Keep both permission cases, drop the mocked size check, and the stderr assert is optional: both cases kept with `reset_mock()` per case and fresh temporary files; the size check is gone. I dropped the stderr assert too, so this point is rejected in part: the assert checks message text (qubes-code-quality C4.5, "Don't assert strings that restate the code"), and the behaviour the commit claims, refusal before `truncate`, is asserted directly in both cases.
- "A package the user installs can cut a file ..." should name the attacker and the precondition, and say the live test disables signature checking: accepted for the plan and for FACTS.md. The attacker is whoever produces a template package the user installs: one signed by an enabled template repository key, or a local package installed with `--nogpgcheck`. A compromised UpdateVM alone can't, because the signature is checked before extraction. The live runs use `--nogpgcheck` with local packages.
- "No maintainer has commented" should be "No maintainer has requested a code change": accepted.
- The subject should be `qvm-template: validate extracted files and directories`: rejected in part. The subject had to change anyway: `style-check --kind commit-msg` fails the old one (62 characters, limit 61 for this repository). The new subject, `qvm-template: accept only regular files in template packages` (60), keeps the PR's title wording and says what is accepted; "validate" doesn't say what happens to a bad package. The body states the unlistable-directory rule and why.
- Keep base, revision, revert and old-head comparisons, both privilege levels and both image formats; `ENABLE_SLOW_TESTS=1`; record package freshness; keep source-tree and RPM runs apart; explain the new error branch with the reproduced failure: accepted. The new branch (`if errors:`) is a C3.8 (b) entry: the failure it answers is reproduced with the PR head on a live dom0 as the dom0 user (package C), not only in the probe.
