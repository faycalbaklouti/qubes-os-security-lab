# Round 1 responses, DOCS-PATCHES-2-A2-2 (v3, qwt, qemu-upstream-master, xen-upstream-staging)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cut and reader). Result: clean, 0 open reader points.

The cut texts were taken as the author's text. The changes made after that, each with its reason:

| Page | Cut | Response |
|---|---|---|
| v3 | "sits outside the Qubes security bulletin bar" became "falls below the Qubes security bulletin threshold" | Rejected: the bar is about the threat model (opt-in tools), not a severity threshold. Restored "Qubes Windows Tools are opt-in, and this sits outside the Qubes security bulletin bar, in advisory 40." |
| v3 | "The evidence is a sanitizer test bound to the real source." became "The sanitizer test uses the actual source." | Rejected: the evidence tier must stay explicit. Restored, and the style-check semicolon split into two sentences. The other 11 cuts accepted. |
| qwt | 11 cuts | Accepted. "On 16 December we sent" became "this audit sent", the voice of the rest of the tracker; the style-check semicolon in the lead split. |
| qemu-upstream-master | The lead lost what the three diffs fix | Rejected: a patch page must say first what each patch fixes (task brief). Restored in two short sentences. |
| qemu-upstream-master | Deletion of the lead's sentence on where the diffs went | Accepted; "Where they were sent" says it. The fragment "As of 17 December 2026, no reply or new `xen-usb` commit in QEMU." became a full sentence. The other cuts accepted. |
| xen-upstream-staging | The lead lost the three fixes | Rejected for the same reason; restored as a second sentence, so the first sentence names no code. |
| xen-upstream-staging | "The state upstream below is from the advisories, on 17 December 2026." became a line ending in a colon right before a heading | Rejected: a colon before a heading reads as a broken list. Now "Each section below gives the upstream state from the advisories on 17 December 2026." The labels "Diffs:", "Diff:" and "Advisory:" made the same in all three sections, and the checksum line matches the other pages. |

Reader answers: no blocking point. Answer 6 lists the `Target:` and `Fixes:` lines, the file lists and the `.diff` naming note; they were kept because a reviewer needs the commit references, and the naming note explains why these files don't use `.patch`. The readers' answers 2 to 4 ask for user impact and the reason for each design; those are not in the sources, so nothing was invented.
