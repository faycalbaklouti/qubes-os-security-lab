1. The smallest fix is to build the transport service at `qrexec/policy/parser.py:849` from the resolved target's name instead of from `request.target`. The diff does only that. It changes one production line and adds two tests. One test covers the reported prompt case with `@default` (`test_135`). The other covers the only case where reading `name` rather than `target` matters, a redirect by `uuid:` (`test_136`). The reported mutant results confirm this: `{target}` fails only `test_136`.

2. `AllowResolution.execute()` owns the state, in its RemoteVM branch at `qrexec/policy/parser.py:839-862`. `self.target` is the resolved target and `target_info` (`:825`) is its system-info entry. The transport service is built in one place only, `parser.py:849-850`. `requested_target=` at `:856` still uses `request.target`, and it should: it carries a different value, the target the caller asked for. Nothing in the diff computes, filters or schedules the service a second time, and no other file builds `transport_rpc+...` (searched `transport_rpc` in the whole tree; hits are only `parser.py:843,847,849`, the test fixture and `doc/qrexec-remotevm.rst`).

3. I searched for `uuid_to_name`, `["name"]`/`['name']`, `transport_rpc`, `RemoteVM`, the `test-remotevm1`/`test2-remotevm2` fixture names and the test numbers `test_08[7-9]` and `test_1[23]x`:
   - `uuid_to_name()` (`qrexec/utils.py:143`) does part of the job. Calling it would repeat a lookup whose result `target_info` already holds. The diff correctly reads `target_info['name']`, which `get_system_info()` sets on every entry (`utils.py:171`). The same idiom appears at `parser.py:1874`.
   - The fixtures `_SYSTEM_INFO` and `patch_system_info()` (`tests/policy/parser.py:137-220`, which adds `name` and the `uuid:` keys) are reused unchanged.
   - `gen_req()` and `StringPolicy` are reused the same way.
   - The `"""\` plus indented-UUID policy literal copies `test_087` to `test_089` (`:2065-2106`).
   - The seven-line expected answer copies `test_124`, `test_128` and `test_134`.

4. Nothing needs deleting:
   - Both tests check behaviour, namely the `service=` line of the executed answer, not a guard.
   - `test_135` is the issue's case.
   - `test_136` is the only test that pins `name` over `target` and the redirect wording in the commit message.
   - No hunk adds a branch, helper, comment or fixture change.
   - The test-copy warning is the class's own idiom for `execute()` tests, not new duplication.

5. Nothing changes beyond the bug:
   - No operators, defaults or public interfaces change.
   - No existing test changes.
   - For a plain request by name, `request.target == target_info['name']`, so the output is byte-identical (test_124, test_128 and test_134 pass unchanged).
   - Behaviour changes only where the resolved target differs from the requested string: an `ask` choice, an `allow target=` redirect, and a request given as `uuid:<RemoteVM>`. That last case now passes the name, which is what the relay looks up (`doc/qrexec-remotevm.rst:119`). The commit body says so.
   - `requested_target=` and the `AccessDenied` messages that use `self.target` (`:842`, `:844`) are untouched.

BLOCKING: none

NON-BLOCKING:
- `parser.py:849` is exactly 80 columns. | No change; it is inside `.pylintrc` `max-line-length=80`, and black leaves it as it is.
- `test_136` redirects across two relays (`test2-remotevm2` is behind `test2-relayvm2`, the target behind `test-relayvm1`), so it shows only the transport argument, not two RemoteVMs behind one relay. | No change to the tree. The PR text should say the same-relay case is covered only by the live run, as the round 2 record already says.
- The redirect-by-`uuid:` and `uuid:` request cases now give the relay the name instead of a `uuid:` string. This is the intended change. | Keep it listed as a changed behaviour in the PR text, not under "unchanged".

CHOICE: n/a

VERDICT: ship
