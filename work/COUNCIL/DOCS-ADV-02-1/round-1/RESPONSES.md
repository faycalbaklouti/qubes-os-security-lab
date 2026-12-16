# Responses to round 1 (plan), DOCS-ADV-02-1

Valid critiques: GPT 6.3 Astra (4 blocking, 6 non-blocking) and Gemini 4 Carbon (4 blocking, 6 non-blocking). Claude Opus 5.5 returned an empty answer and Gemini 4 Neon only its routing line; both count as not done. Every point below is answered; the changes are in PLAN.md ("Decisions after round 1") and in the pages.

## GPT 6.3 Astra, blocking

1. Verdict stronger than the evidence. Accepted in part. The verdict sentence now has the bugs as its subject and gives the reason in the Qubes project's own categories (in-VM only, needs a dom0 administrator action, denial of service only). Each finding was checked against the exception for Qubes code that processes untrusted input. Where the only reason is this repository's own evidence bar, the page says that instead of a verdict (04). Rejected: replacing the verdict everywhere by "The tests showed no effect outside the affected qube". The brief asks for the plain verdict in the first lines, and for the in-VM and dom0-administrator cases the reason is structural, not an observation.
2. The advice excluded an affected configuration (09, clipboard wipe). Fixed. Rule added: on a page with several findings, the lead names every configuration that changes the advice.
3. Proof summary conflated test results with a complete fix. Fixed. "All memory defects are closed" is gone; the fold states the harness results; the visible paragraph says "observed" and gives the evidence tier in the proof ledger's own words (standalone harnesses and static analysis, no live Qubes OS test).
4. Section links. Fixed. Every old section heading is kept where its section survives; a renamed heading keeps the old anchor through an inline `<a name>`; `anchors.py` compares the anchor sets of the base and new file with the render tool's own slug rules and must report "lost: none". A tracker-wide search and a search of our upstream posts found no incoming fragment link into these 22 files.

## GPT 6.3 Astra, non-blocking

- Lead opens with background: accepted. Sentence 1 states what fails, main clause first.
- Table policy against the mobile guidance: accepted, see Gemini 3. The applicability check ("Am I affected?") now comes before the detailed findings.
- Corrections and provenance: accepted. One "Corrections to this page" section; a single correction is one dated sentence; review links are folded; the repeated recap is removed.
- Review wording ("Real. The qube only hurts itself.", "ride along"): accepted, rewritten with the actor and the result.
- "Class A1 / B / C" unexplained: accepted. The fold says how the proof index files the result and links the key.
- Verification only of light mode with folds closed: accepted. `phone.py` measures every table at 390 px with all folds open, and the dark and open-fold screenshots are inspected.

## Gemini 4 Carbon, blocking

1. Advisory 02 missing from the exceptions, 03 missing the second security item. Accepted, after checking the sources. `qubes-core-admin#1032` (`[sec:low]`, fixes `qubes-issues#11358`, bare-metal proof in `proofs/QubesOS__qubes-core-admin__protect-backup-restore-tags/`) is open, so 02 joins the exceptions and its "not shown on a live system" statement is corrected. `qubes-issues#11412` / `qubes-mgmt-salt#50` (`[sec:mid]`) are open and named on 02 and 03. `qubes-issues#11414` / `qubes-core-admin#1033` were closed as not planned on 14 December (public pages, 20:28 UTC) after marmarek's "I'd say currently it works as intended", so 02 lists them as closed, not as a finding.
2. Four security grounds in the first lines. Accepted for 02, 03, 04, 07, 18 and 20: attacker by role as the subject, what they control, the boundary and effect, the precondition, what was shown and on what; the non-security items on the same page are named as such.
3. Tables overflow a phone when folds are open; identifier density. Accepted. Tables are kept only for short cells, and `phone.py` must report no wide table of ours at 390 px with folds open. Multi-sentence parallel items become short paragraphs, not bullets, because the brief limits lists to sequences. The per-bug control-flow results are short paragraphs. Sentences that must name more than two identifiers are split where the facts allow.
4. No "Corrections" section in the prototype, diary remarks, repeated review narration, internal wording. Accepted. All retraction remarks, dated or not, move to "Corrections to this page"; the visible review recap is removed; "lab" wording is replaced by "test system"; audit IDs leave the visible text and stay only in the folded review record, where a reader needs them to find a ledger row.

## Gemini 4 Carbon, non-blocking

- Lead opens with a setting frame: accepted (same as GPT).
- Verdict template (`This`, three clauses, repeated caveat): accepted. Subject is "These bugs"; the caveat appears once.
- D0 findings (agentless passives in mechanisms, past-tense narration, document as subject, possessive on an option name, British spelling): accepted for rewritten text. Verbatim blocks and the folded first-pass text keep their bytes.
- Empty header cell and "status of 12 December": accepted. Header is "At a glance | Status on 14 December 2026"; 12 and 16 are synced with docs/submissions.md and the not-sent page.
- `Models used:` with a second sentence: accepted. One sentence with the recorded steps; unrecorded provenance is listed in SUMMARY.md.
- `--repo` flag: already passed in every run; PLAN.md now says so.
- H1 titles of 01, 02, 03, 17, 21: accepted; every changed title keeps the old anchor.

## Choice

Option B, with the decisions above. Both critics chose it.
