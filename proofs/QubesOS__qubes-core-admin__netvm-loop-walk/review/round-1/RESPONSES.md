# RESPONSES to council round 1 (plan), PERF-QUBESD-START-MORE-netvmloop

Critic: openai/gpt-6.3-astra. Author: anthropic/claude-opus-5-5.

## Blocking
1. "A changes the global default setter without testing an indirect loop through the proposed default". Accepted:
   commit 1 (passes on main) adds a test beside test_110 and test_111 in TC_90_Qubes: qube A uses the default netvm,
   qube B (provides network) uses A explicitly; setting default_netvm to B raises QubesPropertyValueError and leaves
   the old default; setting it to an independent net qube works.
2. "The test proposed for the final commit does not establish the performance property". Accepted: the final test
   makes iteration over app.domains raise and checks that the load check and the netvm setter still give their
   answers (a loop found, a valid chain kept), so any replacement that enumerates the qubes fails it, as main does.
   The unrelated-cycle behaviour test stays once, in commit 1. Three arms recorded.

## Non-blocking
- Helper in qubes/vm/mix/net.py, callable from qubes/app.py; validation, exceptions, event guards and logging stay in
  the callers: accepted.
- GUI precedent differs (return False on an unrelated cycle, stop at a qube without netvm, keep the setter's default
  filter): accepted; the helper does both, and _setter_default_netvm keeps its property_is_default filter.
- Public collection method, both load diagnostics and the reset path through _setter_netvm() kept: accepted.
- Test placement and commit split: accepted.
- Proof: accepted (statistic and min-max per arm, restarts and offline loads labelled, lint).
- Wording notes ("net qube" in prose, chain length measured not bounded, no unmeasured estimate for C): accepted.
