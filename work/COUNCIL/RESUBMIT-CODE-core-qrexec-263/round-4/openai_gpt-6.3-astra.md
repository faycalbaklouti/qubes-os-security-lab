BLOCKING: none

NON-BLOCKING:
- Smallest fix | Use the resolved RemoteVM's name in the transport argument. The diff does only that and adds regression coverage.
- State ownership | `AllowResolution.target` holds the resolved target at `qrexec/policy/parser.py:762`. `execute()` reads it at line 783, looks up its entry at line 825 and builds the transport service once at lines 849–850. Line 856 correctly preserves the caller's original target. No duplicate computation, filtering or scheduling.
- Existing helpers and fixtures | I searched for `transport_rpc`, `uuid_to_name`, `AllowResolution`, `patch_system_info`, `gen_req` and existing RemoteVM assertions. `get_system_info()` at `qrexec/utils.py:169–175` already supplies the name for both name and UUID keys. Calling `uuid_to_name()` would repeat the UUID lookup. Both tests reuse `ParserTestCase` at `qrexec/tests/policy/parser.py:229–240`.
- Deletions | None. `test_135` at `qrexec/tests/policy/parser.py:2732–2750` covers the reported prompt failure. `test_136` at lines 2752–2773 catches a raw UUID reaching the transport, which the prompt test misses. Both assert observable policy replies, not guards. Keep the repeated expected replies, consistent with `test_124`, `test_128` and `test_134`.
- Behaviour beyond the reported prompt | Redirects and direct UUID requests also send the resolved name to the relay. This follows the destination lookup contract in `doc/qrexec-remotevm.rst:113–120`. No operators, defaults, other policy branches or existing tests change.
- Reviewed tree | `ce404c673990757b8aa7b1de00735face6451a8a` matches the supplied patch. `git diff --check` passed. The supplied test results distinguish the exact tree's parser tests from the live run of the equivalent change on 4.3.15.

CHOICE: n/a

VERDICT: ship
