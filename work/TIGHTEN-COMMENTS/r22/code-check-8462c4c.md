# Code check for the history sentence (Claude Opus 5.5, 14 Dec 2026, lab clone of QubesOS/qubes-core-qrexec)

- 8462c4cb (Marek Marczykowski-Górecki, 19 Aug 2019) "policy: fix dropped call argument" changes only qrexec/policy/parser.py: the command becomes 'QUBESRPC {request.service}{request.argument} ...' and '{user}:QUBESRPC {request.service}{request.argument} ...'. First tags containing it: R4.1.0-rc1, R4.1.0.
- At 8462c4cb, qrexec/tools/qrexec_policy_exec.py lines 131-135:
      try:
          i = args.service_and_arg.index('+')
          service, argument = args.service_and_arg[:i], args.service_and_arg[i:]
      except ValueError:
          service, argument = args.service_and_arg, '+'
  and line 140 passes them to parser.Request(service, argument, ...). git blame: 554f0a9d (Wojtek Porczyk, 9 Feb 2019).
- At 8462c4cb, parse_service_and_argument (parser.py L80) has one caller, parser_compat.py:62, for legacy policy file names; so the round-3 link to parser.py#L80-L98 was wrong.
- At af105736, daemon/qrexec-daemon.c lines 1227-1230 hold the comment "If there was no service argument, pretend that an empty argument was provided by appending "+" to the service name."; the VM command is built at 1262-1266 and sent by qrexec_execute_vm at 1269-1275.
- The qrexec documentation (execution.html) says the command "is constructed by qrexec-daemon (for Qubes OS R4.2 and up) or the policy engine (R4.1 and below)", and in the section "Qubes RPC service execution": "VM => VM calls insert an empty argument if no argument is provided."
