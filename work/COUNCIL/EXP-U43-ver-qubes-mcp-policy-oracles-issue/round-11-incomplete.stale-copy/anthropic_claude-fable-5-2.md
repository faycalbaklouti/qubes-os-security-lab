BLOCKING: none

None of the six changes introduced an error. I checked each against the traces, the proof page, `tests/test_policy.py` at `9bf3b7d`, Qubes' `90-default.policy` and the Whonix addon:
- **"a refused call"**: correct for every caller the lead leaves in scope, since stopped and held callers are excluded in the first paragraph and no other deny involved carries `notify=no`.
- **"as Whonix workstation qubes are"**: correct; [the addon](https://github.com/QubesOS/qubes-core-admin-addon-whonix/blob/main/qubeswhonix/__init__.py) adds `anon-vm` only for the `whonix-ws` feature, and gateways get `anon-gateway`.
- **"the clock-sync request of AI space"**: matches the test's own label "ai clock sync" and its failing case in `test_permissive_matrix` only (`got 'allow target=dom0', want 'allow'`).
- **The date-service sentence**: matches the tried rule `qubes.GetDate * @tag:anon-vm @anyvm deny`.
- **The two paragraph breaks**: change no fact.

NON-BLOCKING:
- W7, a side effect of the new paragraph break: "With those rules, four of the 13 tests" now has its antecedent two paragraphs back, behind "That rule", "The new allow" and "the 1.1.0 rule". | Replace with "With the prototype rules, four of the 13 tests in `tests/test_policy.py` fail."
- W7, second fold: "The proof page links that run." The previous sentence has no "run", and "This run" two sentences earlier is the prototype run; the first-prototype trace is linked too. | Replace with "The proof page links the trace of that reinstall."
- Optional, not introduced this round: "The prototype refuses the date service to callers tagged `anon-vm`" reads like a new refusal, though Qubes already refuses it ([90-default.policy line 34](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes-rpc-policy/90-default.policy#L34)). | Replace with "To keep the date service refused to callers tagged `anon-vm`, as Qubes refuses it, the prototype needs a rule whose source is `@tag:anon-vm`." Leave as is if it would cost another round.
- Proof page `name-probes.md` still uses the wording the issue dropped: heading "What a hit and a miss cost", "So each hit should raise that notice", "A miss is an allow that runs in dom0". The lead's date call to `personal` is also an allow that runs in dom0. | Heading "What a refused call and a missing name cost"; "So each refused call should raise that notice in dom0."; "A call for a missing name is an allow that runs in dom0, so it should raise neither a notice nor a dialog."
- Posting step, unchanged from round 10. | The judge publishes the proof folder, fills `TRACKER_SHA`, checks the link while logged out and re-runs the style check on the final body (POSTING.md items 1 and 7).

CHOICE: Keep the artifact's form: both options, no recommendation, one question per service. This is my inference from the repository's own files, not a linked maintainer statement.
- **Notification service**: the maintainer would probably list it with the accepted name tests. The rule has the shape of the [Qubes default](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes-rpc-policy/90-default.policy#L68), and answering alike reverses the [1.1.0 rule](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CHANGELOG.md#L96-L98) that [two matrix tests](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/tests/test_policy.py#L471-L475) pin.
- **Date service**: answering alike is the likelier choice. The README already promises that a qube outside AI space ["answers exactly like one that does not exist"](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md#L97-L98). Its cost is the order of [section A0](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L51-L53) and the [clock-sync case](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/tests/test_policy.py#L538).
- **Why a question fits**: both costs touch rules the maintainer wrote on purpose, so the decision is theirs.

VERDICT: ready
