# Proposed changes to `qubes-description-quality`: D3 (issues) and D4 (priority and security grounds)

The current D3 and D4 were built mostly from feedback on our own items. Measured against 2,000 qubes-issues issues (`ISSUES.md`, `data/`), four things change:

1. Titles. The `component: symptom` form in D3.3 is not how the project titles issues: 10% of human and 14% of team titles use a prefix, against 58% of ours. Maintainers set the component as a `C:` label (92% of human issues). Titles are plain sentences with the user-facing thing as the subject, a median of 60–63 characters.
2. Budgets. The current issue limits sit above what any human cohort writes. The whole-text limit of 300 words exceeds the human 75th percentile (225). The summary limit of 60 words exceeds the 75th percentile of fast-fixed issues (50). The 80-word Additional information limit is twice the team's 75th percentile (39). Our median issue has 418 visible words.
3. Security grounds. Security reports written by people that maintainers labelled `security` state the cross-qube effect in one plain sentence, usually the first of the summary, with no label line. The four required facts stay. For issues, they move into the summary.
4. What isn't `sec`, and priority. The data gives maintainers' own lines for denial of service, self-inflicted effects, privileged-by-design operations, privacy, UX and unsupported community templates. It also gives the signals that move priority up or down.

The user's decisions of 14 Dec are kept as given: every title ends with the `[kind:priority]` tag, and an issue claiming a live result carries its observed trace in one fold.

New source key for the skill's section 7: `QID` = `references/issues-qubes.md` (this lane's `ISSUES.md`) and its `data/` folder. Issue numbers cited as `[#N]` without their own row resolve to `https://github.com/QubesOS/qubes-issues/issues/N`.

---

## Replacement for section 3 (from `## 3. Issues (D3)` up to `## 4.`)

```markdown
## 3. Issues (D3)

The numbers below come from 2,000 qubes-issues issues [QID]. Bug reports by human reporters have a median of 144 visible words, and the core team's 93. Ours had 418.

- **D3.1 Decide whether to file at all.** File a problem that users report or can hit, or a demonstrated security issue (`qubes-code-quality` C0.2; active operational stops in AGENTS.md or lane briefs take precedence over filing non-security issues). Before filing, search open and closed issues for duplicates (AGENTS.md). Read the documentation and the commit that introduced the behaviour (`git log -S`, or the blame of the line you would link): maintainers close intended behaviour by pointing at exactly that ([#11046]), and [#11367], [#11323] and [#11365] were by design. Check whether users already reported problems in the same area, and work on those first ([#11402], [M06016]). Support questions go to the forum ([#11030]). When we have a verified fix for a repo that accepts PRs (and hasn't asked for issue-first per C0.6), open the PR rather than pasting a patch in an issue. The PR carries the explanation, and any companion issue stays at a few lines pointing to it. [QIT] [B12] [QID]
- **D3.2 Template.** On QubesOS/qubes-issues use the six template headings exactly (`references/templates.md`), and no others. 9% of human bug reports add a heading, usually "Workaround"; 26% of ours did ("pre-fix", "patch & trace"). A workaround goes under Additional information. Use the Minor bug template for bugs the priority judge rates minor (maintainers set `P: minor` on 20 of the 21 `[bug:low]` issues we filed before that template existed, and on none of our other issues), and the Feature template for features. Create the issue through GraphQL as `qubes-maintainer-review` 0b.13 describes. On other repositories use their template, or the same parts as short paragraphs. [TPL] [QID]
- **D3.3 Title.** One plain sentence that states the bug as the user meets it. The subject is the window, menu, command or qube the user deals with, then what goes wrong, then when: "Qube Manager crashes when it is running while updating qubes" ([#10568]), "`qvm-template install` does not catch error when VM fails to start" ([#10184]). Keep it under 70 characters before the tag. Human titles have a median of 63 characters and the team's 60.5; ours had 89.5. Don't use a `component:` prefix: maintainers add the `C:` label, and only 10% of human and 14% of team titles have one. A program name is the subject of the sentence, not a prefix. No function names, file paths or lists of defects; a short error message may be quoted ([#10885]). Use Qubes terms (qube, disposable, net qube, manually set IP). The `[<kind>:<priority>]` tag comes last on every issue and PR title in every project (AGENTS.md 7b, [U14]), never in commit subjects (`qubes-code-quality` C5.1). [QIT] [#10782] [#11365] [U14] [QID]
- **D3.4 Budgets per heading (hard limits).** Each limit sits near the 75th percentile of human bug reports fixed within 30 days (summary 50, Expected 14, Actual 21, Additional information 69 words) and of the team's own (39, 11, 15, 39). The whole-text limit is the human 75th percentile (225). The form's hint for the summary is "Please briefly describe the problem." [TPL] [QID]

| Heading | Limit |
|---|---|
| Qubes OS release | 1 line: the release (`R4.3`) and the one package version the bug lives in |
| Brief summary | 3 sentences, 50 words (target 35). A `sec` issue opens with its grounds (D4.1) and may use 3 more sentences, 60 words |
| Steps to reproduce | 8 numbered steps, one action each; one script block of 15 lines or fewer |
| Expected behavior | 1 sentence, 20 words |
| Actual behavior | 1-2 sentences, 30 words, plus at most 6 verbatim output lines in a code block |
| Additional information | 60 words, may be empty; at most 1 fold (the observed trace, when the issue claims a live result) |
| Whole visible text | target 150 words, limit 225 (275 for `sec`) |

- **D3.5 Steps a maintainer can paste.** Number them, one action per step. Start from something the reader can create, naming the template and qube type in step 1 ("Create an AppVM from `fedora-42-xfce`"). Maintainers ask "Which template?" ([#10711]) and for "each single step, from creating the qube" ([#11042]). Give commands verbatim, and name each menu and button in GUI steps ([#11113]). Use the fewest steps that still fail, with generic qube names (`work`, `test-vm`), and run them as written on the release named before filing. Mark a step you didn't run "(untested)" ([#11250]). [TAT] [MOZ] [QID]
- **D3.6 Facts apart from guesses.** Expected and Actual are observations. An Expected that claims a design rule names its source: the doc, the earlier release that behaved so, or the commit. An unsourced rule drew "I'd say currently it works as intended" ([#11414]). A guess goes in Additional information as "Likely cause: ..."; one left in the summary drew "Can you please rephrase this?" ([#10803]). State no impact beyond what was observed. ("make very clear what are actual facts", [TAT]) [QID]
- **D3.7 Additional information points, it doesn't narrate.** It holds what helps the next step: a workaround, the related issues and docs you already read (the docs ask reporters to list them, [QIT]), a cause pointer (one permalink), the fix or PR link, affected releases, and the one limitation. It may be empty; the team leaves it empty in half its bug reports. An issue that claims a live result carries its observed trace in one fold here, with a summary line saying what the trace shows. The decisive lines stay visible under Actual (AGENTS.md 6a). The investigation, other runs and source dumps stay in the proof folder. [QIT] [MM14] [U14] [QID]
- **D3.8 One problem, current state.** One actionable problem per issue ("Please open separate issues for separate problems", [#11331]; our seven-defect [#11327] was self-closed). No "Split on ...", "EDIT:" or "withdrawn" notes: they were a reason given for calling our tickets hard to follow. Edit in place, and never rewrite text a human has quoted. [QIT] [#11331]
- **D3.9 After filing.** Answer a maintainer's question in a comment, with exactly what was asked: the log, the package version, `lspci -v`, or a retest on kernel-latest. 20% of first maintainer replies ask for something, and issues where the ask went unanswered stalled ([#11112], [#11170]). The reply follows D5.1. [QID]
```

### Evidence for D3

| Rule | Change from the current text | Evidence |
|---|---|---|
| D3.1 | Adds "read the commit that introduced the behaviour", "users' reports first", "support goes to the forum" | 93 of 471 closed human issues since 2023 were not planned and 72 were duplicates. [#11046] was closed as not applicable with "very much intentional, if you check commit that added it". [#11402] (ours) got "There are many backup issues opened by other users". [#11030], a 689-word help request, was closed within 5 hours. The docs say to "mention any relevant documentation and other issues you've already seen". |
| D3.2 | Only the six headings; workaround placement; Minor template backed by labelling data | Extra headings: human 9%, ours 26% (`data/heading-fill.json`, `cohort-stats.json`). Maintainers set `P: minor` on 20 of the 21 `[bug:low]` issues we filed before the Minor template existed (the 21st has no priority label); the 8 filed later got it from the template; none of our other issues has it (`priority-labels.json`). Minor template added in qubes-issues `0392f60` (12 Dec); `needs diagnosis` added by default in `ff7ec65` (14 Dec). |
| D3.3 | Drops `component: symptom`; the subject is the user-facing thing; adds medians | Since 2023: human 1,140 titles, median 63 characters, 10% prefix; team 358, 60.5 characters, 14% prefix (half of them `builderv2:`/`[Build]` infrastructure reports); ours 78, 89.5 characters, 58% prefix (`data/titles.json`). 92% of human issues get a `C:` label. Symptom and topic titles have the same fix rate (29%). A function, variable or file name appears in 31% of our titles, against 8% of human and 14% of team titles. Only 2 of 1,140 human titles are fix-phrased; the docs' rule is "Foo crashes when clicking Bar", not "Fix ...". [#10782] got "Please make the title a summary of this issue." |
| D3.4 | Summary 60 to 50 words; Expected and Actual given word limits; Additional 80 to 60; whole 300 to 225 (275 for `sec`); release line names one package | Medians (p75), bug reports since 20 Mar 2025. Summary: human 36 (64), team 22 (39), fixed within 30 days 33 (50), ours 76 (114). Expected: 9 (17), 7 (11), 6 (14), 19 (23). Actual: 11 (25), 7 (15), 8 (21), 27 (49). Additional: 33 (64), 26 (39), 32 (69), 130 (222). Whole text: human 144 (225), team 93 (156), fixed within 30 days 133, ours 418 (490). Over 300 words, human issues get answered a little more often (53% vs 43%) but are fixed no more often (34% vs 33%). Release lines: 74% of humans write only `4.3`/`R4.3`, but package versions are what maintainers ask for ([#11086], [#10711]). |
| D3.5 | Adds the template and qube type in step 1, GUI naming, "(untested)" marking | Asks in first replies: reproduction details 42 times, qube or config 31 ([#11042], [#11015], [#10711]). Model issues: [#11113] (6 GUI steps, fixed in 2.6 days) and [#11298] (6 steps, fixed in 14 days). |
| D3.6 | Expected must cite its source when it states a design rule | [#11414] got "Is it really? ... I'd say currently it works as intended"; [#10813] got "If it was never an explicit goal ..."; [#10803] got "Can you please rephrase this?" for a guess in the summary. |
| D3.7 | Additional information may be empty; the fold sits here and the decisive lines stay visible | Team leaves it empty in 51% of bug reports. Code in Actual: team 32%, fast-fixed human 27%, silent human 17%. 2% of human and 0% of team issues use `<details>`, against 58% of ours. |
| D3.8 | Evidence added | [#11331] (HW42), [#11327] self-closed; docs: "Every issue must be about a single, actionable thing". |
| D3.9 | New | 574 first team replies on human issues, median 32 words, 20% ask for something (`triage-asks.json`). [#11112] has been open 3 months after a basic ask, and [#11170] got no reply to a retest request. |

---

## Replacement for section 4 (from `## 4. Priority and security grounds (D4)` up to `## 5.`)

```markdown
## 4. Priority and security grounds (D4)

- **D4.1 Security grounds, in the first lines.** A `sec` issue opens its Brief summary with the effect across the boundary, in plain words, with the attacker as the subject: who, controlling what, can do what to which other qube or dom0, when (the precondition, and how common it is), and what was shown, on what. Every slot is filled from demonstrated facts:
  `<Attacker> who controls <what> can <effect on which other qube or dom0> when <precondition, how common>. Shown: <what was demonstrated, on what>.`
  Security reports written by people that maintainers labelled `security` read this way, usually effect first, and need no label line: "it is possible to qvm-copy to a prohibited qube" ([#8227], P: critical), "my password will end up in whatever previously active domU window I had open" ([#10720], P: blocker, QSB-111). A PR keeps its `Security grounds:` paragraph (D2.1). If a slot can't be filled from evidence, the item is `bug`, not `sec`. The security team address is only for demonstrated vulnerabilities ("Please do not attempt to contact the Qubes security team unless you can demonstrate" one, [QSEC]). The user asked for this on 14 Dec after a title and lead hid who the attacker was (AGENTS.md title-suffix rule).
- **D4.2 What is not `sec`.** These go out as `bug`, with no security claim, in the words maintainers use (`EXP-RULES.md` agrees):
  - Denial of service, a qube freezing or starving dom0 or other qubes. Title it `DoS: ...` as reporters do. Breaking dom0 UI is "a bug (but out of scope for QSB)" ([#10906]). Maintainers may add the `security` label themselves (3 of 5 human `DoS:` reports) and raised priority when a qube could starve dom0 ([#10473]).
  - Self-inflicted effects: root in a qube acting on that qube or its own channels ([#10833], closed in 3 hours), and dom0 acting on dom0.
  - Privileged by design: operations the design gives a trusted role ("Assigning devices is inherently privileged operation", [#11323]), `ask` prompts listing every target the policy allows ([#11367]), trusted installation media ([#11406]).
  - Privacy or UX problems: "about privacy, not really security" ([#9332]); "'just' UX issue, not security one" ([#6256]).
  - Components outside security support, such as community templates, which get no QSB ([#11350]). Say so, and judge priority by user impact.
- **D4.3 Priority comes from the skeptical judge, using the maintainers' signals.** 92% of human issues keep `P: default`, 5% are `P: major` and 2% `P: minor` [QID]. Tag `:mid` (P: default) unless a signal says otherwise. Use `:high` (P: major) only with a signal maintainers use to raise priority: a regression (36% of `regression` issues are major or higher), many users reporting it ([#10611]), Qubes-certified hardware ([#10885]), a qube harming dom0 ([#10473]), no recovery for a non-technical user ([#7721]), data loss, or a failure to boot. Use `:low` (P: minor, Minor template) when one setup is affected, others can't reproduce it ([#10318]), the bug isn't in Qubes code ([#8415]), the effect is a harmless message ([#10353]), or nothing suggests it hit a real user ([#363]). The title tag and the template follow from it (AGENTS.md 7b); never claim critical or blocker.
- **D4.4 Intended design and terms.** When the documentation, the commit that introduced the behaviour, or a maintainer's earlier answer covers it, it isn't a bug. At most, file a feature request naming the use case. Use the project's terms ("manually set IP", not "static IP"). [#11046] [#11367] [#11323] [#11365]
```

### Evidence for D4

| Rule | Change from the current text | Evidence |
|---|---|---|
| D4.1 | For issues, the grounds open the summary in plain words, with the attacker as the subject; the `Security grounds:` label stays for PRs | 61 issues carry `security` (36 human, 17 team, 8 ours), 20 of them `P: major`. The labelled reports written by people state the effect in one sentence, first in three of these four ([#8227], [#8225], [#11250]; [#10720] tells the story first); none uses a label line. When the grounds are missing, maintainers ask: "Can you explain why you have this expectation ... and what security issue is" ([#9044]). |
| D4.2 | Spells out the non-`sec` classes with maintainers' own lines; adds the `DoS:` convention and the community-template case | `DoS:` titles: 6, of which 3 of the 5 human ones are labelled `security`; [#10473] was raised to `P: major` ("domU should not be able to starve dom0 out of memory"); none of the six mentions a QSB. [#10833] was closed as not applicable in 2.4 hours. Placement lines: [#10906], [#9332], [#6256], [#6152] ("more like just a bug (at worst, a potential DoS)"), [#11350], [#11323], [#11367], [#11406]. |
| D4.3 | Adds base rates and the concrete up/down signals | Priority by cohort and co-label: `regression` 36%, `security` 20%, `privacy` 17%, `hardware support` and `C: updates` 14% each, `C: installer` 11%, baseline 6% (`priority-labels.json`). Maintainers' reasons: up [#10611], [#10885], [#10473], [#7721], [#8459]; down [#10318], [#9603], [#8415], [#10353], [#10512]. |
| D4.4 | Adds the introducing commit as a source of intent | [#11046] (closed next day, "if you check commit that added it"), [#11365] (unman: "static IP" is wrong), plus the current [#11367] and [#11323]. |

---

## Consistency edits elsewhere in the skill

Without these, D6 and `references/templates.md` would contradict the new D3.

- D6, row 1: replace `(PR 250, issue 300, reply 80, cover letter 200)` with `(PR 250, issue 225 or 275 for sec, reply 80, cover letter 200)`.
- D6, row 11: replace ``A `sec` item has the grounds paragraph`` with ``A `sec` item opens with its grounds (issue: first sentences of Brief summary; PR: the Security grounds paragraph)``.
- D6, row 12: replace ``symptom-not-fix title (`<= 70` chars before suffix, Qubes terms,`` with ``plain-sentence symptom title with the user-facing thing as subject and no `component:` prefix (`<= 70` chars before suffix, Qubes terms,``.
- `references/templates.md`, "Budget per heading" table: copy the D3.4 table above and use these examples in its "Typical content" column: `R4.3 (qubes-core-dom0 4.3.53-1)`, "what the user sees, when", "from creating the qube, generic names", "one observable sentence", "one sentence plus the decisive output lines", "workaround, related issues, PR link; may be empty".
- `references/examples.md` model 3: the title `qrexec-daemon: an unmatched MSG_SERVICE_CONNECT logs the wrong ident [bug:low]` breaks the new D3.3. A conforming form is `qrexec-daemon logs the wrong ident for an unmatched connect request [bug:low]`.
- Section 7, Sources: add `QID | references/issues-qubes.md and /srv/qubes-lab/runs/completion-20261212/STYLE-PROSE-ISSUES/data/` and `#N (other) | https://github.com/QubesOS/qubes-issues/issues/N`.
