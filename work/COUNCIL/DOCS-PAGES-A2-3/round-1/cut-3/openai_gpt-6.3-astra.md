REPLACE "This folder holds the working papers behind the advisories: an older Xen and CPU side-channel audit, and the first-pass notes on the Qubes components." WITH "This folder holds the working papers behind the advisories." because the table immediately below lists both sets of papers.
REPLACE "What it is" WITH "Contents" because the column describes each folder's contents.
DELETE "They are archived as written." because the next section explains that the notes are unchanged and why.
REPLACE "Read this before opening the first-pass notes" WITH "Before reading the first-pass notes" because the heading needs no instruction to read itself.
REPLACE "The notes in `phase1/` and `phase2/` are kept unchanged, so the path from first finding to final advisory can be followed." WITH "We kept the notes unchanged so you can trace each finding to its final advisory." because the table already identifies both folders.
REPLACE "They are **not** the current statement of what is wrong:" WITH "They do **not** reflect the current findings:" because the shorter warning makes the same distinction.
REPLACE "They use short internal labels such as `F1` or `M2`. The advisories use plain titles instead." WITH "The notes use labels like `F1` and `M2`; the advisories use plain titles." because the examples already show that the labels are short.
REPLACE "Where a note and an advisory disagree, the advisory is right." WITH "If they disagree, trust the advisory." because the preceding sentence identifies both documents.
REPLACE "Each note starts with a link to the advisory that replaced it." WITH "Each note opens with a link to its replacement advisory." because the shorter sentence preserves the link's location and purpose.
REPLACE "Reviewed advisory, and what review changed" WITH "Advisory and review changes" because the original repeats review.
REPLACE "The reviews themselves are in [`verification/`](../verification/)." WITH "See [`verification/`](../verification/) for the reviews." because the extra emphasis adds nothing.
