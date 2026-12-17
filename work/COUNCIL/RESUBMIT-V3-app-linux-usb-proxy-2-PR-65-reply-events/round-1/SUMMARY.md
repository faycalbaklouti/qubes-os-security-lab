# Council RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-reply-events, round 1 (reply, QubesOS/qubes-app-linux-usb-proxy), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-events.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 33 s |
| reader reply-events.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-events.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-reply-events/round-1/cut-reply-events.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Yes. The cache now changes only after the call succeeds." WITH "Yes, the cache changes only after the call succeeds."
- REPLACE "While the call runs, the QubesDB watch keeps the cached value for that port, so the caller sends the only event." WITH "During the call, the QubesDB watch holds that port's cached value, so only the caller sends the event."
- REPLACE "When the call ends, any change held back in the meantime, such as a device unplugged during the call, goes through the usual comparison." WITH "When the call ends, the usual comparison covers any deferred changes, including a device unplugged mid-call."
- REPLACE "On Qubes OS 4.3.2, 5 attach and detach cycles gave the frontend 5 device-attach and 5 device-detach events. Without the hold, the same cycles gave 10 device-attach events." WITH "On Qubes OS 4.3.2, the frontend saw 5 device-attach and 5 device-detach events in 5 attach and detach cycles, versus 10 device-attach events without the hold."

### Reader

1. The reply explains how the USB proxy avoids duplicate device events while an attach or detach call is in progress. It also explains when the cache updates and how the watch catches changes that happened during the call.

2. The frontend receives duplicate device-attach events. Five attach and detach cycles produced ten attach events.

3. The QubesDB watch holds the affected port's cached value during the call, leaving the caller to send the event. The cache updates only after success, and the usual comparison handles deferred changes.

4. This prevents duplicate notifications while preserving changes such as a device being unplugged during the call.

5. I'd check that a failed call releases the hold without updating the cache, that unplugging a device mid-call produces the correct events exactly once, and that other ports remain unaffected. I'd also want the actual proof link in place of `PROOF_URL`.

6. “Written with AI assistance (code, tests and live runs by Claude Opus 5.5, reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and checked by GPT 6.3 Astra).”

7. There is no “Testing and verification” section in this reply. I'd follow the proof link to check whether the live tests covered failed calls and unplugging a device mid-call.
