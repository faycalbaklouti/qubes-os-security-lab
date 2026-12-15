# Linguistic profile: how Qubes maintainers write, and where our texts differ

Our texts don't stand out by the chatbot words the skill bans. We already use fewer hedges, intensifiers,
discourse markers, existentials, nominalizations and agentless passives than the maintainers do. They stand out by
density and by missing interpersonal grammar. We pack code identifiers, numbers, possessives, semicolons and
parentheticals into long, noun-heavy sentences. We rarely use the forms that carry a maintainer's text: modal verbs
(`will`, `should`, `might`), first-person stance (`I think`), questions, pronoun subjects that link one sentence to
the next (`This`, `It`, `We`), and plain connectives (`But`, `Otherwise`). Other AI-assisted contributors fall between
the maintainers and us on almost every measure.

## Data and method

| Group | Texts | Words of prose | Sentences | Commit subjects |
|---|---|---|---|---|
| Maintainers (22 accounts) | 22,602 | 783,025 | 60,555 | 11,210 |
| Regular contributors | 6,744 | 330,482 | 24,198 | 2,413 |
| Other AI-assisted contributors | 1,159 | 94,140 | 6,320 | 464 |
| Ours (faycalbaklouti) | 492 | 89,722 | 4,976 | 166 |
| qubes-doc pages | 189 | 175,285 | 11,862 | |

Sources: PR bodies, reviews, replies and issues of the 162 QubesOS repositories (14 Dec 2026), commit messages since 2022 from 16 main
repositories, and qubes-doc at `43dfee9c`. Code, folds, quotes, tables, logs and trailer lines were removed. The
prose was parsed with spaCy 3.8 (`en_core_web_sm`). Rates are per 1,000 words of prose. *Descriptions* means PR
descriptions plus issue bodies. *Conversation* means review comments, PR authors' replies and issue comments. AUC is
the chance that a random text of ours has a higher rate than a random maintainer text: 0.5 is no difference, and
values near 0.1 or 0.9 separate the groups well.

## 1. What separates our texts most

| Feature | Maintainers | Ours | AUC | Pool |
|---|---|---|---|---|
| Inline code spans per 1,000 words | 14 | 97 | 0.96 | descriptions |
| Sentences with 3+ code spans, per 1,000 words | 0.9 | 14.7 | 0.96 | descriptions |
| Auxiliary verbs (`is`, `will`, `have`, `do`), share of words | 9.0% | 3.7% | 0.11 | conversation |
| Modal verbs and hedges per 1,000 words | 44.4 | 10.2 | 0.16 | conversation |
| Pronouns, share of words | 9.8% | 5.0% | 0.18 | conversation |
| Semicolons per 1,000 words | 0.43 | 6.3 | 0.87 | descriptions |
| Possessive `'s` per 1,000 words | 1.2 | 6.7 | 0.84 | descriptions |
| `and` per 1,000 words | 15 | 31 | 0.81 | descriptions |
| Numbers per 1,000 words | 14 | 37 | 0.81 | descriptions |
| To-infinitives per 1,000 words | 19.3 | 2.5 | 0.29 | descriptions |
| Questions per 1,000 words | 9.4 | 0.4 | 0.36 | conversation |
| Past simple clauses per 1,000 words | 9.2 | 17.7 | 0.76 | descriptions |
| Two parentheticals in one sentence, per 1,000 words | 1.0 | 3.2 | 0.74 | descriptions |
| Subjects of 8+ words, per 1,000 words | 2.0 | 4.1 | 0.76 | descriptions |

The pattern holds per author. The six most active maintainers wrote 85% of the maintainer words (marmarek 44%). Each
of the eight most active maintainers lies on the far side of our value for 22 to 24 of the 25 strongest features in
descriptions and conversation, and for 17 of 25 in commit bodies (checked per author). Bootstrap
intervals don't overlap: auxiliaries 82.8 [82.2-83.5] against 28.9 [27.6-30.2] per 1,000 words, hedges and modals
37.2 against 5.6 [5.1-6.2], 3+ code spans 0.86 against 11.9 [10.8-13.0].

Keyness confirms it: the words we overuse are `and`, `'s`, `the`, `with`, `on`, version numbers and test-run words
(`stock`, `run`, `trace`, `live`, `real`, `same`, `cleanly`, `pass`). The words maintainers use and we don't are
grammatical: `to`, `be`, `will`, `this`, `but`, `we`, `should`, `some`, `not`, `I`, `if`, `it`, `there`, `would`,
`just`, `might`, `that` (conjunction). In Biber's terms our texts are informational and nominal; theirs are
involved and verbal.

## 2. Sentence shape

| Measure (descriptions / conversation / commit bodies) | Maintainers | Ours |
|---|---|---|
| Median words per sentence | 10 / 11 / 12 | 16 / 18 / 19 |
| 90th percentile | 23 / 26 / 23 | 31 / 32 / 37 |
| Sentences of 8 words or fewer | 43% / 36% / 33% | 21% / 14% / 17% |
| Sentences over 35 words | 1.8% / 2.7% / 1.4% | 5.4% / 6.1% / 11.6% |
| Words per clause | 6.6 / 6.2 / 6.4 | 8.7 / 7.9 / 8.2 |
| Clauses per sentence | 1.8 / 2.1 / 2.0 | 2.0 / 2.4 / 2.5 |
| Subordination depth 3 or more | 3.5% / 5.6% / 3.6% | 1.7% / 2.4% / 4.4% |
| Subject of 7+ words | 3.0% / 2.4% / 2.8% | 9.1% / 10.1% / 8.6% |
| Nouns per verb | 1.40 / 1.02 / 1.31 | 2.44 / 1.90 / 2.03 |

Our sentences are longer because each clause carries more noun phrases, not because we subordinate more: in
descriptions and conversation, maintainers embed clauses more deeply than we do. Maintainers mix many short sentences with a few long ones; we
rarely write a short one. qubes-doc sits in between (median 13 words, 7.3 words per clause, 1.53 nouns per verb).

## 3. Word level

| Check | Maintainers | Ours | Reading |
|---|---|---|---|
| W1 abstract heads (`the mechanism`, `this behavior`) | 2.6 | 0.6 | we are more specific, too specific in identifiers (W11) |
| W2 nominalizations (-tion, -ment, -ity nouns) | 9.2 | 3.8 | `of` phrases 0.48 vs 0.07: not our problem |
| W3 light verbs and periphrases | 1.2 | 0.2 | rare in both |
| W4 modals and hedges, all | 25.8 (conv 44.4) | 4.8 (10.2) | see below |
| W4 `will` / `should` / `would` / `might` | 4.7 / 3.5 / 2.8 / 1.0 | 0.15 / 0.3 / 0.4 / 0 | predictions and advice are missing |
| W4 first-person stance (`I think`, `IIUC`), conversation | 6.9 | 0.1 | |
| W4 hedge adverbs (`maybe`, `probably`, `likely`), conversation | 4.4 | 0.2 | |
| W4 stacked hedges (`might potentially`) | 0.33 | 0 | rare in both |
| W5 plain intensifiers (`just`, `very`, `actually`) | 4.1 (conv 7.2) | 0.3 (1.6) | |
| W5 puffery adjectives (`robust`, `verbatim`, `seamless`) | 0.9 | 1.2 | `ensure`: 0.58 vs 0.02 |
| W6 sentence-initial `But`, `And`, `Also`, `So` | 3.2 (conv 8.9) | 0.8 (1.5) | `But` in conversation 2.5 vs 0.1 |
| W6 `However`, `Otherwise`, `Therefore`, `Instead`, `Furthermore` | 2.2 | 0.1 | ours: `Separately`, `As a result` |
| W7 bare `This`/`That` as subject | 5.6 (commits 8.4) | 1.1 (0.7) | |
| W8 vague quantifiers / `some` | 6.3 / 3.0 | 0.4 / 0.1 | numbers 14 vs 37 per 1,000 words |
| W9 `qube` / `VM` / `domain` | 11.9 / 3.7 / 1.2 | 19.1 / 0.9 / 0.8 | PR descriptions mixing `qube` with `VM` or `domain`: 13% vs 26% |
| W10 `I` / `we` / `you` | 6.1 / 2.9 / 1.3 | 1.2 / 0.02 / 0.4 | conversation `I` 21.1 vs 8.9, `you` 10.9 vs 3.3 |
| W11 sentences with 3+ code spans | 0.9 | 14.7 | new check |
| W12 possessive `'s` | 1.2 | 6.7 | in 10% of our sentences, 1.4% of theirs |

Rates are per 1,000 words in descriptions unless marked. Most of our s-genitives have a program or an object as
possessor (`qrexec's parser`); maintainers' mostly have a person (`@marmarek's suggestion`).

| Maintainers write | We write |
|---|---|
| "I will try to reproduce this." ([gui-daemon#59](https://github.com/QubesOS/qubes-gui-daemon/pull/59)) | "`get_qubes_clipboard()` in `qubes-gui-daemon` (`xside.c:1025-1091`) has no upper bound" ([gui-agent-linux#278](https://github.com/QubesOS/qubes-gui-agent-linux/pull/278)) |
| "Those two are unused, and likely won't be used with DMA-BUFs." ([gui-daemon#67](https://github.com/QubesOS/qubes-gui-daemon/pull/67)) | "dom0's /etc/lvm/devices/system.devices limits LVM to the dom0 LUKS container, but upstream dracut's 90lvm doesn't copy it" ([core-admin-linux@696df56](https://github.com/QubesOS/qubes-core-admin-linux/commit/696df560a730)) |
| "I think this is accidental?" ([qubes-manager#425](https://github.com/QubesOS/qubes-manager/pull/425)) | "It boots `sdb`'s root." ([qubes-issues#11407](https://github.com/QubesOS/qubes-issues/issues/11407)) |
| "This has the problem that get_user_pages() does not work in some cases." ([linux-utils#15](https://github.com/QubesOS/qubes-linux-utils/pull/15)) | "Separately, `GetTempFilePath()` concatenates the temporary directory and filename without a `\` separator" ([qubes-issues#11364](https://github.com/QubesOS/qubes-issues/issues/11364)) |
| "But qrexec assumes it's uint32_t." ([gui-rust#2](https://github.com/QubesOS/qubes-gui-rust/pull/2)) | "The exact `main` head was not installed, because the `main` client needs a 4.4 dom0." ([core-admin-client#543](https://github.com/QubesOS/qubes-core-admin-client/pull/543)) |
| "We don't support PXE boot anyway." ([stubdom-linux@7d3d876](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/commit/7d3d876384dc)) | "A throwaway clock qube answered `qubes.GetDate` normally, slowly (0.6 s) or never, while six qubes called it at once." ([core-admin#1016](https://github.com/QubesOS/qubes-core-admin/pull/1016)) |

## 4. Sentence level

| Check | Maintainers | Ours | Reading |
|---|---|---|---|
| S1 sentence opens with an adverbial clause | 3.7% | 2.7% | no difference; see T1 for the text opening |
| S2 subject of 7+ words | 3.0% | 9.1% | of sentences, descriptions |
| S3 agentless / agentive passives | 13.3 / 1.5 | 9.8 / 0.7 | maintainers use more |
| S4 present simple / past simple / present perfect | 62 / 9.2 / 1.5 | 60 / 17.7 / 0.35 | we narrate what a test did |
| S4 `will` future | 4.7 | 0.15 | maintainers state consequences with `will` |
| S5 imperative sentences | 11.0 | 2.9 | instructions and change lists |
| S5 questions, conversation | 9.4 | 0.4 | 32% of maintainers' comments ask one, 4% of ours |
| S6 semicolons joining clauses | 0.35 | 6.1 | in 2% vs 77% of descriptions |
| S6 sentences over 35 words | 1.8% | 5.4% | commit bodies 1.4% vs 11.6% |
| S7 list items in one grammatical form | 36% | 32% | of PR descriptions with 3+ items; no difference |
| S8 negators / double negation | 21.4 / 0.18 | 16.0 / 0.05 | rare in both |
| S9 `there is X that ...` / wh-clefts | 0.74 / 0.02 | 0 / 0.03 | maintainers use existentials, clefts rare in both |
| S10 compounds of 4+ common nouns | 0.07 | 0.05 | no difference once names and tagging errors are removed |
| S11 parentheticals / two in one sentence | 11.3 / 1.0 | 18.2 / 3.2 | |
| S11 em dash / spaced hyphen ` - ` | 0.11 / 1.8 | 0 / 0 | conversation: em dash 0.18 vs 1.4 (other AI-assisted 1.5) |

| Maintainers write | We write |
|---|---|
| "Packages that do not have sorted tags will be rejected." ([qubes-rpm#3](https://github.com/QubesOS/qubes-rpm/pull/3)) | "They're qube names; the restore VM can already list every qube." ([core-admin#1026](https://github.com/QubesOS/qubes-core-admin/pull/1026)) |
| "Wouldn't it be better to simply ignore this option for self upgrade?" ([builderv2#250](https://github.com/QubesOS/qubes-builderv2/pull/250)) | "Affects 4.3.18 and 4.3.20; cherry-picks cleanly onto `release4.3`." ([gui-daemon#193](https://github.com/QubesOS/qubes-gui-daemon/pull/193)) |
| "There is no stdout_fd argument to this function." ([core-qrexec#142](https://github.com/QubesOS/qubes-core-qrexec/pull/142)) | "A block device that its backend reports read-only (`mode=r`) is attached writable" ([core-admin#1021](https://github.com/QubesOS/qubes-core-admin/pull/1021)) |
| "Users should not have to do this manually." ([split-gpg2@1010829](https://github.com/QubesOS/qubes-app-linux-split-gpg2/commit/1010829536af73d59e58e7aa640f12d21d595659)) | "What it loses are the restrictions the user configured for it." ([qubes-issues#11396](https://github.com/QubesOS/qubes-issues/issues/11396)) |

## 5. Text level

What the text says first, in non-empty texts (fragments and one-word verdicts not shown):

| First sentence | Maintainers' PR descriptions | Ours | Maintainers' comments | Ours |
|---|---|---|---|---|
| States the change (`Add ...`, `Use ...`) | 24% | 22% | 6% | 13% |
| States the problem | 15% | 19% | 12% | 10% |
| Other statement | 32% | 32% | 32% | 41% |
| Framing clause or phrase first | 7% | 23% | 4% | 6% |
| Request or instruction | 6% | 2% | 3% | 0% |
| First person (`I ...`, `We ...`) | 6% | 0% | 13% | 10% |
| Question | 0% | 0% | 15% | 1% |
| Thanks or praise | 0% | 0% | 2% | 9% |

45% of maintainers' PR descriptions and 56% of their commit bodies have no prose at all (ours 0% and 0.6%); the
non-empty ones average 29 and 27 words (ours 292 and 111). A prepositional frame opens 1.8% of their PR descriptions
and 15.3% of ours (`On Qubes OS 4.3, ...`). In issue summaries both sides often open with a framing clause or
phrase (25% and 32%), but ours open with the problem less often (17% vs 26%) and with the fix more often (14% vs 6%).

| Check | Maintainers | Ours | Reading |
|---|---|---|---|
| T2 subject is a pronoun linking back (PR descriptions / replies / reviews) | 23% / 48% / 42% | 9% / 28% / 9% | of sentences after the first |
| T2 subject is new (not in the previous sentence) | 19% | 38% | PR descriptions |
| T3 subject repeats a word of the previous sentence | 7% | 12% | we link by repetition, they by pronouns and connectives |
| T5 contractions per 1,000 words (descr. / conv. / commits) | 9.0 / 18.3 / 9.0 | 3.3 / 10.0 / 0.65 | |
| T5 phatic opener / closer in PR replies | 4.4% / 1.7% | 11.9% / 11.9% | theirs: "Thanks."; ours: helpdesk formulas |
| T6 text describes itself (`This PR adds`, `The change ...`) | 3.5% | 31% | of PR descriptions |
| T6 first sentence repeats the title | 12% | 3% | we don't restate titles |
| T7 evidence verbs (`verify`, `confirm`, `reproduce`, `test`) | 5.1 | 13.4 | per 1,000 words, descriptions |

| Maintainers write | We write |
|---|---|
| "The 'file' salt module is broken in Fedora 37." ([mgmt-salt-dom0-update#24](https://github.com/QubesOS/qubes-mgmt-salt-dom0-update/pull/24)) | "On Qubes OS 4.3, pressing Ctrl+Alt+L in dom0 opens the "Log out user" dialog" ([desktop-linux-xfce4#39](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/39)) |
| "Use pylint from '.lint' job template, to include common patches." ([core-qrexec#237](https://github.com/QubesOS/qubes-core-qrexec/pull/237)) | "This change removes the thread from the list before its message is shown." ([qubes-manager#485](https://github.com/QubesOS/qubes-manager/pull/485)) |
| "Yes, that sounds better." ([core-admin-linux#103](https://github.com/QubesOS/qubes-core-admin-linux/pull/103)) | "Feel free to close anything in the queue that isn't worth review time" ([vmm-xen#230](https://github.com/QubesOS/qubes-vmm-xen/pull/230)) |
| "Maybe at least "OK" button should change?" ([qubes-manager#382](https://github.com/QubesOS/qubes-manager/pull/382)) | "Please take all the time you need with this and the rest — there is no rush at all." ([desktop-linux-manager#363](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/363)) |

## 6. Commit subjects

| | Maintainers | Ours |
|---|---|---|
| Imperative, of non-formulaic subjects | 88% | 96% |
| Past, third-person, -ing or noun-phrase subject | 4.9% | 0% |
| `component:` prefix | 34% | 83% |
| First letter (after any prefix) upper case | 59% | 17% |
| Median length | 36 characters, 5 words | 54.5 characters, 8 words |
| Formulaic (`version 4.3.12`, bumps) | 13% | 0% |

Mood is not our problem. Our subjects are longer and follow the kernel's `component: lower case` habit in places
where most Qubes subjects have no prefix and start with a capital.

## 7. qubes-doc as the reference register

The documentation speaks to the reader: `you` 21.6, imperatives 10.7, `can` 7.1, `will` 5.7 and `we` 4.7 per 1,000
words, with code spans at 21.7, semicolons at 0.8 and possessives at 1.9. It is the register a Qubes user expects
when told how to check something.

## What best separates our texts

1. Identifier density: code spans at five to seven times the maintainers' rate, and 3+ in one sentence at 13 to 16
   times.
2. Missing auxiliaries, modals and stance: `will`, `should`, `would`, `might`, `I think`, `maybe` are nearly absent.
3. Missing pronoun cohesion: few `This`/`It`/`We` subjects, more new or repeated-noun subjects.
4. Clause chaining with `and` and semicolons instead of short separate sentences.
5. Inanimate s-genitives and heavy subjects: noun phrases that carry what a maintainer puts in a verb.
6. Past-tense narration of test runs and evidence verbs, against present-tense statements of behaviour.
7. Missing questions and direct requests in conversation; phatic formulas where maintainers answer directly.
8. Text framing: a third of our PR descriptions describe themselves, and many open with a setting phrase.

## Limits

The small spaCy model mis-tags some imperatives and compound nouns; finders were tightened where the hand check
showed it, and the detectors' README (`tools/detectors/README.md`) reports what remains. Lexicon features count only the listed words.
Maintainer prose is concentrated in a few authors (checked per author), and our texts cover two weeks against
years. These are associations: they show how the groups write, not which features get a text accepted.

## D0 checks, calibrated on this profile

Each D0 check of SKILL.md with the change the data asks for and the measured contrast (per 1,000 words of prose, maintainers against ours, PR descriptions and issue bodies unless marked). The data reverses three checks (W4, W7, W10: the fault is their absence in our texts), softens five, and adds W11 and W12. The detectors named in the last column run inside `tools/style_check.py` and only warn: `high` marks checks that separate our texts and were actionable in most hand-checked flags, `low` a prompt to re-read.

| Code | Rule | Change | Maintainers vs ours | Detector |
|---|---|---|---|---|
| W1 | Name the thing by its project term; an identifier only where the reader must find or type it | sharpened | abstract heads 2.6 vs 0.6 | (W11) |
| W2 | No hidden action: `X is performed`, `X happens`, 3+ nominalizations in a sentence | softened | -tion/-ment nouns 9.2 vs 3.8 | `nominalization_density` (low) |
| W3 | `make use of`, `perform a check`, `is responsible for`, `in order to` take the plain verb | kept | 1.2 vs 0.2 | `light_verbs` (low) |
| W4 | Mark every claim's status: fact, inference (`probably`, `I think`), prediction (`will`), advice (`should`) | reversed | 25.8 vs 4.8; `will` 4.7 vs 0.15 | `hedges` (low), stacks only |
| W5 | No praise words or amplifiers without the fact; plain `just`, `very`, `actually` are fine | narrowed | puffery 0.9 vs 1.2; plain 4.1 vs 0.3 | `intensifiers` (high) |
| W6 | Plain connectives (`But`, `So`, `Also`, `Otherwise`); no `Additionally`, `Furthermore`, `Separately` | sharpened | plain 3.2 vs 0.8 | `discourse_markers` (high) |
| W7 | Link with `This`/`It` when the antecedent is the previous main clause; repeat the noun otherwise | reversed | bare `This` subject 5.6 vs 1.1 | `unclear_anaphora` (low) |
| W8 | A number where it's known and decides something; `some` is fine otherwise | softened | vague 6.3 vs 0.4; numbers 14 vs 37 | `vague_quantifiers` (low) |
| W9 | One term per referent: `qube` for users, `domain` for Xen objects, `VM` when quoting code | kept | mixed terms in 13% vs 26% of PR descriptions | none |
| W10 | `I` for your actions and views, `we` for the project, `you` for the reader | reversed | `I` 6.1 vs 1.2, `we` 2.9 vs 0.02 | none |
| W11 | At most two code identifiers per sentence; the rest go to the fold, the proof or the diff | new | code spans 14 vs 97; 3+ per sentence 0.9 vs 14.7 | `identifier_density` (high) |
| W12 | No possessive `'s` chains on programs or files; at most one, never on a code identifier | new | 1.2 vs 6.7 | `possessive_chains` (high) |
| S1 | Main clause first in the text's first sentence (see T1); sentence-level fronting is fine | softened | fronted clauses 3.7% vs 2.7% | none |
| S2 | Short subject, heavy material after the verb | sharpened | subjects of 7+ words 3.0% vs 9.1% | `heavy_subjects` (low) |
| S3 | Name the agent when a bug mechanism hides a specific component; otherwise passive is fine | softened | agentless 13.3 vs 9.8 | `agentless_passive` (low) |
| S4 | Present for behaviour, `will` for consequences, past only for a specific run | sharpened | past 9.2 vs 17.7; `will` 4.7 vs 0.15 | none |
| S5 | Imperative commit subjects, short, prefixed only where the repository does; direct questions | extended | questions 9.4 vs 0.4 (conv.) | `commit_subject` (high) |
| S6 | End the sentence at the semicolon; split above 35 words; keep short sentences | sharpened | semicolons 0.43 vs 6.3; `and` 15 vs 31 | `long_sentences`, `dash_semicolon_chains` (high) |
| S7 | List items in one grammatical form | kept | 36% vs 32% of lists already parallel | none |
| S8 | Positive form where one exists; no double negation | kept | double negation 0.18 vs 0.05 | none |
| S9 | No wh-clefts, it-clefts or `it is worth noting that`; existentials are fine | narrowed | existentials 1.4 vs 0.16 | `clefts_existentials` (low) |
| S10 | Unpack compounds of four or more common nouns | softened | 4+ nouns 0.07 vs 0.05 | `noun_stacks` (low) |
| S11 | One parenthetical per sentence, none nested; no em or en dashes | sharpened | two per sentence 1.0 vs 3.2 | `stacked_parentheticals`, `dash_semicolon_chains` (high) |
| T1 | First sentence: the point in a main clause, not after a prepositional frame | sharpened | frame first 1.8% vs 15.3% of PR descr. | `framing_opener` (high) |
| T2 | Each subject picks up the previous sentence | sharpened | linking pronoun subject 23% vs 9% | none (THEME) |
| T3 | Cohesion by pronouns and connectives, not only by repeating nouns | sharpened | repeated-noun subject 7% vs 12% | none |
| T4 | Ask with a question, request with `Please` or an imperative | sharpened | comments opening with a question 15% vs 1% | none |
| T5 | Terse, interactive, contracted; a plain `Thanks.` is fine, helpdesk formulas aren't | sharpened | contractions 9.0 vs 3.3; phatic replies 4% vs 12% | `phatic_formulas` (high) |
| T6 | The text is not its own subject (`This PR adds`); don't restate the title | sharpened | self-reference 3.5% vs 31% of PR descr. | `self_reference` (high) |
| T7 | Scope each claim to its evidence and modality; keep proof narration in the verification part | sharpened | evidence verbs 5.1 vs 13.4 | none |
