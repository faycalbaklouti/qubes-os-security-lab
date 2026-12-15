# Responses to council round 1 (plan), DOCS-PROOFS-04

Author: Claude Fable 5.2. Critics: GPT 6.3 Astra (4 blocking), Gemini 4 Neon (5 blocking), Claude Opus 5.5 (1 blocking). Every point is answered. "Accepted" names the change; "rejected" gives the reason and its evidence. The decisions are recorded at the end of PLAN.md.

## GPT 6.3 Astra, blocking

1. Leads overstate what the test proves ("The pull request fixes the bug", "which fixes #11365"). Accepted. Every lead now says what the run showed, in the past tense, and says "backport" where a backport was tested. The upstream line reads "Pull request: ... Issue: ..." with no "fixes".
2. Role placeholders change recorded commands. Accepted in part. Existing fenced blocks stay byte for byte. Commands that the old pages gave inside sentences or tables and that contain a lab qube name are shown with qubes-doc variables (`<TARGET_QUBE>`), and the page says so; PROOF-RULES step 3 asks for exactly this ("map them to role names in any excerpt meant for publication (say so in the proof README)"), and style-check fails on a lab name anywhere in the file. No new fenced block with lab names is added.
3. No check for lost evidence (AWS dropped, a measurement dropped). Accepted. `tools/factcheck.py` compares every page with the base: fenced blocks byte for byte, every inline code span, every number and every link target; each difference is listed in SUMMARY.md with its reason. The cloud provider stays on the pages that named it, as "on Amazon EC2" (style-check treats the three-letter form as a lab host alias). The 7.36 s figure stays: the finder lane's unpublished log `EXP-U7/finding-01/poc/traces/run-20000.log` has it (`entries=20000 ... features_request_s=7.36`). The page now says that this log is not in the folder, and SUMMARY.md lists publishing it as a follow-up.
4. The decisive refusal can't be read on a phone. Accepted. The deciding words are quoted as an exact substring inside the sentence (`address 10.137.0.250 is already used by another running qube`), which wraps on a phone, and the sample's fenced block is gone. The width check now also reports fenced blocks.

## GPT 6.3 Astra, non-blocking

- Common order without compulsory sections; `Files` only where it saves a search; no new files. Accepted.
- Table wording ("Echo requests from the original qube (3 sent)"), check at 390 and 1280 px in light and dark with folds open. Accepted.
- The role-name sentence explains the page instead of the actors. Accepted: "The raw logs use the original test names for these qubes."
- Short linked labels in tables, link every named artifact and PR, keep qualified issue references where the index rejects URLs, extend the index separately, run both link checks on the final tree. Accepted.
- "Hash tables become lists" against "bullets only for the file index". Accepted: plain bullets for the file index and for flat reference data such as hashes; numbered lists for steps.
- Folds by evidentiary value, not by a line count; no repeated result in lead, table and paragraphs. Accepted.
- KSM sentence with antecedent and reason. Accepted, in the form proposed.
- Dated corrections; the withdrawal first on the `default_dispvm` page; the superseded HVM test set apart from v2. Accepted.
- "finding by unknown" reads as a placeholder; keep the original credits apart from the rewrite. Accepted: "finding not recorded"; the line names finding, patch and verification from the attribution record, then the rewrite and its review.
- Title: legacy term and a broader guarantee than the test. Accepted: titles say what the run showed and use "net qube".
- Sentence rewrites of the lead, "the pull request's head", the comma splice, the not-covered sentence. Accepted.
- Style and render results as acceptance criteria for every page. Accepted; `check_index.py`, `test_index.py` and `secret_scan.py` run on the final tree too.

## Claude Opus 5.5, blocking

1. The line that proves the claim is cut on a phone and the width check misses fenced blocks. Accepted, as GPT point 4.

## Claude Opus 5.5, non-blocking

- `<UPPER_CASE>` placeholders; verbatim commands unchanged. Accepted.
- Extend the index gate in the same push and link every issue, or keep plain text the same way everywhere; delete the sentence about the 11414 note. Rejected for this patch, accepted as a follow-up. The gate needs `EXPECTED` in `check_index.py` and an entry per issue in `github-issues-2026-12-14.json`; both are tracker tooling data outside the 26 pages this lane was given, and the queue record for the 11414 note asks for an implementation lane to do it. Issues the gate knows are linked, the others stay plain text on every page, and SUMMARY.md lists the eleven numbers and both files. The sentence is deleted from the plan.
- Lists for file index and hash lists. Accepted.
- `Files` only where the page has more files than the text links. Accepted.
- The FeaturesRequest figure. Accepted, see GPT point 3: a lane record has the log.
- Title term, long subject, "blocked pings got out", tense switch, repetition above and below the table, the page talking about itself, "not relevant here" without a reason, `3/3`. Accepted, each fixed in the sample and applied to all pages.
- Model line. Accepted, see above. The note about Gemini-written parts of open PR #1011 goes to SUMMARY.md for the orchestrator.
- The plan's last line points to nothing. Fixed.

## Gemini 4 Neon, blocking

1. Lab names in fenced blocks fail style-check; the plan misstates the checker and the 11414 page; immutable file names with lab names. Accepted, with one part rejected. The plan is corrected: the checker scans the whole file, and the 11414 page has no lab name at all. No new fenced block carries a lab name. File names that contain one (`top-e2e-...log` on the expire-on-resume page) are reached through a link to their folder and a description. Rejected: editing the existing fenced journal excerpt on the paranoid-restore page. The lane's brief says "every verbatim trace or log block byte for byte (you may fold or move a block, never edit its inside)" and "verbatim blocks are exempt; say so where the checker flags one". SUMMARY.md lists each such flag with its line.
2. One fixed skeleton contradicts the sample, breaks the headings the 11414 note names, and leaves out security grounds and single-log pages. Accepted, with one part rejected. The order is common, the sections are not compulsory, and pages keep their own sections (workaround, headroom, history, media). The `default_dispvm` status note is written for the headings of the rewritten page. Pages that claim a security impact (backup-restore tags, expire-on-resume) state the grounds right after the lead. Rejected: adding security grounds to pages that only record a test of a `sec`-tagged PR (#999, #704, #1029). Those pages never made a security claim, and the brief forbids adding claims ("Keep every fact exactly"; claim bar: nothing beyond what the page shows). They link the pull request, which carries the grounds.
3. KVM wording and KSM on every page. Accepted. KVM wording only for runs inside a KVM virtual machine; bare-metal and container pages keep theirs. KSM only where the page records it, with the acronym spelled out and the reason the result does or does not depend on it. Pages with no KSM record (1017) get none; SUMMARY.md lists the gap.
4. Lists, 5- and 6-column tables, screenshots. Accepted. Every table that overflows at 390 or 1280 px is restructured. The two 1018 screenshots are embedded with short alt text; the three dom0-home-chown ones stay embedded.
5. The model line must name the council reviewers, and the expected S6 warning needs its sentence. Accepted. The line ends with the review of the rewrite; SUMMARY.md explains the S6 warning once for all pages (the line's form is fixed by the checker).

## Gemini 4 Neon, non-blocking

- The gate also reads the JSON snapshot; restore the 11414 comment link once the gate is extended. Accepted into the follow-up.
- Terminology per the glossary in headings and prose; identifiers in backticks; no sentence starting with a lowercase daemon name. Accepted (net qube, app qube, disposable, disposable template, interface qube, management qube; class names only in code font).
- D0 points on the sample's lead and body. Accepted, as for the other two critics.
- FeaturesRequest: the 24.60 s request sent 20,000 new entries with 60,000 then stored. Accepted: the page follows the log's wording, and every figure of that page is checked against its logs.
- Width check for `pre` blocks; 40-character hashes. Accepted for the check. Rejected for the hashes: a full hash is longer than one phone line in any position (about 35 characters fit), it wraps without loss inside a sentence, and shortening it would drop an exact value the brief says to keep.
