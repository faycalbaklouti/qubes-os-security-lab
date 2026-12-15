# Round 10 answers, part B (pages 12 to 23), DOCS-ADV-02-1, written 15 Dec 2026 by Claude Opus 5.5

Keys: G = GPT 6.3 Astra, N = Gemini 4 Neon, C = Gemini 4 Carbon; B = blocking. G and C said ready; all three confirmed the round-9 fixes of page 18 (the measured bytes under the trace) and page 22.

## Blocking point (N)

- N-B1 (18, Technical details, the end-of-data trailers): fixed in general terms that cover every case N listed. When nothing matches, the loop doesn't run and the whole rest of the request's 64-byte path field goes back; in the Windows build `StringCbCopyA` doesn't zero the path after the copied name, so bytes of earlier, longer entry names or of the request can stay. The sentence no longer lists the cases: "The end-of-data trailers (`daemon/db-cmds.c:589-593, 641-645`) reuse the header of the request. The daemon sets the type, clears the length and the first path byte, and sends the header back to the client that made the request, with its other bytes unchanged. Those bytes come from that request or from the entry names just sent to the same client." Source: `handle_multiread()` and `handle_list()` at `0e21ba358084` (EVIDENCE-round-9.md), with the `#ifndef _WIN32` split of the path copy.

## Non-blocking points

- N (18, "fills every field of its header except the padding" mixes fields and padding): fixed: "In the Linux build, `qubesdb_fire_watches()` (`daemon/db-core.c:244-275`) fills every field of its header and leaves only the alignment padding unset. It sends that header to the local watch clients of whichever daemon runs the function."
- N (18, "sends the rest back" although the whole header is sent): fixed with N-B1 ("sends the header back ... with its other bytes unchanged").
- C (18, the trailer wording in the unmatched and Windows cases): fixed with N-B1.
- N (22, "a race on it" after both the path and the frame): fixed: "a race on that frame".
- C (18, "guest" in the corrections section, W9): fixed: "No raw console log or vchan capture from the qube was archived for those additional assertions." and "the live raw-vchan check between dom0 and a qube on Qubes OS 4.3.2".
- C (22, present passive for past runs): fixed: "The patch was compiled into ... and booted in Trace 32. In a userspace harness built from the real Xen source, ASan went from `exit=1 -> 0`, and the harness checked the reference balance for multiple pages". "multiple pages" stays, because the log doesn't give a count the page could state.
- C (22, code font on `PVH` and `dom0`): kept. Both are used in code font in the base page and elsewhere on this page; changing every use is formatting churn without a reader gain.
- G (18, the `#` note could be shorter): kept, because "of this page" tells the reader who wrote the notes.
- G, N, C (structure, W11 on unchanged lines, D2.6): agreed.

Round 11 part B confirms these changes on pages 18 and 22.
