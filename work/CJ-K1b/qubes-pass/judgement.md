# Judgement: Rudd-O/qubes-pass, "[low priority] PassRead: return the exit status of pass, not of cat"

Live re-check (12 Dec): default branch `master`, HEAD `528bff5e61d9` (Aug 2023), the same base. One open issue (#15, 2022, unrelated), no open PRs. No CONTRIBUTING, AGENTS.md or PR template. Status: READY, low priority as the J1 verdict says. Don't expect a quick reply and don't ping (no commits since 2023). Send it after the shared-folders PR (same maintainer).

The text was already short and right. Changes:
- Added a 5-line visible block with the gpg error and `exit=0` vs `exit=2`, the whole claim at a glance. It's labelled as both runs side by side.
- Added the untested scope line (Fedora packages only, no Debian install).
- Kept the 3 folds (before, after with the regression checks, vault setup). The setup fold shows how the undecryptable entry was made, which a reviewer may want.

Commit message: unchanged (uses `qvm-pass show`, which is correct).
