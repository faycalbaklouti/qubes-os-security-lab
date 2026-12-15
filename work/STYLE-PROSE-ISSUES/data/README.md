# data/ for ISSUES.md

Source: `STYLE-DATA-20261214/issues/qubes-issues.jsonl`, the 2,000 most recently updated QubesOS/qubes-issues issues collected on 14 Dec 2026. Each record has the body, the final labels, state and close reason, author, up to 20 comments and the closing PRs. Analysis date: 14 Dec 2026, 12:00 UTC.

## Cohorts (column `cohort` in issues-features.csv)

- team: the 12 current and 3 former core-team members on https://www.qubes-os.org/team/ (marmarek, mfc, andrewdavidwong, unman, HW42, fepitre, marmarta, MiCh, maiska, omeg, ben-grande, piotrbartman; former rootkovska, woju, ninavizz). GitHub's authorAssociation is unreliable here: ben-grande and HW42 show NONE.
- human: everyone else except the groups below. Community contributors on the team page (DemiMarie, alimirjamali, adrelanos, deeplow) are in this group.
- bot: qubesos-bot and github-actions. Their comments are never counted as replies.
- ours: faycalbaklouti (78 issues, created 29 Nov to 14 Dec 2026). Counterexamples only.
- ai: issues whose text says an AI drafted them (11202, 11333, 11302, 11082, 11162, 11163, 11164, 11157, 10932, 11211, 11214, 11217, 11219), all issues by hippalectryon-0 (his own "AI-assisted" marker, and the qubes-devel thread about his contributions) and alex-schose (one disclosed, the rest share its style), plus 10842 (an AI-agent bounty pitch). 54 issues. Counterexamples only.

## Definitions

- visible words: words outside `<details>`, fenced or indented code, images and URLs (the skill's D6 counter).
- type: bug if the body has Steps, Expected or Actual headings; feature if it has the feature-template headings; otherwise other.
- era: E2_current_tpl means created on or after 20 Mar 2025, when the current Markdown bug template returned (qubes-issues 99ffa7a).
- group: A_fixed_30d (closed as completed within 30 days), B_fixed_later, C_open_answered (open, at least one team comment), D_not_planned, E_duplicate, F_open_silent_60d (open, no team comment, at least 60 days old), G_open_young_silent.
- first_team_h: hours from creation to the first team comment (not the author's own). team_reply_72h means that value is at most 72.
- team_info_ask: a team comment matching a request pattern (could you, can you, please provide, which version, logs, ...).
- prio: the highest P: label present. Label timing isn't in the data, so all label numbers describe the final state.
- Title form: question, fix-phrased, request/imperative, symptom (a failure verb), or noun-phrase/topic. Pattern-based and approximate.

## Files

| File | Holds |
|---|---|
| issues-features.csv | one row per issue: cohort, dates, outcome group, title and body features, reply timing (no bodies) |
| outcome-groups-human-2023-2026.csv | feature medians and rates per outcome group, human issues created 2023 to Nov 2026 |
| outcome-by-feature-human-bugs.csv | outcome rates with and without each feature, human bug reports since 20 Mar 2025 (496) |
| cohort-stats.json | length, structure and outcome per cohort, created 20 Mar 2025 to 30 Nov 2026 (ours: all 78) |
| heading-fill.json | words per template heading (median, p75), empty rate, code rate; per cohort and for fast-fixed and silent human issues |
| titles.json | title forms, prefix, length per cohort, and outcomes by title form |
| priority-labels.json | priority per cohort, label coverage, R: labels, major-or-higher rate by co-label, DoS titles, our [bug:low] tags against P: minor |
| triage-asks.json | first team reply on human issues: categories of asks, reply length, who replied |
| examples.json | the five good, five bad and six counterexample issues with metrics and the quote used |

## Limits

The sample over-represents recently active issues. Comments stop at 20 per issue. Categories are regex-based and were spot-checked by reading samples, not every item. Every rate is an association, not a cause.
