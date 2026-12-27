# Independent Cross-Family Code & Shape Review (Round 3): W2-2-01 (`QubesOS/qubes-core-admin`)

- **Reviewer:** Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`)
- **Author reviewed:** Claude Sonnet 5.6
- **Target repo (read-only):** `/tmp/deep-races-20261227/fix-w2-2-01-net-fake/repo`
- **Branch:** `fix/net-fake-feature-handlers`
- **Base (`origin/main`):** `8e45f31d198d5e70a991e77ab38395ea60424ada`
- **Commit 1 (production):** `009cfa76cffa5d81ed3197b5201cd9a4d20716a0` (`qubes/vm/mix/net.py`, `+40/-29`, tree `6e8ad5dc75755cffaa35eaa33caceacfd414c0c5`)
- **Commit 2 (tests):** `638dff2aaf57c340ccfef617cc7b321c2469f809` (`qubes/tests/vm/mix/net.py`, `+150/-0`, tree `a7d11ac76f4e7cde98b8582f87f02b5797262d7c`)
- **Reviewed `HEAD^{tree}`:** `a7d11ac76f4e7cde98b8582f87f02b5797262d7c`
- **Shape review verdict:** **`ship`**
- **Verdict:** **`SHIP`**

## Verification Summary (Fresh `/tmp` Scratch Clones)

1. **Commit 1 tree unchanged:** **PASS.** `HEAD~1` is `009cfa76cffa5d81ed3197b5201cd9a4d20716a0` with `HEAD~1^{tree}` `6e8ad5dc75755cffaa35eaa33caceacfd414c0c5`, an exact match with the Round-2 approved Commit 1 tree. Touches only `qubes/vm/mix/net.py`.

2. **Round-2 removal-only cleanup in Commit 2:** **PASS.** Diffing Round-2 tree `afdc16c53debb531c110e367b82822c9f1e22e3f` to Round-3 tree `a7d11ac76f4e7cde98b8582f87f02b5797262d7c` confirms all three requested removals were applied cleanly (`+161/-0` -> `+150/-0`, zero unrelated edits, zero coverage lost):
   - Removed the duplicate `net.fake-ip` set (`"192.168.1.131"`) and repeated `__delitem__("net.fake-ip")` assertion block; the primary `net.fake-ip`, `vm` `ipv6`, and `netvm1` `ipv6` deletion checks remain intact.
   - Removed the duplicate no-op `vm.features["net.fake-ip"] = "192.168.1.128"` assignment in `test_190_net_fake_features`.
   - Removed the nested `patch.object(self.netvm1, "reload_connected_ips")` and the exited-and-reopened `patch.object` blocks in `test_191_net_fake_ip_reloads_connected_ips`, reusing the outer `mock_reload` (with `mock_reload.reset_mock()`) and `is_running=True` patch for both the `provides_network` (`False`/`True`) self-reload loop and the `vm.netvm = None` no-reload check.

3. **`git am` replay:** **PASS.** Replaying `/tmp/deep-races-20261227/fix-w2-2-01-net-fake/patches/0001-Fix-validation-of-net.fake-features.patch` and `0002-tests-validate-net.fake-feature-handlers.patch` onto a fresh detached checkout of `8e45f31d198d5e70a991e77ab38395ea60424ada` succeeded cleanly and reproduced exact trees `6e8ad5dc75755cffaa35eaa33caceacfd414c0c5` (Commit 1) and `a7d11ac76f4e7cde98b8582f87f02b5797262d7c` (`HEAD^{tree}`).

4. **3-arm pytest & neighboring suites** (`PYTHONPATH=<tree>:<tree>/test-packages:/tmp/deep-races-20261227/fix-w2-2-01-net-fake/qubes-core-qrexec QUBES_TEST=1 python3 -m pytest` after `setup.py egg_info` in scratch clones): **PASS.**
   - Arm A (`8e45f31d` + Commit 2 test patch): `2 failed, 13 passed, 1 skipped` (`test_190_net_fake_features` and `test_191_net_fake_ip_reloads_connected_ips` fail as expected without Commit 1).
   - Arm B (Commit 1 `009cfa76` alone): `13 passed, 1 skipped`.
   - Arm C (`HEAD` `638dff2a` = Commit 1 + Commit 2): `15 passed, 1 skipped` (`test_140_netvm` skipped, Dom0-only).
   - Neighboring suites at `HEAD`: `qubes/tests/vm/mix/` (`30 passed, 1 skipped`), `qubes/tests/vm/qubesvm.py -k "ipv6 or qdb or net"` (`9 passed`), `qubes/tests/api_admin.py -k "feature"` (`21 passed`).

5. **Linters, typecheck, and `style-check`:** **PASS.**
   - `python3 -m black -l80 --check --diff --extend-exclude artifacts/ qubes`: `134 files would be left unchanged.`
   - `python3 -m pylint qubes/vm/mix/net.py qubes/tests/vm/mix/net.py`: `10.00/10`, 0 messages, 0 duplicated lines.
   - `python3 -m mypy --ignore-missing-imports --follow-imports=silent qubes/vm/mix/net.py`: `Success: no issues found in 1 source file`.
   - `python3 -m mypy --ignore-missing-imports --exclude tests/ qubes`: 4 pre-existing errors (`dispvm.py:803`, `ext/pci.py:46`, `dochelpers.py:77`, `tools/qubesd.py:33`), identical to base `8e45f31d`, 0 errors in `qubes/vm/mix/net.py`.
   - `style-check --kind commit-msg --repo QubesOS/qubes-core-admin`: Commit 1 `0 failures, 0 warnings` (subject 37 chars); Commit 2 `0 failures, 0 warnings` (subject 43 chars).
   - `style-check --kind shape --git <clone> --base 8e45f31d198d5e70a991e77ab38395ea60424ada`:
     - Commit 1 alone (`6e8ad5dc75755cffaa35eaa33caceacfd414c0c5`): `0 failures, 1 warning` (`WARN size`: 69 changed non-test code lines, `+40/-29`, net `+11` lines; justified to fix all five broken event handlers, handle deletion, reject non-ASCII netmask digits, and reload connected IPs).
     - `HEAD` (`a7d11ac76f4e7cde98b8582f87f02b5797262d7c`): `0 failures, 3 warnings` (`WARN size` justified above; `WARN test-ratio` 103 test lines / 26 non-test lines = 4.0, justified by coverage of all four features, invalid-input matrix, deletion, `property-reset:*` events, `provides_network` self-reload, and `netvm=None`; `WARN test-copy` at `qubes/tests/vm/mix/net.py:432-445` is a token-normalizer artifact on the compact `(feature, value)` rejection table).
   - Git metadata & read-only check: both commits authored/committed by `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` with no `Co-authored-by` or `Signed-off-by` trailers; `/tmp/deep-races-20261227/fix-w2-2-01-net-fake/repo` remains clean and unmodified (`HEAD` `638dff2aaf57c340ccfef617cc7b321c2469f809`, `HEAD^{tree}` `a7d11ac76f4e7cde98b8582f87f02b5797262d7c`).

## Removal-Only Shape Check (C5.5)

1. **Smallest change for the symptom:** Yes. Production diff is `+40/-29` (net `+11`) in one file; test diff is `+150/-0` with the Round-2 redundancies removed.
2. **State owner and duplicated logic:** Owner is `NetVMMixin` (`qubes/vm/mix/net.py`); zero duplicated production or test blocks remain.
3. **Reuse of existing helpers/fixtures:** Reuses `@qubes.events.handler(...)`, `qubes.exc.QubesValueError`, `.format()`, `TC_00_NetVMMixin`, `self.setup_netvms(vm)`, and one shared `mock_reload`/`check_rel` fixture.
4. **Anything left to delete:** None.
5. **Changes beyond the bug:** None.

**Final Verdict:** **`SHIP`** (exact approved `HEAD^{tree}`: `a7d11ac76f4e7cde98b8582f87f02b5797262d7c`; Commit 1 tree: `6e8ad5dc75755cffaa35eaa33caceacfd414c0c5`).
