# Council RESUBMIT-V3-gui-daemon-PR-190-body, round 1 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 33 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-daemon-PR-190-body/round-1/cut-body-r1.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Pasting an image larger than about 10 MB into a qube makes all windows of that qube disappear." WITH "Pasting an image larger than about 10 MB into a qube makes all its windows disappear."
- REPLACE "Its qubes-guid exits, and the GUI agent in the qube exits with it, so the windows stay gone until the qube is restarted." WITH "Its qubes-guid and GUI agent both exit, so the windows stay gone until the qube restarts."
- REPLACE "This affects `main` only, because release4.3 has no image clipboard." WITH "Only `main` is affected; `release4.3` has no image clipboard."
- REPLACE "Clipboard images are raw RGBA, so a 2560x1440 screenshot already takes about 15 MB. The default image limit of 32 MiB lets an image that size through." WITH "A 2560x1440 screenshot takes about 15 MB as raw RGBA on the clipboard, below the default 32 MiB limit."
- REPLACE "This change adds the largest image size to the old limit. The largest image then fits next to as much other queued data as before." WITH "Adding 64 MiB to the old limit leaves room for the largest image alongside as much other queued data as before."
- REPLACE "The limit covers all queued data, so qubes-guid now queues up to about 77 MB, instead of 10 MB, before it gives up on a qube that doesn't read its vchan." WITH "The limit covers all queued data, so qubes-guid now buffers about 77 MB instead of 10 MB before giving up on a qube that doesn't read its vchan."
- REPLACE "I ran this on Qubes OS 4.3.2 in a virtual machine, installing dom0 RPMs built from `main`, then this commit, then `main` again." WITH "On a Qubes OS 4.3.2 VM, I installed dom0 RPMs built from `main`, this commit and `main` again, in that order."
- REPLACE "On `main`, pasting a 2560x1600 image (16,384,000 bytes) from one qube into the other made the target qube's qubes-guid exit." WITH "On `main`, pasting a 2560x1600 image (16,384,000 bytes) between qubes made the target's qubes-guid exit."
- REPLACE "Text, a small image, copies to dom0 and a 4096x4096 image (the protocol maximum) also worked, and when the target qube stopped reading, qubes-guid still gave up, after 13 pastes of 6.4 MB instead of 2." WITH "Text, a small image, copies to dom0 and a 4096x4096 image (the protocol maximum) also worked. When the target stopped reading, qubes-guid exited after 13 pastes of 6.4 MB instead of 2."

### Reader

1. Pasting a large image can shut down a qube's GUI even when the image fits within the clipboard limit. The PR raises the send buffer limit to accommodate the largest image the protocol allows.

2. Users running `main` can lose all windows belonging to the destination qube when pasting an image larger than about 10 MB. Restarting the qube restores them. `release4.3` is unaffected.

3. It adds 64 MiB to the existing 10,000,000-byte send buffer limit. This also increases how much data qubes-guid will queue for a qube that stops reading its vchan.

4. The daemon queues the entire image at once. Adding the maximum image size to the existing limit preserves the previous allowance for other queued data.

5. I'd check whether the maximum image plus protocol headers fits, and whether the increased memory use is acceptable when several qubes stop reading. I'd also check which `main` components were installed for the Qubes OS 4.3.2 test, since that release lacks image clipboard support.

6. “Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.”

7. Yes. I'd want to see the same large image fail before the change and paste successfully afterward, with the destination windows still usable. I'd also look for a test near the 64 MiB protocol limit.
