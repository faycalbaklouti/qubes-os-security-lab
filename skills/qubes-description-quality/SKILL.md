---
name: qubes-description-quality
description: Use before writing, editing or judging any PR description, issue, commit message, review reply, comment or mailing-list cover letter for Qubes OS or a project in its ecosystem. Turns exhaustive model output into what a careful Qubes maintainer would write - what breaks, why this fix, how it was verified, in the fewest words that stay correct - judged in linguistic terms (word, sentence and text checks calibrated on the maintainers' own prose), with each repository's typical lengths as reference data only, the qubes-issues templates, security grounds in the project's own form, the model-disclosure trailer, and a final mechanical check with tools/style_check.py. Use with clear-human-communication (sentence style) and qubes-code-quality (the change and the repository's guide).
---

# Qubes description quality: what a maintainer would write

## 0. What a good description is

A good description is one a maintainer can act on after reading it once: what breaks and for whom, and what this change does and why, written for the package maintainer rather than a newcomer, in the fewest words that stay correct. Do not include "how it was tested" or verification narration as bare visible text in a PR description [M15] [U15]: put testing and verification info in its own collapsed spoiler with a bold summary (`<details><summary><strong>Testing and verification</strong></summary>`) right below the description, above the lower-priority plain trace folds (D2.6). Other runs, edge cases that don't change the decision, and the story of how we found it go into the proof folder or nowhere. Marek's words for what to avoid: "AI-assisted is one thing, but unfiltered LLM output is another" [MM14] and "The target audience is maintainer of the package, not an intern who see the project first time... That information is useful, but should not be mixed with the actual description" [M15]; Ben's: AI "tends to generate very verbose descriptions, even on changes that are very simple" [#905].

The project's own numbers [PRS]: across 4,630 merged PRs by maintainers and regular contributors, non-empty descriptions have a median of 15 visible words (p75 34, p90 66); 23% are empty, 1% use headings, none use folds, 41% repeat the first commit's body, and the reason for a change lives in the commit message. Other contributors' AI-assisted merged PRs run 89-214 words; ours ran about 490. Each repository's figures are in `references/prs-qubes.md` and `tools/repo_style.json`. Sizes are reference data for judging a draft, never a pass or fail line [U14L].

References: `prs-qubes.md` (PRs, commits, replies), `issues-qubes.md`, `templates.md`, `security-writing.md`, `doc-style.md` (qubes-doc), `linguistics.md` (the profile behind D0), `examples.md`. `clear-human-communication` covers sentence style, `qubes-maintainer-review` posting mechanics; AGENTS.md rules still apply.

## 0a. Linguistic checks (D0)

Text is judged at the level of the word, the sentence and the text, never by counting words [U14L]. The checks are calibrated on 783,000 words of maintainer prose against ours (`linguistics.md`): our texts differ by density and by missing interpersonal grammar, not by chatbot words. `style_check.py` runs a detector for most checks and prints each finding as a warning with its span and a rewrite; a person reads every warning against the rule.

Word level:
- **W1 Project term.** Name the thing by its project term (`qrexec-policy-daemon`, then `the daemon`); an identifier only where the reader must find or type it.
- **W2 Hidden action.** No `X is performed`, `X happens`, or three nominalizations in one sentence; technical nouns (`configuration`) are names, not faults.
- **W3 Light verbs.** `make use of`, `perform a check`, `is responsible for`, `in order to` take the plain verb; idioms stay (`make sure`).
- **W4 Modality, used (reversed).** Give each claim its status: an observation in plain present or past, an inference with `probably` or `I think` and its reason, a consequence with `will`, advice with `should`. Only stacked hedges (`might potentially`) and impersonal `it seems that` are faults. Maintainers use 25.8 modals per 1,000 words, we 4.8.
- **W5 Praise without the fact.** No `robust`, `comprehensive`, `seamless`, `crucial`, `verbatim`, `significantly`, `leverage`, `utilize`; plain `just`, `very`, `actually` are fine.
- **W6 Plain connectives.** `But`, `So`, `Also`, `Otherwise`, `Instead` where the relation isn't obvious; never `Additionally`, `Furthermore`, `Moreover`, `Notably`, `Overall`, `That said`, `Separately`.
- **W7 Pronoun links (reversed).** Start with `This` or `It` when the antecedent is the previous main clause; repeat the noun when it is further back.
- **W8 Numbers that decide something.** A number where it is known and matters; `some` otherwise. Counts nobody needs are our fault, not vagueness.
- **W9 One term per referent.** `qube` for users, `domain` for Xen objects, `VM` only when quoting code; identifiers in backticks exactly as spelled.
- **W10 Person (reversed).** `I` for your actions and views (`I tested`), `you` for the reader; name `Qubes OS` or the component instead of `we` (maintainers speak as the project, external contributors do not); no phatic first person (`I'm happy to`).
- **W11 At most two code identifiers per sentence.** Name the behaviour in words; move file:line references, test names and hashes to the fold, the proof or the diff (ours: 14.7 sentences with three or more per 1,000 words, theirs 0.9).
- **W12 Possessive chains.** At most one `'s` per sentence, never on a program, file or identifier (`the qube's netvm` is fine, `dracut's 90lvm` isn't).

Sentence level:
- **S1 Clause order.** Main clause first in the text's first sentence; fronting inside the text is fine.
- **S2 Short subjects.** No subject of eight or more words; heavy material after the verb.
- **S3 Agency.** Passive is fine when its subject is the topic; name the agent when a sentence explains a bug mechanism.
- **S4 Tense.** Present for behaviour, `will` for consequences, past only for a specific run in the verification part.
- **S5 Mood.** Imperative commit subjects and instructions; a decision put to the reader is a direct question.
- **S6 One proposition.** End the sentence where a semicolon would go; split above 35 words; keep short sentences (43% of maintainers' are eight words or fewer).
- **S7 Parallel lists**, **S8 positive form** where one exists, **S9 no clefts** (`What X is`, `It is X that`, `it is worth noting that`; existentials are fine), **S10 no stack of four or more nouns**.
- **S11 Parentheticals and dashes.** One parenthetical per sentence, none nested; no em or en dashes.

Text level:
- **T1 The point first,** in a main clause, not after a frame (`On Qubes OS 4.3, ...`); put the release at the end.
- **T2 Thematic progression.** Each subject picks up the previous sentence (a pronoun, the same noun, the topic).
- **T3 Cohesion** by pronouns and plain connectives, not only by repeated nouns.
- **T4 Speech acts.** Ask with a question, request with `Please` or an imperative; never an offer or a condition ("let me know if").
- **T5 Register.** Terse, contracted, factual; `Thanks.` is fine, helpdesk formulas aren't ("Feel free to close", "Happy to rebase").
- **T6 The text is not its own subject.** No `This PR adds`, `The change ensures`; state the behaviour or use the imperative; don't restate the title.
- **T7 Scope.** Each claim within its evidence and modality; run narration stays in the verification sentence and the folds.

## 1. The filter: facts, placed, then written (D1)

- **D1.1 Start from a fact list, written after the shape review.** The text is written when the shape review said `ship` (`qubes-code-quality` C5.5), from the final diff and the proof README, never from an earlier body or a lane log. List one line each: symptom, who hits it and when, cause, what the change does, why this change (only if a maintainer would ask), verification, limitations, references. [DUP] [GCL]
- **D1.2 Place every fact.** V (visible), T (bold Testing and verification spoiler), F (lower-priority raw trace folds), P (proof folder) or X (drop). A fact is V only as symptom, security grounds (`sec` only), cause, what the change does and why, a limitation that changes the merge decision, or a required reference. How it was tested, environment, before/after result, regression check, untested scope and proof link go in T, never V [M15] [U15]. [FA]
- **D1.3 One example:** one command with its decisive output (a few lines), one table of at most 3 rows, or one before/after screenshot pair. [FA]
- **D1.4 Write only the V facts,** in the order of D2.1 or D3, then run D0 sentence by sentence.
- **D1.5 Cut pass.** Delete sentences that restate the title or the diff, explain Qubes basics to Qubes maintainers, hedge without a reason, give a second example, narrate the investigation, praise or apologize. [CHC]
- **D1.6 Calibrate against the repository.** Compare with its recent merged PRs or answered issues and with its row in `prs-qubes.md` (`style_check.py` prints it). A text well past the repository's long reference gets a second D0 pass; keep every fact D2.3 requires. [PRS]

## 2. Pull request descriptions (D2)

- **D2.1 Shape.** Plain paragraphs, no headings; a short list only for several separate changes, never with bold labels. Write the visible prose strictly for the package maintainer ("not an intern who see the project first time" [M15]). For a one-commit PR the visible description may reuse the commit body (if Sentence 1 states the user-visible problem without code names), and the title is the commit subject plus the tag. [PRS] [SD]
  1. What breaks: the user-visible problem, who hits it, when. Sentence 1 names no file, function or variable.
  2. Security grounds, for a `sec` item only (D4.1): attacker, what they control, boundary, precondition, and one short factual clause of what was shown (without narrating test steps).
  3. Cause and fix: the cause in one sentence, the change in behaviour terms, why this design when a maintainer would ask.
  4. Bold Testing and verification spoiler (first fold, NOT bare visible text [M15] [U15]): `<details><summary><strong>Testing and verification</strong></summary>` (blank line after `</summary>`), containing short plain paragraphs on where it ran (release, built as shipped), before and after, normal-use regression check, any untested scope or caveats, verification screenshots if any, and the proof link.
  5. Lower-priority trace folds (plain non-bold `<summary>`, below the Testing spoiler): one collapsed `<details><summary>...</summary>` per run (before, after, regression, unit or CI) quoting only the decisive lines, the command and the few output lines that show the result, with the full commands and logs on the proof page (D2.6; the user, 15 Dec: "Decisive lines only").
  6. Trailer lines last (below all folds): `Fixes QubesOS/qubes-issues#N` or `Related to ...`, `Requires: <PR url>` for a companion PR, then, last, one sentence `Written with AI assistance: <what the AI did and what was checked by hand>.` (on a PR also naming the models that wrote the code and the text and those that reviewed them, taken from the judged per-step table on the proof page; user, 16 Dec: "it's still useful to say which models on the PRs") on every issue and PR in every project; the proof page lists the model for each step, refusal-fallback models included, from the lane and council records (the user, 15 Dec: "One sentence + proof page"; the older `Models used:` line before `Written with AI assistance.` stays accepted on items written before) [U14M] [U15]. Marek asked for "info what was done with AI and what manually" [#338].
- **D2.2 Typical size (reference).** The repository's row in `prs-qubes.md`: its median, p75 and p90 of non-empty bodies, and a reference size (typical/long) that adds the lines only we write. Repositories with fewer than 15 bodies use 70/100. [PRS] [U14L]
- **D2.3 Facts a PR carries,** each in at most one clause: a user-visible behaviour change beyond the fix; the one case a reviewer would assume was tested but wasn't; the issue line (in the PR text: GitHub links and closes only from the exact form there [SD]); the proof link; the release, only where the repository has release branches and the change needs a backport (4% of the project's PRs mention one). [PRS]
- **D2.4 A long text is a symptom.** Split the PR (`qubes-code-quality` C1.6) or find the point; never pad or cut to reach a number. [LSP]
- **D2.5 Never in the visible text:** "how it was tested" or verification narration, test-environment details or proof-run links (put them in the bold Testing and verification spoiler, D2.6 [M15] [U15]); headings such as Summary or Testing; a separate commit-by-commit recap on top of the explanation; version strings beyond the release and the changed package; host, lab, kernel or Xen versions and KSM state unless the claim is about timing or memory; numbers from other runs; lists of untested items or local commands ("Validation:", `py_compile`, `git diff --check`); how the bug was found; the PR's history; more than a few lines of tool output; lab qube names and lane IDs, folds included (name test qubes by role). [FA] [SD]
- **D2.6 Folds (two-tier priority).** Keep testing info and the decisive trace lines clearly separated from the visible PR description in two tiers of collapsed `<details>` blocks [U14] [M15] [U15]:
  1. **Bold Testing and verification spoiler (higher visual priority, first fold):** `<details><summary><strong>Testing and verification</strong></summary>` (with a blank line after `</summary>` so Markdown inside renders). Put how it was tested (release, built as shipped, real system/lab/unit run, before/after result, normal-use regression check, untested scope/caveats, proof link(s), and verification screenshots) here in short plain paragraphs, never as bare visible text above the folds.
  2. **Raw trace folds (lower visual priority, plain non-bold `<summary>` below the Testing spoiler):** one collapsed `<details><summary>...</summary>` per run (before, after, regression, unit or CI) with the exact commands and complete verbatim output; raw-log links in addition.
  Folds sit between the visible prose and the final trailer lines (`Fixes ...`, `Written with AI assistance: <one sentence>.`), which come last. The visible text stands on its own as a concise what-and-why for the package maintainer. In repositories whose merge commits copy the PR body (79 of 163 recent merges in the desktop repositories), the folds land in signed history too. [U14] [M15] [U15] [SD]
- **D2.7 GUI changes.** One full-screen before/after screenshot pair, visually checked, with one line under each; video only for a sequence (AGENTS.md media rules). [#366]
- **D2.8 Commit messages** follow `qubes-code-quality` C5.1 and the repository's guide: the commit message explains the change, the PR adds verification and disclosure. [QS]
- **D2.9 Regenerate, don't append.** After any change to the code or the rules, write the description again from the D1 fact list and the final diff: no "Changes in v2", no "EDIT:", no new section on top of an old text. Edit in place and run D6 again. [DUP]
- **D2.10 Documentation PRs.** On qubes-doc: one to three sentences saying what the page now says and why, where the steps were tested, and `Closes QubesOS/qubes-issues#N`; reviewers read the Read the Docs preview (`doc-style.md`). [DS]

## 3. Issues (D3)

- **D3.1 Decide whether to file at all.** A problem users report or can hit, or a demonstrated security issue; operational stops take precedence. Read the docs and the commit that introduced the behaviour first (93 of 471 closed human issues since 2023 were not planned, 72 duplicates). Support questions go to the forum. When we have a fix and the repository accepts PRs, the PR carries the explanation and any issue stays a pointer: what the user sees in one to three sentences, and the PR link. [ISS] [B12] [M06016]
- **D3.2 Template.** The six headings exactly (`templates.md`) and no others: a workaround goes under Additional information. Minor template for every `:low` report except a feature request (`bug`, `sec` and `perf`), Feature template for features, created through GraphQL (`qubes-maintainer-review` 0b.13). [QIT] [TPL]
- **D3.3 Title.** One plain sentence about what the user meets: the window, menu, command or qube, then what goes wrong, then when ("Qube Manager crashes when it is running while updating qubes", [#10568]). No `component:` prefix (10% of human titles, 58% of ours; maintainers set the `C:` label). Never the fix. The `[<kind>:<priority>]` suffix comes last, on every issue and PR title in every project. [ISS] [U14]
- **D3.4 Typical sizes** per heading are in `templates.md` (human reports: summary 36 words, Expected 9, Actual 11, whole text 144; ours had 418). [ISS]
- **D3.5 Steps a maintainer can paste.** Numbered, one action each, starting from something the reader can create ("Create an AppVM from `fedora-42-xfce`"); commands verbatim; run them as written before filing. [ISS] [TAT]
- **D3.6 Facts apart from guesses.** Expected and Actual are observations. An Expected that claims a design rule names its source; an unsourced rule drew "I'd say currently it works as intended" ([#11414]). A hypothesis goes in Additional information, marked as one. [ISS]
- **D3.7 Additional information points, it doesn't narrate:** workaround, related issues, cause pointer (one permalink), fix link, affected releases, the one limitation, and the one fold with the observed trace when the issue claims a live result. [ISS] [U14]
- **D3.8 One problem, current state.** One actionable problem per issue ([#11331]); no "Split on", "EDIT:" or "withdrawn" notes; never rewrite text a human has quoted. [QIT]
- **D3.9 After filing,** answer what a maintainer asks, exactly, in a comment (the log, the package version, a retest). [ISS]
- **D3.10 Mention ben on his areas.** A new qubes-issues issue about disposables (named, unnamed or preloaded disposables, disposable templates, management disposables), deferred templates, or code whose recent commits are mostly ben-grande's (`git log -n 20 --format=%an -- <file>` on the files it cites) mentions @ben-grande in the body, for example under Additional information. Only new issues filed on qubes-issues, never the ones already open (his request in the status room, 14 Dec). `post_apply.py` holds a qubes-issues issue whose title names disposables or deferred templates without the mention. [BEN]

## 4. Priority and security grounds (D4)

- **D4.1 Security grounds first, in the project's form.** A `sec` item states its grounds before any code name, shaped like a QSB's Impact: the attacker as subject, named by role ("a malicious qube", "an attacker who controls an update mirror"), what they control, the effect across which boundary ("can inject an arbitrary command into dom0"), the precondition and how common it is (default install or opt-in), and what was shown, on what. A PR may label it `Security grounds:`; an issue opens its Brief summary with it. If a slot can't be filled from evidence, the item is `bug`. [SW] [QSEC]
- **D4.1a Kind follows demonstrated impact, not support status.** Judge `sec` only by the four grounds under the target project's threat model; security support, a QSB, folder placement, rarity and opt-in status lower the priority, never the kind. An issue and its fix PRs share the tag; never tag below a maintainer's `security` label without a stated reason. [U14K]
- **D4.2 What is not `sec`,** in the project's own words: denial of service only ("we do *not* classify mere denial-of-service (DoS) attacks as affecting the *security*"; title it `DoS: ...`), in-VM only (except Qubes code meant for untrusted input), dom0 acting on dom0, privileged-by-design operations ("Assigning devices is inherently privileged operation", [#11323]), physical access outside the lock screen. Say plainly when a bug in security code isn't a security issue, and why ("It isn't a security issue, since 'domid' xenstore entry comes from a trusted dom0", [vchan-xen#34]). [SW] [ISS]
- **D4.3 Severity is carried by the effect and its limits.** QSBs never use "critical", "severe", "serious", "trivially" or a CVSS score. "can" only for what was shown; "can attempt to exploit" for a plausible path; "cannot be ruled out" for a worse outcome; limits as precise as the impact ("This does not affect normal usage"). [SW]
- **D4.4 Priority comes from the skeptical judge.** 92% of human issues keep `P: default`. `:high` (P: major) needs a signal maintainers use: a regression, many users, no recovery, Qubes-certified hardware, data loss, or a qube harming dom0. Down: nobody else reproduces it, it isn't Qubes code, or the security-critical part is done. [ISS] [#363]
- **D4.5 Intended design and terms.** When the documentation, the introducing commit or a maintainer's earlier answer covers the behaviour, it isn't a bug; at most a feature request naming the use case. Use the project's terms (manually set IP, net qube, disposable). [#11367] [#11365]

- **D4.9 A kind change edits the body too.** When a re-judge moves an item between `sec` and `bug`, the same edit that changes the title adds or removes the security-grounds paragraph, so the body never argues a kind the tag doesn't carry (the user, 15 Dec, on qubes-core-admin#1041). [U15]

## 5. Replies, review answers, cover letters (D5)

- **D5.1 Replies.** The answer or decision first, in the review thread it belongs to, one reply per comment, never one combined post (Ben: a single post outside the threads "makes it difficult to find" the answers, [#338]). Whenever you mention PRs (even in a table row or group such as "five server PRs"), link every PR explicitly (`owner/repo#N` or full URL; `@ben-grande` on `#9849`, 22 Dec: "Every time you mention PRs, please link to them"). Replies maintainers approve have a median of 13 words; ours had 76. One reference, no recap. A comment or reply ends `Written with AI assistance (<steps and models>).`, for example `(reply drafted by <model>, checked by <model>)`, on QubesOS, Whonix, Kicksecure and disclosure-requiring projects [U14M]. [PRS]
- **D5.2 Revision replies.** One or two sentences: what changed and where, with the commit hash when it helps ("Updated comments to explain that the pointer and length will remain valid, but the data will not." [qrexec#154]). "Done" answers a small request. No account of other fixes and nothing the diff already shows. [PRS] [DUP]
- **D5.3 Disagreeing** is one reason with its evidence, then the maintainer's decision. **D5.4 Answers to questions** give the reference first, then one sentence [R19].
- **D5.5 No unsolicited reviews and no bumps** (AGENTS.md: posts about others' code only for a verified security issue or a confirmed regression).
- **D5.6 Mailing-list cover letters.** A few short paragraphs above `---`: problem, impact, fix, how it was tested, why there is no Signed-off-by (`qubes-code-quality` C7); the change log below `---`. [LSP] [XSP]

## 6. The hard filter (D6): run it last, every time

Run the checker on the final text, title and every commit message, fix every FAIL, and answer every WARN in the lane note (fixed, or the reason):

```
python3 <this skill>/tools/style_check.py --kind pr-body --repo QubesOS/<repo> --title "<title>" body.md
python3 <this skill>/tools/style_check.py --kind commit-msg --repo QubesOS/<repo> msg.txt
python3 <this skill>/tools/style_check.py --kind shape --git <checkout> --base origin/main [--last-review <ISO time>]
```

It never fails on length: it prints the visible word count beside the repository's reference sizes. Then answer every row; mark PR- or issue-only rows n/a on replies, and never post with a known "no".

| # | Check |
|---|---|
| 1 | `style_check.py` exits 0 for the item's kind, and every WARN (`[high]` D0 detectors included) has its sentence; `[low]` INFO items are re-read prompts |
| 2 | The text passes D0 (W1-W12, S1-S11, T1-T7), including what the data says we leave out: modality, pronoun links, and questions in replies |
| 3 | Sentence 1 (of Brief summary for issues) states the user-visible problem with no file, function or variable name (D2.1) |
| 4 | Each visible sentence has one reason (D1.2); none restates the diff or the title (D1.5, T6); no bare "how it was tested" narration in visible PR prose (D2.1, D2.5) |
| 5 | At most one limitation sentence visible when it changes the merge decision; full verification summary, caveats and proof link sit in the bold `<details><summary><strong>Testing and verification</strong></summary>` spoiler (D2.3, D2.5, D2.6) |
| 6 | Bold Testing and verification spoiler first, followed by lower-priority plain `<details><summary>...</summary>` trace folds (one per run); the visible text stands as concise what-and-why without them (D2.6) |
| 7 | PR body has no headings or bold-label lists; an issue uses only the template headings (D2.1, D3.2) |
| 8 | No internal vocabulary anywhere, folds included: lab or host names, lab qube names, lane or audit IDs, "nested lab" or KSM unless timing or memory, our tool names; model names only in the model line and the disclosure (D2.5, D2.1) |
| 9 | Every number and factual claim appears on the page it links (a #11352 reply cited counts only a lane log held), and every mentioned PR is linked explicitly (`owner/repo#N` or URL; `#9849`) |
| 10 | A `sec` item has all four grounds from evidence in its first lines and isn't DoS-only or same-domain; a `bug` item makes no security claim (D4) |
| 11 | Title: `[<kind>:<priority>]` last; an issue title is the symptom without a `component:` prefix; a PR title is the commit subject; the template matches the priority (D2.1, D3.3) |
| 12 | Trailer: issue line in the PR text, `Requires:` for companions, the one-sentence `Written with AI assistance: <what the AI did and what was checked by hand>.` (on a PR also naming the models that wrote the code and the text and those that reviewed them, taken from the judged per-step table on the proof page; user, 16 Dec: "it's still useful to say which models on the PRs") last on every issue and PR, the per-step model list on the proof page (replies: the parenthesised form) (D2.1, D5.1) |
| 13 | Repository tone checked (D1.6); no maintainer-quoted text rewritten (D2.9, D3.8) |
| 14 | 30-second test: from the visible text alone a reader can say what breaks, why this fix and how it was verified (section 0) |

## 7. Sources

| Key | Source |
|---|---|
| MM14 | Marek Marczykowski-Górecki, Matrix status room, 14 Dec 2026 09:45 UTC |
| U14, U14K, U14L, U14M | The user, 14 Dec 2026: full traces folded, no tool co-author trailer, title suffix everywhere; "seems weird that this is bug and not sec" (#11350); "word count not a very good way to judge text", "it should be judged in linguistic terms"; "always disclose fully which models used for all steps in all issue/PRs" |
| PRS | PR study, 14 Dec 2026: 6,473 PRs from 146 repositories, 4,630 in the norm set (`references/prs-qubes.md`) |
| ISS | Issue study, 14 Dec 2026: 2,000 qubes-issues issues (`references/issues-qubes.md`) |
| SW, DS | Security-writing and documentation studies, 14 Dec 2026: 129 QSBs, 80 XSA posts, 200 qubes-doc PRs (`references/security-writing.md`, `references/doc-style.md`) |
| LING | Linguistic profile, 14 Dec 2026: spaCy parse of 783,025 maintainer words against 89,722 of ours (`references/linguistics.md`) |
| SD | Per-repository style study, 14 Dec 2026 (`qubes-code-quality` references) |
| DUP | Root-cause study of qubes-core-admin#999, 14 Dec 2026: PR2, PR3, PR6 and RV5 |
| FA | Our feedback analysis, 14 Dec 2026 (FEEDBACK-ANALYSIS.md with the audit records) |
| QIT, TPL, QSEC, QS | https://doc.qubes-os.org/en/latest/introduction/issue-tracking.html, https://github.com/QubesOS/qubes-issues/tree/main/.github/ISSUE_TEMPLATE, https://doc.qubes-os.org/en/latest/project-security/security.html, https://doc.qubes-os.org/en/latest/developer/code/coding-style.html |
| M06016, B12 | http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html; ben's 12 Dec chat steer (AGENTS.md 7d) |
| M15, U15 | marmarek's 15 Dec 16:58–17:13 UTC status-room steer ("concise description what the change (is supposed to) do and why", "target audience is maintainer of the package", testing info "should not be mixed with the actual description") and the user's 15 Dec 17:16 UTC global rule (separate testing info in a bold collapsed spoiler above the lower-priority trace folds, never as bare visible text) |
| #338, #363, #366 | https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338, /363, /366 |
| #905 | https://github.com/QubesOS/qubes-core-admin/pull/905 |
| qrexec#154, vchan-xen#34 | https://github.com/QubesOS/qubes-core-qrexec/pull/154, https://github.com/QubesOS/qubes-core-vchan-xen/pull/34 |
| #10568, #11323, #11331, #11365, #11367, #11414 | https://github.com/QubesOS/qubes-issues/issues/N |
| R19 | https://github.com/reynir/qubes-mirage-ssh-agent/issues/19 |
| CHC | `clear-human-communication` skill |
| LSP, XSP, GCL, TAT | https://www.kernel.org/doc/html/latest/process/submitting-patches.html, https://xenbits.xen.org/docs/unstable/process/sending-patches.html, https://google.github.io/eng-practices/review/developer/cl-descriptions.html, https://www.chiark.greenend.org.uk/~sgtatham/bugs.html |
