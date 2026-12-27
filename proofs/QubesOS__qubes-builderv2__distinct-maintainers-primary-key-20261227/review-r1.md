# Cross-Family Security & Code Review: `QubesOS/qubes-builderv2`

- **Repository:** the `QubesOS/qubes-builderv2` checkout (`QubesOS/qubes-builderv2`)
- **Commit range:** `2dfa6e104f91eceb8e46bd37ed4d2a80be593f03..aa4ad571801b4a4e6e74464d8dc28589408ceeb4` (`fix/distinct-maintainers-primary-key`)
  - Commit 1: `27eab5b2e8181a09f33ba1a062e9e44b1102ccda` (`fetch: count distinct maintainers by primary key`)
  - Commit 2: `aa4ad571801b4a4e6e74464d8dc28589408ceeb4` (`tests: cover distinct maintainer primary key counting`)
- **Requested tree hash:** `1b5276023e7ec995bae1379396cff4f25fe0be83`
- **Observed `HEAD^{tree}`:** `c378027f0c8536b7bddac1733500ab10d4af238a` (**MISMATCH**)
- **Author:** Claude Sonnet 5.6
- **Reviewer:** Gemini 4 Neon (independent cross-family read-only review)
- **Guides read:** `qubes-code-quality/SKILL.md`, `qubes-code-quality/references/repos/qubes-builderv2.md`, `qubes-code-quality/references/families/build-ci.md` (2026-12-27 UTC)

## Verdict: `CHANGES_NEEDED` 

The underlying root cause is real and affects shipped Qubes maintainer keys in `qubesbuilder/plugins/fetch/keys/` (`77EEEF6D0386962AEA8CF84A9B8273F80AC219E6.asc` has two signing subkeys; `916B8D99C38EAF5E8ADC7A2A8D66066A2EEACCDA.asc` has one). Fixing it in `verify_git_obj()` is the right design and owner. However, three concrete blocking issues prevent shipping this tree as-is.

### Blocking Issues

1. **Exact tree hash mismatch (`qubes-code-quality` C5.4 / C5.5):**
   - `git rev-parse HEAD^{tree}` is `c378027f0c8536b7bddac1733500ab10d4af238a` (`aa4ad571801b4a4e6e74464d8dc28589408ceeb4`), not `1b5276023e7ec995bae1379396cff4f25fe0be83`.
   - `1b5276023e7ec995bae1379396cff4f25fe0be83` belongs to dangling reflog commit `4b9ab31` (an earlier revision of `tests/test_scripts.py:_create_key` using `_fingerprints(...)[-1]` instead of `(set(after) - set(before)).pop()`).
   - Because C5.4/C5.5 bind approval strictly to the exact `HEAD^{tree}` pushed, `1b5276023e7ec995bae1379396cff4f25fe0be83` cannot be approved, and the revised branch after fixing blockers 2 and 3 must record and re-review its new `HEAD^{tree}`.

2. **GnuPG `doc/DETAILS` forward-compatibility violation and loose `VALIDSIG` parsing in `qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py:98-106`:**
   - **Forward-compatibility break:** `if len(fields) not in (11, 12): continue` rejects any `VALIDSIG` line with more than 12 whitespace-delimited tokens. GnuPG `doc/DETAILS` (`/usr/share/doc/gnupg/DETAILS.gz`, `* Format of the --status-fd output`) explicitly specifies:
     > "Also, new versions of GnuPG may add arguments to existing keywords. Any additional arguments should be ignored for forward-compatibility."
     Verified in memory against `verify_git_obj()`: feeding a 13-token `VALIDSIG` line (11th future argument) returns `None`, which would break all signed tag and commit verification on a future GnuPG or `gpg-sq` release. Check `len(fields) < 11` and take `fields[11] if len(fields) >= 12 else fields[2]`.
   - **Missing start-of-line anchor:** Replacing `^\[GNUPG:\] VALIDSIG ` with `fields = line.split(); if fields[:2] != [b"[GNUPG:]", b"VALIDSIG"]:` drops column-0 anchoring (verified: leading whitespace `"   [GNUPG:]   VALIDSIG ..."` is accepted). Lines 91-92 (`TRUST_FULLY` / `TRUST_ULTIMATE`) and line 301 (`IMPORT_OK`) in the same file all use `line.startswith(b"[GNUPG:] ...")`. Guard with `if not line.startswith(b"[GNUPG:] VALIDSIG "): continue` before `line.split()`.
   - **Imprecise fingerprint length regex:** `re.fullmatch(rb"[a-fA-F0-9]{40,64}", key)` accepts invalid intermediate lengths 41..63 (verified: 45-char hex string returns `'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'`), contradicting OpenPGP v4 (40 hex) / v5-v6 (64 hex) and `SUMMARY.md` ("Accepted fingerprints are 40 or 64 hex characters"). Use `rb"(?:[a-fA-F0-9]{40}|[a-fA-F0-9]{64})"` (matching line 336's `hash_len != 40 and hash_len != 64`) and normalize `.upper()` so mixed-case hex could never split one primary key into two entries in `verified_tags`.

3. **New test `test_repository_distinct_primary_keys` fails under Qubes/developer `~/.gitconfig` because `HOME` / git config is not isolated (`tests/test_scripts.py:563-658`):**
   - Every existing signing test in `tests/test_scripts.py` (lines 398, 451, 510, 681) and `tests/test_self_upgrade.py` (lines 470, 513) uses the `home_directory` fixture (`tests/conftest.py:115`) and passes `"HOME": home_directory` so `git` uses an isolated `.gitconfig` (`[gpg] program=gpg2`).
   - `_verify_signed_tags()` passes `env = dict(os.environ, GNUPGHOME=str(gnupg_dir))` with the caller's real `HOME` and does not isolate `GIT_CONFIG_GLOBAL` / `GIT_CONFIG_SYSTEM` or override `commit.gpgsign`, `gpg.program`, or `gpg.format`.
   - Live reproduction against the current repo (using temporary `HOME` outside the repo, zero repo edits) caused `test_repository_distinct_primary_keys[keys3-signers3-1-1]` to **FAIL (`rc=1`)** under all three common developer/Qubes configs:
     - `[gpg] program = /bin/false` (mirrors Qubes `qubes-gpg-client-wrapper`): `git tag -u ... -s` exits 128.
     - `[commit] gpgsign = true` + `[user] signingkey = DEADBEEF`: `git commit --allow-empty` fails with `gpg: skipped "DEADBEEF": No secret key`.
     - `[gpg] format = ssh`: `git tag -s` tries SSH signing and verification fails with `error: no signature found`.
   - Because `marmarek` runs PR tests locally and CI's `pytest` job runs on `tags: [qubes]`, this test must isolate git config (use `home_directory` or set `GIT_CONFIG_GLOBAL=/dev/null`, `GIT_CONFIG_SYSTEM=/dev/null`, and pass `-c commit.gpgsign=false -c gpg.format=openpgp -c gpg.program=gpg`).

### Non-Blocking / Shape Improvements (Address in Same Revision)

- **Clarify inline comment (`get-and-verify-source.py:103`):** `# The tenth field is the primary key fingerprint.` directly above `fields[11]` looks off-by-one at a glance; change to `# VALIDSIG arg 10 (fields[11]) is the primary key fingerprint.`
- **Shrink test boilerplate and reuse existing helpers (`qubes-code-quality` C4.3, `WARN test-ratio: 73 test code lines / 6 non-test lines`):**
  - Reuse `export_key_to_file()` (`tests/test_scripts.py:63`) instead of reimplementing `--armor --export` file writing in `_verify_signed_tags()`.
  - Fix parametrized case 4 `({"alice": 1}, [("alice", "primary")], 1, 1)` which generates an unused RSA2048 signing subkey (`sub1` is never used): change to `{"alice": 0}` or drop case 4 (primary-key signing is already covered by case 2 and existing tests).
  - Consider `ed25519` instead of `rsa2048` in `_create_key()` for faster, entropy-safe key generation, and trim helper verbosity to get below the 60-line `test-ratio` WARN threshold.

---

## 1. Security & GnuPG `DETAILS` Completeness

### 1.1 `VALIDSIG` Format and Exact Index Verification

From `/usr/share/doc/gnupg/DETAILS.gz` (lines 487-523, installed GnuPG 2.4.4 in a temporary directory):

```text
[GNUPG:] VALIDSIG <fingerprint_in_hex> <sig_creation_date> <sig-timestamp>
         <expire-timestamp> <sig-version> <reserved> <pubkey-algo>
         <hash-algo> <sig-class> [ <primary-key-fpr> ]
```

Split by whitespace (`fields = line.split()`):

| Index | Token | GnuPG `DETAILS` role |
|---|---|---|
| `fields[0]` | `b"[GNUPG:]"` | Status prefix |
| `fields[1]` | `b"VALIDSIG"` | Status keyword |
| `fields[2]` | `<fingerprint_in_hex>` | Arg 1: signing key/subkey fingerprint |
| `fields[3]` | `<sig_creation_date>` | Arg 2: YYYY-MM-DD |
| `fields[4]` | `<sig-timestamp>` | Arg 3: epoch or ISO-8601 |
| `fields[5]` | `<expire-timestamp>` | Arg 4: epoch/0 or ISO-8601 |
| `fields[6]` | `<sig-version>` | Arg 5: signature version |
| `fields[7]` | `<reserved>` | Arg 6: reserved (`0`) |
| `fields[8]` | `<pubkey-algo>` | Arg 7: pubkey algorithm id |
| `fields[9]` | `<hash-algo>` | Arg 8: hash algorithm id |
| `fields[10]` | `<sig-class>` | Arg 9: 2-byte hex sig class |
| `fields[11]` | `<primary-key-fpr>` | Arg 10 (optional): primary key fingerprint |

Index `fields[11]` IS the exact index for `<primary-key-fpr>` and `fields[2]` IS the exact index for `<fingerprint_in_hex>`.

### 1.2 Live Verification Against Real `gpg` 2.4.4  and `gpg-sq`

Tested in a throwaway temp directory in a temporary directory with real `gpg (GnuPG) 2.4.4` and `git verify-tag --raw` / `git verify-commit --raw`:

- **RSA2048 primary key signing tag (`tag-rsa-primary`):** `len(fields) == 12`, `fields[2] == fields[11] == AAA200DF68A851B4FBB7249489B61387022D1F9E`.
- **RSA2048 signing subkey signing tag (`tag-rsa-sub`):** `len(fields) == 12`, `fields[2] == 9F17D7F8BF47BD3B77A8DD089D09E908336F5731` (subkey), `fields[11] == AAA200DF68A851B4FBB7249489B61387022D1F9E` (primary).
- **Ed25519 primary key signing tag (`tag-ed-primary`):** `len(fields) == 12`, `fields[2] == fields[11] == 4B7FD7F9E76EC18E7B8AD168DAE184E4A5AC8B63`.
- **Ed25519 signing subkey signing tag (`tag-ed-sub`):** `len(fields) == 12`, `fields[2] == 46A85426229AF96E2075458ADB0C90D9294E5C9C` (subkey), `fields[11] == 4B7FD7F9E76EC18E7B8AD168DAE184E4A5AC8B63` (primary).
- **Tag with forged `[GNUPG:] VALIDSIG ...` inside tag message (`tag-forged-msg`):** `git verify-tag --raw` emits only GnuPG's status-fd lines on stderr; tag body content is not echoed into stderr, so injection via tag message does not occur.
- **Signed commits (`commit-rsa-primary`, `commit-rsa-sub`):** `git verify-commit --raw` emits identical 12-token `VALIDSIG` lines with `fields[11]` = primary key fingerprint.
- **Sequoia Chameleon (`gpg-sq` — preferred by `get-and-verify-source.py:142-146` when `/usr/bin/gpg-sq` exists):** Verified against `rust-sequoia-chameleon-gnupg` `0.13.1-12` `src/status.rs:528-540`: emits the exact same 12-token format `[GNUPG:] VALIDSIG {:X} %Y-%m-%d %s <exp> <ver> 0 <pk> <hash> {:02x} {:X}` with `primary` in `fields[11]` (uppercase hex).
- **Real shipped Qubes keys (`qubesbuilder/plugins/fetch/keys/`):**
  - `77EEEF6D0386962AEA8CF84A9B8273F80AC219E6.asc` has 2 signing subkeys (`6B97E4E2EC1407AD150DFC3C293F49444D091F89`, `E8E2F8F0E07471F9D85AF3F3D442E21F65297D63`).
  - `916B8D99C38EAF5E8ADC7A2A8D66066A2EEACCDA.asc` has 1 signing subkey (`6E979B28A6F37C43BE30AFA1CB8D50BB77BB3C48`).
  - Both can trigger this bug on unmodified `main`.

### 1.3 In-Memory Edge-Case Matrix Against Current `verify_git_obj()`

| Test input | Observed return | Expected | Status |
|---|---|---|---|
| 12-field normal subkey | `AAA200DF...` (primary) | primary | OK |
| 11-field omitted `<primary-key-fpr>` | `9F17D7F8...` (signing key) | signing key | OK |
| 13-field future GnuPG extra arg | `None` | primary (`AAA200DF...`) | **FAIL (Blocker 2)** |
| 12-field malformed field 10 (`-`) | `None` | `None` (fail-closed) | OK |
| 12-field 45-char invalid-length hex | `'A'*45` | `None` | **FAIL (Blocker 2)** |
| 12-field leading whitespace | `AAA200DF...` | `None` (unanchored) | **FAIL (Blocker 2)** |
| 12-field lowercase primary hex | `'aaa200df...'` | uppercase normalized | Minor |

### 1.4 Audit of Other Signature/Key Paths in `get-and-verify-source.py` and Repository

- `qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py`:
  - No other `VALIDSIG` or `GOODSIG` parsing exists.
  - `gpg_import()` (lines 34-58) and `--trust-all-keys` (lines 297-311) parse `[GNUPG:] IMPORT_OK` (`line.startswith(b"[GNUPG:] IMPORT_OK")`, `split()[3]` = primary key fingerprint) and set ownertrust `6:` on the primary key. Consistent.
  - `--maintainer` (lines 153-155, 313-330) loads `{keyid}.asc` and sets ownertrust `6:` on `{keyid}` (primary key). Consistent.
  - Commit verification (line 422) calls `verify_git_obj(..., obj_type="commit", ...)`, checking truthiness only; works identically for primary keys and subkeys.
- `qubesbuilder/plugins/fetch/scripts/get-and-verify-source` (legacy bash script): unreferenced anywhere in `qubesbuilder/` or `tests/`, has no `--minimum-distinct-maintainers` support, untouched since `2a125e8`. Correctly left out of scope.
- `qubesbuilder/plugins/fetch/scripts/verify-file`: verifies detached file signatures via `sqv` / `gpgv`; no `VALIDSIG` or distinct-maintainer counting.
- `qubesbuilder/plugins/fetch/__init__.py` and `qubesbuilder/self_upgrade.py`: both delegate git signature verification directly to `get-and-verify-source.py` with `--minimum-distinct-maintainers`. Consistent.
- `ansible/roles/builder-qube/tasks/main.yml:37-38`: runs raw `git verify-tag` / `git verify-commit` without distinct maintainer counting. Consistent.

### 1.5 CI Coverage of `tests/test_scripts.py` (`.gitlab-ci.yml`)

- Confirmed in `.gitlab-ci.yml:344-348`:
  ```yaml
  pytest:
    extends: .pytest
    tags:
      - qubes
    variables:
      PYTEST_TARGETS: "tests/test_executors.py tests/test_functions.py tests/test_objects.py tests/test_scripts.py tests/test_log.py tests/test_plugins.py tests/test_self_upgrade.py"
  ```
- `tests/test_scripts.py` is already executed by default in CI (`CI_RUN_PYTEST_JOBS: "1"`) under `tags: [qubes]`. No `.gitlab-ci.yml` change is needed.

---

## 2. Removal-Only Code Review (All 5 Questions, `qubes-code-quality` C5.5)

1. **Smallest change that fixes the symptom, and does the diff do only that?**
   - Commit 1 (`27eab5b`, 9+, 6-, 15 changed non-test lines) is compact and scoped strictly to `verify_git_obj()`, well under the 30-line C3.1 threshold. Fixing Blocker 2 keeps the same ~8-line footprint:
     ```python
     for line in output.splitlines():
         if not line.startswith(b"[GNUPG:] VALIDSIG "):
             continue
         fields = line.split()
         if len(fields) < 11:
             continue
         # VALIDSIG arg 10 (fields[11]) is the primary key fingerprint.
         key = fields[11] if len(fields) >= 12 else fields[2]
         if re.fullmatch(rb"(?:[a-fA-F0-9]{40}|[a-fA-F0-9]{64})", key):
             valid_sig_key = key.upper()
     ```
   - Commit 2 (`aa4ad57`, 118 inserted lines / 73 test code lines) is heavier than needed (`WARN test-ratio: 12.2`) because it reimplements key export and git-env boilerplate instead of reusing existing helpers/fixtures.

2. **Owner of the state and every place in the diff that computes, filters, or schedules the same thing:**
   - Owner: `verify_git_obj()` (`qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py:61-110`) owns parsing GnuPG `--raw` output and returning the verified maintainer identifier; `main()` (lines 394-418) deduplicates those identifiers in `verified_tags`.
   - Duplication count: `VALIDSIG` parsing is `1 place on base, 1 place on head`. Zero duplicated production logic.

3. **Existing helper, constant, or fixture that already does part of it, and what was searched:**
   - Searched `qubesbuilder/common.py`, `qubesbuilder/plugins/fetch/`, `qubesbuilder/self_upgrade.py`, `tests/conftest.py`, `tests/test_scripts.py`, `tests/test_self_upgrade.py`.
   - Production code: no existing `VALIDSIG` helper; replacing `valid_sig_re` inline is appropriate, though it should follow the file's `line.startswith(b"[GNUPG:] ...")` idiom (lines 91-92, 301).
   - Tests: `tests/conftest.py:115` already provides `home_directory` (isolated `HOME` + `.gitconfig`, used by all other signing tests in `tests/test_scripts.py` and `tests/test_self_upgrade.py`), and `tests/test_scripts.py:63` already provides `export_key_to_file()`. Neither was reused by `_verify_signed_tags()`, which directly caused Blocker 3 and inflated test line count.

4. **Hunks, branches, and tests to delete / shrink:**
   - In `tests/test_scripts.py`:
     - Replace lines 602-605 (duplicate key export loop) with `export_key_to_file()` (or remove the redundant wrapper).
     - In parametrized case 4 (`tests/test_scripts.py:658`), drop the unused subkey generation (`{"alice": 1}` -> `{"alice": 0}`) or remove case 4 altogether since primary-key signing is already tested by case 2 and existing tests.
     - Tighten `_gpg` / `_fingerprints` / `_create_key` / `_verify_signed_tags` while adding `HOME` / git-config isolation so added test code lines stay concise (ideally <=60 lines to clear `test-ratio` WARN).

5. **Changes beyond the bug:**
   - No unrelated files or features modified.
   - Broadening accepted fingerprint length from 40 to `{40,64}` is an unrequested looseness for lengths 41..63 (fix to `40|64` per Blocker 2).
   - Commit split (fix commit first, test commit second) complies with C4.7. Author/committer identity is `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` with no `Co-authored-by` trailer (C5.3). Commits are currently unsigned (expected before judge signing per C5.4).

---

## 3. Read-Only Automated Check Results

All commands were executed read-only against the `QubesOS/qubes-builderv2` checkout; `git status --short --untracked-files=all` remained empty throughout.

| Check | Command | Result |
|---|---|---|
| Tree hash | `git rev-parse HEAD^{tree}` | `c378027f0c8536b7bddac1733500ab10d4af238a` (**mismatch** vs requested `1b5276023e7ec995bae1379396cff4f25fe0be83`) |
| `black` (`qubesbuilder`) | `black -l80 --check --diff qubesbuilder` | **PASS** (63 files unchanged) |
| `black` (`tests/test_scripts.py`) | `black -l80 --check --diff tests/test_scripts.py` | **FAIL (pre-existing only)** — 3 hunks at lines 145, 171, 717; added lines 560-678 are black-clean (CI lint checks `DIR: qubesbuilder` only) |
| `mypy` (`qubesbuilder`) | `mypy qubesbuilder` | **FAIL (pre-existing on `2dfa6e104f`)** — `qubesbuilder/component.py:64` `[arg-type]` only |
| `mypy` (touched file) | `mypy --follow-imports=silent qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py` | **PASS** (`Success: no issues found in 1 source file`) |
| `pytest` (default env) | `PYTHONPATH=. pytest -o cache_dir=$TMP/cache -q tests/test_scripts.py` | **PASS** (`24 passed in 41.71s`) |
| `pytest` (with Qubes/dev `~/.gitconfig`) | `HOME=$FAKEHOME pytest ... -k test_repository_distinct_primary_keys[keys3` | **FAIL (`rc=1`)** under `gpg.program`, `commit.gpgsign=true`, and `gpg.format=ssh` |
| `shellcheck` | `shellcheck -x -e SC1117 <64 repo shell scripts>` | **PASS** (exit 0) |
| `style-check --kind shape` | `style-check --kind shape --git ... --base 2dfa6e104f --repo QubesOS/qubes-builderv2` | `0 failures, 1 warnings` (`INFO tree: c378027f...`, `INFO size: 15`, `WARN test-ratio: 73 / 6 = 12.2`) |
| `style-check --kind commit-msg` (commit 1) | `git log -1 --format=%B 27eab5b \| style-check --kind commit-msg --repo QubesOS/qubes-builderv2 -` | **PASS** (48 chars, `0 failures, 0 warnings`) |
| `style-check --kind commit-msg` (commit 2) | `git log -1 --format=%B aa4ad57 \| style-check --kind commit-msg --repo QubesOS/qubes-builderv2 -` | **PASS** (53 chars, `0 failures, 0 warnings`) |

---

## 4. Required Actions Before Re-Review

1. Update `qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py` (squashed into commit 1):
   - Guard with `if not line.startswith(b"[GNUPG:] VALIDSIG "): continue`.
   - Require `len(fields) >= 11` (not `in (11, 12)`) and extract `fields[11] if len(fields) >= 12 else fields[2]`.
   - Validate with `re.fullmatch(rb"(?:[a-fA-F0-9]{40}|[a-fA-F0-9]{64})", key)` and normalize `.upper()`.
   - Clarify the inline comment to reference VALIDSIG argument 10 (`fields[11]`).
2. Update `tests/test_scripts.py` (squashed into commit 2):
   - Isolate git configuration (reuse `home_directory` or set `GIT_CONFIG_GLOBAL=/dev/null`, `GIT_CONFIG_SYSTEM=/dev/null`, `-c commit.gpgsign=false -c gpg.format=openpgp -c gpg.program=gpg`) so `test_repository_distinct_primary_keys` passes regardless of the caller's `~/.gitconfig`.
   - Reuse `export_key_to_file()`, fix the unused subkey in case 4 (or drop redundant case 4), and trim helper boilerplate.
3. Re-run three-arm tests (including under a hostile `~/.gitconfig`), `black -l80 --check qubesbuilder`, `mypy`, `style-check --kind shape` & `--kind commit-msg`, record the new `git rev-parse HEAD^{tree}`, and submit that exact tree for a fresh cross-family code review.

---

## References

- Local GnuPG `doc/DETAILS`: `/usr/share/doc/gnupg/DETAILS.gz` (GnuPG 2.4.4, lines 412-419, 487-523)
- Upstream GnuPG `doc/DETAILS`: https://github.com/gpg/gnupg/blob/master/doc/DETAILS
- Git `VALIDSIG` primary-key-fingerprint parser: https://github.com/git/git/commit/67a6ea63008bcee32a239934ad29eb5c5a554509
- Sequoia Chameleon (`gpg-sq` 0.13.1-12) `VALIDSIG` emitter: https://codegraph.jelmer.uk/rust-sequoia-chameleon-gnupg/0.13.1-12/src/status.rs
