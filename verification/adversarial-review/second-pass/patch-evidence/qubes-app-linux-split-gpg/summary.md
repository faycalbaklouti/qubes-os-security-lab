# qubes-app-linux-split-gpg: trust-option patch rebuilt on upstream 2.0.88

- Repo: `/srv/qubes-lab/repos/qubes-app-linux-split-gpg`, branch `fix/security-hardening`, base `origin/main` = `fc30cff` = tag `v2.0.88` (30 November 2026).
- Commits: `5c68781` "Disallow --trusted-key", `6b15a63` "Allow only always, direct and auto as --trust-model". Earlier versions: `0e08151` (first pass, on `36bffc2`) and `e6beabf` (the repair job's last state, kept as `refs/backup/split-gpg-e6beabf`).
- Who: the repair job rebased the branch and wrote the first version of the tests (logs `01` to `40`), then stopped on a provider usage limit. The maintainer finished the work below and ran the final evidence (`logs/final/`).

## What changed against the first-pass patch

- **Dropped:** the `src/multiplex.c` header-read change and its test. Upstream fixed that bug on 30 November 2026 in `9502b1c` ("Fix OOB write in process_in"). The old test passes unchanged on `v2.0.88` (`logs/01-old-header-read-test-v2.0.88.log`) and still hits an AddressSanitizer stack-buffer-overflow at `multiplex.c:91` on the old base `36bffc2` (`logs/02-old-header-read-test-36bffc2.log`).
- **Kept:** the client trust options (QSB04-TRUST), split into two commits: `--trusted-key` is no longer allowed, and `--trust-model` accepts only `always`, `direct` and `auto`.

## Code review of the repair job's version, and what was done

The repair job had its version reviewed (`review-gemini.md`, verdict CHANGES-NEEDED). Each point:

| Review point | Done |
|---|---|
| `test_012` and `test_025` (gpg-client rejects the option) could pass by accident: with an unpatched gpg-client, the stub qrexec-client-vm started a patched gpg-server, which printed the same message | These tests now use a stub that prints "backend contacted" and fails if gpg-client starts it, and they check that it was not started. With a patched gpg-server and an unpatched gpg-client, both now fail (`logs/final/07-patched-server-unpatched-client.log`). |
| The commit breaks the upstream option-parser check `test_080_option_parser` in `tests/splitgpg/tests.py`, which now gets "Forbidden --trust-model value: --garbage-1" | Added a special case for `--trust-model`, like the existing ones for `--list-options`, `--verify-options` and `--export-options`. The new client prints exactly that line (`logs/final/08-upstream-option-parser-check.log`). The test itself needs a Qubes system with two qubes and was not run here. |
| The commit messages and the code comment overstated what `direct` and `auto` leave alone | Rewritten from what GnuPG 2.4.4 does, checked on the lab host: with `always` no TRUST_ status and `trustdb.gpg` untouched, also when missing; with `direct` and `auto` the stored model is unchanged and a missing `trustdb.gpg` is created with the default pgp model, as a request without `--trust-model` does. |
| Upper-case names (`ALWAYS`), which GnuPG accepts, were newly rejected | The allowed names are compared with `strcasecmp()`. `ALWAYS` is allowed; `CLASSIC` stays rejected (`test_021`). |
| `test_030` checked only GOODSIG | It now checks the TRUST_ status of each allowed model, that `trustdb.gpg` and the later model are unchanged, and that no `tofu.db` appears. `test_031` covers a backend without `trustdb.gpg`. |
| Optional: document the restriction | One line under `--trust-model` in `doc/qubes-gpg-client.rst`. |

## Results

All runs use real GnuPG 2.4.4 and a temporary backend GNUPGHOME (`make -C src check`).

| Change | Test | Before | After | Log file |
|---|---|---|---|---|
| `--trusted-key` rejected (`5c68781`) | `test_010`, `test_011` (sent straight to gpg-server), `test_012` (through gpg-client) | FAIL on `v2.0.88`: a later `--verify` reports TRUST_ULTIMATE for the third-party key | PASS | `logs/final/01-before-v2.0.88.log`, `logs/final/02-commit1-own-tests.log` |
| `--trust-model` limited to `always`, `direct`, `auto` (`6b15a63`) | `test_020` to `test_025` | FAIL on `v2.0.88` and on `5c68781`: the stored model switches (pgp to classic, classic to pgp) or `tofu.db` appears | PASS | `logs/final/01-before-v2.0.88.log`, `logs/final/03-commit1-final-tests.log`, `logs/final/04-commit2-final-tests.log` |
| Allowed models keep working | `test_000`, `test_030`, `test_031` | PASS on `v2.0.88` too (they are regression guards) | PASS | same |
| Whole series, sanitizers | all 12 tests, `-fsanitize=address,undefined` | n/a | 12 PASS, 0 sanitizer reports | `logs/final/05-commit2-sanitizers.log` |
| Whole series, hardened build | all 12 tests, `-O2 -D_FORTIFY_SOURCE=3 -fstack-protector-strong -fstack-clash-protection -fcf-protection` | n/a | 12 PASS, 0 warnings | `logs/final/06-commit2-fortify3-O2.log` |

## Tests failing only on the branch

None. The repository's other tests (`tests/splitgpg/tests.py`, `tests/test_thunderbird.py`, `tests/test_evolution.py`) are Qubes integration tests that need a dom0 and two qubes; `tests/splitgpg/tests.py` byte-compiles, and its option-parser case for `--trust-model` was checked by hand (log `08`).

## Lint, as upstream CI runs it

Upstream CI for this repository builds the packages and has no linter job. The C code builds with the Makefile's `-Wall -Wextra -Werror` and with the hardened flags above with 0 warnings.

## git am proof

Fresh worktree at `origin/main` `fc30cff`: `git am exit=0`; the tree after `git am` (`85c0c17`) is identical to the branch tree (`logs/final/09-git-am-proof.log`). Patch: 2 commits, 2 `Co-authored-by: sisyphus-dev-ai` trailers, 0 lines naming the lab host or the Qubes security team.

## Final commits

```
6b15a63 faycalbaklouti <faycalbaklouti@users.noreply.github.com> Allow only always, direct and auto as --trust-model
5c68781 faycalbaklouti <faycalbaklouti@users.noreply.github.com> Disallow --trusted-key
```

IMPROVE_COMPLETE
