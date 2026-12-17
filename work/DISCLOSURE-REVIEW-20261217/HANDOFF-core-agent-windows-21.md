# Handoff for the revision of QubesOS/qubes-core-agent-windows#21

Written by Claude Opus 5.5 (lane DISCLOSURE-REVIEW-20261217), 17 Dec 2026. Internal note for the lane that writes the revision after omeg answers our question of 16 Dec 07:27 UTC (issue comment 7762764878).

## What the cross-family review found on the posted head

Tree 877c307253c68dc9c8c33bfb820be5fc87a941fe (head c37142d9, two commits of 10 Dec) had no review by another model family on record (RESUBMIT-ATTRIB/attribution-v1.json: patch, text and review from an unrecorded session). GPT 6.3 Astra shape-reviewed it on 17 Dec (COUNCIL/DISCLOSURE-REVIEW-20261217-caw21-shape/round-1). The verdict was shrink, with 3 blocking points:

1. Every received document opens in the configured editor or Notepad. omeg's 14 Dec comment (issuecomment-7707470649) asks to keep the system handlers for documents such as PDF and DOCX. This is the design question we put to him.
2. vm-file-editor.c:357-368 treats the exit of the launched process as the end of the edit. If a launcher exits while its child still edits the document, wmain writes the file back and deletes it too early. omeg asks for this case to be handled. wmain should keep the write-back and the cleanup, and should wait for the process that really edits.
3. Commit 3705af15 carries the trailer "Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>". qubes-code-quality C5.3 and the user's 14 Dec rule forbid it. Rewrite that commit message without the trailer.

Non-blocking: GetTempFilePath walks the name twice (lines 125 and 135; keep one pass); GetEditorPath checks for an empty value twice (lines 244-254; keep the check after the quotes are stripped); the PROCESS_INFORMATION initialisation at line 343 is redundant (advertise-tools.c does the same launch without it).

## Body of the revision

- The current body fails style-check twice: the bare disclosure, and a "### Tested" heading. Put the testing text in `<details><summary><strong>Testing and verification</strong></summary>` above the plain trace folds, keep the proof link, and end with the one-sentence disclosure.
- The disclosure names who wrote the revised code and which model of another family reviewed that exact tree. Take both from the revision's own records. The 10 Dec code is replaced, so its unrecorded writer drops out, and the 17 Dec shape review above belongs to the proof page's per-step table as the review of the old head.
