1. Schedule the existing rule-expiry timer from `Firewall.load()` and `Firewall.clone()`, load each domain's firewall on `domain-load`, and let `_expire_rules()` drop expired rules via `save()` without reloading `firewall.xml`. The diff stays closely within that scope, adding only two necessary side-effect guards (`self.vm not in self.vm.app.domains` so timers scheduled on short-lived disposables do not error after cleanup, and `except Exception` in `on_domain_load_firewall` so a corrupt or R3 `firewall.xml` does not abort `Qubes.load()`) plus the forced 3-line repair to the broken existing `test_006_auto_expire_rules`.

2. `qubes.firewall.Firewall` (`qubes/firewall.py`) owns rule state and expiry scheduling; `NetVMMixin` (`qubes/vm/mix/net.py:776-791`) only owns lazy initialization and triggering load on `domain-load`.
   - Expiry filtering in the diff: one place — `Firewall.save()` at `qubes/firewall.py:528-536` (using the pre-existing `rule.expire.expired` check; untouched pre-existing checks in `Rule.rule`, `Rule.api_rule`, and `Firewall.qdb_entries` remain).
   - Nearest-expiry computation in the diff: one place — `Firewall._schedule_expire_rules()` at `qubes/firewall.py:559-562`.
   - Timer scheduling in the diff: one place — `Firewall._schedule_expire_rules()` at `qubes/firewall.py:563-569`, called from `Firewall.clone()` (`:483`), `Firewall.load()` (`:503`), and `Firewall.save()` (`:553`). `save()` traverses `self.rules` twice (once to filter/serialize, once in `min()` inside `_schedule_expire_rules()`), without duplicating either computation.
   - Timer firing and QubesDB notification trigger: one place — `Firewall._expire_rules()` (`:512-519`) delegates to `Firewall.save()` (`:552`).

3. Searched `qubes/` for `.firewall`, `Firewall(`, `domain-load`, `call_later`, `call_at`, `not in .*domains`, `except Exception`, `.close(`, `TemporaryDirectory`, `mkdtemp`, `qubes_base_dir`, `assertLogs`, and private method calls in `qubes/tests/`.
   - Existing helpers/idioms already reused by the diff: `Firewall.save()` (`qubes/firewall.py:521`), `Expire.expired` (`qubes/firewall.py:243`), `loop.call_later(...)` (`qubes/firewall.py:563-569`, from commit `5e89b232`), `if self not in self.app.domains:` (`qubes/vm/qubesvm.py:1551`, `qubes/vm/dispvm.py:1157`), `except Exception ... # pylint: disable=broad-except` (`qubes/app.py:1915`, `qubes/vm/qubesvm.py:1885`), `vm.log.warning("Cannot ...: %s", e)` (`qubes/vm/qubesvm.py:1363`), `TC_10_Firewall` with `TestVM`/`TestApp`/`TestVMM` (`qubes/tests/firewall.py:40-58,475`), `QubesVMTestsMixin.get_vm()` (`qubes/tests/vm/mix/net.py:411`), and `tempfile.TemporaryDirectory()` + `patch("qubes.config.qubes_base_dir", tmpdir)` (`qubes/tests/vm/qubesvm.py:3433-3435`).
   - No other existing helper or test fixture in the repository duplicates remaining work in this diff.

4. No hunk, branch, or test should be deleted: every non-test line is required by the bug, by Marek's review (`https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892618763` and `https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892909983`), or by preventing crashes on removed disposables and invalid `firewall.xml` files (`qubes/app.py:1521` has no exception handler around `domain-load`, and commit `941527f1` made R3 version-1 files raise `QubesVMError`).
   - Tests that exercise a guard rather than the primary end-to-end behaviour:
     - `qubes/tests/firewall.py:667-675` (`test_010_auto_expire_removed_vm`) exercises the `self.vm not in self.vm.app.domains` guard directly by invoking private `fw._expire_rules()` in offline mode with no expiring rule, rather than scheduling a timer via `load()` or `clone()` and letting the loop fire after removal. Deleting it would leave `qubes/firewall.py:515-516` uncovered.
     - `qubes/tests/vm/mix/net.py:410-427` (`test_190_domain_load_firewall_broken`) exercises the `except Exception` guard on a broken `<firewall version="3"/>` file rather than a valid `firewall.xml` scheduling expiry via `domain-load`. Its `assertLogs` check still fails on unmodified `main` and is the only test verifying `on_domain_load_firewall` is wired to `domain-load` and leaves `self._firewall` unset (fail-closed) after an error; deleting it would leave `qubes/vm/mix/net.py:782-791` untested.

5. Changes beyond the bug:
   - Operators and defaults: none (`Expire.expired` keeps strict `<`; `Firewall.policy`, `load_defaults()`, XML format, and `TestVMM.offline_mode = True` are unchanged).
   - Public behaviour:
     - `Firewall.save()` now removes expired rules from `self.rules` in memory before writing the file (`qubes/firewall.py:528-536`), matching Marek's request (`https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892618763`); if `replace_file()` fails, expired rules have already been pruned from `self.rules`.
     - `Firewall._expire_rules()` no longer reloads `firewall.xml` before saving, so manual on-disk edits while `qubesd` is running are overwritten by in-memory `self.rules` on the next expiry (matching `admin.vm.firewall.Set`).
     - A disposable whose cloned temporary rule expires now gets a `firewall.xml` written in its directory by `save()`, where previously it had none unless edited.
     - `domain-load` now eagerly loads `vm.firewall` for every `QubesVM` (even in `offline_mode=True`, where no timer is scheduled), logging a warning on broken files instead of deferring errors silently until first use, and scheduling timers if an online `qubes.Qubes()` instance is loaded outside `qubesd`.
     - A removed qube whose pending expiry timer fires now returns silently instead of raising `QubesException` on the missing directory.
   - Existing tests:
     - `qubes/tests/firewall.py:55` adds `self.app.domains = [self]` to `TestVM.__init__` so `_expire_rules()` works with the existing fixture.
     - `qubes/tests/firewall.py:579,589,593` updates `test_006_auto_expire_rules` (offline mode off, epoch timestamp instead of `loop.time()`, shallow copy of `rules`). This is forced because `save()` pruning expired rules breaks the old 1970 timestamp immediately, and the fixed test fails on unmodified `main` (meeting `https://github.com/QubesOS/qubes-core-admin/pull/859`).

BLOCKING: none

NON-BLOCKING:
- `qubes/tests/firewall.py:667-675` (`test_010_auto_expire_removed_vm`) calls private `_expire_rules()` directly in offline mode with no expiring rule | Leave as-is if keeping minimal (private-method tests are already common across `qubes/tests/`), or have it exercise removal after scheduling an expiring rule if touched again.
- `qubes/tests/vm/mix/net.py:425-427` (the final `assertRaises(QubesVMError)` block of `test_190_domain_load_firewall_broken`) passes on unmodified `main` on its own | Acceptable to keep because it guards against `on_domain_load_firewall` caching default rules after catching a load error, and the test as a whole fails on `main` at line 423.

CHOICE: n/a
VERDICT: ship
