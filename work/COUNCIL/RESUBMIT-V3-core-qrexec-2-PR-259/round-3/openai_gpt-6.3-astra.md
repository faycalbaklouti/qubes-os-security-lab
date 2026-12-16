BLOCKING: none

NON-BLOCKING:
- The smallest safe fix is to retain the one-second poll timeout only while incomplete triggers remain, while preserving SIGTERM delivery to the agent and its children. | The production diff does only that.
- `expire_trigger_clients()` owns expiry and reports surviving clients at `agent/qrexec-agent.c:847–867`. `main()` consumes that result at `:1082,1098–1099`. The descriptor scans at `:1092–1095,1134–1146` depend on vchan space; expiry must not. | Keep the existing expiry scan and its clock-error return. No second timer or expiry calculation was added.
- `sigterm_handler()` records delivered signals at `agent/qrexec-agent.c:770–773`; `main()` handles delivered and pending signals at `:1058–1069,1075–1077`. `handle_new_process()` restores SIGTERM delivery in the child at `agent/qrexec-agent-data.c:343–347`. | Keep both termination paths and the child unblock. The reported removal tests distinguish their effects.
- Searched for `ppoll_vchan`, `TRIGGER_CLIENT_TIMEOUT`, signal-mask helpers, `/proc` readers and context-switch counters. `libqrexec/txrx-vchan.c:32–49` already handles buffered data. `qrexec/tests/socket/agent.py:449–458,581–613` already covers expiry and provides `trigger_service()`. The `execute()` fixture at `:1400–1414` connects the target before returning. | Keep the separate data-process setup: it must sample the child before that connection.
- The mask assertion at `qrexec/tests/socket/agent.py:259` checks the mechanism, but `:260–266` independently checks shutdown before acceptance. The child mask at `:396–401` checks observable inheritance. The idle test at `:200–232` measures actual wakeups. | Delete no test. The repeated refusal exchange establishes that startup has finished. The additional setup accounts for the test-size and duplication warnings.
- The five-second expiry threshold, comparison operators, protocol, configuration defaults and existing tests are unchanged. Idle polling and SIGTERM masking are the intended changes. | Tree `d1bfa463b9bd73502b58fed8db80ed5c38e274de` matches the requested head. The supplied responses report passing socket and sanitizer runs but leave live verification outstanding. This verdict covers patch shape only.

CHOICE: n/a

VERDICT: ship
