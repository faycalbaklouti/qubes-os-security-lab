# STYLE-PROSE-LINGUISTICS: summary

Our texts differ from the maintainers' by density and by missing interpersonal grammar, not by the chatbot words the
skill bans. We pack code identifiers, numbers, possessives, semicolons and parentheticals into long noun-heavy
sentences, and we almost never use what carries a maintainer's text: `will`, `should`, `might`, `I think`, questions,
`This`/`It`/`We` subjects that link sentences, and plain connectives. Several D0 checks point the wrong way for us,
because maintainers use hedges, nominalizations, existentials and agentless passives more than we do.

## Files (this directory)

| File | What it is |
|---|---|
| `LINGUISTICS.md` | The profile (214 lines): per feature and text type, maintainers' value, ours, the difference, linked examples from both sides, and the features that separate us most |
| `RULES.md` | Every D0 check (W1-W10, S1-S11, T1-T7) restated as a construction to catch, a rewrite pattern, an example pair and the measured contrast; two new checks (W11, W12); which checks are reversed, narrowed or softened |
| `detectors/` | Python package: 19 prose detectors plus a commit-subject detector, CLI (`python -m detectors`), tests and test output, hand-checked precision (`precision/PRECISION.md`, `judged_flags.csv`) |
| `data/` | Feature tables as CSV (rates per group and text type, sentence shape, part-of-speech profile, separation AUCs, bootstrap intervals, per-maintainer check, keyness, text level, first sentences, commit subjects), the three scripts, and `README.md` with definitions and limits |

## Features that separate our texts from the maintainers' most

| Feature | Maintainers | Ours | AUC |
|---|---|---|---|
| Inline code spans per 1,000 words (descriptions) | 14 | 97 | 0.96 |
| Sentences with 3+ code spans per 1,000 words | 0.9 | 14.7 | 0.96 |
| Auxiliary verbs, share of words (conversation) | 9.0% | 3.7% | 0.11 |
| Modals and hedges per 1,000 words (conversation) | 44.4 | 10.2 | 0.16 |
| Pronouns, share of words (conversation) | 9.8% | 5.0% | 0.18 |
| Semicolons per 1,000 words | 0.43 | 6.3 | 0.87 |
| Possessive `'s` per 1,000 words | 1.2 | 6.7 | 0.84 |
| `and` per 1,000 words | 15 | 31 | 0.81 |
| To-infinitives per 1,000 words | 19.3 | 2.5 | 0.29 |
| Questions per 1,000 words (conversation) | 9.4 | 0.4 | 0.36 |

Median sentence length is 10-12 words for maintainers and 16-19 for us; 33-43% of their sentences have eight words or
fewer, 14-21% of ours. Our clauses are longer (8.7 vs 6.6 words), not deeper. A third of our PR descriptions describe
themselves (`This change ...`, 31% vs 3.5%) and 15% open with a prepositional frame (`On Qubes OS 4.3, ...`, vs 1.8%).
Each of the eight most active maintainers lies on the far side of our value for 22-24 of the 25 strongest features
in descriptions and conversation. Other AI-assisted contributors fall between the maintainers and us on almost every one.

## The sharpened rules in short

- **Reversed:** W4 (give every claim its status: `probably`, `I think`, `will`, `should`), W7 (link with `This`/`It`
  when the antecedent is the previous main clause), W10 (`I`, `we`, `you` as maintainers use them).
- **New:** W11 (at most two code identifiers per sentence; the rest to the fold, the proof or the diff) and W12 (no
  possessive chains on programs, files or identifiers).
- **Sharpened:** W1, W6 (plain `But`, `So`, `Also` are the register; `Additionally`, `Furthermore`, `Separately`
  are caught), S2 short subjects, S4 present and `will` instead of past-tense run narration, S5 short commit subjects,
  S6 no semicolon chains and keep short sentences, S11 one parenthetical and no dashes, T1 no prepositional frame
  before the point, T4 direct questions, T5 no helpdesk formulas, T6 the text is not its own subject, T2, T3, T7.
- **Narrowed:** W5 to praise words, unbacked amplifiers and stock AI verbs (`just`, `very`, `ensure` are fine); S9 to
  clefts and `it is worth noting that` (existentials are fine).
- **Softened:** W2, W8, S1, S3 and S10, because maintainers use these constructions as much as we do or more.
- **Kept:** W3 (idioms allowed), W9, S7 and S8; S7 and S8 show no difference between the groups.

## Detectors

`detect_all(text, kind, text_type)` returns warnings with the code, the span in the original text, a note and a
rewrite pattern; it never passes or fails a text. `--level high` keeps the eleven checks that separate us and were
mostly actionable. The hand check covered a random sample of 50 maintainer and 50 of our sentences (plus 50 commit
subjects from each group) and an enriched sample of up to ten flags per detector. On the random sample the detectors
raised 27 flags on maintainer sentences (7 actionable) and 47 on ours (28 actionable). Construction precision is 0.73
to 1.0 for every detector. Actionable precision is 1.0 for semicolon and dash chains, long sentences and commit
subjects, 0.57-0.83 for identifier density, parentheticals, possessives, self-reference, discourse markers and framing
openers, 0.4-0.5 for intensifiers, phatic formulas, clefts, light verbs and nominalizations, and 0.08-0.21 for vague quantifiers, agentless passives, noun stacks, unclear anaphora, hedges and heavy
subjects, which stay `low` warnings. `pytest detectors/tests`: 175 passed (`detectors/tests/pytest-output.txt`).

## Method

63,624 texts: PR bodies, reviews, replies and issues from STYLE-DATA-20261214, 8,425 commit messages since 2022 from
16 main repositories (git log, read only), and 189 qubes-doc pages at `43dfee9c`. Groups: maintainers (the 22 accounts
also used by STYLE-PROSE-PRS), regular contributors, other users, other AI-assisted contributors, ours; bots and
deleted accounts left out. Code, folds, quotes, tables, logs and trailers stripped; parsed with spaCy 3.8 and
`en_core_web_sm` 3.8.0 on the lane host. Every measured feature comes from the same finder the detector uses.

## Limits

The small spaCy model mis-tags headline imperatives and some compounds; the finders were tightened where the hand
check showed it, and the precision table reports the rest. Maintainer prose is concentrated (marmarek 44% of words),
which the per-author check addresses. Our texts cover two weeks. The rates are associations, not causes. One verb
(`regain`) differs between the shipped verb list and the final parse; it changes no flag in the precision samples.

## Who wrote what

All code, data tables and texts in this directory were written by this lane's agent, Claude Opus 5.5. No patch,
PR, issue, comment or mail was prepared, so no Fable 5.2 patch work and no submission council applied.

## Submissions and duplicates

Nothing was posted, pushed, mailed or queued, and nothing here becomes a PR, issue, comment or mail, so the duplicate
check doesn't apply. There are no proof-for-publish folders and no judge items. No Matrix posts.

## Next steps for the orchestrator

1. Copy `LINGUISTICS.md` to `qubes-description-quality/references/linguistics.md` (D0 already points to that file).
2. Apply the "What to change in the skill" section at the end of `RULES.md` to D0 and D6 row 1.
3. Wire `python -m detectors <file> --type <text type> --level high` into the style checker as a warning step for
   judges.
