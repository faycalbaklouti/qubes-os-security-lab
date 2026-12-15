# Plan (version 3): rewrite advisories 24 to 45 of the tracker's outside-threat-model folder

Repository: faycalbaklouti/qubes-os-security-lab (our own public tracker). Files: the 22 pages `advisories/02-outside-threat-model-worth-fixing/24-*.md` to `45-*.md`. Author: Claude Fable 5.2. Versions 1 and 2 were judged in rounds 1 and 2; `round-1/RESPONSES.md` and `round-2/RESPONSES.md` answer every point. This version carries the accepted changes and is the one the pages follow.

## Problem

The existing pages bury the recommended action and the status of each finding in long tables and technical detail. Cells run to 1,000 characters, lists use bold labels and dash chains, review-process names appear in the prose, and the pages are hard to read on a phone. Most pages bundle several findings.

## Options

A. Light edit: keep the structure, fix only what the style checker fails, add a status sentence. Least risk of losing a fact; the reader still has to search for the action.

B. A common skeleton with rewritten prose, every fact kept (details below).

C. One page per finding. Ruled out: the brief forbids renaming, moving or deleting files.

## Option B in detail

Title. One finding: the symptom as a user meets it. Several findings: the components and what is wrong with them. No function names, no rating word, no review-process name.

Lead. In this order: the worst effect and who can cause it (attacker by role), who is affected, what to do. If the page has no workaround, the lead says so instead of inventing advice. It doesn't repeat the title and doesn't open with how the audit worked.

Status paragraph, built from the page's own evidence. "Not a security vulnerability under the Qubes OS threat model" is written only with a ground the project states itself, linked where a link exists: denial of service only (XSA tracker; not used for memory corruption in the hypervisor), inside one qube (QSB-119; not used for Qubes code meant to handle untrusted input from another qube), input that only dom0 controls, a provider the receiver trusts by design when a maintainer said so (linked), code Qubes OS doesn't ship or build. Opt-in status, rarity and root inside a qube are not such grounds, and neither is the documentation's remark that firewalling is not leak prevention (dropped after round 2). Code that Qubes ships but whose vulnerable path Qubes patches block, or whose effect stays inside the qube's own stubdomain, gets the tracker placement with exactly that statement. Where a finding crosses a boundary but was shown only in a harness or only in an opt-in setup, the page gives this tracker's own placement as ours ("this tracker files it below its bar for a Qubes Security Bulletin because ...") and says what was and wasn't shown. One clause says what the fix gives.

Table. One finding: a table of item and value (tracker rating, upstream item with its dated state, affected package, where it was shown, fix). Several findings: a Findings table of at most three columns. Each row links to its section and gives what breaks, then the rating, the ground for its placement and the upstream state, and marks "retracted", "refuted", "withdrawn" or "superseded" where that applies. Our own title tag is called ours ("our title tag `[bug:low]`"); a maintainer's label (`P: minor`) is quoted separately, only where one exists.

Sections, each only if the page has content for it: What to do (workaround, self-check, how to read its output, where to run it), Who is affected, Fix (with the upstream state), Technical details, How it was verified, Code execution, Corrections, Records. On a page with several findings, each finding gets a numbered section of short plain paragraphs, and the exact identifiers (finding IDs, functions, files, line numbers) go into one fold per section.

Code execution. The visible text names what the control-flow review covered and gives its recorded result for this page, including code execution before the fix where the record has it (page 40). Findings of the page that the review's own component list doesn't name are named as not covered. Each proof gets its own fold with its verdict, checks, links and reproduce command; a page with several proofs has several folds.

Corrections. Dated corrections, then a list of refuted, retracted and withdrawn claims and patches of the page. Always visible, never folded. Left out when the page has none. A fix that upstream superseded is named in the lead only when it is the page's headline fix (XSA-549 on page 45); otherwise in its Findings row and in Fix.

Records. One fold: finding IDs where the checker allows them, the original report, the independent verification, and the reproducer if no section above links it. Review files whose names contain a model name are linked only there.

Last line. `Models used:` names every step the page reports (finding, verification, patch, patch review, live tests, text, text review) with the model the records name. The records searched are the review folder, the patch indexes and the files under `verification/verified-patches/`. Where they name none, the line says so, and it doesn't credit independent verification to findings that had none.

Links in table cells use reference style when the raw cell would otherwise be longer than the render tool's limit; the targets sit at the end of the file.

## Checks (per page, before the council's prose rounds)

- Fact comparison by script: every code block (content compared independent of list indentation), link target, URL, inline code span and number, before against after; each difference accounted for.
- Claim comparison by script, both ways: each old sentence matched against the new page, and each new sentence matched against the old page; every unmatched sentence is reviewed by hand. A new sentence stays only if the old page or a named source supports it.
- By hand: every statement of an evidence tier ("live", "verified", "reproduced", "shown") against the old text, and every Code execution summary against the components its proof lists.
- Upstream state: every finding and repository of a page is matched against `docs/submissions.md` (list of 14 Dec 17:48 UTC), the hourly GitHub snapshot, the submission manifest and the list of unsent patches, not only the items the old page links. Every added date and state comes from those sources.
- `render_md.py`: desktop and phone, light and dark, viewed; `--check` with no error.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: no FAIL outside verbatim blocks; each WARN answered in SUMMARY.md. Both outputs are attached for the prose rounds.
- Links: no incoming fragment link into these pages exists (inventoried). GitHub comment anchors are kept, anchors inside a page updated. The 7 fragments into pages other lanes are rewriting become page links with the section named in words.

## Trade-offs

- Audit IDs of the forms `M1-02` and `W2-4-08` fail the checker everywhere, so they leave the pages. They remain in the linked reports, ledgers and patch indexes, and SUMMARY.md lists them per page. Other finding IDs stay once, in a fold.
- A public IPv4 address used as a test example (page 34) fails the checker. Inside a verbatim block it stays and is reported as exempt; in prose it is described in words and the difference is logged.
- "nested lab" fails the checker. The page says what the system was: Qubes OS running as a KVM guest.
- Tracker ratings in file names and tables (LOW, MEDIUM, HIGH) stay unchanged and are labelled as the tracker's scale.
- Dated upstream states ("open on 14 December 2026") are kept: they stay true, and the tracker's refresh lane updates these pages.
- Where the brief's sentence ("not security vulnerabilities under the Qubes threat model") would be false for a finding, the page says what is true instead, and SUMMARY.md reports the departure.

## Which option the tracker's owner and the Qubes maintainers would prefer

B. The owner's brief asks for "better prose and visual design for clarity of the rendered markdown" with facts kept and files not renamed. The workspace rules ask for plain English that says what breaks and who is affected. The Qubes security team's own texts (`security-writing.md`) put User action, Summary, Impact and Affected systems first, Patching before Technical details, state limits as precisely as impact, and give a reason with every "not affected" verdict; B adapts that order. unman asks for user-facing material at the head (qubes-posts#146).

## Decision

B, as detailed above.
