# Council EXP-U39-XEN-FABLE-mail-02-route, round 2 (mail, xen-project/xen), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut mail-02-msi-enable-breaks-msix.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 20 s |
| reader mail-02-msi-enable-breaks-msix.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## mail-02-msi-enable-breaks-msix.txt

Cut text: `/srv/lanes/council/EXP-U39-XEN-FABLE-mail-02-route/round-2/cut-mail-02-msi-enable-breaks-msix.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. An HVM guest can leave a passed-through PCI device unable to deliver MSI-X interrupts to its next owner. The report attributes this to Xen releasing the same MSI-X reference twice and asks which of two fixes maintainers prefer.

2. The next HVM guest assigned the device gets no MSI-X interrupts. In the reported test, its USB controller stopped detecting attached devices. Dom0 was unaffected, and handing the controller back to pciback restored normal operation for subsequent guests.

3. The tested change returns `-EBUSY` when a guest tries to enable MSI while MSI-X entries remain mapped. The report proposes this as one option rather than submitting a patch.

4. Refusing the request prevents Xen from releasing a reference while the corresponding entry remains mapped. The report demonstrates that this restores interrupt delivery but doesn't explain why rejection is preferable to fully tearing down the entries.

5. I'd ask whether rejecting the request breaks legitimate guest drivers that switch interrupt modes, whether the reverse transition needs the same treatment, and whether the fix has been tested on current staging and physical hardware.

6. I would have skimmed these sentences:

   > My GitHub tracker is already public, including this finding and the proof page above.

   > The disable call came with a66e3fc8aacb in 2010, and the count with b5aadd4248d6 that year, both first in 4.1.

   > The reference of pciback, counted in used_entries, came with 4245d331e0e7 (2013, first in 4.3).

   > Models used: finding by Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, verification and tests by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section in the rendered mail. I'd open the linked proof page before accepting a fix to check the before-and-after results and the regression coverage.
