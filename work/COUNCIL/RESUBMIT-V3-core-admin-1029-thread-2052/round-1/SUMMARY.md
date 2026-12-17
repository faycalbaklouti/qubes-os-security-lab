# Council RESUBMIT-V3-core-admin-1029-thread-2052, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.txt: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 34 s |
| reader reply.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-thread-2052/round-1/cut-reply.txt` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In a `default_netvm` change, a first pass runs it for every qube that uses the default, before any of them gets `property-pre-set:netvm`." WITH "When `default_netvm` changes, a first pass checks every qube using the default before any gets `property-pre-set:netvm`."
- REPLACE "`pre-set` still starts with the same check, for a direct `netvm` change." WITH "`pre-set` still starts with that check for direct `netvm` changes."
- REPLACE "Everything else in it stays where it was, including `QubesVMNotStartedError`, the deferred netvm feature and `detach_network()`." WITH "The rest of `pre-set` stays put, including `QubesVMNotStartedError`, the deferred netvm feature and `detach_network()`."
- REPLACE "The reason is that `pre-set` ends by detaching a running qube from its net qube." WITH "`pre-set` ends by detaching a running qube from its net qube."
- REPLACE "The new check depends on each qube's own stubdomain, so it can pass for the first qubes in the loop and refuse a later one. By then the first qubes are already detached." WITH "The new check depends on each qube's stubdomain, so it can refuse a later qube after earlier ones have passed and detached."
- REPLACE "The refusal aborts the change before the new value is stored, so `property-set:default_netvm` never fires and nothing attaches them again." WITH "The refusal prevents storing the new value, so `property-set:default_netvm` never fires and nothing reattaches them."
- REPLACE "With the first pass, the refusal comes before any qube is detached, so they all stay on the old default net qube." WITH "The first pass catches the refusal before any detach, so all qubes stay on the old default net qube."
- REPLACE "I haven't tried it yet, because whether this PR stays is still open in the other thread." WITH "I haven't tried it yet because we're still discussing whether to keep this PR in the other thread."

### Reader

1. The reply explains why the new stubdomain check runs before changing the default net qube. It also explains why the existing checks and network detachment stay where they are.

2. Without the first pass, a later qube could reject the change after earlier running qubes have already disconnected. Those qubes would lose network access even though their settings still show the old net qube. Whether this happens on the current upstream branch is not stated.

3. It checks every qube that uses the default net qube before any receives `property-pre-set:netvm`. Direct `netvm` changes still run the check at the start of `pre-set`.

4. The stubdomain check can succeed for one qube and fail for another. A refusal prevents the event that would reconnect the earlier qubes. The existing stopped-net-qube check differs because all qubes share the same proposed net qube.

5. What exactly does the stubdomain check reject? Could moving `detach_network()` to `property-set:netvm` avoid the extra pass without breaking direct changes or deferred networking? I'd also check that an earlier running qube retains connectivity when a later one refuses.

6. “I haven't tried it yet because we're still discussing whether to keep this PR in the other thread.”

   “If it closes, the first pass goes with it.”

   “Written with AI assistance (code read by Claude Opus 5.5 and checked by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and trimmed by GPT 6.3 Astra).”

7. Yes, if available. I'd look for a test with two running qubes where only the second rejects the change, showing that the first stays connected. The reply itself has no “Testing and verification” section.
