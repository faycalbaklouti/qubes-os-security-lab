# Council EXP-U39-XEN-FABLE-mail-09, round 9 (mail, xen-project/xen), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut mail-09-msix-stale-entry.txt: openai/gpt-6.3-astra | 8 cuts applied, 1 not found | - | - | 40 s |
| reader mail-09-msix-stale-entry.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## mail-09-msix-stale-entry.txt

Cut text: `/srv/lanes/council/EXP-U39-XEN-FABLE-mail-09/round-9/cut-mail-09-msix-stale-entry.txt` (8 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "I showed the effect with" WITH "I saw this on"
- REPLACE "The reproducer and the test logs are" WITH "The reproducer and test logs are"
- REPLACE "I read the code at staging commit 217b999d4264." WITH "At staging commit 217b999d4264,"
- REPLACE "A fix has to make sure that a device doesn't move to another domain" WITH "A fix must prevent a device from changing domains"
- REPLACE "I repeated the test on a build with only one change:" WITH "I retested with one change:"
- REPLACE "All runs were in a Qubes OS 4.3.2 system nested under KVM, with" WITH "All runs used Qubes OS 4.3.2 nested under KVM, with"
- REPLACE "and the device was the NEC xHCI" WITH "and the NEC xHCI"
- REPLACE "I also didn't try a guest with its device model" WITH "I didn't test a guest with its device model"

### Reader

1. This is a Xen bug report about an HVM guest retaining control over a PCI device's MSI-X interrupt masks after forced detach. The report demonstrates that the former owner can interrupt the new owner's use of the device and asks where Xen should enforce cleanup.

2. The former guest can read and change the new owner's interrupt mask state. In the reported test, dom0 stopped receiving interrupts from the USB controller and couldn't detect a newly connected tablet until the former guest unmasked the interrupt.

3. There's no patch attached. The tested change removes the former owner's MSI bindings during deassignment, which also removes the stale MSI-X table entry.

4. The old bindings survive the ownership change. Removing them before reassignment prevents the former guest from retaining access. The report leaves open whether Xen should perform that cleanup itself or refuse deassignment until the toolstack does it.

5. I'd ask which component should own cleanup, how either approach affects existing forced-detach behavior, and whether normal device reassignment still works. I'd also want the actual proof link in place of `PROOF_URL`. The report clearly distinguishes the tested configuration from the configurations examined only in source.

6. I would have skimmed these sentences:

   - “In my runs xl went straight to the deassignment.”
   - “By my reading of libxl, xl does that for any guest with a stub domain, because the PCI backend entry belongs to the stub domain and not to A itself.”
   - “Xen ran with the Qubes OS default options plus a serial console and noreboot, and none of the Qubes patches touches vmsi.c or passthrough/pci.c.”
   - “The address-only match dates from commit 34097f0d3080 ("hvm: passthrough MSI-X mask bit acceleration") in 2009, first in 3.4.”
   - “Models used: finding by Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, verification and tests by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.”
   - “Written with AI assistance.”

7. Yes. I'd want to compare the original failure, the result with cleanup, and the negative control. There's no collapsed “Testing and verification” section in this rendering, though. The mail presents those results inline.
