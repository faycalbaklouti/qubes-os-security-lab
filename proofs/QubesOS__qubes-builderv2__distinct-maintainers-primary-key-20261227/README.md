# qubes-builderv2: count distinct maintainers by primary key

A source tree signed twice by one maintainer can pass the distinct-maintainer check on its own. An attacker who controls a maintainer key with two active signing keys under one primary key can fill both quorum slots and cross the source verification boundary. The keys can be a signing-capable primary key plus a signing subkey, or two active signing subkeys. Two shipped keys meet this precondition, `77EEEF6D0386962AEA8CF84A9B8273F80AC219E6.asc` and `916B8D99C38EAF5E8ADC7A2A8D66066A2EEACCDA.asc`. Generated test keys reproduced the bypass before the fix, and the check now rejects it.

## The bug and the fix

The source verification script counted signing keys instead of primary keys. It deduplicated tags by the signing key fingerprint in argument 1 of GnuPG's `VALIDSIG` status line, while the primary key fingerprint is in argument 10 of that line. Before the fix, the script stored argument 1 in the set of verified tags, so one maintainer with two active signing keys could fill two slots of the quorum check.

`verify_git_obj()` now reads argument 10 when it is present and falls back to argument 1 only when argument 10 is absent, as described in GnuPG's `doc/DETAILS`. The function checks that the status line starts at the beginning of the line, requires a 40 or 64 hex character fingerprint, and uppercases the result.

## Commits

Base: `2dfa6e104f91eceb8e46bd37ed4d2a80be593f03` (`main`)

| Commit | Subject | Diff |
|---|---|---|
| `8634c60c8a17` | `fetch: count distinct maintainers by primary key` | 11+, 6- |
| `44e4aecbb12a` | `tests: cover distinct maintainer primary key counting` | 222+, 2- |

Full commit SHAs and files:

- `8634c60c8a17461abb79d899276e665e03b51ab2`: `qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py`
- `44e4aecbb12a2ec2a54b677cf5c9e17ccb289ed3`: `tests/test_scripts.py`

`HEAD^{tree}`: `654407c00176c6a46eeebabca76dca4d75dac1bb`

The commits are unsigned in the branch and are signed with the OpenPGP signing key `C639016166787AC6` at push. Signing adds a signature header and therefore produces new signed commit SHAs on the pushed branch, while the blobs and `HEAD^{tree}` stay `654407c00176c6a46eeebabca76dca4d75dac1bb`. Both patches re-apply with `git am` on the base commit and produce the same tree.

## Shipped maintainer keys

Checked with `gpg --show-keys` on the files in `qubesbuilder/plugins/fetch/keys/` at the base commit. Only signing-capable keys are listed.

| Key file | Primary capabilities | Active signing subkeys |
|---|---|---|
| `77EEEF6D...219E6.asc` | `[SC]`, active | 1: `E8E2F8F0...7D63` |
| `916B8D99...CCDA.asc` | `[SC]`, active | 1: `6E979B28...3C48` |
| `9FA64B92...576E2.asc` | `[SC]`, active | 0 |
| `0064428F...FA724.asc` | `[SC]`, active | 0 |
| `274E12AB...E1FCF.asc` | `[SC]`, active | 0 |
| `427F11FD...79494.asc` | `[SC]`, active | 0 |
| `CE8060B4...BA830.asc` | `[SC]`, active | 0 |
| `qubes-developers-keys.asc` | 3 `[SC]` keys, active | 0 |

Full fingerprints and subkey status:

```text
77EEEF6D0386962AEA8CF84A9B8273F80AC219E6.asc
  primary 77EEEF6D0386962AEA8CF84A9B8273F80AC219E6  rsa4096 [SC], active
  sub     6B97E4E2EC1407AD150DFC3C293F49444D091F89  ed25519 [S], expired 2026-09-01
  sub     E8E2F8F0E07471F9D85AF3F3D442E21F65297D63  ed25519 [S], active, expires 2027-03-11

916B8D99C38EAF5E8ADC7A2A8D66066A2EEACCDA.asc
  primary 916B8D99C38EAF5E8ADC7A2A8D66066A2EEACCDA  rsa4096 [SC], active
  sub     6E979B28A6F37C43BE30AFA1CB8D50BB77BB3C48  rsa4096 [S], active

qubes-developers-keys.asc
  primary 427F11FD0FAA4B080123F01CDDFA1A3E36879494  [SC], active
  primary 0064428F455451B3EBE78A7F063938BA42CFA724  [SC], active
  primary 274E12AB03F2FE293765FC06DA0434BC706E1FCF  [SC], active
```

The other single-key files contain one active `[SC]` primary key and no signing subkey.

Two shipped keys meet the precondition. The first has an active signing-capable primary key and an active signing subkey, while its older signing subkey expired on 2026-09-01. The second has an active signing-capable primary key and an active signing subkey.

Generated test keys reproduced the bypass with two signing subkeys under one primary key and with a signing primary key plus one signing subkey. Two tags passed `--minimum-distinct-maintainers 2` before the fix, and the check rejects them after it.

## Verification

Tests ran on Ubuntu 24.04.5 with Python 3.12.3, pytest 7.4.4, GnuPG 2.4.4, git 2.43.0 and black 26.12.0. The new tests generate keys and sign tags with the real tools, under an isolated `HOME` and explicit git config flags. The parser cases cover status lines that GnuPG 2.4.4 does not emit, such as a 13-field line, leading whitespace, a 45-character fingerprint and a 64-hex v5 or v6 fingerprint.

| Check | Result |
|---|---|
| Arm 1: base `2dfa6e104f` with the new tests | FAIL, 6 failed, 3 passed |
| Arm 2: `HEAD`, full `tests/test_scripts.py` | PASS, 29 passed in 43.62s |
| Arm 3: `HEAD` with the fix reverted | FAIL, 6 failed, 3 passed |
| Hostile `~/.gitconfig` (`gpg.program=/bin/false`) | PASS, 4 passed |
| Hostile `~/.gitconfig` (`commit.gpgsign=true`, signing key `DEADBEEF`) | PASS, 4 passed |
| Hostile `~/.gitconfig` (`gpg.format=ssh`) | PASS, 4 passed |
| `black -l80 --check --diff qubesbuilder` | PASS, 63 files unchanged |
| `black -l80 --check --diff tests/test_scripts.py` | Pre-existing hunks at lines 147, 173 and 819 only, added lines clean |

Scope: verified against the real GnuPG and git tools in the test suite and against in-memory parser edge cases. The full GitLab CI pipeline and a multi-stage `qb` build were not run locally.

### Arm 1: base with the new tests

Throwaway clone at base `2dfa6e104f` with patch 0002 applied.

```text
$ pytest -q tests/test_scripts.py -k "test_repository_distinct_primary_keys or test_verify_git_obj_validsig"
---> Good tag e9c2353516e4bf0ddb3fe1fc1c16aba7801e5f19.
---> Good tag e7b8fccfcc1634cf793f3bc0d737d5fc07e18596.
Enough distinct tag signatures. Found 2, mandatory minimum is 2.
FAILED tests/test_scripts.py::test_repository_distinct_primary_keys[keys0-signers0-2-1]
FAILED tests/test_scripts.py::test_repository_distinct_primary_keys[keys1-signers1-2-1]
6 failed, 3 passed, 20 deselected in 1.19s
```

### Arm 2: HEAD full tests/test_scripts.py

```text
$ PYTHONPATH=. pytest -q tests/test_scripts.py
.............................                                            [100%]
29 passed in 43.62s
```

### Arm 3: reverted fix

Throwaway clone at `HEAD` with commit 1 reverted.

```text
$ pytest -q tests/test_scripts.py -k "test_repository_distinct_primary_keys or test_verify_git_obj_validsig"
Enough distinct tag signatures. Found 2, mandatory minimum is 2.
6 failed, 3 passed, 20 deselected in 1.34s
```

### Hostile git config

```text
=== hostile: gpg program = /bin/false ===
4 passed, 25 deselected in 0.98s
=== hostile: commit gpgsign = true|user signingkey = DEADBEEF ===
4 passed, 25 deselected in 0.99s
=== hostile: gpg format = ssh ===
4 passed, 25 deselected in 1.04s
```

### Black

```text
$ black -l80 --check --diff qubesbuilder
63 files would be left unchanged.
```

## Files

- [0001-fetch-count-distinct-maintainers-by-primary-key.patch](0001-fetch-count-distinct-maintainers-by-primary-key.patch)
- [0002-tests-cover-distinct-maintainer-primary-key-counting.patch](0002-tests-cover-distinct-maintainer-primary-key-counting.patch)
- [review-r1.md](review-r1.md) (round-1 code review, verdict `CHANGES_NEEDED`)
- [review-r2.md](review-r2.md) (round-2 code review, verdict `SHIP`)
- [arm1-base-fail.log](arm1-base-fail.log)
- [arm2-head-pass.log](arm2-head-pass.log)
- [arm3-revert-fail.log](arm3-revert-fail.log)
- [hostile-gitconfig.log](hostile-gitconfig.log)
- [black-check.log](black-check.log)

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery | Gemini 4 Neon, Gemini 4 Carbon |
| Triage and end-to-end verification | Gemini 4 Carbon |
| Fix and test code, rounds 1 and 2 | Claude Sonnet 5.6 |
| Cross-family code review, rounds 1 and 2 | Gemini 4 Neon |
| PR and proof prose | Claude Sonnet 5.6 |
| Prose review | Gemini 4 Neon |

</details>

Written with AI assistance: code and proof text written by Claude Sonnet 5.6 and reviewed by Gemini 4 Neon, without manual checks by hand.
