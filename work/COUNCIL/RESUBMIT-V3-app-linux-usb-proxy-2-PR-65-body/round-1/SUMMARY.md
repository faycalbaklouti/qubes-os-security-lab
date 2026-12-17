# Council RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-body, round 1 (prose, QubesOS/qubes-app-linux-usb-proxy), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-pre-round1.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 38 s |
| reader body-pre-round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 31 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-pre-round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-body/round-1/cut-body-pre-round1.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "fbe494a made dom0 list attached USB devices from the extension cache, and 9d4e53d reverted it on main. These commits bring it back with two fixes." WITH "This restores fbe494a, reverted by 9d4e53d, with two fixes."
- REPLACE "The Port of each cached attachment named the frontend qube as its backend." WITH "Each cached Port named the frontend as its backend."
- REPLACE "The attach and detach handlers also set the cache entry before calling the qrexec service, only so the QubesDB watch would not send a second event during the call." WITH "The attach and detach handlers updated the cache before calling qrexec to prevent duplicate events from the QubesDB watch."
- REPLACE "A failed call left the wrong entry, and the listing now shows it:" WITH "Failed calls left incorrect entries visible in the listing:"
- DELETE "The three commits:"
- REPLACE ""q-dev: update the cache after attach or detach succeeds" sets the cache entry only after the call succeeds." WITH "Update the cache only after attach or detach succeeds."
- REPLACE "While a call runs, the QubesDB watch holds back attachment changes of that port, so only the caller reports the attach or detach." WITH "During the call, the QubesDB watch defers changes to that port so only the caller reports the attach or detach."
- REPLACE "When the call ends, what was held back goes through the usual comparison. So a device that a failed call still detached is reported once." WITH "After the call, the usual comparison reports a detach once even if the call failed after detaching the device."
- REPLACE "A second attach or detach of a port is refused while one runs." WITH "Concurrent attaches or detaches on the same port are refused."
- REPLACE ""q-dev: list attachments from the cache again" is fbe494a with the backend fixed in the listed Port. It is one commit so it can be reverted alone." WITH "Restore fbe494a with the correct backend in the listed Port, in one commit so it can be reverted separately."
- REPLACE ""q-dev: add tests for attachments listed from the cache" adds tests to TC_30_USBProxy_core3." WITH "Add tests for cached attachment listings to TC_30_USBProxy_core3."

### Reader

1. This restores the USB attachment cache with two fixes. Cached devices now identify the correct backend, and failed attach or detach calls no longer leave the listing out of sync with the actual attachment.

2. With the reverted cache implementation, users couldn't detach devices because `qvm-usb` looked in the wrong qube. Dom0 also read device descriptions from the wrong qube. A failed operation involving a paused qube could leave users unable to retry after unpausing. It's unclear which of these problems still occur on the current base branch.

3. The change restores the cache with the correct backend, updates it only after successful calls, and defers QubesDB watch updates for the affected port during a call. It rejects concurrent operations on that port and adds tests for cached listings.

4. Deferring watch updates prevents duplicate events without recording an operation before it succeeds. Comparing the actual state afterward also catches a detach that took effect despite the call reporting failure. The restoration is a separate commit so it can be reverted independently. Why the cache itself is worth restoring isn't stated.

5. I'd check that a watch notification arriving during a failed call isn't lost, that a detach followed by a reported failure produces exactly one event, and that operations on different ports can still proceed concurrently. I'd also ask what benefit justifies restoring the cache.

6. I skimmed or would have skipped:
   - “This restores fbe494a, reverted by 9d4e53d, with two fixes.”
   - “This is QubesOS/qubes-issues#11379.”
   - “Add tests for cached attachment listings to TC_30_USBProxy_core3.”
   - “Written with AI assistance: Claude Opus 5.5 wrote the code and this text and ran the tests on Qubes OS, and GPT 6.3 Astra reviewed both, with nothing checked by hand.”

7. Yes. I'd want to see which failure and event-ordering cases were exercised on a live Qubes system, and whether the before run used the current base branch or only the previous PR revision.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This restores the cache as the source of attachment listings in `q-dev`. The title suggests it used to work that way.

2. not stated

3. `q-dev` lists attachments from the cache again.

4. Not stated.

5. What broke when `q-dev` stopped using the cache? How does the cache stay current when devices are attached or detached?

6. None. Only the title was visible.

7. Yes. I'd want to see the original failure and whether attachment listings stay accurate after a detach. No “Testing and verification” section was visible.
