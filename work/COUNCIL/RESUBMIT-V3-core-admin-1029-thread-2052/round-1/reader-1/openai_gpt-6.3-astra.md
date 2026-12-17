1. The reply explains why the new stubdomain check runs before changing the default net qube. It also explains why the existing checks and network detachment stay where they are.

2. Without the first pass, a later qube could reject the change after earlier running qubes have already disconnected. Those qubes would lose network access even though their settings still show the old net qube. Whether this happens on the current upstream branch is not stated.

3. It checks every qube that uses the default net qube before any receives `property-pre-set:netvm`. Direct `netvm` changes still run the check at the start of `pre-set`.

4. The stubdomain check can succeed for one qube and fail for another. A refusal prevents the event that would reconnect the earlier qubes. The existing stopped-net-qube check differs because all qubes share the same proposed net qube.

5. What exactly does the stubdomain check reject? Could moving `detach_network()` to `property-set:netvm` avoid the extra pass without breaking direct changes or deferred networking? I'd also check that an earlier running qube retains connectivity when a later one refuses.

6. “I haven't tried it yet because we're still discussing whether to keep this PR in the other thread.”

   “If it closes, the first pass goes with it.”

   “Written with AI assistance (code read by Claude Opus 5.5 and checked by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and trimmed by GPT 6.3 Astra).”

7. Yes, if available. I'd look for a test with two running qubes where only the second rejects the change, showing that the first stays connected. The reply itself has no “Testing and verification” section.
