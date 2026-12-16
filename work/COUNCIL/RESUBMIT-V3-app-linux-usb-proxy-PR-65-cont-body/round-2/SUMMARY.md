# Council RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont-body, round 2 (prose, QubesOS/qubes-app-linux-usb-proxy), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 56 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 53 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 37 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont-body/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "`qvm-usb detach` failed when attachments were listed from the cache, because the listed device named the frontend qube as its backend." WITH "`qvm-usb detach` failed because the cached attachment list named the frontend qube as the backend."
- REPLACE "A failed attach also left the device listed as attached, and a failed detach removed a still-attached device from the list." WITH "A failed attach left the device listed as attached. A failed detach hid a still-attached device."
- REPLACE "This brings back fbe494a (reverted in 9d4e53d) with two fixes." WITH "This restores fbe494a (reverted in 9d4e53d) with two fixes."
- REPLACE "If the qrexec service exits with an error, they now restore the entry in the same port map." WITH "If the service exits with an error, they now restore the entry in the same port map."
- REPLACE "With the cache commit alone, detach was refused after a normal attach and after a qubesd restart, and a failed attach left the device listed as attached." WITH "With the cache commit alone, detach failed after a normal attach and after a qubesd restart. A failed attach left the device listed as attached."
- REPLACE "On this branch attach, detach, detach after a qubesd restart, failed attach and failed detach all behave like stock 4.3.6." WITH "On this branch, normal attach and detach, detach after a qubesd restart and both failure cases match stock 4.3.6."

### Reader

1. This brings back the USB attachment cache with fixes for two problems. Cached devices pointed to the wrong backend, and failed attach or detach operations left the cache out of sync with the actual attachments.

2. The text describes what went wrong with the reverted cache: `qvm-usb detach` failed, and users could see devices listed as attached when they weren't, or missing when they were still attached. What goes wrong today with the cache reverted is not stated.

3. The change restores the cache, uses the cached backend for detach requests and device descriptions, and rolls back cache changes when the qrexec service fails.

4. Using the correct backend and rolling back failed operations makes sense. Why restore the cache in the first place, or update it before calling qrexec, is not stated.

5. I'd ask what problem restoring the cache solves. I'd also check that a failed operation restores the previous attachment state, that concurrent operations don't overwrite one another, and that normal attach and detach still work.

6. I would have skimmed these two sentences:

   > This restores fbe494a (reverted in 9d4e53d) with two fixes.

   > Written with AI assistance: Claude Opus 5.5 wrote and tested the fixes on Qubes OS, Claude Fable 5.1 drafted this text, and GPT 6.3 Astra reviewed both, with nothing checked by hand.

7. Yes. Since the original change was reverted, I'd want to see both failures reproduced with the original cache restored, corrected with this PR, and normal USB use checked on a live system.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont-body/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This PR restores the use of cached attachment information in `q-dev`. The title suggests a regression in how attachments are listed.

2. Not stated.

3. `q-dev` lists attachments from the cache again.

4. Not stated.

5. What does the current implementation get wrong? When is the cache updated, and can it show stale attachments after a device is detached?

6. None.

7. Yes. I'd want to see the original failure and confirm that the list stays accurate after attaching and detaching devices. The title alone doesn't show a testing section.
