# Council EXP-U39-XEN-FABLE-mail-02-route, round 1 (mail, xen-project/xen), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut mail-02-msi-enable-breaks-msix.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 30 s |
| reader mail-02-msi-enable-breaks-msix.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## mail-02-msi-enable-breaks-msix.txt

Cut text: `/srv/lanes/council/EXP-U39-XEN-FABLE-mail-02-route/round-1/cut-mail-02-msi-enable-breaks-msix.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "My whole tracker repository on GitHub" WITH "The entire repository"

### Reader

1. An HVM guest can leave a passed-through PCI device unable to deliver MSI-X interrupts to its next owner. Xen drops the same MSI-X reference twice, so it discards the table information that pciback still needs. The report asks maintainers how they want to handle the switch between interrupt modes.

2. The next HVM guest assigned the device gets no MSI-X interrupts. In the reported test, its USB controller stopped detecting devices. The device must support both MSI and MSI-X. dom0 was unaffected in the test.

3. The experimental change makes `__pci_enable_msi()` return `-EBUSY` while MSI-X entries remain mapped. The next guest then received interrupts normally. The mail proposes this as one option and asks whether maintainers prefer a complete teardown instead.

4. Refusing the switch avoids dropping a reference while its mapping still exists. The report shows that this worked in the tested configuration, but doesn't explain why rejection is preferable to a complete teardown.

5. Is rejecting the switch compatible with existing guest drivers and device models? Does normal switching between MSI and MSI-X still work? I'd also want the report to distinguish the demonstrated failure from the additional consequences inferred from reading the code.

6. I skimmed or would have skipped these sentences:

   > The entire repository is already public, including this finding and the proof page above.

   > The helper programs table entry 15, the last of the 16 on this xHCI, and sets MSI-X Enable, so the device model maps one vector.

   > Inside B the device is 0000:00:06.0, and 0000:00:11.0 above is its address in dom0.

   > The disable call came with a66e3fc8aacb in 2010, and the count with b5aadd4248d6 that year, both first in 4.1.

   > The reference of pciback, counted in used_entries, came with 4245d331e0e7 (2013, first in 4.3).

   > Models used: finding by Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, verification and tests by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

   > Written with AI assistance.

7. There is no “Testing and verification” fold in this rendering. I'd open the linked proof page before accepting a fix to check the before-and-after results, the regression coverage and the limits of the nested test environment.
