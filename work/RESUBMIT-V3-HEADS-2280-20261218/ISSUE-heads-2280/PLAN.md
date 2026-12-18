# PLAN: linuxboot/heads#2280 in-place edit (author: Claude Opus 5.5)

Problem: our open [sec:high] issue opens without the four security grounds in its first paragraph and ends with a bare "Written with AI assistance.", so it fails the current disclosure and grounds checks. The Heads maintainer, tlaurion, is already fixing it in draft PR #2295 (nine commits, each linking #2280), which the body doesn't mention.

Constraints from the reader: #2295 is planned around a "disclosure walkthrough on #2280", and its commits follow the issue's three numbered problems (eval/sed, cpio traversal, Restricted Boot). No sentence of the body is quoted word for word in #2295 or its commits (checked: no 7-word overlap), and the issue has no comments.

## Options

A. Pointer only: add "Draft PR #2295 is the Heads maintainer's fix." under "Patches (anonymous RFC)" and fix the trailer. The lead stays as it is. Smallest diff, but the grounds stay split across paragraphs 1 and 2, and the judge already held this shape (HEADS-2280-PTR-20261217: grounds and disclosure FAIL).

B. Minimal in-place edit (three pieces): (1) replace paragraph 1 with a grounds-first paragraph: who prepared the boot media and what they control (USB boot config, ISO file, renamed signed ISO), the boundary (untrusted media text runs as root in the Heads initrd before `lock_chip.sh` and `tpmr.sh kexec_finalize`), the precondition per problem ("Boot from USB", which is a normal OS-install step; the unsigned-ISO prompt for the cpio case; Restricted Boot boards for problem 3), and what was shown (stock QEMU ROM, details below); (2) one pointer sentence to #2295 under the existing Patches heading; (3) the one-sentence disclosure. Everything else stays byte for byte: numbered list, table, key lines, screenshots, patches, three trace folds.

C. Rewrite as a short pointer issue (symptom, repro, fold, link to #2295), as the 16 Dec plan in RESUBMIT-V3-ISSUES-other-1 proposed. It reads best for a newcomer, but it moves text a maintainer is working from mid-series, and it drops evidence (the per-case table, regression results) that #2295's draft status still depends on ("Draft until full QEMU ROM boot validation ...").

## Trade-offs

- A keeps tlaurion's references safe but leaves a body the checks fail, and the judge won't post it.
- B changes one paragraph, adds one line and replaces the last line. Headings, numbering and every finding's wording stay as #2295 saw them. The cost is that the body stays long (12.9k characters), but the maintainer is already past triage, so length costs him little now.
- C is the D3.1 shape for an issue whose fix PR exists, but that rule assumes our PR carries the explanation. Here the fix PR is his, its body is short and it points back to the issue for the walkthrough, so the issue has to keep the explanation.

## Maintainers' preference (evidence)

- tlaurion builds his fixes from the issue itself: #2295 "Fixes the vulnerabilities reported in #2280", "Draft until full QEMU ROM boot validation and the disclosure walkthrough on #2280", and each commit carries `Link: https://github.com/linuxboot/heads/issues/2280` and splits the work along our three problems.
- Heads issues by other people that he answers (#2247, #2271) use the repository's bug template ("Please identify some basic details", bold "To Reproduce" and "Expected behavior"); #1320 is plain prose. #2280 never used it, and #2295 follows #2280's own numbered structure, so the structure stays.
- Heads requires a real-name Signed-off-by, and he wrote his own series instead of taking our patches, so the patches section becomes a reference and the pointer goes there.

Choice: B.

## Decision after council round 1

B, with the accepted corrections (round-1/RESPONSES.md): the lead gives each observation its own clause, with the unsigned-ISO confirmation as the cpio case's precondition and no flash, TPM or credential claim; the pointer says #2295 is tlaurion's fix in progress and that the QEMU results here cover the two RFC patches; the stale invitation "A maintainer is welcome to take them over under their own name." becomes "They stay here as a reference."; the disclosure reads "Written with AI assistance: AI models found these bugs, ran the QEMU tests and wrote the two RFC patches and this report, and no person re-ran the tests by hand."

## Text placement

- Visible: new grounds paragraph (first sentence names no file), the current paragraph 2 (QEMU versions), numbered problems, table, key lines, screenshot pair, the pointer line, patches as reference, regression and not-tested lines (all unchanged except the two new pieces).
- Folded: the three existing trace folds, unchanged.
- Proof page: full logs, harnesses, ROM sums (unchanged links at 60b85d4f; the pipeline adds the per-step model table).
- Last line: "Written with AI assistance: AI models found these bugs, ran the QEMU tests, wrote the patches and wrote this text, and no person re-ran the tests by hand."

The writer (prose_writer.py, clean context) writes only the three pieces; I splice them in and show with difflib that nothing else changed. The prose council round judges the whole spliced body exactly as it will be posted, with cuts applied only inside the new pieces.
