# Council RESUBMIT-V3-gui-daemon-PR-190-body, round 2 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 37 s |
| reader body-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-daemon-PR-190-body/round-2/cut-body-r2.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A 2560x1440 screenshot takes about 15 MB as raw RGBA on the clipboard, below the default 32 MiB limit." WITH "A 2560x1440 screenshot uses about 15 MB as raw RGBA, below the default 32 MiB limit."
- REPLACE "The daemon queues the whole image at once, but the send buffer refuses more than 10000000 bytes (`BUFFER_SIZE_MAX`)." WITH "The daemon queues the whole image at once, but its send buffer rejects more than 10,000,000 bytes."
- REPLACE "The protocol allows images up to 64 MiB (`MAX_CLIPBOARD_IMAGE_BUFFER_SIZE`)." WITH "The protocol allows up to 64 MiB per image."
- REPLACE "Adding 64 MiB to the old limit leaves room for the largest image alongside as much other queued data as before." WITH "Adding 64 MiB lets the largest image fit without reducing room for other queued data."
- REPLACE "On a Qubes OS 4.3.2 VM, I installed dom0 RPMs built from `main`, this commit and `main` again, in that order." WITH "On a Qubes OS 4.3.2 VM, I installed dom0 RPMs from `main`, then this commit, then `main` again."
- REPLACE "Two test qubes ran the GUI agent from qubes-gui-agent-linux `main`." WITH "Both test qubes ran qubes-gui-agent-linux from `main`."
- REPLACE "On `main`, pasting a 2560x1600 image (16,384,000 bytes) between qubes made the target's qubes-guid exit." WITH "On `main`, pasting a 2560x1600 image between qubes made the target's qubes-guid exit."

### Reader

1. Pasting a valid clipboard image can disconnect a qube from the GUI because qubes-guid's send buffer is smaller than the images the protocol allows. The patch increases the buffer limit so a full image fits alongside other queued data.

2. On `main`, users who paste an image larger than about 10 MB into a qube lose all its windows until they restart the qube. Both qubes-guid and the GUI agent exit. `release4.3` is unaffected.

3. It raises the limit on queued outgoing data from 10,000,000 bytes to about 77 MB by adding 64 MiB.

4. The daemon queues the entire image at once. Adding the protocol's maximum image size preserves the existing allowance for other queued messages.

5. I'd check whether the largest permitted image fits with its message headers and an existing backlog. I'd also check the memory cost in dom0 when several qubes stop reading their vchans at once.

6. “Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.”

7. Yes. I want to see how the `main` image clipboard was tested on Qubes OS 4.3.2, given that `release4.3` lacks the feature, and whether the test confirmed that the pasted image arrived intact.
