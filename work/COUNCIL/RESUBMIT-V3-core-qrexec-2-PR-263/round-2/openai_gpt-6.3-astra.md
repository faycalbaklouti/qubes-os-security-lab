BLOCKING: none

NON-BLOCKING:
- Smallest fix | Use the resolved RemoteVM’s name in the transport service. The only production change does exactly that.
- State ownership | `AllowResolution` stores the resolved target at `qrexec/policy/parser.py:762`. Its `execute()` method looks up that target at line 825 and constructs the transport service once at line 849. No duplicate computation, filtering or scheduling.
- Existing helpers and fixtures | Searched for `transport_rpc`, `target_info`, `uuid_to_name`, `gen_req` and RemoteVM tests. `get_system_info()` supplies the canonical name and UUID alias at `qrexec/utils.py:169-173`. Another `uuid_to_name()` lookup would be redundant. Both tests reuse `patch_system_info()` and `ParserTestCase.gen_req` at `qrexec/tests/policy/parser.py:210-240`.
- Deletions | Keep both tests at `qrexec/tests/policy/parser.py:2732` and `:2752`. The first checks prompt selection from `@default`. The second catches a fix that passes the resolved UUID instead of the name. Both assert observable output rather than a guard. Delete no hunks or branches.
- Scope | Only the RemoteVM destination embedded in `service=` changes. `requested_target` retains the caller’s input. Relay selection, operators, defaults, argument forwarding and existing tests remain unchanged.

CHOICE: n/a
VERDICT: ship
