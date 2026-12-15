# Plan: rewrite 22 tracker pages (active isolation reports, community VPN audits, retracted reports)

Repository: faycalbaklouti/qubes-os-security-lab, base commit 32f9e19e. Author of the text: Claude Fable 5.2.

## The problem

The 22 pages hold correct facts in a form that is hard to read. Sentences run past 100 words, key-value tables have cells of 150 to 300 words, the index tables scroll sideways on a phone, and most paragraphs carry five or more code identifiers. A reader can't tell in the first screen what breaks, whether they are affected and what to do. The user asked for "better prose and visual design for clarity of the rendered markdown" with every fact, command, link target and verbatim trace kept exact.

## Readers

1. A Qubes OS user: am I affected, and what do I do now?
2. A Qubes or Xen maintainer: is the claim real, how far does the evidence go, what is the state upstream?
3. A researcher: where are the traces, the patch and the commands to reproduce?

The first screen serves reader 1, the middle of the page reader 2, the end reader 3.

## Options

A. Keep the layout and only shorten sentences. Smallest diff, lowest risk of losing a fact. The key-value tables with long cells and the bold-label lists stay, so the page still reads as a wall of text and still scrolls sideways on a phone.

B. One layout per page type, modelled on the order of a Qubes Security Bulletin (user action first, then summary, impact, affected systems, patching, references). Long table cells become short sections; a table is used only where items share columns; long logs go into folds; specialist detail (the program-counter proofs) goes into one uniform short section. Larger diff; needs a mechanical check that no fact is lost.

C. Split each page into a short user page and a technical appendix. Clearest first screen, but it adds files and breaks the rule that files are not renamed, moved or deleted, and inbound links would land on half the content.

## Choice: B

Evidence for B: the user's tracker rules ask for "simple, plain, human-readable English", "avoid cryptic IDs, jargon, or dense phrasing", "what breaks and how a normal Qubes OS user is affected in one clear sentence", most important first, and retractions that stay visible. The Qubes security team's own bulletins put "User action" first and explain the flaw once in plain words (all 31 QSBs since 2024). Maintainers called our texts "unfiltered LLM output" (Marek, 14 Dec) and "very verbose" (Ben, qubes-core-admin#905).

### Layout of an active report (folder 01, and the VPN reports with small changes)

1. `# Title`: the effect as a user meets it plus the component; no function names, no severity words (the severity stays in the file name and the facts table).
2. Lead paragraph with the four security grounds in plain words: who the attacker is and what they control, which boundary they cross, the precondition, what was shown and on what. Sentence 1 has no code names.
3. One or two sentences on the state: fixed or not, what to do. Then the line that the page is not an official Qubes Security Bulletin.
4. A two-column facts table with short cells: severity in this repository, affected versions, upstream status, fix, workaround.
5. `## What to do`: the self-check command and the workaround, or "update to version X".
6. `## What was shown, and what was not`: a three-column table (step, result, evidence) that keeps live results, sanitizer runs, models and source reading apart, followed by the untested parts.
7. `## How the bug works`, `## Evidence` (the decisive lines visible, long logs folded with a summary that says what they show), `## The fix`, `## Upstream history`.
8. `## Can it run attacker code?`: the program-counter verdict in one plain sentence, a small table of proof links, the technical basis folded, the reproduce command.
9. `## References`, then the model line.

### Layout of a retracted page

`# Retracted: <what was claimed>`, then the reason for the retraction as the first paragraph, then where the page came from and when, what was claimed, what is still valid (narrower patches, moved observations), the program-counter section and references. The sentence "The text below is unchanged" goes, because the text does change; git history keeps the old wording.

### Layout of the three index pages

Short intro, then one ranked table with three columns and short cells (report, what happens, proof and fix state), then short sections for bulletin cross-references and retracted items. No cell over about 40 words.

## Decisions that apply to every page

- Verbatim blocks are copied from the original by a script (`tools/build.py`), never retyped. The script then compares original and result: fenced blocks byte for byte, link targets, inline code spans and every token that contains a digit. Each missing item is restored or explained in SUMMARY.md.
- Internal finding IDs (for example the `M4-01`, `H10-01`, `W2-6-03`, `QSTUB-01` series) leave the visible text; each defect gets a plain name, with the public issue number and the patch name as keys. Link targets and verbatim traces keep them. SUMMARY.md lists the mapping.
- Each page ends with `Models used: ... text by Claude Fable 5.2.` Model names that a page gives for a review step move into that line, since the style checker allows them nowhere else.
- No lab host names, cloud provider names or internal paths in the prose; "the lab" is described as Qubes OS 4.3.2 running in a KVM virtual machine or on bare metal, whichever the trace says.
- Terms follow the Qubes glossary where the meaning stays the same: qube, net qube, disposable, dom0 as a plain word. Code font only for what a reader types or searches for.
- Statuses of issues and pull requests are checked against `docs/submissions.md` and the hourly GitHub snapshot; each correction is listed with its source.
- Headings never skip a level, every code block has a language, every fold has a summary, tables have at most three columns.

## Trade-offs accepted

- The diff is large (every page changes), so the review rests on the mechanical fact comparison and on the rendered pages, not on reading the diff line by line.
- Dropping the internal IDs removes a search key for readers who start from the ledgers. The ledger rows link to the advisory pages, so the path from a ledger to a page still works.
- Retitled pages keep their file names, so links still work, but a reader who remembers the old title has to recognise the page by its path.

## Decision

B, as laid out above.

## Decision after council round 1 (14 December 2026)

Option B stays, with these changes. All three critics (Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon) chose B and blocked the first version; the answers to every point are in `round-1/RESPONSES.md`.

- Order of an advisory: title with the effect and the component, a lead with the four security grounds and what a test showed, "What to do" with the self-check directly after the lead, the note that the page is no official bulletin, an "At a glance" table, who is affected, what was shown and what was not, the mechanism, the evidence with its environment, the fix, the upstream history, references, the model line.
- A page is checked at the level of claims, not only tokens: a table of claims with their evidence tier on each advisory, a record of every dropped token and every changed statement with its source, and prose rounds by other model families on the whole diff.
- Statements about upstream branches, packages and advisories carry the date of their check.
- The model line is built from the review ledgers and says where no record exists.
- Tables only where items share columns and fit a 390 px screen; everything else is prose, a list or a fold with a summary that says what is inside.
- The trade-off "the review rests on the mechanical comparison" above is withdrawn: the claim-level gates replace it.
