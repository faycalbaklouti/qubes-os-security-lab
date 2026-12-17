# Responses to council EXP-U39-XEN-FABLE-mail-09, round 9

Author: Claude Opus 5.5 (lane EXP-U39-09-COUNCIL; the writer gate's model, `.fable.state` "up ... anthropic/claude-opus-5-5" at 01:14 UTC), 17 Dec 2026, 01:31 UTC.

Round 9 judged the exact queued text (`R/EXP-U39-XEN-FABLE/mails/mail-09-msix-stale-entry.txt`, sha256 `5cf21f5a0eae...`, the same bytes as round 8) with the round-8 context. GPT 6.3 Astra gave both critiques: the cut pass (40 s, 9 edits, 8 applied, 1 not found) and the reader test (32 s, the lead restated, 0 open points). RESULT: clean. This is the first round on this text with a valid critique from a family other than Google's; Gemini 4 Neon and Gemini 4 Carbon judged the same bytes "ready" in round 8.

The revised text is `R/EXP-U39-09-COUNCIL/mails/mail-09-msix-stale-entry.txt` (sha256 `8620a026913b...`, 5,624 bytes), and round 10 judges it. Visible words went from 1,034 to 1,008. `style-check --kind mail --repo xen-project/xen --title "<subject>"`: 0 failures and one warning, S6 on the model line, which the disclosure rule keeps in one piece. Changed paragraphs are rewrapped at 72 columns; no other line changed.

## Cuts (GPT 6.3 Astra)

1. REPLACE "I showed the effect with" WITH "I saw this on": accepted. A plainer verb for the same observation, and "this" picks up the effect described in the paragraph before.
2. REPLACE "The reproducer and the test logs are" WITH "The reproducer and test logs are": accepted.
3. REPLACE "I read the code at staging commit 217b999d4264." WITH "At staging commit 217b999d4264,": rejected. The merged sentence would carry three code names (the commit, `deassign_device()` and `pci.c:894-959`), one more than W11 allows. The separate sentence also keeps the evidence tiers apart: the code was read at staging, and the test ran on 4.19.6.
4. REPLACE "A fix has to make sure that a device doesn't move to another domain" WITH "A fix must prevent a device from changing domains": accepted, with "moving to another domain" kept. The positive form is shorter (S8), and "move" is the verb the cause paragraph uses for `deassign_device()` (W9, one term per referent). New text: "A fix must prevent a device from moving to another domain while the old owner still has an MSI-X table entry or MSI bindings for it."
5. REPLACE "I repeated the test on a build with only one change:" WITH "I retested with one change:": accepted in part, as "I retested on a build with only one change:". "Only" and "a build" carry the claim that the hypervisor differed from the shipped one in this change alone (`logs/test-build-09-only.log`); without them the sentence could mean a change to the setup.
6. REPLACE "All runs were in a Qubes OS 4.3.2 system nested under KVM, with" WITH "All runs used Qubes OS 4.3.2 nested under KVM, with": accepted.
7. REPLACE "and the device was the NEC xHCI" WITH "and the NEC xHCI": rejected. Without "the device was", the emulated xHCI reads as a third part of the virtual platform, and the sentence no longer says which passed-through device was tested.
8. REPLACE "I also didn't try a guest with its device model" WITH "I didn't test a guest with its device model": accepted.
9. REPLACE "The MSI-X table emulation involved is x86-only." WITH "This MSI-X table emulation is x86-only.": not applied by the tool (the text has a line break inside the quoted span), and rejected. The sentence before is about the 2009 commit, so "This" would point at nothing in it (W7: repeat the noun when the antecedent is further back).

## Reader (GPT 6.3 Astra)

Answers 1 to 4 restate the lead, the effect on dom0, the tested change and the open question correctly. The reader read the cut text; the lead (paragraphs 1 and 2) is the same in the cut text, the round-9 input and the revision.

Answer 5, the real link in place of PROOF_URL: the publisher puts the README permalink there before the mail goes out (queue item notes). No text change.

Answer 6, the sentences the reader skimmed:
- "In my runs xl went straight to the deassignment." and "By my reading of libxl, xl does that for any guest with a stub domain, because the PCI backend entry belongs to the stub domain and not to A itself." Kept. They state the precondition and how common it is, which belong to the security grounds (D4.1), and they answer a maintainer's first question: why the unplug request didn't release the vector.
- "Xen ran with the Qubes OS default options plus a serial console and noreboot, and none of the Qubes patches touches vmsi.c or passthrough/pci.c." The boot options clause is deleted. None of those options bears on the MSI-X table emulation, and the proof README lists them under Setup (the Qubes OS defaults plus `console=vga,com1 com1=115200,8n1 noreboot`), while the `xen_commandline` line of each log in `logs/` shows the whole command line. The second clause is a required fact: it tells an upstream reader that the downstream build doesn't change the code involved (README, "Code history": none of the 80 patches of `xen-4.19.6-7` touches the two files). It moved, as its own sentence, into the paragraph about versions, right after "I ran only Xen 4.19.6." (T2).
- "The address-only match dates from commit 34097f0d3080 ("hvm: passthrough MSI-X mask bit acceleration") in 2009, first in 3.4." Kept: it gives the affected releases.
- "Models used: ..." and "Written with AI assistance." Kept: the disclosure always stays (owner decision 5 in the round context).

Answer 7, no "Testing and verification" fold: a mail to xen-devel is plain text, and the testing goes in its own paragraphs (D5.6). No change.
