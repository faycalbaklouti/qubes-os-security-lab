# STYLE-PROSE-ISSUES: summary

Result: a guide for writing QubesOS/qubes-issues issues, derived from the project's own history (`ISSUES.md`, 152 lines). Also exact replacement text for D3 and D4 of the `qubes-description-quality` skill (`PROPOSED-CHANGES.md`), and the statistics behind both (`data/`). Nothing was posted, pushed, mailed or queued.

## Files

| File | What it is |
|---|---|
| `ISSUES.md` | The guide, meant as the skill's `references/issues-qubes.md` |
| `PROPOSED-CHANGES.md` | Replacement text for D3 and D4 with evidence per rule, plus consistency edits for D6, `templates.md`, `examples.md` and the Sources table |
| `data/README.md` | Cohorts, definitions and file list |
| `data/*.csv`, `data/*.json` | Per-issue features (no bodies), outcome groups, outcome rates by feature, cohort stats, heading fill, titles, priority and labels, triage asks, the chosen examples |

## Main findings

1. Fixed human bug reports are short and concrete. The median is 133 visible words for those fixed within 30 days, 144 for all human reports and 93 for the team's own. Ours have 418.
2. Surface features predict outcomes only weakly. A shown command or code block goes with more fixes (42% vs 28%). Over 300 words gets slightly more replies but no more fixes (34% vs 33%). Screenshot-only reports stay silent more often (36% vs 19%).
3. Titles are plain sentences: a median of 63 characters for humans and 60.5 for the team. A `component:` prefix appears on 10% of human and 14% of team titles, against 58% of ours. Code identifiers appear in 8% and 14%, against 31% of ours. Maintainers set the component as a `C:` label (92%).
4. Template headings, as median words for human / team / ours: summary 36 / 22 / 76, Expected 9 / 7 / 19, Actual 11 / 7 / 27, Additional information 33 / 26 / 130. The team leaves Additional information empty in 51% of its bug reports.
5. The first maintainer reply has a median of 32 words, and 80% of them ask for nothing. The asks are for logs, steps, the qube or its config, hardware data and package versions. A not-a-bug answer is one sentence plus the reason, often a link to the commit or doc.
6. 92% of human issues stay `P: default`. `P: major` goes with regressions (36%), security (20%) and privacy (17%). Maintainers set `P: minor` on 20 of the 21 `[bug:low]` issues we filed before the Minor template existed, so the title tag works.
7. Security: 61 issues are labelled. Reports written by people state the cross-qube effect in one plain sentence. Maintainers place it in a sentence or two ("out of scope for QSB", "no QSB for this one", "privacy, not really security"). They push back on self-inflicted and privileged-by-design claims.
8. We opened 78 of the 105 issues created between 29 Nov and 14 Dec. Maintainers' replies name a wrong target, a wrong term, unsourced design claims, two problems in one issue, and wrong reasoning. One other contributor's AI-assisted series (short, plain titles) had 20 of 25 issues fixed by merged PRs, so the length and the noise are the problem, not AI use.

## Proposed changes to the skill, in short

- D3.3: drop `component: symptom`. Use one plain sentence with the user-facing thing as the subject, under 70 characters before the tag, and no identifiers.
- D3.4: issue limit 300 to 225 visible words (275 for `sec`), summary 60 to 50, Expected 20 and Actual 30 words, Additional information 80 to 60 and optional. The release line names one package version.
- D3.1, D3.5, D3.6 and new D3.9: read the commit that introduced the behaviour; start the steps from creating the qube; Expected cites its source when it states a design rule; answer maintainer asks exactly.
- D4.1: in issues, the grounds open the Brief summary in plain words with the attacker as the subject; the `Security grounds:` label stays for PRs. D4.2 lists the non-`sec` classes in maintainers' words and adds the `DoS:` title convention. D4.3 adds base rates and the signals that move priority.

## Method and limits

The data is the 2,000 most recently updated issues (`STYLE-DATA-20261214`, complete), the templates at qubes-issues `ff7ec65` with their git history, the issue-tracking, version-scheme and security pages, and the team page for who counts as a maintainer. Bots, our account and visibly AI-drafted issues are kept out of the norms and used only as counterexamples. The rates are associations, not causes. Recently active issues are over-represented, and label timing isn't in the data. The regex categories were spot-checked by reading samples.

## Checks done

Every quote was asserted verbatim against the issue text (`data/examples.json`). All are under 20 words, with one quote per issue in the example tables. A scan found no host names, IPs, instance IDs or tokens in any file. ISSUES.md has no em dashes or filler words.

## Submissions and duplicates

No PR, issue, comment or mail was prepared or queued, so no duplicate check applies. There are no proof-for-publish folders.

## Left for the orchestrator

- Apply `PROPOSED-CHANGES.md` to the installed skill. This lane didn't edit it.
- One decision for the user: maintainers label 3 of 5 human qube-to-dom0 `DoS:` reports `security`, while EXP-RULES and the security team's own comment ("out of scope for QSB") treat them as bugs. The proposal keeps them `bug` with a `DoS:` title.
- Re-run the template analysis once the Minor bug template has some human history.
