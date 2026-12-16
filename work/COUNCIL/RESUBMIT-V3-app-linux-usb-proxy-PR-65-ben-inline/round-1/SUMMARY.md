# Council RESUBMIT-V3-app-linux-usb-proxy-PR-65-ben-inline, round 1 (reply, QubesOS/qubes-app-linux-usb-proxy), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-inline.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 60 s |
| reader reply-inline.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 71 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-inline.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-PR-65-ben-inline/round-1/cut-reply-inline.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "qubesd only removes a halted qube, so `domain-shutdown` always runs first, and it already clears the cache on both sides. The entry of a backend becomes an empty dict, and entries that point to a frontend go back to `None`." WITH "qubesd removes only halted qubes, so `domain-shutdown` always runs first. It empties the backend's dict or resets entries pointing to the frontend to `None`."
- REPLACE "The cache misses failed qrexec calls. `on_device_attach_usb` and `on_device_detach_usb` update the cache before the call and never undo it when the call fails." WITH "`on_device_attach_usb` and `on_device_detach_usb` update the cache before calling qrexec and never undo the change on failure."
- REPLACE "A failed attach, for example to a qube without qubes-usb-proxy, leaves the device listed as attached to that qube." WITH "A failed attach, for example when qubes-usb-proxy is missing, leaves the device listed as attached."
- REPLACE "I have fixes for both on a branch for this PR." WITH "I've fixed both on a branch for this PR."

### Reader

1. The reply explains why the USB attachment cache doesn't need a `domain-delete` handler. It also identifies two cases where failed qrexec calls leave the cache out of sync with the actual USB connection.

2. Users who encounter a failed USB attach see a device listed as attached when it isn't. After a failed detach, the device remains attached, but `qvm-usb detach` refuses a second attempt because the cache says it's disconnected.

3. The author says both failure cases are fixed on a branch for this PR. How the fix updates or restores the cache is not stated.

4. Shutdown already clears the relevant entries before deletion, so a separate deletion handler would duplicate that work. The rationale for the chosen failure-handling implementation is not stated.

5. I'd check whether the fix preserves the previous cache state on failure, whether it handles concurrent QubesDB updates correctly, and whether the tests cover retrying a failed detach. I'd also want the branch or commit reference and a working proof link.

6. I'd have skimmed these two sentences:
   - “A qubesd restart rebuilds the cache on `domain-load`, and plug, unplug and port reuse come through `domain-qdb-change`.”
   - “Written with AI assistance (cache review and tests by Claude Opus 5.5, reply drafted by Claude Opus 5.5, checked by GPT 6.3 Astra).”

7. There is no “Testing and verification” section in this reply. I'd open the linked logs to see what the three tests actually exercise, but `PROOF_URL` is still a placeholder.
