BLOCKING: none

NON-BLOCKING:
- "fails here too, while mainline completes it" (paragraph 1): "here" can be read as "with v3", since the whole mail is about v3. It also uses the present tense for one specific run (S4). | "With that patch applied, the same request also failed in a QEMU test, while mainline completed it."
- "The runs below cover v3 with uvcvideo and snd-usb-audio as the ISO consumers": case 4 is the SG request device, and neither of those drivers is involved there, so the claim goes past the evidence (T7). | "Cases 1, 2, 3 and 5 use uvcvideo and snd-usb-audio as the ISO consumers." Or drop the clause, because each case already names its consumer.
- "After cases 1, 2 and 5, vhci_hcd dropped the connection with v3, ..." has a misplaced modifier: "with v3" seems to attach to "connection" (S1/S7). | "With v3, vhci_hcd dropped the connection after cases 1, 2 and 5, and a newly attached device then streamed 5 of 5 frames."
- "These runs cover only the replies above" contradicts the sentence just before it, which reports the normal UVC, UAC1 and SG runs (T7). | "All runs used ISO IN in QEMU. Not tested: ISO OUT, SG replies that need relocation, real USB hardware."
- The text switches from "uses a scatterlist" to "SG" without linking the two terms (W9). Linux readers will cope, but the change costs nothing. | In paragraph 1 write "uses a scatterlist (SG)".
- Case 2's mainline entry drops the `pad_iso: bad dst` line (3/3 on the page), which Yongjin named in his report. It is the one observable that tells case 2 apart from case 1 on mainline. | "mainline: same pointer, "pad_iso: bad dst" logged, no KASAN report".
- Disclosure line: "review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5" lists round-1 critics only. Also, this harness's category list names the Astra model "GPT 6.2 Astra", so the version number doesn't match. | Before sending, fill the line from the council record: the exact model versions, and every critic with a valid critique in rounds 1 and 2.
- Trade-off between length and completeness. linux-usb test replies are often a line or a `Tested-by:`. But no tag is possible here, and v3's own notes are long and structured. So the five-entry list is acceptable, and Shuah, as usbip maintainer, gains from seeing mainline's outcome for each case. Keep it as it is. Don't add the dequeue UAF, the control rows or the usbmon lines. | none

CHOICE: Option A with the one pointer clause and no quote, as decided in round 1. Yongjin's own report on this list is unquoted plain paragraphs (<20261213194755.2030-1-contact@marulee.dev>). The clause says why UVC results on v3 are news without lifting his Raspberry Pi sentence, which our runs don't cover. A plain "I withdraw 2/4" is also better than asking the maintainers to drop a series that Greg already refused (<2026121222-prism-refining-4f02@gregkh>).

VERDICT: ready after the non-blocking changes
