BLOCKING: none

NON-BLOCKING:
- Smallest fix | Keep the one-second timeout only while a trigger request is incomplete, preserving SIGTERM handling when the agent waits indefinitely. The production diff does only that.
- State ownership | `agent/qrexec-agent.c:846-866` computes whether any client survives expiry. `main()` consumes that result at `:1081` and selects the timeout at `:1097-1098`. The existing descriptor filter at `:1091-1094` cannot replace the expiry check because it runs only when the control channel has space.
- Signal ownership | `agent/qrexec-agent.c:1057-1062` blocks SIGTERM outside polling, and `:1074-1076` handles a pending signal before another iteration. `agent/qrexec-agent-data.c:329,343-347` restores delivery in the child. These serve distinct purposes.
- Existing helpers | I searched for `ppoll_vchan`, `TRIGGER_CLIENT_TIMEOUT`, signal-mask operations, `open_logger`, and socket fixtures. `libqrexec/txrx-vchan.c:32-49` already accepts the timeout pointer. `do_exec()` and `wait_for_session_maybe()` clear their masks, but `libqrexec/open_logger.c:25-32` does not. Keep the child unblock.
- Tests and deletions | Delete no hunks, branches or tests. `qrexec/tests/socket/agent.py:199-236` measures idle wakeups, and `:238-265` checks observable shutdown behaviour. `:373-406` checks the child's signal mask directly rather than logger termination. It caught the missing unblock in `259-guard2.log`. The existing `execute()` fixture at `:1405-1419` connects too early to inspect that mask.
- Scope | The five-second expiry, comparison operators, protocol, defaults and existing tests remain unchanged. The shared child path also unblocks SIGTERM for fork-server children (`agent/qrexec-fork-server.c:100`), whose parent does not itself block it.
- Verification | Confirmed tree `53fa0f1683ae4854f4da798a66b623ac0db373d8`. The shape check returned zero failures and three warnings: test size and two repeated setup sequences. The refusal establishes that startup finished; the command setup permits inspection before connection. The recorded suite passed 407 tests, including 81 agent tests in a separate sanitizer run.

CHOICE: n/a

VERDICT: ship
