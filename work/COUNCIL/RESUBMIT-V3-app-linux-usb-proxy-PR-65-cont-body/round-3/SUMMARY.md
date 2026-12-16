# Council RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont-body, round 3 (prose, QubesOS/qubes-app-linux-usb-proxy), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 50 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont-body/round-3/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This restores fbe494a with two fixes. The first commit reverts its revert 9d4e53d, so its diff is fbe494a unchanged." WITH "The first commit reverts 9d4e53d to restore fbe494a unchanged. Two fixes follow."
- REPLACE "The listed device now names the backend from the cache. dom0 sends the detach request there and reads the description from its QubesDB." WITH "The device now lists the cached backend, where dom0 sends the detach request and reads the description from QubesDB."
- REPLACE "The attach and detach handlers update the cache before calling qrexec. If the service exits with an error, they now restore the entry in the same port map." WITH "The attach and detach handlers update the cache before calling qrexec and now restore the entry in the same port map if the service fails."
- REPLACE "dom0 had the signed stock 4.3.6 package, then local builds of the cache commit alone and of this branch." WITH "dom0 ran signed stock 4.3.6, then local builds of the cache commit alone and this branch."
- REPLACE "On this branch, normal attach and detach, detach after a qubesd restart and both failure cases match stock 4.3.6." WITH "This branch matches stock 4.3.6 on normal attach and detach, detach after a qubesd restart and both failures."
- REPLACE "All three new tests fail on 4591e95, the last commit before the revert. All 18 pass here." WITH "All three new tests fail on 4591e95 (just before the revert). All 18 pass here."
- REPLACE "I tested one backend and one device, without the Devices Widget, and forced the failures by moving qubes.USBAttach away in the frontend and making qubes.USBDetach exit 1." WITH "I tested one backend and one device without the Devices Widget. To force failures, I moved qubes.USBAttach away in the frontend and made qubes.USBDetach exit 1."

### Reader

1. The USB attachment cache can point dom0 at the wrong qube and get out of sync with the actual device state. This PR restores the cache and fixes both problems.

2. Users running `qvm-usb detach` can get a failure because the cache identifies the frontend as the backend. After a failed attach or detach, the device list can show the opposite of the actual attachment state.

3. It reverts `9d4e53d`, uses the cached backend for detach requests and device descriptions, and restores the previous cache entry when a qrexec service fails.

4. Dom0 needs the backend to send detach requests and read device descriptions. Restoring the entry on failure undoes the premature cache update. Why restore the cache rather than leave it reverted is not stated.

5. I'd check why the cache was reverted originally, whether these fixes address every reason for that revert, and whether rollback preserves other entries in the port map. I'd also check successful attach and detach alongside both failure cases.

6. I would have skimmed:
   > The first commit reverts 9d4e53d to restore fbe494a unchanged.

   > Two fixes follow.

   > Written with AI assistance: Claude Opus 5.5 wrote and tested the fixes on Qubes OS, Claude Fable 5.1 drafted this text, and GPT 6.3 Astra reviewed both, with nothing checked by hand.

7. Yes. I'd want to see whether the restored cache reproduces all three failures before the fixes and whether the final version passes those cases on a live Qubes system.
