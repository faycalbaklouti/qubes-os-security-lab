# Context for the shape round (SPLIT-GPG-11398-PR, round 5)

New tree: `2919a1896baed2c8636239e1e5f5332fb5069e8c` (head 597406a "tests: add a test for --trusted-key", fix 79ceb84
"Disallow --trusted-key", base QubesOS/qubes-app-linux-split-gpg main 7cf7339, version 2.0.89).

The orchestrator took the shrink that rounds 3 and 4 asked for (17 Dec): "Option B (1-line src/ fix, drop wrapper hunks
and test_091) requires 1 shape review round on the new tree."

## What changed since round 4 (tree dc7edf09)

- `gpg-client-wrapper`: every hunk removed. The file is main's again, so its pass-through arm lists `--trusted-key`, and
  the client binary or the backend refuses the option with "Forbidden option: --trusted-key".
- `src/gpg-common.h`: the same one-line change as in round 4 (`opt_trusted_key` out of `gpg_allowed_options[]`). The
  enum entry and the long option stay, so the parser still names the option in its error.
- `tests/splitgpg/tests.py`: test_091 removed. `import_key_without_trust()` had test_090 as its only caller, so its body
  is inline in test_090 now. `backend_trust()` stays: test_090 calls it before and after the client's request.
- `git diff --shortstat 7cf7339 597406a`: "2 files changed, 50 insertions(+), 1 deletion(-)". Round 4's tree had
  "3 files changed, 121 insertions(+), 2 deletions(-)".
- Both commit messages were written again for this tree. The fix commit states the consequence for sops.
- `style-check --kind shape`: 0 failures, 0 warnings, 1 changed non-test line, 33 test code lines.

## What the PR text will say about sops

sops passes `--trusted-key` on every encryption through gpg. With this tree, sops encryption through the wrapper fails
with "Forbidden option: --trusted-key" as soon as the client's or the backend's template has the update, and
decryption keeps working. The PR text states this and asks the maintainer directly whether the wrapper should keep sops
encryption working, either with round 4's mapping (with its limit for requests that name other recipients) or with a
mapping only for a request that encrypts to exactly the one key that `--trusted-key` names.
