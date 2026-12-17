# Council EXP-U39-XEN-FABLE-mail-02-holdfix, round 2 (mail, xen-project/xen), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut mail-02-msi-enable-breaks-msix.txt: openai/gpt-6.3-astra | 4 cuts applied, 1 not found | - | - | 32 s |
| reader mail-02-msi-enable-breaks-msix.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |
| cut title-mail-02.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 25 s |
| reader title-mail-02.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## mail-02-msi-enable-breaks-msix.txt

Cut text: `/srv/lanes/council/EXP-U39-XEN-FABLE-mail-02-holdfix/round-2/cut-mail-02-msi-enable-breaks-msix.txt` (4 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "that the device model of the next guest asks for, with -ENODATA." WITH "requested by the next guest's device model, with -ENODATA."
- REPLACE "which has to have both MSI and MSI-X capabilities." WITH "which must support both MSI and MSI-X."
- REPLACE "I showed the effect with" WITH "I reproduced this on"
- REPLACE "The device model of B then logs this for every vector" WITH "B's device model then logs this for every vector"

### Reader

1. An HVM guest can leave a passed-through PCI device unable to deliver MSI-X interrupts to its next owner. Xen drops the same MSI-X reference twice and loses the table information needed by the next guest.

2. The next HVM guest gets no MSI-X interrupts from the reassigned device. In the reported test, its USB controller stopped detecting newly plugged-in devices. Dom0 could still use the controller.

3. This is a bug report, with no patch attached. The tested change rejects MSI enable requests with `-EBUSY` while MSI-X entries remain mapped. The author also proposes fully tearing down those entries as an alternative.

4. Each reference must be released exactly once. Rejecting the conflicting request preserves the existing mappings and restored interrupt delivery in the reported test.

5. Does rejecting the request break any legitimate guest driver that switches interrupt modes? How does the device model handle `-EBUSY`? Does the reverse transition need the same treatment? I'd also want a regression test against current staging.

6. I would have skimmed these sentences:

   > The disable call came with a66e3fc8aacb in 2010, and the count with b5aadd4248d6 that year, both first in 4.1.

   > The reference of pciback, counted in used_entries, came with 4245d331e0e7 (2013, first in 4.3).

   > The -ENODATA path came with commit beb54596cfda ("x86/MSI-X: restrict reading of table/PBA bases from BARs") in 2020, first in 4.15 and part of XSA-337.

   > Models used: finding by Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, verification and tests by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section in this rendering. I would open the linked proof page to compare the failing and fixed runs. The visible report already gives me enough to understand the failure and the limits of the testing.

## title-mail-02.txt

Cut text: `/srv/lanes/council/EXP-U39-XEN-FABLE-mail-02-holdfix/round-2/cut-title-mail-02.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Enabling MSI in one guest leaves the next guest unable to use MSI-X. The subject classifies this as a low-priority security bug in Xen’s x86 MSI handling.

2. The next guest loses MSI-X. The subject doesn’t say which devices or configurations are affected.

3. Not stated.

4. Not stated.

5. Does this require assigning the same physical device to both guests in succession? What is the observable impact on the second guest? What fix is proposed, and how was it tested?

6. None. Only the subject is visible.

7. Yes. I’d want to see evidence of the second guest losing MSI-X and recovering with the fix. No testing section is visible.
