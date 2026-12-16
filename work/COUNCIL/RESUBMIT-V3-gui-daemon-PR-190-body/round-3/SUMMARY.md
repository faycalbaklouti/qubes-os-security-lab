# Council RESUBMIT-V3-gui-daemon-PR-190-body, round 3 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r3.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 30 s |
| reader body-r3.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r3.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-daemon-PR-190-body/round-3/cut-body-r3.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Pasting an image larger than about 10 MB into a qube makes all windows of that qube disappear." WITH "Pasting an image larger than about 10 MB into a qube makes all its windows disappear."
- REPLACE "Its qubes-guid exits, and the GUI agent in the qube exits with it, so the windows stay gone until the qube is restarted." WITH "Its qubes-guid and GUI agent both exit, so the windows stay gone until the qube restarts."
- REPLACE "Only `main` is affected, because `release4.3` has no image clipboard." WITH "Only `main` is affected: `release4.3` has no image clipboard."
- REPLACE "The daemon queues the whole image at once, and the send buffer refuses more than 10000000 bytes (`BUFFER_SIZE_MAX`)." WITH "The daemon queues the whole image at once, but its send buffer holds at most 10000000 bytes (`BUFFER_SIZE_MAX`)."
- REPLACE "The image size limit allows 32 MiB by default and 64 MiB at most (`MAX_CLIPBOARD_IMAGE_BUFFER_SIZE`)." WITH "The image limit is 32 MiB by default and 64 MiB at most (`MAX_CLIPBOARD_IMAGE_BUFFER_SIZE`)."
- REPLACE "This adds the largest image size to the old limit, so the largest image fits next to as much other queued data as before." WITH "Adding 64 MiB to the old limit leaves room for the largest image alongside the previous queue capacity."
- REPLACE "from `main`, from this commit and from `main` again in turn" WITH "from `main`, this commit and `main` again, in that order"
- REPLACE "from one test qube into the other" WITH "between the two qubes"
- REPLACE "When I stopped the target qube's GUI agent, qubes-guid still gave up, but on the 13th paste of a 6.4 MB image instead of the 2nd." WITH "With the target qube's GUI agent stopped, qubes-guid gave up on the 13th paste of a 6.4 MB image instead of the 2nd."

### Reader

1. Pasting a large image can take down a qube’s entire GUI because the daemon’s send buffer is smaller than the images the clipboard accepts. The patch raises the buffer limit to accommodate the largest supported image.

2. On `main`, users who paste an image larger than about 10 MB into a qube lose all its windows until they restart the qube. Both qubes-guid and the GUI agent exit. `release4.3` is unaffected.

3. It adds 64 MiB to the existing 10 MB send queue limit. The higher limit applies to all queued data, including traffic unrelated to the clipboard.

4. The daemon queues the entire image at once. Adding the maximum image size preserves the existing queue capacity for other messages.

5. I’d check whether the extra memory is allocated on demand, how much memory multiple stalled qubes can tie up, and whether a maximum-size image fits with its protocol headers and other queued messages. I’d also check which `main` builds were installed for the Qubes 4.3.2 test.

6. I skimmed these two sentences:
   > The image limit is 32 MiB by default and 64 MiB at most (`MAX_CLIPBOARD_IMAGE_BUFFER_SIZE`).

   > Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.

7. Yes. The description says only `main` is affected but names Qubes 4.3.2 as the test environment. I’d open it to confirm which builds ran and whether the test verified that the pasted image arrived intact and the qube’s windows stayed open.
