# qubes-app-linux-split-gpg: trust-option patch rebuilt on upstream 2.0.88

- Repo: `/srv/qubes-lab/repos/qubes-app-linux-split-gpg`, branch `fix/security-hardening`, base `origin/main` = `fc30cff` = tag `v2.0.88` (30 November 2026).
- Commits: `1ab4b59` "Disallow --trusted-key", `28c4b75` "Allow only always, direct and auto as --trust-model".
- Earlier versions, kept as refs in the lab repository: `0e08151` (first pass, on `36bffc2`), `e6beabf` (the repair job's last state, `refs/backup/split-gpg-e6beabf`), `5c68781` + `6b15a63` (published in `a763514`, `refs/backup/split-gpg-6b15a63`).
- Who: the repair job rebased the branch and wrote the first tests (logs `01` to `40`), then stopped on a provider usage limit. The maintainer finished the work, and changed it again after a second code review (below). Final evidence: `logs/final-v3/`.

## What changed against the first-pass patch

- **Dropped:** the `src/multiplex.c` header-read change and its test. Upstream fixed that bug on 30 November 2026 in `9502b1c` ("Fix OOB write in process_in"). The old test passes unchanged on `v2.0.88` (`logs/01-old-header-read-test-v2.0.88.log`) and still hits an AddressSanitizer stack-buffer-overflow at `multiplex.c:91` on the old base `36bffc2` (`logs/02-old-header-read-test-36bffc2.log`).
- **Kept:** the client trust options (QSB04-TRUST), in two commits: `--trusted-key` is no longer allowed, and `--trust-model` accepts only `always`, `direct` and `auto`, in any case.

## Reviews and what was done

Two code reviews looked at this patch. Their full answers: [`review-of-the-repair-job-version.md`](review-of-the-repair-job-version.md) (Gemini 4 Carbon, of `e6beabf`) and [`review-fable.md`](review-fable.md) (Claude Fable 5.2, of `e6beabf` and of the published `5c68781` + `6b15a63`; verdict CHANGES-NEEDED).

| Review point | Done in `1ab4b59` + `28c4b75` |
|---|---|
| Disallowing `--trusted-key` breaks sops, which passes `--trusted-key KEYID` on every encryption; upstream allowed the option for sops in `d1b3dff` (2020). The message did not say so. | `gpg-client-wrapper`, which sops has to use, now passes `--always-trust` in place of `--trusted-key KEYID`: same effect for the request, nothing stored. New `test_013` runs the exact command line sops builds through the wrapper: it encrypts, and a later request without the option is still refused. It fails with the old wrapper (log `03`). The message says all of this. |
| "The entry stays after the request" is wrong for GnuPG 2.4.4, and the trust-model condition was dropped | Rewritten from the reviewer's runs: GnuPG 2.4.4 resets the owner trust entry on the next request but keeps the stored validity, so later requests still report TRUST_ULTIMATE until the trustdb is rebuilt; 2.4.5 and later keep the entry (from their source). The condition "a default backend: gpg.conf sets neither trust-model nor trusted-key" is back. |
| The tofu description was incomplete | Message and code comment now say that GnuPG stores tofu as pgp (so it switches a classic backend to pgp), that tofu can wipe certification-based validity, and that both models write tofu.db. |
| `test_030` could not tell the allowed models from rejected ones | It now starts from a backend whose owner chose classic, with a trustdb check due for always and direct. A new control test (`test_032`) shows that pgp changes that same backend. With the `--trust-model` check removed from the code, the rejection tests fail (log `06`). |
| A sentence said direct and auto leave trustdb.gpg unchanged in a backend without one | Fixed: they create it with the default pgp model, as a request without `--trust-model` does; `test_031` checks that later requests still use pgp. |
| Client tests could pass by accident; upstream option-parser test; capital spellings; doc line | Fixed earlier and kept (see logs `07` and `08` of `logs/final/`). |

## Results

All runs use real GnuPG 2.4.4 and a temporary backend GNUPGHOME (`make -C src check`).

| Change | Test | Before | After | Log file |
|---|---|---|---|---|
| `--trusted-key` rejected (`1ab4b59`) | `test_010`, `test_011` (straight to gpg-server), `test_012` (through gpg-client) | FAIL on `v2.0.88`: a later `--verify` reports TRUST_ULTIMATE for the third-party key | PASS | `logs/final-v3/01-before-v2.0.88.log`, `logs/final-v3/02-commit1-own-tests.log` |
| sops keeps working through the wrapper (`1ab4b59`) | `test_013` | FAIL on `v2.0.88` (the recipient stays trusted for later requests) and with the old wrapper (sops refused) | PASS | `logs/final-v3/01-before-v2.0.88.log`, `logs/final-v3/03-commit1-own-tests-old-wrapper.log` |
| `--trust-model` limited to always, direct, auto (`28c4b75`) | `test_020` to `test_025` | FAIL on `v2.0.88` and on `1ab4b59` | PASS | `logs/final-v3/04-commit1-final-tests.log`, `logs/final-v3/05-commit2-final-tests.log` |
| The tests catch a missing check | all 14, with the `--trust-model` check removed from `gpg-common.c` | n/a | 6 FAIL (the rejection tests), as they should | `logs/final-v3/06-mutation-trust-model-check-removed.log` |
| Allowed models keep working and keep the owner's model | `test_000`, `test_030`, `test_031`, `test_032` | PASS on `v2.0.88` too (regression guards and control) | PASS | same |
| Whole series, sanitizers | all 14 tests, `-fsanitize=address,undefined` | n/a | 14 PASS, 0 sanitizer reports | `logs/final-v3/07-commit2-sanitizers.log` |
| Commit 1 on its own | `make -C src check` at `1ab4b59` | n/a | 5 PASS | `logs/final-v3/10-commit1-standalone-build-and-check.log` |

## Tests failing only on the branch

None. The repository's other tests are Qubes integration tests that need a dom0 and two qubes; `tests/splitgpg/tests.py` byte-compiles, and its option-parser case for `--trust-model` was checked by hand (`logs/final/08-upstream-option-parser-check.log`). `gpg-client-wrapper` passes `bash -n` (`logs/final-v3/08-wrapper-syntax.log`). sops itself was not run: `test_013` runs the exact gpg command line sops builds.

## git am proof

Fresh worktree at `origin/main` `fc30cff`: `git am exit=0`; the tree after `git am` is identical to the branch tree (`logs/final-v3/09-git-am-proof.log`). Patch: 2 commits, 2 `Co-authored-by: sisyphus-dev-ai` trailers, 0 lines naming the lab host or the Qubes security team.

## Final commits

```
28c4b75 faycalbaklouti <faycalbaklouti@users.noreply.github.com> Allow only always, direct and auto as --trust-model
1ab4b59 faycalbaklouti <faycalbaklouti@users.noreply.github.com> Disallow --trusted-key
```

IMPROVE_COMPLETE
