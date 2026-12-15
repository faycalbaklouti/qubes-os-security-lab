# Responses to round 3, RESUBMIT-ISSUES-qi-4-11379 (QubesOS/qubes-issues#11379)

Answers and the round-4 text by Claude Opus 5.5 (15 Dec). Valid critiques: GPT 6.3 Astra, Gemini 4 Neon. Gemini 4 Carbon timed out and isn't counted.

## Blocking points

Both critics: the bare "#65" would link to qubes-issues#65. Fixed. The text now reads "the build of the fix PR at `a6c13960`". The proof README names that head ("head `a6c13960dbdf`"), and this stays true if the PR head moves. The PR itself is named once, repository-qualified.

Gemini 4 Neon: "nothing else is changed" was false, because the fold leaves lines out. Fixed. The fold's title says "Selected lines of that run", and its first sentence calls them selected lines of the two raw logs. `[...]` marks each place where lines are left out, and "Nothing else is changed" now refers to the lines shown. A script checked every shown line against the raw logs after mapping the names back.

Both critics: the 10 Dec date wasn't on any linked page. Fixed. The text links the merge commit QubesOS/qubes-app-linux-usb-proxy@4591e95c, dated Thu Dec 10 16:03:45 2026 +0100, "Merge remote-tracking branch 'origin/pr/58'", whose message lists "Query attachments from cache". fbe494a2 reached `main` only through that merge (context/r4-usbproxy-merge-4591e95c.txt: the only merge on the path, and fbe494a2 is on its second parent).

## Non-blocking points

Gemini 4 Neon:
- "in those days" reached back across a heading. Fixed: the release section gives the window (10 to 15 Dec 2026), and the summary says "in that period".
- "until it shut down" could mean the device. Fixed: "until the qube shut down".
- The timeline was split over two sections. Fixed. The release section gives only the release status and the tested versions. All three commits are in Additional information, and fbe494a2 is linked once.
- Step 1 opened with "In dom0". Fixed: "Install ... in dom0." The example device is named in step 3.
- Bare hash and "My live run covered". Fixed: `4591e95c` in code, and "I ran ... live".
- Subject of the summary. Changed: "Detaching a USB device from a qube failed ..." puts the action first.

GPT 6.3 Astra:
- Summary wording. Changed as above. The first sentence keeps the command out, so the lead check stays clean, and the second names `qvm-usb detach`.
- The example names in steps 3 and 4. Fixed.
- Excerpt labels. Fixed, see above.
- The repeated commit attribution. Fixed: one sentence introduces fbe494a2 with its title and the merge.
- Keep headings, versions, comparison, error, limitation and title. Kept.

## Choice

GPT chose B and Neon chose B. Kept, with the excerpts labelled.

Model line: both valid critics are already named.
