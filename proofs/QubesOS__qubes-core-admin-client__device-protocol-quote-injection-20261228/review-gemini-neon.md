# Independent Cross-Family Code & Removal-Only Shape Review: W9-3-01

- **Reviewer model:** Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, independent cross-family review of Claude Sonnet 5.6 / 5.5 patches)
- **Date:** 2026-12-28
- **Target finding:** W9-3-01 (`[sec:low]`, `/work/w9/triage-w9-3-neon.json`)
- **Verdict:** **SHIP** (both trees clean; zero blocking issues)

## Reviewed Trees

| Repository | `origin/main` | Commit 1 (prod) | Commit 2 (tests) | `HEAD^{tree}` |
|---|---|---|---|---|
| `QubesOS/qubes-core-admin-client` (`repo-client`) | `e25f8150ed9631953c43d79fd1939bcd8ce3d510` | `d0f39982b5b3e43b7129a7d21beb5fe60ab2bcf3` (tree `adcf640f10810efeee48dd631ae7c0363ab6c6fd`) | `4bce5abc5a80f1fa46f2354201109bdaf4dc3425` | `132fbb1f122780e5caa2f5c5e47fe500575d87e3` |
| `QubesOS/qubes-core-admin` (`repo-admin`) | `8e45f31d198d5e70a991e77ab38395ea60424ada` | `1e0ab6499af9dd12460660d747e119d9b675ecbf` (tree `36fa7761fee3391908b8e3adbb7f50590fb9a32c`) | `27fd04e2a0e8ffc92b02047bbf3e0610404fe790` | `9b0169cc40f77d215731c4599cebd1870b10cbf6` |

Both working trees were inspected read-only and verified clean (`git status --porcelain` empty) before and after review.

## 1. Git Metadata, Commit Split, and Patch Parity

- **Commit split (C4.7):** Confirmed in both repositories.
  - `repo-client`: Commit 1 modifies only `qubesadmin/device_protocol.py` (`+21/-34`, net `-13` lines); Commit 2 modifies only `qubesadmin/tests/devices.py` (`+43/-1`). Commit 1 passes all 34 existing tests in `qubesadmin.tests.devices` on its own.
  - `repo-admin`: Commit 1 modifies only `qubes/device_protocol.py` (`+21/-34`, net `-13` lines); Commit 2 modifies only `qubes/tests/devices.py` (`+47/-0`). Commit 1 passes all 54 existing tests in `qubes/tests/devices.py` on its own.
- **Author and committer (C5.3):** Every commit in both repositories has Author and Committer set to `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`.
- **Forbidden trailers (C5.3 / C7.1):** Zero `Co-authored-by` and zero `Signed-off-by` lines across all four commits (`grep -iE 'co-authored-by|signed-off-by'` returned empty).
- **Exported patch parity:**
  - `patches-client/0001-*.patch` + `0002-*.patch` concatenate byte-identically to `review-client.patch`. Applying them with `git am` onto a clean clone at `origin/main` (`e25f8150ed9631953c43d79fd1939bcd8ce3d510`) reproduces exact Commit 1 tree `adcf640f10810efeee48dd631ae7c0363ab6c6fd` and exact `HEAD^{tree}` `132fbb1f122780e5caa2f5c5e47fe500575d87e3`.
  - `patches-admin/0001-*.patch` + `0002-*.patch` concatenate byte-identically to `review-admin.patch`. Applying them with `git am` onto a clean clone at `origin/main` (`8e45f31d198d5e70a991e77ab38395ea60424ada`) reproduces exact Commit 1 tree `36fa7761fee3391908b8e3adbb7f50590fb9a32c` and exact `HEAD^{tree}` `9b0169cc40f77d215731c4599cebd1870b10cbf6`.
- **Guide rules:** Neither `version` nor `debian/changelog` nor RPM specs were modified (C2.8).

## 2. Independent Isolated Verification

All tests below ran on fresh isolated clones under `/srv/lanes/REV-W9-3-01-NEON-20261228/tmp/verify-work` (removed afterward).

### 2.1 Wire Compatibility & Escape Correctness

- **Existing valid `DeviceInfo` wire payloads:** Tested 8 categories (`basic`, `escaped_quote`, `spaces`, `empty_strings`, `options_bool_num` including `and='more'`, `single_backslash_non_escape` including `a\b` and `5%\n`, `punctuation_no_eq`, and `equals_no_quote`) with `PYTHONHASHSEED=0`:
  - Wire bytes are identical between `origin/main` and `HEAD` in both `repo-admin` and `repo-client`, and identical across repos (`old==new(admin)=True`, `old==new(client)=True`, `admin==client=True` on all 8/8 cases).
  - Deserializing across all 16 `(old|new)_(admin|client) -> (old|new)_(admin|client)` pairs produced **0 mismatches** across 128 pair-case evaluations.
- **Bijection proof for `serialize_str` / `deserialize_str`:** For any run of `k >= 1` backslashes in `ALLOWED_CHARS_PARAM`:
  - Before `'` or `\Z`: `re.sub(r"\\(?=[\\']|\Z)", r"\\\\", ...)` doubles all `k` backslashes to `2k` (plus `\'` if followed by `'`); `PROPERTY_REGEX` consumes `k` `\\` escapes (and `\'`), and `deserialize_str` (`re.sub(r"\\([\\'])", r"\1", ...)`) recovers exactly `k` backslashes (and `'`).
  - Before any other character `c`: the first `k-1` backslashes double and the final `\` stays single (`2k-1` backslashes + `c`); `PROPERTY_REGEX` consumes `k-1` `\\` pairs and `\c` via `\\.`, and `deserialize_str` leaves `\c` untouched, recovering exactly `k` backslashes + `c`.
- **Mixed-version backslash behavior (confirmed):**
  - `old_admin -> new_client`: lone `\` (`a\b`) unchanged; `a\\b` collapses to `a\b`; `a\\\b` collapses to `a\\b`; `a\'b` and trailing `Ultra\` raise `ProtocolError` (`UnknownDevice`).
  - `new_admin -> old_client`: lone `\` unchanged; doubled backslashes surface extra `\` (`a\\b` -> `a\\\b`, `Ultra\` -> `Ultra\\`), and an unpatched receiver remains vulnerable until updated.

### 2.2 Attack Vectors, Fuzzing, Malformed Input, and ReDoS

- **Triage payloads (`triage-w9-3-neon.json`):** Tested all 21 `DeviceInfo` + `DeviceAssignment` vectors plus direct `BlockDevice` end-to-end serialization (`qubes.ext.block.BlockDevice` reading `untrusted_qdb` -> `qubesadmin.device_protocol.DeviceInfo.deserialize`):
  - On `BASE`: confirmed `x' _interfaces=` overwrote `interfaces` to `['?******']`; `x' _vendor=` / `y' _product=` and `x\' _vendor=` / `x\\' _vendor=` wiped `vendor`/`product` to `'unknown'`; `x' _attachment=` and `x\\' _attachment=` wiped `attachment` to `None`; `BlockDevice` `b"FlashDisk (self=)"` raised `DeviceInfo.__init__() got multiple values for argument 'self'` -> `UnknownDevice`; `BlockDevice` `b"FlashDisk (foo bar=)"` raised `Invalid chars in property name: {' '}` -> `UnknownDevice`; consecutive quotes `'' _interfaces=` / `''' _vendor=` overwrote `interfaces`/`vendor`.
  - On `HEAD` (both `HEAD-admin`, `HEAD-client`, and cross-repo `HEAD-admin -> HEAD-client`): **21/21** `DeviceInfo` + `DeviceAssignment` payloads and **3/3** `BlockDevice` payloads (`FlashDisk (self=)`, `FlashDisk (foo bar=)`, `FlashDisk (normal)`) plus all `x\' _vendor=`, `x\\' _vendor=`, `x\\' _interfaces=`, `x\\' _attachment=`, trailing `\`, `\\`, `\\\`, and consecutive-quote payloads round-tripped cleanly with zero overwrites of `_interfaces`/`_vendor`/`_product`/`_attachment`, empty `data` (or intact `{'size': '1048576'}` for `BlockDevice`), and zero `UnknownDevice` fallbacks.
- **Fuzz, exhaustive, malformed, and ReDoS checks (both repos):**
  - 50,000 randomized round-trips (25k biased over `\'=_ a0`, 25k full `ALLOWED_CHARS_PARAM`) + all 3,906 strings of lengths 0..5 over `\'=_ `: **0 failures** in both repos.
  - 18 malformed wire strings (unterminated quote, missing space `a='1'b='2'`, trailing junk, unquoted value, tab/newline separator, trailing unescaped `\`, embedded `\n`/`\x01`/`\x00`, space or `'` in key, bare `=`): all 18 raised `ProtocolError` in both repos.
  - Empty/whitespace payloads (`b""`, `b"   "`, `b" \t\n "`) return `({}, {})`; multi-space separators and space-before-`=` (`a ='1' b ='2'`) match base behavior.
  - ReDoS check on 8 pathological 200 KB inputs (unterminated quotes, 100k `\\` / `\'` / `a\`, 200k `a`, 200k spaces): completed in **0.081s** (`admin`) and **0.082s** (`client`) — strictly linear time (`[^'\\]` and `\\.` are mutually exclusive on their first character).

### 2.3 Upstream + New Tests and Linters

| Check | `BASE` (`origin/main`) | `HEAD` | Verdict |
|---|---|---|---|
| Client `qubesadmin.tests.devices` (`unittest`) | 34 passed (also 34 passed on Commit 1 alone) | 38 passed (+4 new) | PASS |
| Client three-arm (reverted prod + Commit 2 tests) | n/a | 4 failed (`test_012`..`test_015`), 34 passed | PASS |
| Client full `xvfb-run unittest discover` | 910 run: 12 fail, 2 error, 25 skip, 2 xfail | 914 run: identical 12 fail, 2 error, 25 skip, 2 xfail | PASS (0 regressions) |
| Admin `qubes/tests/devices.py` (`pytest`) | 54 passed (also 54 passed on Commit 1 alone) | 58 passed (+4 new) | PASS |
| Admin three-arm (reverted prod + Commit 2 tests) | n/a | 4 failed (`test_022`, `test_023`, `test_031` x2), 54 passed | PASS |
| Admin full per-module `pytest` (43 non-`integ` modules; storage modules run sequentially) | 1122 passed, 2 failed (`api_admin.py::TC_00_VMs::test_notes_set`, `vm/init.py::TC_10_LocalVM::test_000_load`), 125 skipped | 1126 passed, identical 2 failed, 125 skipped (`devices_block.py` 56 passed, `devices_pci.py` 24 passed, `devices.py` 58 passed) | PASS (0 regressions) |
| `black -l80 --check --diff qubes` (admin) | clean | 134 files unchanged | PASS |
| Client formatting & line lengths | client not blackened in CI (per guide) | 0 added lines > 80 chars across all 4 touched files | PASS |
| `pylint` (`qubesadmin` / `qubes`) | client 6 pre-existing import errors; admin 5 pre-existing import errors | identical error sets; targeted `device_protocol.py` + `tests/devices.py` rated **10.00/10** in both repos | PASS |
| `mypy --ignore-missing-imports --exclude tests/` | admin 6 lines, client 214 lines | identical to base; 0 errors in `qubes/device_protocol.py`, 0 new errors in `qubesadmin/device_protocol.py` | PASS |

## 3. Removal-Only Shape Review (C5.5)

1. **Smallest change that fixes the symptom, and whether the diff does only that:**
   Yes. Replacing quote-blind `partition("='")` / `rpartition("' ")` splitting with an anchored escape-aware `PROPERTY_REGEX` loop and minimal lookahead backslash escaping in `serialize_str` / `deserialize_str` is the minimal complete fix. Both production diffs are net **-13 lines** (`+21/-34`), touch only `DeviceSerializer`, and do nothing unrelated.
2. **Owner of the state and every place computing/filtering/scheduling the same thing:**
   `DeviceSerializer` owns property wire framing, quoting/escaping, character validation, and `_`-option routing:
   - `qubesadmin/device_protocol.py`: `PROPERTY_REGEX` (line 73), `unpack_properties` (lines 76-120), `serialize_str` (lines 196-203), `deserialize_str` (lines 206-210).
   - `qubes/device_protocol.py`: `PROPERTY_REGEX` (line 81), `unpack_properties` (lines 84-128), `serialize_str` (lines 204-211), `deserialize_str` (lines 214-218).
   Duplication decreased: `sanitize_str` calls inside `unpack_properties`: **4 on base, 2 on head** in both repos; intermediate `keys`/`values` lists and the three-stage first/loop/last parser were collapsed into one pass. Both repositories intentionally carry identical copies of `device_protocol.py`; no third parser exists in either tree.
3. **Existing helper, constant, or fixture already doing part of it, and what was searched:**
   Searched both repositories (`grep -rn`) for `DeviceSerializer`, `unpack_properties`, `pack_property`, `serialize_str`, `deserialize_str`, `PROPERTY_REGEX`, `partition("='")`, and `rpartition("' ")`. The change reuses `sanitize_str`, `ALLOWED_CHARS_KEY`, `ALLOWED_CHARS_PARAM`, `ProtocolError`, and `pack_property`, and places all new tests in existing fixtures (`TC_00_DeviceCollection` with `self.app.expected_calls` and `self.assertAllCalled()` in client; `TC_02_DeviceInfo` and `TC_03_DeviceAssignment` in admin). No existing helper handles quoted key-value boundaries.
4. **Hunks, branches, and tests to delete:**
   None. Every production hunk is required (and shrinks the module by 13 lines). All 8 new test methods verify distinct observable behaviors (quoted/escaped injection payloads, unterminated-value `UnknownDevice` fallback, `DeviceAssignment` option round-trip, and legacy unescaped-backslash wire behavior), stay within 30-31 test code lines per repo, and all 8 fail when Commit 1 is reverted.
5. **Changes beyond the bug:**
   None beyond the necessary protocol fix. `ut_key.strip()` was retained from base so key-whitespace handling is unchanged; valid non-backslash wire payloads remain byte-identical; no defaults, assignment modes, option precedence, existing test expectations, packaging, or version files were altered. The only intentional behavioral changes are rejecting malformed/unterminated quoted pairs (`ProtocolError` -> `UnknownDevice`) and mixed-version backslash handling for `\\` / `\'` / trailing `\`.

## 4. Independent `style-check` Verification

Command: `/root/.omo/agent/skills/qubes-description-quality/tools/style-check`

- **Commit messages (`--kind commit-msg`):**
  - `repo-client` `d0f39982b5b3e43b7129a7d21beb5fe60ab2bcf3` (49 chars): `0 failures, 0 warnings`
  - `repo-client` `4bce5abc5a80f1fa46f2354201109bdaf4dc3425` (50 chars): `0 failures, 0 warnings`
  - `repo-admin` `1e0ab6499af9dd12460660d747e119d9b675ecbf` (49 chars): `0 failures, 0 warnings`
  - `repo-admin` `27fd04e2a0e8ffc92b02047bbf3e0610404fe790` (50 chars): `0 failures, 0 warnings`
- **Branch shape (`--kind shape --base origin/main`):**
  - `repo-client` (tree `132fbb1f122780e5caa2f5c5e47fe500575d87e3`): `0 failures, 2 warnings`
    - `WARN size` (55 changed non-test lines): 34 deletions and 21 insertions replace a 32-line three-stage splitter with a 12-line single loop plus minimal escaping, shrinking `qubesadmin/device_protocol.py` by 13 lines.
    - `WARN old-tests` (1 line removed in `qubesadmin/tests/devices.py`): expands the import statement at line 30 to import `DeviceInterface`, `Port`, and `VirtualDevice`; no existing test was altered or removed.
  - `repo-admin` (tree `9b0169cc40f77d215731c4599cebd1870b10cbf6`): `0 failures, 1 warning`
    - `WARN size` (55 changed non-test lines): same 34 deletions and 21 insertions replacing the three-stage parser with a single loop, shrinking `qubes/device_protocol.py` by 13 lines.

## 5. Non-Blocking Notes Before Upstream Submission

1. **Live Qubes OS end-to-end proof still required (C4.4 / standing rule 6a):** These trees pass unit, fuzz, and cross-repo in-process tests, but no live dom0/sys-usb package swap test has been run yet; complete that before opening PRs.
2. **PR descriptions:** Document the mixed-version backslash caveats (`old -> new` collapses `\\` and rejects `\'` / trailing `\`; `new -> old` shows doubled backslashes and old clients remain vulnerable until updated) and cross-link the companion PRs (`Requires:` line per `qubes-core-admin-client.md` §6 and `qubes-core-admin.md` §4).
3. **Signing / `Fixes` trailer:** Only push trees whose `git rev-parse HEAD^{tree}` matches `132fbb1f122780e5caa2f5c5e47fe500575d87e3` (`repo-client`) and `9b0169cc40f77d215731c4599cebd1870b10cbf6` (`repo-admin`). If an upstream issue is filed first and a `Fixes QubesOS/qubes-issues#N` line is amended into Commit 1, re-run `style-check --kind commit-msg` and verify `HEAD^{tree}` remains unchanged before OpenPGP signing.
