# DOCS-ADV-01, round 2 (prose): answers to every point

Author of the pages: Claude Fable 5.2. The answers below and the changes marked "(Opus 5.5)" were made by Claude Opus 5.5 in a resumed session, after both routes to Fable 5.2 failed. The round-2 fixes marked "(Fable 5.2)" were applied by Fable 5.2 before its session ended.

Round 2 had one valid critique (Claude Opus 5.5). GPT 6.3 Astra ended after its routing line (18 s), Gemini 4 Carbon returned nothing (18 s), and Gemini 4 Neon returned an empty answer after 654 s. Fast failures of these critics show up in many other lanes' rounds at the same time, so they look like provider failures, not reactions to this artifact. Round 3 runs on the revised pages.

Diff size: the round-2 artifact had 22 files, 3276 insertions and 995 deletions. The round-3 artifact has 22 files, 3297 insertions and 994 deletions. It grew by 21 lines: the 05-HIGH table split into two tables, four "Am I affected?" subheadings, and one link definition. `delta-round2-to-round3.patch` shows every change since round 2 (12 files, 105 insertions, 83 deletions).

## Claude Opus 5.5

Blocking:

1. "Fixed for users" in the folder-01 index overstated the fix state of 01-HIGH, 02-HIGH and 06-MEDIUM. Accepted. The three cells now read "Fixed by QSB-129 in three dom0 kernels, such as `6.18.66-2`. They are only in security-testing and current-testing." and "Fixed by QSB-128 in version 4.3.20 of the GUI daemon. It is only in security-testing and current-testing." (Fable 5.2, reworded by Opus 5.5). The date moved into one sentence above the table, "The last column gives the state of the fix on 14 December 2026", so that no cell repeats it and the table fits a phone (Opus 5.5). "Three dom0 kernels" matches the advisory pages, which list `7.3.7-2`, `6.18.66-2` and `6.12.120-2`. The repository state was checked again at 22:33 UTC on 14 December 2026 and was unchanged: `current` has kernel `6.18.64-1` and `qubes-gui-daemon` `4.3.18-1`, the two testing repositories have `6.18.66-2` and `4.3.20-1` (`facts/repo-index-checked.txt`).
2. VPN 03-MEDIUM paraphrased HW42's verdict. Accepted (Fable 5.2). The page now quotes the comment word for word and links it: "The described behavior (forwarding allowed to non vif interfaces) is correct, but the reasoning is wrong." The text was checked against the comment `issuecomment-7369112054` of 3 December 2026 in the GitHub snapshot.

Non-blocking:

1. Pages read and intended changes checked. No change needed.
2. 05-HIGH lead claimed live audio for a qube that stops reading. Accepted (Fable 5.2): "If the qube reads its audio channel slowly, the audio keeps arriving. If it stops reading, dom0 keeps recording into a buffer, and the qube can receive that audio once you attach the microphone again." This matches the page's own stall section and the stock "stall" row (881,852 B after the re-attach).
3. W12 over-corrected possessives. Accepted (Fable 5.2). The stilted "of" phrases were turned back into possessives on 08-MEDIUM, the retracted index, 02-HIGH, 05-HIGH, 05-MEDIUM, 07-MEDIUM, 04-HIGH, 06-MEDIUM and VPN 03. "The own claim of this audit" and "the own color of the qube" are gone. One cell on 08-MEDIUM keeps "by the frame of the window manager instead", because "manager's" made that table 9 px wider than a 390 px screen (Opus 5.5).
4. VPN 03-MEDIUM, the sentence about the IPv6-off patch. Accepted (Fable 5.2): "The patch for systems with IPv6 turned off matters for VPN kill switches too. Advisory 49, section 3 describes it. It preserves the `ip6 qubes custom-forward` chain that community kill-switch scripts use."
5. W9, two range notations. Accepted (Fable 5.2): "703,440 to 705,488 B" and "78.1 to 83.7 ms". Ranges inside code spans (`t=3..15s`, `stable-4.17..4.22`, `[960..967]`) are notation and stay.
6. 05-HIGH container table with three values per cell. Accepted (Fable 5.2). It is now two tables, latencies first, then capture state and frames, and the paragraph that decoded the cells is gone. Both fit a 390 px screen.
7. 05-HIGH model line. Rejected with evidence. The body of qubes-gui-daemon#198 in the snapshot of 14 December 2026 ends with "Written with AI assistance." and has no "Models used" line, and `proofs/QubesOS__qubes-gui-daemon__198/README.md` has none either. So the page keeps "This repository does not record which models found, tested and patched this issue."
8. Folder-01 README, undated package sentence. Accepted (Fable 5.2): "On 14 December 2026, `qubes-gui-daemon-4.3.20-1.fc41` was in ...".

Choice: the critic chose to keep the 08-MEDIUM command blocks unchanged with the sentence that Trace 52 supersedes their comments, and to keep both microphone series with the "1 of 6" count in the lead. Both are already so on the pages.

## Other changes since round 2 (Opus 5.5)

- Folder-01 index, first row: "Showing dom0 execution needed deliberate help from dom0" read as if dom0 helped on its own. It now says "The dom0 code execution was shown only with a test helper in dom0", as the advisory's lead does.
- Short dates in prose ("10 Dec 2026", "30 Nov 2026", "2026-12-09") are written as "10 December 2026" like the rest of the pages: folder-01 index (4 places) and VPN 02 (5 places).
- The empty second header cell of the first table on VPN 01, VPN 02 and VPN 03 now says "Details", as on the advisories.
- Pages edited in this session say so in their model line: "text by Claude Fable 5.2, with small edits by Claude Opus 5.5" (folder-01 index, 08-MEDIUM, VPN 01, VPN 02, VPN 03).

After these changes, all 22 pages pass `tools/build.py` (verbatim blocks byte-identical; the only reported link change is the corrected WORKAROUNDS anchor on the folder-01 index), `render_md.py --check` (0 errors, 0 warnings), the 390 px table check with the render tool's fonts (0 tables too wide) and `style-check --kind issue` (failures only inside verbatim blocks and in link targets that are file names).
