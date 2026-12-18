# Plan (version 3): rewrite advisories 24 to 45 of the tracker's outside-threat-model folder

Repository: faycalbaklouti/qubes-os-security-lab (our own public tracker). Files: the 22 pages `advisories/02-outside-threat-model-worth-fixing/24-*.md` to `45-*.md`, base `ad086bfd` (tracker main, 18 Dec 2026 00:13 UTC). Writer: Claude Opus 5.5 (the writer gate found Fable unavailable). This lane replaces DOCS-ADV-02-2, whose rewritten pages were lost with its host; its plan (version 3, after two plan rounds) and its critics' points are reused below.

## Problem

The pages bury the action and the status of each finding in long tables and dense technical text: table rows of 1,000 characters that scroll sideways on a phone, bold-labelled bullet lists, dash chains, internal audit IDs and review-process names in the prose. Most pages bundle several findings, and a reader can't tell from the first screen whether anything is a Qubes security issue or what to do. Pages 01 to 23 of the same folder were rewritten on 15 and 16 December to a common layout; pages 24 to 45 still use the old one.

## Options

A. Light edit: fix only what the style checker fails and add a status sentence. Least risk to facts; the reader still has to search for the point, and the folder stays in two styles.

B. The layout pages 01 to 23 now use, with every fact kept (details below).

C. One page per finding. Ruled out: files may not be renamed, moved or deleted.

## Option B in detail

- Title: the effect as a user meets it, and the component; no function names.
- Lead (one or two sentences): what fails, who meets it, what to do. If there is no workaround, say so instead of inventing advice.
- Verdict paragraph, decided per finding from the demonstrated effect and the boundary it crosses (D4.1a), never from its tag or opt-in status. "Not a security vulnerability under the Qubes threat model, because <ground>" only with a ground the project states itself: denial of service only (XSA tracker; not for memory corruption in the hypervisor); inside one qube (QSB-119), and only after checking that the code isn't Qubes code designed to process untrusted input; input that only dom0 controls; a component Qubes OS doesn't ship or load. Where the default installation is unaffected, the page says so as a limit, and explains the folder placement in its own sentence. Then why it is still worth fixing. Where this audit's own report carries a `sec` tag (the finding is listed in `advisories/UPSTREAM-STATUS.md`), the first lines give the four grounds (attacker, what they control, the boundary, the precondition and what was shown) and say why the page stays in this folder. The tag is described as this audit's, never as an upstream judgement.
- A narrow `| Status | <date> |` table: severity (the tracker's scale), this audit's tag, threat model, shown by, upstream (with the date of the state), fix, workaround; a row per finding where outcomes differ. A table that still scrolls sideways on a phone becomes short paragraphs.
- "No workaround has been verified" where the records show only that no workaround was tested.
- Sections as on page 13, each only where the page has content for it: summary (left out where it repeats the lead), Am I affected?, workaround, what goes wrong (one section per finding), fix and how it was tested, technical details, control-flow check, Corrections to this page (visible), Review records (one fold), then the `Models used:` line with the actual writer and reviewers from the records.
- The control-flow section says what was checked and its scope ("No tested case did"; harness, static analysis, or live), and keeps the recorded verdict (`PC_CONTROLLED = 0`) as evidence; no absolute "never".
- Identifiers a reader must recognise or type stay visible; implementation references (functions, files, lines, patch names, trace paths) move into folds whose summary says what is inside; at most two code names per visible sentence.
- Commands, paths, link destinations and quoted evidence (every verbatim block) stay exact; blocks may be folded or moved. Standalone internal labels (audit IDs such as `M2-01`) leave the prose; an ID inside a path or link target stays. A script compares code blocks, links, code spans and numbers before and after each page, and every visible sentence is compared by hand against the old page for reversed conclusions and lost qualifiers. Each changed factual claim is reconciled against its source and listed in SUMMARY.md.
- Upstream states come from `docs/submissions.md` (17 Dec 22:01 UTC), the GitHub snapshot (17 Dec 23:22 UTC) and `advisories/UPSTREAM-STATUS.md` (17 Dec 23:05 UTC), with dates. A stale statement is corrected and listed under Corrections.
- Every renamed heading keeps its old anchor (`<a name>`), the control-flow heading included: outside links and bookmarks are invisible to a repository search.
- Audit IDs of the form `M1-02` fail the checker everywhere and leave the pages (they stay in the linked records); "nested lab" becomes "Qubes OS running in a KVM virtual machine".

## Trade-offs

- Folding identifiers makes the visible page readable but hides search terms; the identifiers remain in the Markdown source.
- Dated upstream states go stale, but the docs refresh lane updates them, and a date tells the reader how old a state is.
- Where the evidence shows a security boundary was crossed, for tagged and untagged findings alike, the page explains how instead of saying "not a security vulnerability", and SUMMARY.md reports the departure from the brief. A disagreement between the evidence and this audit's tag, or the folder, is recorded separately in SUMMARY.md.

## Council

Per page, as council items `DOCS-ADV-02-2-A2-<NN>`, kind prose (cut pass and reader test), with the old page as the fact sheet. The predecessor's combined 712 KB diff made the critics time out at 900 s (rounds 4 and 5), so a single combined item can't be reviewed. At most three rounds per item; cuts that drop a fact are restored and answered in RESPONSES.md. A page still unresolved after round 3 is held, not passed.

## Acceptance per page

Rendered with `render_md.py` and viewed at desktop and phone width, light and dark, folds closed and open; `--check` has no ERROR. `style-check --kind issue` has no FAIL in the complete file (prose, tables, folds and link targets), except inside a verbatim block quoted from a recorded trace, which the brief exempts; each such FAIL is listed in SUMMARY.md with its line and source, and no command is changed. Every WARN is answered in SUMMARY.md. The fact comparison has no unexplained difference, and the manual comparison covers rewritten prose inside folds too. At the end the whole set is read once for terminology and cross-references.

## Which option the owner and the maintainers would prefer

B. The owner's brief asks for "better prose and visual design for clarity of the rendered markdown", with facts kept and files not renamed; pages 01 to 23 already follow B and were published. The Qubes security team's own texts put user action, summary, impact and affected systems first and give a reason with every "not affected" verdict (`security-writing.md`); unman: "The user facing material should be at the head" (QubesOS/qubes-posts#146).

## Decision

B, as detailed above. Plan rounds 1 and 2 were blocking (5 and 3 points, all answered in their RESPONSES.md); round 3 was clean, and its 10 non-blocking notes are applied (round-3 RESPONSES.md).
