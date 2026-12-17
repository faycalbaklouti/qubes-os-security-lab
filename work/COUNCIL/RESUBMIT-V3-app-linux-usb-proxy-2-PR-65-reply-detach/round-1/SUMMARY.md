# Council RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-reply-detach, round 1 (reply, QubesOS/qubes-app-linux-usb-proxy), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-detach.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 25 s |
| reader reply-detach.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-detach.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-reply-detach/round-1/cut-reply-detach.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Fixed: the detach handler now marks the device" WITH "The handler now marks the device"
- REPLACE "only once qubes.USBDetach succeeds. Any exception, including a paused backend, leaves it listed as attached." WITH "only after qubes.USBDetach succeeds; on any exception it stays listed as attached."
- REPLACE "test_033 covers a failed detach, both with exit 1 and with a paused backend." WITH "test_033 covers detach failures on exit 1 and with a paused backend."
- REPLACE "On Qubes OS 4.3.2, when the backend was paused the device stayed listed, and detach worked after unpausing:" WITH "On Qubes OS 4.3.2, the device stayed listed while the backend was paused and detached after unpausing:"

### Reader

1. A failed USB detach can leave the device list out of sync with the actual attachment. The handler now waits for the detach service to succeed before updating the list.

2. Users can see a USB device listed as detached even though the detach failed, for example when the backend is paused.

3. The handler keeps the device listed as attached on any exception from `qubes.USBDetach`. `test_033` covers exit status 1 and a paused backend.

4. A failed detach doesn't establish that the device is no longer attached, so the handler preserves the previous state.

5. I'd check whether an exception can occur after the device has actually detached, how the list recovers in that case, and whether the caller still receives the error. I'd also need the actual proof link in place of `PROOF_URL`.

6. “Written with AI assistance (code, tests and live runs by Claude Opus 5.5, reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and checked by GPT 6.3 Astra).”

7. There’s no “Testing and verification” section in this reply. I'd open the linked proof to check whether detaching after unpausing required an explicit retry.
