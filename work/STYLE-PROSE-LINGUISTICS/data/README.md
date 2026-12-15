# Data behind LINGUISTICS.md and RULES.md

## Sources

- `STYLE-DATA-20261214` (collected 14 Dec 2026): up to 200 recently updated PRs per QubesOS repository (162
  repositories; body, first five commits, reviews, review threads, comments, each author's association) and the 2,000
  most recently updated qubes-issues issues with their comments.
- Commit messages: `git log --no-merges --since=2022-01-01` of 16 main repositories (qubes-core-admin,
  -admin-client, -agent-linux, -qrexec, -admin-linux, -qubesdb, qubes-gui-daemon, qubes-gui-agent-linux,
  qubes-linux-utils, qubes-desktop-linux-manager, qubes-manager, qubes-builderv2, qubes-app-linux-split-gpg2,
  qubes-vmm-xen, qubes-linux-kernel, qubes-mgmt-salt-dom0-virtual-machines), 8,425 commits, merged with the PR
  commits by commit ID.
- Documentation: the `.rst` pages of QubesOS/qubes-doc at `43dfee9c` (189 pages with prose).

## Groups

| Group | Who |
|---|---|
| `maintainer` | the 22 accounts with write access in the data (MEMBER, OWNER or COLLABORATOR association, or merged a PR), plus ben-grande, whose organisation membership is private; same list as STYLE-PROSE-PRS. Texts that carry an AI disclosure are moved to `ai_other` |
| `regular` | other humans with at least two merged PRs without AI disclosure |
| `user` | all other humans (mostly issue reporters and commenters) |
| `ai_other` | hippalectryon-0, benma-agent, four accounts a maintainer told to disclose AI use, and any other text or PR that carries an AI disclosure (`Written with AI assistance.`, `generated with/by`, `Co-authored-by: Claude`, ...) |
| `ours` | faycalbaklouti |
| `docs` | qubes-doc pages |

Bots (`*-bot`, `[bot]`, qubesos-bot, dependabot, ...) and deleted accounts are left out. Git commits are mapped to
accounts through their PR (by commit ID) or through the e-mail address seen on mapped commits; 66 commits stayed
unmapped and are left out. Author concentration: marmarek wrote about half of the maintainer words; every top
separator was checked against each of the eight most active maintainers separately (`maintainer_author_check.csv`).

## Text types

`commit_subject`, `commit_body`, `pr_description`, `review_comment` (review bodies, review-thread and top-level
comments by someone other than the PR author), `pr_reply` (the PR author's comments on their own PR), `issue_body`,
`issue_comment`, `documentation`. Pools: `description` = PR descriptions + issue bodies; `conversation` = review
comments + PR replies + issue comments; `all_prose` = everything except subjects and documentation.

## Processing

Text goes through `detectors/prose.py`: HTML comments, `<details>` folds, fenced and indented code, quoted lines,
`On ... wrote:` lines, tables, headings, rules, log-like lines (timestamps, prompts, tracebacks, lines with less than
60% word tokens), trailer lines (`Fixes ...`, `Signed-off-by:`, bare references), struck-through text and the
disclosure line are removed; links keep their text; inline code becomes `CODE`, URLs `LINK`, issue references and
commit hashes `REF`; list items become paragraphs; hard-wrapped lines are joined. Parsing: spaCy 3.8,
`en_core_web_sm` 3.8.0 without NER; a paragraph break always starts a sentence. Every finder lives in
`detectors/checks.py`, so a measured rate counts exactly what the detector of that code finds (before the detector's
filter of which subtypes to warn about).

## Feature codes

`W1:hypernym` abstract head noun with a determiner; `W2` nominalization (suffix count, `of` phrase, light-verb
object, `X is performed`, dense sentence); `W3` light verb + event noun, periphrases; `W4` modals by lemma, hedge
adverbs, approximators, hedge verbs and adjectives, first-person stance (`I think`, `IIUC`), impersonal stance,
stacks; `W5` plain and formal intensifiers, puffery adjectives, stock AI words; `W6` sentence-initial discourse
markers (plain / formal); `W7` sentence-initial `this/that/it`; `W8` quantifiers; `W10` pronouns by person; `W11`
3+ inline code spans in a sentence; `W12` s-genitives; `S2` heavy subjects; `S3` passives (agentless, agentive,
stative, get); `S6` long sentences, semicolon chains; `S8` negators, double negation; `S9` clefts and existentials;
`S10` noun compounds; `S11` parentheticals and dashes; `T1` framing opener; `T5` contractions, phatic openers and
closers; `T6` self-reference; `TA` tense and aspect of finite clauses; `MOOD` sentence mood; `THEME` link of the
subject to the previous sentence (pronoun, repeated word, new); `POS` part-of-speech counts; `LEX` to-infinitives,
possessive `'s`, `and`, numbers; `P` punctuation; `TERM` qube/VM/domain terms; `X:inline_code` inline code spans.

## Files

| File | Holds |
|---|---|
| `feature_rates.csv` | every feature per group and text type (and pool): count, per 1,000 words, per 100 sentences, per 100 finite clauses, share of texts with it |
| `sentence_shape.csv` | sentence length distribution (p10-p90, shares over 25/35/45 and at most 8 words), clauses, words per clause, subordination depth, fronted clauses, heavy subjects |
| `pos_profile.csv` | part-of-speech shares, nouns per verb, nominal-to-verbal ratio |
| `separation_ours_vs_maintainers.csv` | per pool and feature: both rates, ratio, AUC of per-text rates (texts of 20+ words), shares of texts, per-text medians |
| `bootstrap_ci_top_features.csv` | 95% bootstrap intervals (500 resamples of texts) for the separating features |
| `maintainer_author_check.csv` | the separating features for each of the eight most active maintainers |
| `keyness_ours_vs_maintainers.csv` | lemma keyness (log-likelihood G2, log2 ratio) per pool |
| `text_level.csv` | phatic openers and closers, self-reference, title repetition, list parallelism, contraction ratio, thematic progression, term mixing, headings and lists |
| `first_sentence_types.csv`, `first_sentence_types_issue_summary.csv` | what each text says first (issues: first sentence of Brief summary) |
| `commit_subjects.csv`, `commit_subject_examples.csv` | subject mood, prefix, capitalisation, length |
| `lexical_sets.csv` | boosters and evidence verbs per 1,000 tokens |
| `corpus_size.json` | texts, words, sentences and finite clauses per group and type |
| `scripts/` | `build_corpus.py`, `measure.py`, `aggregate.py` |

## Reproduce

```
python3 scripts/build_corpus.py STYLE-DATA-20261214 gitlog-main.raw gitlog-builderv2.raw --doc qubes-doc --doc-sha 43dfee9c --out units.jsonl
python3 scripts/measure.py units.jsonl m/ --workers 5
python3 scripts/aggregate.py m/ data/ --verbs-out verbs.txt
```

The git logs come from `git log --no-merges --since=2022-01-01 --format="REPO=<repo>%x1f%H%x1f%an%x1f%ae%x1f%aI%x1f%s%x1f%b%x1e"`.
The final parse yields one verb fewer (`regain`) than the shipped `detectors/data/verbs.txt`, which came from the
previous parse of the same corpus; it changes no flag in the precision samples.

## Limits

- The small spaCy model mis-tags headline imperatives as nouns and some verbs inside compounds; finders were made
  stricter where the hand check showed it (noun stacks, commit subjects), and the precision table reports the rest.
- Lexicon-based features (hedges, intensifiers, discourse markers) count only the listed words.
- Rates are pooled per group; maintainer prose is concentrated in a few authors (checked per author), and our texts
  span two weeks against years for the project.
- Associations, not causes: the data shows how the groups write, not which features make a text accepted.
