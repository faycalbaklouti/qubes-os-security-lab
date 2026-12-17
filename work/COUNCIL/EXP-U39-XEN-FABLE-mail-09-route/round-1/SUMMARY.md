# Council EXP-U39-XEN-FABLE-mail-09-route, round 1 (mail, xen-project/xen), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut mail-09-msix-stale-entry.txt: openai/gpt-6.3-astra | 2 cuts applied, 0 not found | - | - | 28 s |
| reader mail-09-msix-stale-entry.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## mail-09-msix-stale-entry.txt

Cut text: `/srv/lanes/council/EXP-U39-XEN-FABLE-mail-09-route/round-1/cut-mail-09-msix-stale-entry.txt` (2 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "My whole tracker repository on GitHub" WITH "My GitHub tracker"
- REPLACE "the proof page above" WITH "the proof page"

### Reader

1. An HVM guest can retain control over a PCI device's MSI-X interrupt masks after a forced detach. The report demonstrates that the former owner can interrupt the new owner's use of the device and asks where Xen should enforce cleanup.

2. An administrator forces a detach while the guest still has an MSI-X vector bound. The former guest can then read and change the new owner's interrupt masks. In the reported test, dom0 stopped receiving interrupts from the USB controller and couldn't detect a newly connected tablet until the former guest unmasked the interrupt.

3. The experimental fix removes the former owner's MSI bindings during device deassignment, which also removes its MSI-X table entry. The report asks whether Xen should instead refuse deassignment until the toolstack cleans up. There is no patch to merge.

4. The stale state belongs to Xen and survives the ownership change. Removing it during deassignment prevents the former owner from retaining access. The report demonstrates that this works but leaves the choice between automatic cleanup and refusing deassignment open.

5. I'd ask which component should own cleanup and what refusing deassignment would mean for existing toolstacks. I'd also want evidence that ordinary detach and reassignment still work. The proof link is still `PROOF_URL`, so I can't inspect the logs.

6. I would have skimmed these sentences:

   > My GitHub tracker is already public, including this finding and the proof page.

   > The address-only match dates from commit 34097f0d3080 ("hvm: passthrough MSI-X mask bit acceleration") in 2009, first in 3.4.

   > Models used: finding by Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, verification and tests by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section in this mail. I'd read the inline test results because the comparison with the unchanged build and the negative control help establish what the experimental fix accomplished.
