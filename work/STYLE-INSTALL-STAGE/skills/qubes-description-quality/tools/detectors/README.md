# detectors: style warnings in linguistic terms

Python functions that find the constructions named in `qubes-description-quality` D0 and in `RULES.md`. Each takes
the text as typed and returns `StyleWarning` objects: the check code (`W11`, `S6`, ...), the detector name, a
subtype, the span in the original text, the quoted span, a note and a rewrite pattern. They only warn. A text never
passes or fails on their output alone; a person (or a judge agent) reads each warning against the rule.

## Use

```
python3 -m venv venv && . venv/bin/activate
pip install 'spacy>=3.7,<3.9' pytest && python -m spacy download en_core_web_sm
python -m detectors body.md --type pr_description            # all warnings
python -m detectors body.md --type pr_description --level high   # only the checks that separate our texts
python -m detectors msg.txt --kind commit --type commit_body
echo 'Fixed crash in the updater' | python -m detectors - --type commit_subject
```

From Python: `detectors.detect_all(text, kind="markdown", text_type="pr_description")`, or one detector, for example
`detectors.identifier_density(text)`. `kind` is `markdown` (GitHub bodies and comments), `commit` (commit messages)
or `rst` (qubes-doc). Code blocks, `<details>` folds, quoted lines, tables, logs, headings, trailer lines and the
disclosure line are dropped before parsing; inline code, URLs and issue references become the placeholder words
`CODE`, `LINK` and `REF`, and every span still points into the original text.

Model: spaCy 3.8 with `en_core_web_sm` 3.8.0 (tagger, parser, lemmatizer). The verb list for commit subjects and noun
stacks is `data/verbs.txt`: lemmas tagged as verbs at least five times in the parsed corpus.

## Detectors

`level` is `high` for constructions that separate our texts from the maintainers' and were actionable in most
hand-checked flags, `low` for constructions maintainers use as often as we do or more, where a flag is a prompt to
re-read, not a likely fault.

| Function | Code | Level | Flags |
|---|---|---|---|
| `identifier_density` | W11 | high | 3 or more inline code spans in one sentence |
| `dash_semicolon_chains` | S6, S11 | high | clauses joined by a semicolon; em dash, en dash, `--`, two dashes in a sentence |
| `stacked_parentheticals` | S11 | high | two parentheticals in one sentence, or nested brackets (function-call brackets ignored) |
| `long_sentences` | S6 | high | more than 35 words, or 6 or more clauses in more than 25 words |
| `possessive_chains` | W12 | high | two s-genitives in one sentence, or an s-genitive on a code identifier |
| `self_reference` | T6 | high | `This PR/change/commit/patch/fix`, or `The fix/change/...` + verb, as sentence subject (PR descriptions, commit bodies) |
| `framing_opener` | T1 | high | the first sentence opens with a prepositional frame before the main clause (`On Qubes OS 4.3, ...`) |
| `phatic_formulas` | T5 | high | thanks/praise openers, `let me know`/`feel free`/`happy to` closers |
| `discourse_markers` | W6 | high | sentence-initial `Additionally`, `Furthermore`, `Moreover`, `Notably`, `Overall`, `That said`, `Separately`, `As a result`, ... |
| `intensifiers` | W5 | high | `robust`, `comprehensive`, `seamless`, `verbatim`, `crucial`; `significantly`, `fundamentally`, ...; stock AI verbs |
| `commit_subject` | S5 | high | subject starts with a past, third-person or -ing form, or is a noun phrase |
| `clefts_existentials` | S9 | low | it-clefts, wh-clefts, `there is X that/which ...`, `it is worth noting/important that` |
| `heavy_subjects` | S2 | low | main-clause subject of 8 or more words |
| `noun_stacks` | S10 | low | 4 or more common nouns in one compound |
| `light_verbs` | W3 | low | `make use of`, `perform a check`, `give execution`, `is responsible for`, `in order to` |
| `nominalization_density` | W2 | low | `X is performed/done`, `X happens`, 3 or more nominalizations in one sentence |
| `hedges` | W4 | low | adjacent double hedges (`might potentially`), `potentially`, `it seems/appears that` |
| `vague_quantifiers` | W8 | low | `several`, `various`, `multiple`, `numerous`, `a number of` |
| `agentless_passive` | S3 | low | passive with no `by` agent and a dynamic verb |
| `unclear_anaphora` | W7 | low | sentence-initial `This/That/It` subject after a sentence with several clauses or several candidate nouns |

## Precision and tests

`precision/PRECISION.md` has the hand-checked precision: a random sample of 50 maintainer and 50 of our sentences
(plus 50 commit subjects from each group), and an enriched sample of up to five maintainer and five of our flags per
detector for the rare constructions. Every flag was read in its context and judged twice: is it the construction
(construction precision), and would a careful editor following the rule change it (actionable precision).
`precision/judged_flags.csv` has each verdict with a short reason; `precision/judge.py` rebuilds the table and fails if
any flag is unjudged.

`pytest detectors/tests` runs one positive case per detector (the construction must be found and the span must index
the original text) and real maintainer sentences that must not be flagged. `tests/pytest-output.txt` has the last run.
