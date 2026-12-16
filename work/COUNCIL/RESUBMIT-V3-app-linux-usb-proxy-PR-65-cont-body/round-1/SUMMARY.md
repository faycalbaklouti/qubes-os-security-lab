# Council RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont-body, round 1 (prose, QubesOS/qubes-app-linux-usb-proxy), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 52 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 26 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 49 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont-body/round-1/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This brings back fbe494a" WITH "Restore fbe494a"
- REPLACE "with the two fixes it needed, as ben-grande agreed here." WITH "with two fixes, as agreed with ben-grande."
- REPLACE "With the cache commit alone, `qvm-usb detach` failed: the listed device named the frontend qube as its backend, so the detach looked for the device in the frontend." WITH "With the cache commit alone, `qvm-usb detach` failed because the listed device named the frontend qube as its backend."
- REPLACE "A failed attach also left the device listed as attached to the frontend, and a failed detach hid a device that was still attached, which then could not be detached again." WITH "A failed attach left the device listed as attached. A failed detach hid the still-attached device, preventing another detach."
- REPLACE "The listed device now carries the backend qube its cache entry belongs to, so detach goes to the backend and the description is read from the backend's QubesDB." WITH "The listed device now uses the cache entry's backend qube for detach and reads its description from that qube's QubesDB."
- REPLACE "The attach and detach handlers write the cache before calling the qrexec service. Each now sets the entry back when the service call fails, in the same port map it updated." WITH "The attach and detach handlers update the cache before calling qrexec and now restore the entry in the same port map if the call fails."
- REPLACE "I think no other event is missing. Before a qube can be deleted, domain-shutdown has already cleared its cache entries. A qubesd restart rebuilds the cache on domain-load. Plug, unplug and a reused port come in as QubesDB changes." WITH "I see no other gaps: domain-shutdown clears entries before deletion, domain-load rebuilds the cache after a qubesd restart, and QubesDB reports plug, unplug and port reuse."
- DELETE "Three tests cover the fixes: detach goes to the backend, a failed attach is not listed, a failed detach is still listed."
- REPLACE "I ran this on bare-metal Qubes OS 4.3.2 with two throwaway Fedora 44 AppVMs, the backend holding a USB mass-storage gadget made with dummy_hcd." WITH "I tested on bare-metal Qubes OS 4.3.2 with two throwaway Fedora 44 AppVMs and a dummy_hcd USB mass-storage gadget in the backend."
- REPLACE "With this branch all four cases behave like stock 4.3.6, including the normal attach and detach." WITH "All four cases match stock 4.3.6 on this branch."
- REPLACE "The three new tests fail on the reverted cache code and pass here (18 tests OK), reverting either fix makes two of them fail, and mypy is clean." WITH "The three new tests fail on the reverted cache code. All 18 pass here, and mypy is clean. Reverting either fix breaks two new tests."
- REPLACE "I tested one backend and one device only and did not click the GUI widget; the failed attach was forced by moving qubes.USBAttach away in the frontend, the failed detach by a qubes.USBDetach that exits 1." WITH "I tested one backend and one device, without clicking the GUI widget. I forced failures by moving qubes.USBAttach away in the frontend and making qubes.USBDetach exit 1."

### Reader

1. This restores the reverted change that lists USB attachments from a cache. It fixes how cached devices identify their backend and keeps the cache consistent when an attach or detach fails.

2. On current `main`: not stated. With the original cache change, users couldn't detach USB devices. Failed attaches appeared successful, and failed detaches hid devices that were still attached, preventing a retry.

3. The listed device uses the cached backend qube for detach and reads its description from that qube's QubesDB. Both handlers undo their cache update if qrexec fails.

4. The backend identifies the qube that owns the device. Rolling back a failed operation keeps the listing consistent with the actual attachment. Why restore caching in the first place, or update the cache before calling qrexec, is not stated.

5. I'd check whether rollback can overwrite a newer entry if the device is unplugged or its port is reused while qrexec is running. I'd also check that a failed detach can be retried and that restarting qubesd restores the correct listings.

6. “I see no other gaps: domain-shutdown clears entries before deletion, domain-load rebuilds the cache after a qubesd restart, and QubesDB reports plug, unplug and port reuse.”

   “Written with AI assistance: Claude Opus 5.5 reviewed the cache code, wrote the two fixes and the tests and ran them in unit tests and on bare-metal Qubes OS 4.3.2, Claude Fable 5.1 wrote this text, and GPT 6.3 Astra reviewed the code and the text, with nothing checked by hand.”

7. Yes. Since this restores a reverted change, I'd want to see which failures were reproduced on a live system and whether the tests covered recovery as well as normal attachment and detachment.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont-body/round-1/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "restore the attachment cache, with the backend and rollback fixes" WITH "restore the attachment cache with backend and rollback fixes"

### Reader

1. This restores the attachment cache in `q-dev`. It also fixes two problems involving the backend and rollback, though the title doesn't say what they are.

2. Not stated.

3. Restores the attachment cache and fixes backend and rollback handling.

4. Not stated.

5. Why was the cache removed? What happens when a device changes backends or an attachment fails? I'd check that the cache still matches the actual attachments in both cases.

6. None.

7. Yes. I'd want to see the original failures reproduced and confirm that ordinary attach and detach operations still work.
