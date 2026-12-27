# Independent Cross-Family Shape Review: QubesOS/qubes-core-admin#1011

- Repository: `QubesOS/qubes-core-admin` (`lab host:/tmp/rev-core-admin-1011-20261226/repo`)
- Base commit: `8e45f31d198d5e70a991e77ab38395ea60424ada`
- Fix commit (1/2): `4502d5984d29684332b10368bffb3ff20ee29260` (unsigned, `qubes/vm/mix/net.py` only)
- Test commit / HEAD (2/2): `50d8e30f16439ec0681c3f0ba27f3b80566f87c8` (unsigned, `qubes/tests/vm/mix/net.py` only)
- Verified tree (`git rev-parse HEAD^{tree}`): `04b099b06fd53eb3d9a6e5cba2d4160695992b0d`
- Code author model: `openai/gpt-6.3-astra` (with `claude-sonnet-5-6` / `claude-sonnet-5-5` drafts recorded in notes)
- Shape reviewer model: `ai-gateway/gemini/gemini-4-carbon`
- Guides read: `qubes-code-quality/references/repos/qubes-core-admin.md`, `references/families/core-admin.md` (`2026-12-27T03:07:53Z`)
- Verdict: `SHIP` (0 blocking points)

## Maintainer Request Checked

`@ben-grande` requested changing the error message to start with `"IP address already in use by a qube connected to {!s}".format(self.netvm)` and adding a hint to run `qvm-ls --prefs <ip|ip6>=<addr>` (dynamically choosing `ip` or `ip6`) in the interface qube, without leaking the conflicting qube's name.

## Five Shape-Review Questions (C5.5)

1. Smallest change that fixes the symptom, and whether the diff does only that:
   `NetVMMixin.on_domain_pre_start` (`qubes/vm/mix/net.py:764-789`, +27 lines) checks `("ip", self.ip)` and `("ip6", self.ip6)` in a single pass over `self.netvm.connected_vms`, skipping `self`, `None` addresses, non-matching peers, and halted peers (`vm.is_halted()`), and raises `qubes.exc.QubesVMError` with the exact requested message and dynamic `qvm-ls --prefs {!s}={!s}` hint. `TC_00_NetVMMixin.test_190_start_with_ip_in_use` (`qubes/tests/vm/mix/net.py:408-440`, +34 lines) tests both `ip` and `ip6` collisions and the allowed control cases in one parameterized loop. Nothing else is changed (`2 files changed, 61 insertions(+)`).

2. Owner of the state and duplication audit:
   `NetVMMixin` (`qubes/vm/mix/net.py`) owns `ip` (`132-137`), `ip6` (`139-144`), `netvm` (`147-156`), `connected_vms` (`259-265`), and per-IP firewall/QubesDB setup (`744-762`, `791-800`), while `QubesVM.start` (`qubes/vm/qubesvm.py:1578`) fires `domain-pre-start` before storage activation and `domain-pre-spawn`.
   - Peer IP collision check on startup: `0` places on base `8e45f31d198d`, `1` place on HEAD (`qubes/vm/mix/net.py:764-789`).
   - MRO method-name check: `git grep "def on_domain_pre_start"` confirms no collision in `QubesVM` or its mixins (`qubes/vm/mix/dvmtemplate.py:125` uses private `__on_domain_pre_start`; `backup_restore.py` and `pci.py` are `Extension` subclasses outside `QubesVM`'s MRO).
   - Test duplication check: `test_190_start_with_ip_in_use` loops once over `(("ip", vm.ip), ("ip6", vm.ip6))` with `self.subTest(prop=prop)` rather than duplicating IPv4 and IPv6 assertions. `style-check --kind shape` reports `27` changed non-test code lines, `26` test code lines for `15` non-test lines, `0 failures, 0 warnings`.

3. Existing helpers, constants, and fixtures reused (and what was searched):
   Searched the repository for `domain-pre-start`, `on_domain_pre_start`, `connected_vms`, `is_halted`, `QubesVMError`, and `qvm-ls`. The change reuses:
   - `@qubes.events.handler("domain-pre-start")`, `self.netvm.connected_vms` (`qubes/vm/mix/net.py:259`), `vm.is_halted()` (`qubes/vm/qubesvm.py:3057`), and `qubes.exc.QubesVMError` (`qubes/exc.py:82`).
   - In `qubes/tests/vm/mix/net.py`: `TC_00_NetVMMixin`, `self.get_vm()`, `self.setup_netvms(vm)`, `self.nonetvm`, `self.netvm1`, `self.netvm2`, `@patch("qubes.vm.qubesvm.QubesVM.is_halted", return_value=False)` (matching sibling `test_180_shutdown` at line 387), and `del` on Qubes properties to reset defaults between subtests.

4. Anything to delete (hunks, branches, or tests):
   Nothing to delete. Note that `if vm.is_halted(): break` (`qubes/vm/mix/net.py:780-781`) exits only the inner `pairs` loop for that halted peer and continues checking subsequent peers in `self.netvm.connected_vms` (independently verified with a halted colliding peer preceding a running colliding peer).

5. Changes beyond the requested scope:
   None. No changes were added to property setters, `qvm-clone`, simultaneous-start locking, packaging, or other modules.

## Verification Checklist

- Tree hash and commit separation:
  - `git rev-parse HEAD^{tree}` verified as `04b099b06fd53eb3d9a6e5cba2d4160695992b0d`.
  - Commit 1 (`4502d5984d29684332b10368bffb3ff20ee29260`, tree `5fa9f2d83ea040f9c469f00f7015c2cd1a35e9ad`) touches only `qubes/vm/mix/net.py` and independently passes `black -l80 --check`, `pylint qubes/vm/mix/net.py`, and `pytest qubes/tests/vm/mix/net.py` (`13 passed, 1 skipped`).
  - Commit 2 (`50d8e30f16439ec0681c3f0ba27f3b80566f87c8`, tree `04b099b06fd53eb3d9a6e5cba2d4160695992b0d`) touches only `qubes/tests/vm/mix/net.py`, passes `black -l80 --check`, `pylint`, and `pytest` (`14 passed, 1 skipped` in `net.py`; `118 passed, 8 skipped` across `net.py` and `qubesvm.py`), and fails when `qubes/vm/mix/net.py` is reverted to base `8e45f31d198d` (three-arm verified).
- Style and linters:
  - 80-column `black`: `black -l80 --check --diff qubes/vm/mix/net.py qubes/tests/vm/mix/net.py` exits 0; maximum added line length is <= 80 columns (`0` lines over 80).
  - `.format()` matching file: `qubes/vm/mix/net.py` uses `.format()` (`13` occurrences, `0` f-strings) and `qubes/tests/vm/mix/net.py` uses `.format()` (`2` occurrences, `0` f-strings); both added hunks use `.format()` with `{!s}`.
  - `pylint`: `pylint qubes/vm/mix/net.py qubes/tests/vm/mix/net.py` exits 0 with 0 warnings and no `# pylint: disable=` pragma needed (`_event, **_kwargs`).
  - `mypy`: `mypy --ignore-missing-imports --exclude tests/ qubes` matches base `8e45f31d198d` identically (0 diagnostics in `qubes/vm/mix/net.py`).
- Commit messages and author headers:
  - Both commits have Author and Committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and no `Co-authored-by` or tool trailers.
  - Fix subject (`Refuse to start a qube with an IP in use on its netvm`, 53 chars) is capitalized, imperative, unprefixed, <= 60 chars; body wraps at <= 69 chars and ends with `Fixes QubesOS/qubes-issues#11365`.
  - Test subject (`tests: check starting a qube with an IP in use`, 46 chars) uses `tests:` with lowercase after the prefix per `qubes-core-admin.md` section 5; body wraps at <= 72 chars and ends with `QubesOS/qubes-issues#11365` (`style-check` exits 0, `0 failures, 0 warnings`).
- Zero leaked qube name & IPv4/IPv6 coverage:
  - `QubesVMError(self, ...)` binds `self` (the starting qube) and formats only `(self.netvm, prop, addr)` from `self`. Neither the conflicting peer's name nor any attribute unique to it appears in the exception; `assertNotIn(other.name, str(error.exception))` verifies this for both `ip` (`10.137.0.1`) and `ip6` (`abcd:efff::1`).

## Blocking and Non-Blocking Points

- Blocking points: None (`0`).
- Non-blocking notes:
  1. `style-check --kind commit-msg` on the fix commit reports one `WARN S11 dash_semicolon` on `--` in line 5 because the body names the literal CLI flag `qvm-ls --prefs`; the double hyphen is an option name, not dash punctuation, so keeping `qvm-ls --prefs` literal is right.
  2. As documented in `proof/metadata.json`, verification on `lab host` covers unit tests, three-arm failure/revert runs, `black`, `pylint`, `mypy`, and clean patch application against `v4.3.51`, without a live dom0 RPM install test in this staging directory.
