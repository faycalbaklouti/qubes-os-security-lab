---
name: qubes-description-quality
description: Use before writing, editing or judging any PR description, issue, commit message body, review reply or mailing-list cover letter for Qubes OS or a project in its ecosystem. Turns exhaustive model output into what a careful Qubes maintainer would write and accept - what breaks, why this fix is the right one, how it was verified, in the fewest words that stay correct - judged in linguistic terms with the project's typical lengths only as a reference, the qubes-issues templates, how to pick the one example and the few verbatim lines that prove a claim, how to state priority and security grounds, and a final filter against unfiltered LLM output. Use with clear-human-communication (sentence style) and qubes-code-quality (the change itself).
---

# Qubes description quality: what a maintainer would write

## 0. What a good description is

A good description is one a maintainer can act on after reading it once. It says what breaks and for whom, why this change is the right fix, and how it was verified, in that order, in the fewest words that stay correct. It explains a complex problem by picking the one example that shows it, not by covering every case. Full run traces stay folded below the visible text (D2.6) and linked in the proof folder; other runs, edge cases that don't change the decision, and the story of how we found it go into the linked proof or nowhere. Marek's words for what to avoid: "AI-assisted is one thing, but unfiltered LLM output is another" [MM14]. Other projects say the same: "AI is very good at being overly verbose and including noise that distracts from the main point" [GHO], and "Do not lazily paste massive, AI-generated explanations" [CURL].

The project's own numbers [SPRS]: across 4,630 merged QubesOS PRs by maintainers and regular contributors, non-empty descriptions have a median of 15 visible words (p75 34), 23% are empty, 1% use headings and none use folds; the reason for a change goes in the commit message. Other contributors' AI-assisted merged PRs run 89-214 words; ours ran about 500. Six threads called our text hard to read. None asked for more detail.

This skill decides what goes in. `clear-human-communication` decides how each sentence reads, and `qubes-maintainer-review` covers posting mechanics. AGENTS.md rules still apply: disclosure, the title suffix, the proof folder, and no lab names.

## 0a. Linguistic quality (D0): what a text is judged on

Text is judged in linguistic terms at the level of the word, the sentence and the text, never by counting words [U14L]. Length is a symptom, not a test. Each check names the construction to catch and what to write instead; the project data behind the thresholds is in references/linguistics.md once installed.

Word level (lexis and morphology):
- **W1 Specificity.** Concrete nouns and verbs over abstract hypernyms: name the function, file, service or qube type, not "the component", "the mechanism", "the system".
- **W2 Nominalization.** Don't turn the action into an abstract noun (-tion, -ment, -ance, -ity) that hides actor and verb: "validation of the name is performed" becomes "qubesd validates the name".
- **W3 Light-verb constructions.** "make a change", "perform a check", "provide support for", "is responsible for handling" become "change", "check", "support", "handles".
- **W4 Epistemic modality and hedges.** may, might, could, should, seems, appears, likely, potentially: only where the uncertainty is real, once, with its reason; never stacked ("might potentially").
- **W5 Intensifiers and evaluative adjectives.** very, really, clearly, simply, just, crucial, critical, significant, robust, comprehensive, seamless: delete, or replace with the measurement that would justify them.
- **W6 Sentence-initial discourse markers.** Additionally, Furthermore, Moreover, Notably, Importantly, Overall, In summary, That said: delete; carry the relation by syntax or a plain connective (so, but, because) only where it isn't obvious.
- **W7 Anaphora and deixis.** this, that, it, these, the above, the following: only with an unambiguous antecedent in the previous sentence; prefer determiner plus noun ("this check", "the new timer").
- **W8 Quantifiers.** some, several, many, a few, various: the number, when it is known.
- **W9 Lexical consistency.** One term per referent, the project's term (qube, app qube, disposable, template, net qube, dom0); no elegant variation (qube, then VM, then domain); identifiers in backticks exactly as spelled in the code.
- **W10 Person.** The project's use of person (first person plural or impersonal, per the data); no phatic first person ("I'm happy to", "I hope"); second person only in instructions.

Sentence level (syntax):
- **S1 Clause order.** Main clause first; a subordinate clause (because, when, if) after it, unless the condition frames the whole sentence; no centre-embedding.
- **S2 Given before new, end weight.** A short subject that links to what came before; the new and heaviest information at the end of the sentence.
- **S3 Voice and agency.** Active voice with the real agent as grammatical subject (qubesd, the template, the attacker); the passive only when the agent is unknown or irrelevant; no agentless passive that hides who does what.
- **S4 Tense and aspect.** Present simple for current behaviour ("qubesd keeps the rule"), past simple for what a test observed ("the packet arrived"), present perfect only for a change whose result holds now; no progressive aspect for states.
- **S5 Mood.** Imperative for commit subjects and instructions ("Escape template descriptions"); declarative elsewhere; interrogative only when the reader is asked to decide.
- **S6 One proposition per sentence.** Split a sentence that coordinates more than two clauses or carries a relative clause inside a relative clause; no run-ons joined by semicolons or dashes.
- **S7 Parallelism.** Coordinated items share grammatical form; list items are all noun phrases or all clauses.
- **S8 Polarity.** The positive form where one exists ("keeps", not "does not remove"); no double negation.
- **S9 Clefts and existentials.** No "It is X that..." or "There is/are ... which..." when a plain subject-verb sentence says it.
- **S10 Noun stacks.** No compound of three or more nouns ("firewall rule expiry timer rescheduling"); unpack it with a verb or a preposition.
- **S11 Parentheticals.** At most one short parenthetical per sentence; no nested brackets, no dash interruptions.

Text level (discourse):
- **T1 Information structure.** The main point (what breaks, what we ask, what we decided) is the first sentence; then cause, change, evidence.
- **T2 Thematic progression.** Each sentence's theme picks up the previous sentence's rheme or the main topic; no unannounced jumps.
- **T3 Cohesion.** Lexical cohesion through repeated exact terms (W9) and clear reference chains (W7); connectives only where the relation is not evident.
- **T4 Speech acts.** The illocution is explicit: inform, propose or ask; a request names what the reader should do; no indirect requests ("it might be worth considering").
- **T5 Register and politeness.** The project's terse, factual register; no phatic openers or closers ("Thanks for the review!", "Hope this helps"), no apology or praise formulas.
- **T6 Redundancy.** No restatement across sentences, of the title, of the diff or of the thread; no closing summary of what was just said.
- **T7 Scope of claims.** Each claim is scoped to its evidence; numbers carry their context (how many runs, which release).

## 1. The filter: list the facts, place them, then write (D1)

- **D1.1 Start from a fact list, not from prose.** Before writing any sentence, list one line each for: symptom, who hits it and when, cause, what the change does, why this change rather than another (only if a maintainer would ask), verification (where, before, after, test name), limitations, and references. [GCL] [FA]
- **D1.2 Place every fact.** Mark each line V (visible), F (fold), P (proof folder only) or X (drop). A fact may be V only with one of these reasons: [S] symptom, [C] cause, [W] why this fix, [T] verification result, [L] a limitation that changes the merge decision, [R] a required reference. Facts that support the proof are F or P. Facts that help no decision are X. [MM14] [FA]
- **D1.3 One example.** Explain the complexity with a single example: one command with its decisive output (at most 6 lines), or one table of at most 3 rows and 3 columns, or one before/after screenshot pair for GUI changes. Pick the case a maintainer would test first. [MM14] [FA]
- **D1.4 Write only the V facts,** in the order of D2.1 (PR) or D3.4 (issue), inside the budgets. [FA]
- **D1.5 Cut pass, sentence by sentence.** Delete any sentence that restates the title or the diff, or explains Qubes basics to Qubes maintainers. Delete hedges ("should", "might", "as far as we can tell") that have no reason behind them. Delete a second example, numbers that support no claim, and environment details the claim doesn't depend on. Delete the history of the investigation, praise, apology, and "This PR...", "This change ensures...". [GHO] [CHC]
- **D1.6 Calibrate against the repository.** Check recent merged PRs (or answered issues) in the same repository when API access allows, to match their tone and structure. If ours is noticeably longer, re-run D1.5 to cut filler — but do not drop facts required by D2.3 (such as verification, proof link, or disclosure) just to match a 30-word maintainer PR. [GCL]

## 2. Pull request descriptions (D2)

- **D2.1 Shape.** Plain paragraphs, no headings, no bullet lists. [LSP] [GCL] [MR] [FA]
  1. What breaks: the user-visible problem, who hits it, when. Sentence 1 has no file, function or variable names.
  2. Security grounds (only for a `sec` item), right after paragraph 1 (D4.1).
  3. Cause and fix: the cause in one sentence, what the change does in behaviour terms, and why this design when a maintainer would ask.
  4. Verification: where it ran (release, built as shipped), the before and after result, the test that covers it, one proof link.
  5. Trailer lines: `Fixes ...` or `Related to ...`, a clause on whether 4.3 is affected and the change cherry-picks, then `Written with AI assistance.` last on `QubesOS/*`, `Whonix/*`, `Kicksecure/*`, and any other project whose policy requires AI disclosure (`qubes-code-quality` C0.5).
- **D2.2 Typical size (a reference, not a gate).** Where the project's own texts sit; the repository's own figures come from the project data [SPRS] (most merged descriptions are far shorter than the rows below). A text well past them gets a second D0 pass, not an automatic cut: keep every fact a maintainer needs to decide, and remove what fails D0. [SPRS] [U14L] [MM14]

| Part | Typical size | Holds |
|---|---|---|
| What breaks | 3 sentences, 60 words | symptom, who, when |
| Security grounds (sec only) | 3 sentences, 70 words | attacker and what they control, boundary, precondition, what was shown |
| Cause and fix | 3 sentences, 60 words | cause, behaviour change, why this design |
| Verification | 3 sentences, 60 words, or a table of 3 rows or fewer | release, before, after, test, proof link |
| Whole visible text | the repository's typical length [SPRS] plus our verification sentence and disclosure line | everything outside folds and code blocks |
| Folds | one per run (before, after, regression, unit/CI); not counted in the visible budget | full verbatim traces (D2.6) |

- **D2.3 Facts a PR must carry,** each in at most one clause: the user-visible behaviour change, if there is one beyond the fix. The one case a reviewer would assume was tested but wasn't. Whether 4.3 is affected. The proof link. The issue reference. [MR] [FA]
- **D2.4 A long text is a symptom to look at.** Often the PR should be split (`qubes-code-quality` C1.5) or the point found: "If your description starts to get long, that's a sign that you probably need to split up your patch." Re-check it against D0; never pad or cut just to reach a number. [LSP] [U14L]
- **D2.5 Never in the visible text:** version strings beyond the release and the changed package. Host, lab, kernel or Xen versions and KSM state, unless the claim is about timing or memory. Numbers from other runs. Lists of untested items. "Merges cleanly with #a, #b, #c". Trade-off lists. How the bug was found. The PR's own history. A restated diff. More than 6 lines of tool output. Lab qube names and lane IDs, in folds too (`e2e-<lane>-victim`, `<lane>-work`, release tags like `4.3.36-1.<lane>`): in private labs name test qubes by role when you create them (`qubes-code-quality` C4.4); on shared hosts keep unique per-lane names during the run and map them consistently to role names in public excerpts (recording the mapping in the proof README). [FA] [MM14]
- **D2.6 Folds.** The full traces stay in the PR body (the user's decision of 14 Dec, "Keep full traces"; AGENTS.md 6a): one collapsed `<details>` block each for the before run, the after run and the regression check, plus unit or CI output, with the exact commands and their complete verbatim output; links to the raw logs come in addition. Each `<summary>` says what that fold proves ("After (patched 4.3.53-1 on Qubes OS 4.3.2): netvm change is refused"). Folds don't count toward the visible budget, but the visible text must stand on its own: a reader who opens no fold still learns what broke, why this fix, and the result. Use role-named qubes in private labs (or consistent role mapping from shared hosts, D2.5) so folded traces carry no lab names. [U14]
- **D2.7 GUI changes.** One full-screen before/after screenshot pair, visually checked. Use video only for a sequence that stills can't show (AGENTS.md media rules). [#366]
- **D2.8 Commit messages get the same filter.** The subject and body follow `qubes-code-quality` C5.1, usually 2-8 body lines of what and why. For a one-commit PR, the description may be the commit message plus the verification paragraph. [QS]
- **D2.9 Revisions.** The description always describes the branch as it is now: no "Changes in v2" and no "EDIT:". The reply says what changed (D5.2). Edit in place, and run D6 again after every edit. [CHC]

## 3. Issues (D3)

- **D3.1 Decide whether to file at all.** File only a problem users report or can hit, or a demonstrated security issue (`qubes-code-quality` C0.2; active operational stops in AGENTS.md or lane briefs take precedence over filing non-security issues). Check that it isn't intended: read the documentation and the maintainers' earlier answers. [#11367], [#11323] and [#11365] were by design. Check that it isn't a duplicate, open or closed (AGENTS.md). When we have a verified fix for a repo that accepts PRs (and hasn't asked for issue-first per C0.6), open the PR rather than pasting an inline patch in an issue comment; the PR carries the explanation and any companion issue stays at a few lines pointing to it. [QIT] [B12] [M06016]
- **D3.2 Template.** On QubesOS/qubes-issues use the exact template headings (`references/templates.md`). Use the Minor bug template for bugs the priority judge rates minor and the Feature template for features. Create the issue through GraphQL as `qubes-maintainer-review` 0b.13 describes. On other repositories use their template, or the same five parts as short paragraphs. [QIT] [TPL]
- **D3.3 Title.** State the bug as the user sees it, not the fix ("Foo crashes when clicking Bar", not "Fix Bar"). Use `component: symptom` and keep it to `<= 70` characters before the suffix. A `sec` title may run longer so that it names where the attacker comes from ("from an untrusted backup"). Use Qubes terms (qube, disposable, net qube, manually set IP). The `[<kind>:<priority>]` suffix comes last on every issue and PR title in every project (AGENTS.md 7b, [U14]), never in commit subjects (`qubes-code-quality` C5.1). [QIT] [MOZ] [#11365] [U14]
- **D3.4 Typical size per heading (a reference, not a gate).** The form's own hint for the summary is "Please briefly describe the problem." [TPL] [QIT] [FA]

| Heading | Typical size |
|---|---|
| Qubes OS release | 1 line: release and affected package version |
| Brief summary | 3 sentences, 60 words. Security grounds add up to 70 words (D4.1) |
| Steps to reproduce | 8 numbered steps from a default install; one script block of 15 lines or fewer |
| Expected behavior | 1-2 sentences |
| Actual behavior | 1-2 sentences and at most 6 verbatim output lines |
| Additional information | 80 words: cause pointer (one permalink), fix or PR link, affected releases, the one limitation; at most 1 fold (the observed trace, when the issue claims a live result) |
| Whole visible text | target 200 words, limit 300 |

- **D3.5 Steps a maintainer can paste.** Start from a default install with generic qube names (`work`, `test-vm`). Each step is one action. Commands are verbatim. Use the smallest number of steps that still fails. Run the steps exactly as written on the release named before filing. [TAT] [MOZ]
- **D3.6 Facts apart from guesses.** Expected and Actual are observations. A hypothesis goes in Additional information, marked as one ("Likely cause: ..."). State no impact beyond what was observed. ("make very clear what are actual facts", [TAT])
- **D3.7 Additional information points, it doesn't narrate.** It holds the cause pointer, the fix link, affected releases and the one limitation. The investigation, other runs and source dumps stay in the proof folder. An issue that claims a live result carries its observed trace in that one fold (AGENTS.md 6a). [QIT] [MM14] [U14]
- **D3.8 One problem, current state.** One actionable problem per issue ("Please open separate issues for separate problems", [#11331]). No "Split on ...", "EDIT:" or "withdrawn" notes: they were a reason given for calling our tickets hard to follow. Edit in place, and never rewrite text a human has quoted. [QIT] [#11331]

## 4. Priority and security grounds (D4)

- **D4.1 Security grounds, in the first lines.** A `sec` item carries this paragraph right after the summary, with every slot filled from demonstrated facts. [QSEC]
  `Security grounds: <attacker> who controls <what> can <effect across which boundary> when <precondition, and how common it is>. Shown: <what was demonstrated, on what>.`
  If a slot can't be filled from evidence, the item is `bug`, not `sec`. DoS-only bugs (without crossing into another qube's confidentiality or integrity), dom0-on-dom0, and intra-VM root-on-root are not `sec` under the Qubes threat model (`EXP-RULES.md`); label them `bug`. The security team address is only for demonstrated vulnerabilities ("Please do not attempt to contact the Qubes security team unless you can demonstrate" one, [QSEC]). The user asked for this on 14 Dec after a title and lead hid who the attacker was (AGENTS.md title-suffix rule).
- **D4.1a Kind follows demonstrated impact, not support status.** Judge `sec` only by whether all four grounds are demonstrated under the target project's threat model. A community template, build tool, opt-in add-on or sibling project still takes `sec` when they are; security support, a QSB, tracker folder placement, rarity and opt-in status lower the priority, never the kind. An issue and its fix PRs share the tag. Never tag below a maintainer's `security` label without a stated reason (#11350 was tagged `bug` because "community templates are outside security support"). [U14K]
- **D4.2 Priority comes from the skeptical judge.** Its inputs: how many users can hit it (default setup or opt-in feature), the damage (isolation break, data loss, crash, annoyance), whether a workaround exists, and what maintainers said about similar items ("does not appear to be something that hit any real user", [#363]). The title suffix and the template follow from it (AGENTS.md 7b). [#363]
- **D4.3 Intended design and terms.** When the documented or previously stated design covers the behaviour, it isn't a bug. At most, file a feature request naming the use case. Use the project's terms. [#11367] [#11323] [#11365]

## 5. Replies, review answers, cover letters (D5)

- **D5.1 Replies.** Put the answer or decision first. Keep to what answers the point (the project's replies are a few sentences), one reference (link or permalinked line), and no recap of the thread. Wait at least an hour after a long human post rather than replying within minutes ([#11350]; 24 h for PR code reviews per `qubes-code-quality` C6.2). End with `Written with AI assistance.` on `QubesOS/*`, `Whonix/*`, `Kicksecure/*`, and any other project that requires disclosure (`qubes-maintainer-review` 0b.1). For criticism of AI use, give the one reply AGENTS.md describes, once. [CHC] [#11350]
- **D5.2 Revision replies.** At most two sentences: what changed and where ("Moved the check into `HandleKeypress()` and dropped the caller-side one."). Nothing else before the required disclosure line (`Written with AI assistance.` on `QubesOS/*` and other disclosure-requiring projects). [F101]
- **D5.3 Answers to questions.** Give the reference first, then one sentence ("Could you provide a reference to documentation for this?" [R19] gets the link), followed by the required disclosure line where the project requires it. [R19]
- **D5.4 Mailing-list cover letters.** A few short paragraphs above `---`: problem, impact, fix, how it was tested, and why there is no Signed-off-by (`qubes-code-quality` C7). The per-version change log goes below `---`. [LSP] [XSP]

## 6. The hard filter (D6): run it last, every time

The visible word count below is information for D1.6 and D2.2, never a pass or fail [U14L] (it excludes `<details>` blocks, fenced code blocks and URL destinations):

```
python3 - body.md <<'PY'
import re, sys
t = open(sys.argv[1]).read()
t = re.sub(r'<details\b[^>]*>.*?</details>', '', t, flags=re.S | re.I)
t = re.sub(r'```.*?```', '', t, flags=re.S)
t = re.sub(r'\]\([^)]+\)', ']', t)
t = re.sub(r'https?://\S+', 'URL', t)
print(len(re.findall(r"\b\w[\w'-]*\b", t)))
PY
```

Every applicable answer must be yes (mark PR- or issue-only rows n/a on replies). Fix and run the list again after any change. Never post with a known "no".

| # | Check |
|---|---|
| 1 | The text passes the word, sentence and text checks of D0 (W1-W10, S1-S11, T1-T7); a text well past the repository's typical length has had a second D0 pass (D2.2, D3.4, D5) |
| 2 | Sentence 1 (for issues, Sentence 1 of Brief summary; n/a for replies) states the user-visible problem, with no file path, function or variable name in it (D2.1) |
| 3 | Each visible sentence has one reason (S, C, W, T, L, R). Sentences without one are gone (D1.2) |
| 4 | No sentence restates the diff ("`foo()` now does X" without why) (D1.5) |
| 5 | At most one limitation sentence and at most one untested item visible (D2.3, D2.5) |
| 6 | One example: 6 output lines or a 3-row table or one screenshot pair (D1.3, D2.7) |
| 7 | PR body has no headings or bullets (unless required by an external repo's PR template). Issue uses only the repo's template headings (with numbered steps only under Steps on `qubes-issues`) (D2.1, D3.2) |
| 8 | Full traces folded, one fold per run (before, after, regression, unit/CI; 1 fold on an issue with a live claim), each summary saying what it proves, raw logs linked; the visible text stands without opening any fold (D2.6, D3.4) |
| 9 | No internal vocabulary anywhere in the item, folds included: lab or host names, lab qube names and lane IDs (`e2e-<lane>-*`, `L3*`), "nested lab" unless the result depends on it, KSM unless timing or memory, lanes, judges, arms, model names, audit IDs, our tool names (D2.5) |
| 9a | Every number and factual claim in the visible text appears on the page it links: link the exact file or line that shows it (a #11352 reply cited run counts that only a lane log held, while its link went to another table; the user caught it, 14 Dec) |
| 10 | No filler hedges or puffery (should, might, appears, robust, comprehensive, ensure) without a reason (D1.5) |
| 11 | A `sec` item has the grounds paragraph with every slot backed by evidence (and is not DoS-only / same-domain); its kind was judged by demonstrated impact under the project's threat model, not by support status, folder placement or rarity. A `bug` item makes no security claim (D4.1, D4.1a) |
| 12 | Title, template, and required lines valid: symptom-not-fix title (`<= 70` chars before suffix, Qubes terms, `[<kind>:<priority>]` suffix per AGENTS.md 7b, matching GraphQL template `Minor bug report` for `:low` on `qubes-issues`), accurate `Fixes` vs `Related to` (MR 0b.6), 4.3/cherry-pick clause where relevant, and `Written with AI assistance.` last on every PR, issue, and reply on `QubesOS/*`, `Whonix/*`, `Kicksecure/*`, and other disclosure-requiring projects (D2.1, D3.2, D3.3, D5) |
| 13 | Repository tone check done (D1.6), and no maintainer-quoted text rewritten (D2.9, D3.8) |
| 14 | 30-second test: from the visible text alone, a reader can say what breaks, why this fix (if a PR), and how it was verified (section 0) |

## 7. Sources

Full list with quotes: `/srv/qubes-lab/runs/completion-20261212/QUALITY-SKILLS-20261214/RESEARCH.md`. Our data: `FEEDBACK-ANALYSIS.md` (FA) in the same directory.

| Key | Source |
|---|---|
| MM14 | Marek Marczykowski-Górecki, Matrix `#qubes-audit-status:matrix.org`, 14 Dec 2026 09:45 UTC |
| U14 | The user's decisions of 14 Dec 2026: keep the full traces folded in PR bodies, drop the co-author trailer, keep the title suffix in every project |
| U14K | The user, 14 Dec 2026, on qubes-issues#11350: "seems weird that this is bug and not sec"; root cause in the SEC-KIND-SWEEP-20261214 lane |
| U14L | The user, 14 Dec 2026: "word count not a very good way to judge text" and "it should be judged in linguistic terms" |
| SPRS | STYLE-PROSE-PRS lane, 14 Dec 2026: PRS.md and data/ on the lab host (4,630 merged QubesOS PRs by 22 maintainers and 127 regular contributors) |
| FA | FEEDBACK-ANALYSIS.md, sections 2-6 (counts and before/after rewrites) |
| QIT | https://doc.qubes-os.org/en/latest/introduction/issue-tracking.html |
| TPL | https://github.com/QubesOS/qubes-issues/tree/main/.github/ISSUE_TEMPLATE |
| QSEC | https://doc.qubes-os.org/en/latest/project-security/security.html |
| QS | https://doc.qubes-os.org/en/latest/developer/code/coding-style.html (commit messages) |
| M06016, B12 | http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html; ben's 12 Dec chat steer, quoted in AGENTS.md 7d |
| F101 | https://forum.qubes-os.org/t/ongoing-public-mass-llm-security-analysis-of-qubes-os/44428/101 |
| #363, #366 | https://github.com/QubesOS/qubes-desktop-linux-manager/pull/363, /366 |
| #11323, #11331, #11350, #11365, #11367 | https://github.com/QubesOS/qubes-issues/issues/11323 (and /11331, /11350, /11365, /11367) |
| R19 | https://github.com/reynir/qubes-mirage-ssh-agent/issues/19 |
| MR | `qubes-maintainer-review` skill, 0b.6 and 0b.8 (Fixes vs Related, backports) |
| CHC | `clear-human-communication` skill |
| LSP | https://www.kernel.org/doc/html/latest/process/submitting-patches.html |
| XSP | https://xenbits.xen.org/docs/unstable/process/sending-patches.html |
| GCL | https://google.github.io/eng-practices/review/developer/cl-descriptions.html |
| GHO | https://github.com/ghostty-org/ghostty/blob/main/AI_POLICY.md |
| CURL | https://curl.se/dev/vuln-disclosure.html |
| TAT | https://www.chiark.greenend.org.uk/~sgtatham/bugs.html |
| MOZ | https://bugzilla.mozilla.org/page.cgi?id=bug-writing.html |
