# Council EXP-U39-XEN-FABLE-mail-09, round 10 (mail, xen-project/xen), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut mail-09-msix-stale-entry.txt: openai/gpt-6.3-astra | 5 cuts applied, 1 not found | - | - | 43 s |
| reader mail-09-msix-stale-entry.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## mail-09-msix-stale-entry.txt

Cut text: `/srv/lanes/council/EXP-U39-XEN-FABLE-mail-09/round-10/cut-mail-09-msix-stale-entry.txt` (5 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "While the old guest held it masked" WITH "While it was masked"
- REPLACE "The old guest also read the mask state of dom0's entries." WITH "The old guest also read dom0's mask bits."
- REPLACE "The stale entry is state in Xen, not in the device" WITH "The stale entry is in Xen, not the device"
- REPLACE "and the device was the NEC xHCI that QEMU emulates." WITH "and the device was QEMU's emulated NEC xHCI."
- REPLACE "None of the Qubes patches touches" WITH "No Qubes patch touches"

### Reader

1. Xen can leave an HVM guest with access to a PCI device's MSI-X interrupt masks after a forced detach. The report demonstrates the effect on the next owner and asks whether Xen should clean up the outstanding bindings itself or refuse the detach.

2. The former owner can read the new owner's mask bits and suppress device interrupts. In the reported test, dom0 stopped detecting newly plugged-in USB devices until the former guest unmasked the interrupt. The administrator must have forced the detach while a vector was still bound.

3. The experimental change makes `deassign_device()` release the old owner's MSI bindings, which also removes its MSI-X table entry. The mail reports the results of that experiment rather than submitting a patch.

4. The stale state belongs to Xen and survives the ownership transfer. Cleaning it up before transferring the device addresses the cause. The author leaves the choice between automatic cleanup and `-EBUSY` open for discussion.

5. I'd ask how returning `-EBUSY` would affect existing toolstacks and forced detach semantics. I'd also want to see normal detach and reassignment tests, the results on physical hardware, and a working proof link. The rendered mail still says `PROOF_URL`.

6. I would have skimmed these sentences:

   > The address-only match dates from commit 34097f0d3080 ("hvm: passthrough MSI-X mask bit acceleration") in 2009, first in 3.4.

   > Models used: finding by Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, verification and tests by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

   > Written with AI assistance.

7. Yes, although there is no collapsed “Testing and verification” section in this mail. I'd read the inline results because the comparison with the unchanged build and the negative control help establish what the experiment demonstrates. The limitations matter when deciding whether the proposed fix is ready.
