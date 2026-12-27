# Round-2 Cross-Family Security & Code Review: `QubesOS/qubes-builderv2`

- **Repository:** the `QubesOS/qubes-builderv2` checkout (`QubesOS/qubes-builderv2`)
- **Commit range:** `2dfa6e104f91eceb8e46bd37ed4d2a80be593f03..44e4aecbb12a2ec2a54b677cf5c9e17ccb289ed3` (`fix/distinct-maintainers-primary-key`)
  - Commit 1: `8634c60c8a17461abb79d899276e665e03b51ab2` (`fetch: count distinct maintainers by primary key`, `11+, 6-`)
  - Commit 2: `44e4aecbb12a2ec2a54b677cf5c9e17ccb289ed3` (`tests: cover distinct maintainer primary key counting`, `222+, 2-`)
- **Requested tree hash:** `654407c00176c6a46eeebabca76dca4d75dac1bb`
- **Observed `HEAD^{tree}`:** `654407c00176c6a46eeebabca76dca4d75dac1bb` (**EXACT MATCH**)
- **Author:** Claude Sonnet 5.6
- **Reviewer:** Gemini 4 Neon (independent cross-family read-only round-2 review)
- **Guides read:** `qubes-code-quality/SKILL.md`, `qubes-code-quality/references/repos/qubes-builderv2.md`, `qubes-code-quality/references/families/build-ci.md` (2026-12-27 UTC)

## Verdict: `SHIP` 

All three round-1 blockers are resolved cleanly, and every ship criterion passes on exact tree `654407c00176c6a46eeebabca76dca4d75dac1bb`. Approve for OpenPGP signing and submission by the judge on this exact tree only (per `qubes-code-quality` C5.4).

---

## 1. Round-1 Blocker Verification

### Blocker 1 — Exact `HEAD^{tree}`, `SUMMARY.md`, and Exported Patches: **RESOLVED**

- `git rev-parse HEAD^{tree}` returns `654407c00176c6a46eeebabca76dca4d75dac1bb`, matching the requested tree hash and `SUMMARY.md`.
- `git rev-parse HEAD` is `44e4aecbb12a2ec2a54b677cf5c9e17ccb289ed3` on `fix/distinct-maintainers-primary-key`, with base `2dfa6e104f91eceb8e46bd37ed4d2a80be593f03`, matching `SUMMARY.md`.
- Exported patches in the proof directory:
  - `0001-fetch-count-distinct-maintainers-by-primary-key.patch` (SHA-256 `478849c54c8a9800d47059830d037a4bbc2af3b0d25d17f1e5e73853ebecec00`)
  - `0002-tests-cover-distinct-maintainer-primary-key-counting.patch` (SHA-256 `4514de81df681d0314e3065a267f15f26f22c7084d350cc02c8234ef02539001`)
  - Both are byte-for-byte identical to fresh `git format-patch 2dfa6e104f91eceb8e46bd37ed4d2a80be593f03..HEAD` output.
  - Applying both patches via `git am` onto a throwaway clone at `2dfa6e104f91eceb8e46bd37ed4d2a80be593f03` succeeded cleanly and yielded exact `HEAD^{tree}` `654407c00176c6a46eeebabca76dca4d75dac1bb`.
- Author and committer on both commits are `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` with no `Co-authored-by` trailer (C5.3). Commits are currently unsigned (`SIG=N`), as expected before judge signing (C5.4).

### Blocker 2 — `VALIDSIG` Parsing in `qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py`: **RESOLVED**

Lines 97-108 now read:

```python
                for line in output.splitlines():
                    if not line.startswith(b"[GNUPG:] VALIDSIG "):
                        continue
                    fields = line.split()
                    if len(fields) < 11:
                        continue
                    # VALIDSIG arg 10 (fields[11]) is the primary key fingerprint.
                    key = fields[11] if len(fields) >= 12 else fields[2]
                    if re.fullmatch(
                        rb"(?:[a-fA-F0-9]{40}|[a-fA-F0-9]{64})", key
                    ):
                        valid_sig_key = key.upper()
```

Verified directly against all 17 in-memory parser edge cases:

| Case | Observed return | Expected | Status |
|---|---|---|---|
| 12-field normal subkey | `"A" * 40` | `"A" * 40` | PASS |
| 11-field omitted primary key fallback | `"1" * 40` | `"1" * 40` | PASS |
| 13/14-field future GnuPG trailing args (`doc/DETAILS`) | `"B" * 40` | `"B" * 40` | PASS |
| 12-field `-` placeholder in arg 10 | `None` | `None` | PASS |
| 12-field 39-char / 45-char / 63-char / 65-char hex | `None` | `None` | PASS |
| 12-field 64-char hex (OpenPGP v5/v6, lowercase) | `"F" * 64` | `"F" * 64` | PASS |
| Leading spaces / leading tab (unanchored) | `None` | `None` | PASS |
| Tab after `VALIDSIG` | `None` | `None` | PASS |
| Non-hex char (`G` * 40) | `None` | `None` | PASS |
| Lowercase primary fingerprint | `"AABBCCDD" * 5` | `"AABBCCDD" * 5` | PASS |
| 10-field truncated `VALIDSIG` | `None` | `None` | PASS |
| Extra space before fingerprint | `"B" * 40` | `"B" * 40` | PASS |
| Two `NEWSIG` lines | `None` | `None` | PASS |

The round-1 non-blocking inline comment nit is also fixed (`# VALIDSIG arg 10 (fields[11]) is the primary key fingerprint.`).

### Blocker 3 — Hostile `~/.gitconfig` Isolation in `tests/test_scripts.py`: **RESOLVED**

- `test_repository_distinct_primary_keys` now takes the `home_directory` fixture (`tests/conftest.py:115`), isolates `HOME`, `GIT_CONFIG_GLOBAL=/dev/null`, and `GIT_CONFIG_SYSTEM=/dev/null` via `monkeypatch.setenv`, and passes explicit `-c user.name=test -c user.email=t@localhost -c commit.gpgsign=false -c gpg.format=openpgp -c gpg.program=gpg` to git setup commands.
- Round-1 non-blocking test polish was also applied: reuses `export_key_to_file()` (`tests/test_scripts.py:63`), uses `ed25519` keys, removes the unused subkey in case 4 (`{"alice": 0}`), and adds `test_verify_git_obj_validsig` covering the synthetic parser invariants that real GnuPG 2.4.4 does not emit.
- Live-verified read-only with `pytest` (`-k "test_repository_distinct_primary_keys or test_verify_git_obj_validsig"`) under both plain hostile `HOME` (including `$HOME/.gitconfig` and `$XDG_CONFIG_HOME/git/config`) and hostile `HOME` + `GIT_CONFIG_GLOBAL`:
  - `[gpg] program = /bin/false`: **9 passed** (`HOME` only: 0.98s; `HOME+GIT_CONFIG_GLOBAL`: 0.96s)
  - `[commit] gpgsign = true` + `[user] signingkey = DEADBEEF`: **9 passed** (`HOME` only: 1.01s; `HOME+GIT_CONFIG_GLOBAL`: 0.98s)
  - `[gpg] format = ssh`: **9 passed** (`HOME` only: 0.95s; `HOME+GIT_CONFIG_GLOBAL`: 1.07s)
  - All three combined (`gpg.program=/bin/false`, `gpg.format=ssh`, `commit.gpgsign=true`, `tag.gpgsign=true`, `user.signingkey=DEADBEEF`): **9 passed** (`HOME` only: 1.00s; `HOME+GIT_CONFIG_GLOBAL`: 0.95s)

---

## 2. Removal-Only Code Review (All 5 Questions, `qubes-code-quality` C5.5)

1. **Smallest change that fixes the symptom, and does the diff do only that?**
   - Yes. Commit 1 (`8634c60c8a`, `11+, 6-`, 17 changed non-test lines, under C3.1's 30-line limit) modifies only the `VALIDSIG` parsing block inside `verify_git_obj()` in `qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py`. Commit 2 (`44e4aecbb1`) adds only tests for primary-key deduplication and `VALIDSIG` edge-case parsing inside the existing `tests/test_scripts.py` module.

2. **Owner of the state and every place in the diff that computes, filters, or schedules the same thing (file and line):**
   - Owner: `verify_git_obj()` (`qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py:61-114`) owns parsing GnuPG `--raw` status output and returning the verified maintainer identifier; `main()` (`qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py:394-418`) deduplicates those identifiers in `verified_tags`.
   - Duplication count: `VALIDSIG` parsing is `1 place on base, 1 place on head` (`qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py:98-108`). `git grep -n VALIDSIG` confirms zero other production occurrences.

3. **Existing helper, constant, or fixture that already does part of it, and what was searched:**
   - Searched `qubesbuilder/common.py`, `qubesbuilder/plugins/fetch/`, `qubesbuilder/self_upgrade.py`, `tests/conftest.py`, `tests/test_scripts.py`, and `tests/test_self_upgrade.py`.
   - Production code: no existing `VALIDSIG` helper; the inline `line.startswith(b"[GNUPG:] VALIDSIG ")` + `line.split()` follows the file's `TRUST_FULLY`/`TRUST_ULTIMATE` (lines 91-92) and `IMPORT_OK` (line 301) idioms, and the 40|64 hex length check matches line 336.
   - Tests: reuses `home_directory` (`tests/conftest.py:115`), `temp_directory` (`tests/conftest.py:143`), `create_dummy_args()` (`tests/test_scripts.py:92`), and `export_key_to_file()` (`tests/test_scripts.py:63`).

4. **Hunks, branches, and tests to delete:**
   - None blocking ship. Both `style-check --kind shape` warnings are justified in `SUMMARY.md` and pass C4.3/C8:
     - `WARN test-ratio` (99 test code lines / 7 non-test lines; under the 120-line FAIL threshold): justified because end-to-end GnuPG/git subkey signing setup plus synthetic GnuPG `doc/DETAILS` parser edge cases that current `gpg 2.4.4` cannot emit cannot fit in 21 lines without dropping coverage.
     - `WARN old-tests` (2 lines removed): benign module-binding split at `tests/test_scripts.py:13-17` to expose `verify_git_obj` alongside `main`, with zero change to existing test assertions or behavior.
   - Optional non-blocking note only: `_valid_sig_output()` (5 lines, single caller) could be inlined if commit 2 is ever touched again; not worth a revision on its own.

5. **Changes beyond the bug:**
   - None beyond standard GnuPG `doc/DETAILS` forward-compatibility and OpenPGP v5/v6 64-hex fingerprint acceptance (matching line 336). No unrelated files, no formatting churn outside added lines, no dependency or `.gitlab-ci.yml` edits (`tests/test_scripts.py` is already in `PYTEST_TARGETS`). Commit split follows C4.7 (fix commit first, test commit second).

---

## 3. Read-Only Verification Results

All checks ran read-only against the `QubesOS/qubes-builderv2` checkout with `PYTHONDONTWRITEBYTECODE=1` and external temp/cache directories. `git status --short --untracked-files=all` remained empty (`""`) and `git rev-parse HEAD^{tree}` remained `654407c00176c6a46eeebabca76dca4d75dac1bb` throughout.

| Check | Command / Scope | Result |
|---|---|---|
| Exact tree hash | `git rev-parse HEAD^{tree}` | **PASS** (`654407c00176c6a46eeebabca76dca4d75dac1bb`) |
| Patch equivalence | `git format-patch` compare + `git am` on throwaway `2dfa6e104f` clone | **PASS** (byte-identical patches; `git am` tree = `654407c00176c6a46eeebabca76dca4d75dac1bb`) |
| Arm 1 (base + commit 2 only) | Throwaway clone at `2dfa6e104f` + `0002-*.patch`, `pytest -k "test_repository_distinct_primary_keys or test_verify_git_obj_validsig"` | **FAIL as expected** (`6 failed, 3 passed in 1.22s`) |
| Arm 2 (full `tests/test_scripts.py` on `HEAD`) | `PYTHONPATH=. pytest -o cache_dir=$TMP/cache -v tests/test_scripts.py` | **PASS** (`29 passed in 41.07s`) |
| Arm 3 (`HEAD` with commit 1 reverted) | Throwaway clone at `HEAD` + `git revert 8634c60c8a`, `pytest -k ...` | **FAIL as expected** (`6 failed, 3 passed in 1.18s`) |
| Hostile `~/.gitconfig` (4 profiles x 2 env modes) | `gpg.program=/bin/false`, `commit.gpgsign=true`, `gpg.format=ssh`, and all combined (`HOME` only and `HOME`+`GIT_CONFIG_GLOBAL`) | **PASS** (8/8 runs, `9 passed` each) |
| `black -l80` (`qubesbuilder`, CI target) | `black -l80 --check --diff qubesbuilder` (`black 26.12.0`) | **PASS** (`63 files would be left unchanged`) |
| `black -l80` (touched prod file) | `black -l80 --check --diff qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py` | **PASS** (`1 file would be left unchanged`) |
| `black -l80` (`tests/test_scripts.py`) | `black -l80 --check --diff tests/test_scripts.py` | **Pre-existing hunks only** (lines 147, 173, 819); all added lines clean |
| `mypy` (`qubesbuilder` & touched file) | `mypy --no-incremental --cache-dir=/dev/null qubesbuilder` (`mypy 2.4.1`) | **PASS** (`Success: no issues found in 64 source files`; touched file: `1 source file` clean) |
| `shellcheck` | `shellcheck -x -e SC1117 <64 tracked shell scripts>` | **PASS** (exit 0) |
| `style-check --kind commit-msg` (commit 1) | `8634c60c8a` against `QubesOS/qubes-builderv2` | **PASS** (`48 chars; 0 failures, 0 warnings`) |
| `style-check --kind commit-msg` (commit 2) | `44e4aecbb1` against `QubesOS/qubes-builderv2` | **PASS** (`53 chars; 0 failures, 0 warnings`) |
| `style-check --kind shape` | `--git ... --base 2dfa6e104f --repo QubesOS/qubes-builderv2` | **PASS** (`0 failures, 2 warnings`: `test-ratio` 99/7, `old-tests` 2 lines; both explained in `SUMMARY.md`) |

---

## 4. Handoff Note for Submission Judge

- Exact code-reviewed tree approved for push: `654407c00176c6a46eeebabca76dca4d75dac1bb`.
- Commits `8634c60c8a17461abb79d899276e665e03b51ab2` and `44e4aecbb12a2ec2a54b677cf5c9e17ccb289ed3` are unsigned (`SIG=N`); sign both with the submission OpenPGP key and verify `git rev-parse HEAD^{tree}` remains `654407c00176c6a46eeebabca76dca4d75dac1bb` before pushing.
- Carry the two one-sentence `style-check --kind shape` WARN explanations from `SUMMARY.md` in the judge note.
