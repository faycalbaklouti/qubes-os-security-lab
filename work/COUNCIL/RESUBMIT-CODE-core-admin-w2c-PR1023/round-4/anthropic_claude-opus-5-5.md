1. The smallest fix is to refuse `qubes.FeaturesRequest` once the `/features-request/` key list goes past a fixed bound, before any value is read. The diff does only that. It adds one module constant, one `self.enforce()` after `untrusted_qdb.list()`, and two tests. Nothing else changes. Upstream main (a9419362) has not touched `qubes/api/misc.py` or `qubes/tests/api_misc.py` since d6f47cb4, so nobody else has fixed this already.

2. `QubesMiscAPI.qubes_features_request()` owns the state (`qubes/api/misc.py:42`). It is where the qube's key list enters qubesd, and it calls `self.app.save()`. The count is computed and checked in one place only, `qubes/api/misc.py:60-63` (`len(keys) <= MAX_REQUESTED_FEATURES`). The limit is defined once, at `qubes/api/misc.py:32-33`. The tests read the module constant (`qubes/tests/api_misc.py:153` and `:169`) and don't copy the number. `supported_rpc()` (`qubes/ext/supported_features.py:77-106`) filters the request but doesn't count it, and the diff doesn't touch it. Nothing in the diff schedules anything.

3. I searched `qubes/` for `MAX_*` and `*_MAX` constants, for `len(...) <= / >` checks in `qubes/api/*.py`, for the `enforce`, `enforce_arg`, `validate_number` and `fire_event_for_filter` helpers, and for the payload buffer limit (`qubes/api/__init__.py:416`). No existing constant or helper bounds a QubesDB key list. The buffer limit covers only the qrexec payload, and this call's payload is empty. The diff reuses the handler's own `self.enforce(cond, reason=...)` idiom (`qubes/api/misc.py:76-79`). The tests reuse the module's `configure_qdb` and `call_mgmt_func` fixtures and the `.format()` style of the file. A module-level constant matches `qubes/backup.py:58-62`.

4. I would delete nothing.
   - `test_004` (`qubes/tests/api_misc.py:150-164`) tests behaviour. It checks the refusal, that nothing is saved, and that only `list()` is called, which is the "before reading any value" claim in the commit message. It is the only test that fails without the `enforce()` call (unit-arms M1).
   - `test_005` (`:166-174`) guards the exact boundary on the accepted side, not a new user-facing behaviour. It is the only test that catches a `<` mutation (unit-arms M2), costs 9 lines, and has no maintainer comment against it.
   - The comment at `qubes/api/misc.py:32` partly repeats the commit message but explains why the number is 1024. That is acceptable.

5. Beyond the bug:
   - Public behaviour: a request with more than 1024 features now fails with `ProtocolError("Too many features requested")`. qubesd logs it and stores none of the features, as the lab run shows.
   - Nothing changes for requests of 1024 features or fewer. On the lab, the template's 70-feature request stores the same 42 `supported-rpc.*` features as stock, and a 1024-feature request is accepted.
   - Policy, defaults, other API methods and existing tests are unchanged. 23 tests pass on the branch.

All three round-3 blocking points are resolved. G1: the 16 s and "over 1 MB" figures match `features-mainbase.log` (16.70 s; 1,266,328 − 77,438 = 1,188,890 bytes). G2: `supported_rpc()` sets the features and the handler calls `self.app.save()`, as the message now says. O1: the lab run used package 4.4.1-1.pr1023f. Its installed `misc.py` sha256 (bb512bf8…cc5e) equals the branch file I hashed in `new-1023` at tree 0fb89e09. The patch file's diff is identical to `git diff d6f47cb4 HEAD` on that tree.

BLOCKING: none

NON-BLOCKING:
- `qubes/tests/api_misc.py:166-174` `test_005_features_request_max` tests the boundary, not a new behaviour | Keep it, since it is the only test that catches the `<=` to `<` mutation. Drop it only if a maintainer asks.
- `qubes/api/misc.py:32` comment "Templates request fewer than 100 features in one call." repeats the commit message | Keep it; it is the one place in the code that says why 1024 has headroom.
- style-check WARN test-copy at `qubes/tests/api_misc.py:155-162` | No change. The test copies the assertion shape of `test_002` and `test_003` on purpose, and a shared helper would mean editing those existing tests. Put the one-sentence answer to the warning in the queue note.
- black was not available on this host, so I did not run it again | The round-2 black pass was on the same tree 0fb89e09. Re-run it before the push if CI cannot be relied on.

CHOICE: n/a

VERDICT: ship
