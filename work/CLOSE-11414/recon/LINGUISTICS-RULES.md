# D0 rules, sharpened from the linguistic profile

Each check of `qubes-description-quality` D0, restated as a construction to catch, a rewrite pattern, an example
pair and the measured contrast behind it (`LINGUISTICS.md`, `data/`). Rates are per 1,000 words of prose,
maintainers against ours, in PR descriptions and issue bodies unless marked. The data reverses three checks: we
under-use modality (W4), linking pronouns (W7) and personal reference (W10), so the fault is their absence. It
softens five checks that target constructions maintainers use more than we do. It adds two word-level checks (W11,
W12). Detectors (`detectors/`) only warn: `high` marks checks that separate our texts and were actionable in most
hand-checked flags, `low` marks a prompt to re-read.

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

## Word level

**W1 Specificity.** Catch: an abstract head with a determiner (`the mechanism`, `this behavior`, `the component`)
where the concrete name is known, and the reverse, a code identifier where a plain noun phrase does the job. Rewrite:
the project term on first mention (`qrexec-policy-daemon`), a short noun after it (`the daemon`). Data: maintainers
use abstract heads more than we do (2.6 vs 0.6), so our fault is over-specification by identifiers (W11).

**W2 Nominalization.** Catch only hidden actions: a nominalization as subject of `be performed/done/carried out/made`
or of `happen/occur`, and sentences with three or more nominalizations. Technical nouns (`configuration`,
`assignment`, `implementation`) are names, not hidden actions. Rewrite: actor as subject, action as verb. Example:
"Policy file modification wasn't done under lock." ([usb-proxy#13](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/13))
→ "The policy file was modified without the lock." Data: maintainers 9.2 vs ours 3.8 suffix nouns; `the X of Y`
0.48 vs 0.07. Precision of the detector: construction 1.0, actionable 0.43.

**W3 Light verbs.** Catch: `make use of`, `perform/do/conduct a check/test/validation`, `give X execution`,
`have connection/indication`, `be responsible for V-ing`, `in order to`, `has the ability to`. Rewrite: the verb the
noun names (`uses`, `checks`, `executes`, `is connected`, `handles`, `to`, `can`). Idioms stay (`take a look`,
`make sure`, `take precedence`). Example: "The dummyqbs driver makes use of GPU render engine itself"
([gui-agent-linux@b706c50](https://github.com/QubesOS/qubes-gui-agent-linux/commit/b706c5084e67)) → "The dummyqbs
driver uses the GPU render engine itself". Data: 1.2 vs 0.2; rare on both sides.

**W4 Epistemic modality (reversed).** Give every claim its status, as maintainers do: an observation in plain
present or past; an inference with `probably`, `likely`, `seems` or `I think` and its reason; a consequence with
`will`; advice with `should`; a possibility with `may`, `might` or `can`. Catch: a cause stated as fact when it was
inferred, and a consequence of the change stated in the bare present. Keep the old ban only for two hedges on one
claim (`might potentially`, `could possibly`) and for impersonal `it seems/appears that` where `I think` fits.
Models: "Those two are unused, and likely won't be used with DMA-BUFs."
([gui-daemon#67](https://github.com/QubesOS/qubes-gui-daemon/pull/67)); "Packages that do not have sorted tags will be
rejected." ([qubes-rpm#3](https://github.com/QubesOS/qubes-rpm/pull/3)). Data: modals and hedges 25.8 vs 4.8
(conversation 44.4 vs 10.2, AUC 0.16); `will` 4.7 vs 0.15, `should` 3.5 vs 0.3, `might` 1.0 vs 0; `I think` and
similar in conversation 6.9 vs 0.1; stacks 0.33 vs 0. All eight most active maintainers sit above us.

**W5 Intensifiers and evaluative adjectives.** Catch praise without the fact (`robust`, `comprehensive`, `crucial`,
`seamless` as praise, `genuine`, `verbatim`), amplifiers without a number (`significantly`, `fundamentally`,
`substantially`), and stock AI verbs (`leverage`, `utilize`, `facilitate`, `enhance`, `streamline`, `underscore`).
Not caught: `just`, `very`, `actually`, `really`, `especially`, `properly` (maintainers 4.1 plain and 2.6 formal, ours
0.3 and 0.3), `ensure` (maintainers 0.58, ours 0.02), and Qubes feature names (`seamless` windows). Our own tics,
from keyness: `cleanly`, `live`, `real`, `stock`, `full`, `verbatim`. Example: "verbatim console output"
([core-admin-linux#250](https://github.com/QubesOS/qubes-core-admin-linux/pull/250)) → "console output".

**W6 Sentence-initial discourse markers.** Use a plain connective where the relation isn't obvious: `But`, `So`,
`Also`, `Then`, `Otherwise`, `Instead`, `However`. Catch the additive and summarizing set maintainers almost never
use (`Additionally`, `Moreover`, `Furthermore`, `Notably`, `Importantly`, `Overall`, `In summary`, `That said`,
`As a result`) and our tic `Separately,`. Example: "Separately, `%preun` of `kernel-latest-qubes-vm` fails because the
version being reinstalled is set as `default-kernel`" ([qubes-issues#11310](https://github.com/QubesOS/qubes-issues/issues/11310))
→ "`%preun` of `kernel-latest-qubes-vm` also fails, because ...". Data: plain 3.2 vs 0.8 (conversation 8.9 vs 1.5,
`But` 2.5 vs 0.1); formal 2.2 vs 0.1.

**W7 Anaphora and deixis (reversed).** Start a sentence with `This`, `It` or `That` when it refers to the main clause
just before; that is how maintainers link sentences. Repeat the noun (`This lock`, `The failure`) when the antecedent
is two sentences back or the previous sentence holds several propositions. Model: "This looks like a power/clock
management problem." ([qubes-issues#9040](https://github.com/QubesOS/qubes-issues/issues/9040)). Unclear (ours):
"...was retried as a continuation forever. This happens when the domid space is used up"
([vmm-xen@efc337f](https://github.com/QubesOS/qubes-vmm-xen/commit/efc337f0f399)) → "The failed creation happens
when ...". Data: bare `This`/`That` subjects 5.6 vs 1.1 (commit bodies 8.4 vs 0.7); pronoun subjects 23% vs 9% of
PR-description sentences. The detector's actionable precision is 0.19: most flags are clear in context.

**W8 Quantifiers.** A number where it's known and matters to the decision; `some`, `a few`, `several` where it
doesn't. Our fault is the reverse: counts the reader doesn't need. Model: "That is because some changes might degrade
performance." ([qubes-issues#5740](https://github.com/QubesOS/qubes-issues/issues/5740)). Data: vague quantifiers 6.3
vs 0.4, `some` 3.0 vs 0.1, numbers 14 vs 37. Detector actionable precision 0.08: keep it as a prompt.

**W9 Lexical consistency.** One term per referent: `qube` in user-facing text, `domain` only for Xen-level objects,
`VM` only when quoting code or a maintainer who used it (maintainers write `VM` 3.7 times per 1,000 words, we 0.9).
Data: PR descriptions mixing `qube` with `VM` or `domain`: 13% vs 26%; commit bodies 14% vs 38%.

**W10 Person (reversed).** `I` for your own actions and views (`I tested`, `I think`), `we` for the project's
position, `you` to address the reader. Catch reports with no actor (`was tested`, `was not installed`) in replies,
where maintainers write `I`. Models: "I will try to reproduce this."
([gui-daemon#59](https://github.com/QubesOS/qubes-gui-daemon/pull/59)); "We don't support PXE boot anyway."
([stubdom-linux@7d3d876](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/commit/7d3d876384dc)). Data: `I`
6.1 vs 1.2 (conversation 21.1 vs 8.9), `we` 2.9 vs 0.02, `you` in conversation 10.9 vs 3.3. Phatic first person
(`I'm happy to`) stays out (T5).

**W11 Identifier density (new).** At most two code identifiers per sentence of visible text. Name the behaviour in
words; keep the identifier the reader must find or type; move file:line references, test names and hash lists to the
fold, the proof link or the diff. Example: "Fails on `main` (starts applet without `cups`) and passes with this PR"
([core-agent-linux#707](https://github.com/QubesOS/qubes-core-agent-linux/pull/707)) → "The new test fails on main
and passes with this change." Data: code spans 97 vs 14 (AUC 0.96); sentences with 3+ spans 14.7 vs 0.9; 96% of our
descriptions have such a sentence, 6% of theirs. Detector actionable precision 0.57.

**W12 Possessive chains (new).** At most one s-genitive per sentence, and none on a code identifier or a path; use
`of`, a compound or a verb. A person or a qube as possessor is fine (`@marmarek's suggestion`, `the qube's
netvm`). Example: "dom0's /etc/lvm/devices/system.devices limits LVM to the dom0 LUKS container, but upstream
dracut's 90lvm doesn't copy it" ([core-admin-linux@696df56](https://github.com/QubesOS/qubes-core-admin-linux/commit/696df560a730))
→ "In dom0, system.devices limits LVM to the LUKS container. The 90lvm module of dracut doesn't copy it." Data: 6.7
vs 1.2 (AUC 0.84); possessives in 10% of our sentences, 1.4% of theirs. Detector actionable precision 0.71.

## Sentence level

**S1 Clause order.** Sentence-level fronting needs no rule: we open sentences with an adverbial clause as often as
maintainers (2.7% vs 3.7%). The fault is the text opening (T1).

**S2 Given before new, end weight.** Catch subjects of eight or more words; rewrite with a short subject (a pronoun,
a name or a short noun phrase) and put the detail after the verb or in the next sentence. Example: "Two running
qubes with the same manually set IP on different NetVMs stay allowed"
([qubes-issues#11365](https://github.com/QubesOS/qubes-issues/issues/11365)) → "Two running qubes can keep the same
manually set IP if they use different NetVMs." Data: subjects of 7+ words in 9.1% vs 3.0% of sentences
(conversation 10.1% vs 2.4%); 8.7 vs 6.6 words per clause. Detector actionable precision 0.21: read it as a density
signal.

**S3 Voice and agency.** Passive is fine when its subject is already the topic or the agent is obvious ("will be
rejected", "is not supported"); maintainers use more agentless passives than we do (13.3 vs 9.8). Name the agent when
a sentence explains a bug mechanism and a specific component acts: "the job was reported as failed and the untrusted
original was left next to it" ([pdf-converter@f8dd1e6](https://github.com/QubesOS/qubes-app-linux-pdf-converter/commit/f8dd1e68419c))
→ "the converter reported the job as failed and left the untrusted original next to it". Detector actionable
precision 0.1.

**S4 Tense and aspect.** Present simple for current behaviour, `will` for what happens with the change or under a
condition, present perfect for a result that holds now, past simple only for a specific run in the verification
part. Catch past-tense narration of behaviour outside that part. Data: past simple 17.7 vs 9.2 (AUC 0.76), `will` 0.15
vs 4.7, present perfect 0.35 vs 1.5.

**S5 Mood.** Commit subjects in the imperative (ours 96%, maintainers 88% of non-formulaic subjects; 4.9% of theirs
are past, third-person, -ing or noun phrases). Also keep them short (median 36 vs our 54.5 characters) and add a
`component:` prefix only where the repository's log has one (34% of maintainer subjects, 83% of ours), with the case
the log uses after it. In conversation, put a decision to the reader as a direct question (questions 9.4 vs 0.4).
Detector precision 1.0 (3 of 3 maintainer subjects flagged; none of 50 of ours).

**S6 One proposition per sentence.** End the sentence where a semicolon would go; split above 35 words; keep short
sentences in the mix (43% of maintainers' description sentences have eight words or fewer, 21% of ours). Catch
clauses chained by `;` or by more than one `and`. Example: "Affects 4.3.18 and 4.3.20; cherry-picks cleanly onto
`release4.3`." ([gui-daemon#193](https://github.com/QubesOS/qubes-gui-daemon/pull/193)) → "4.3.18 and 4.3.20 are
affected. The commit cherry-picks cleanly onto release4.3." Data: semicolons 6.3 vs 0.43 (AUC 0.87, in 77% vs 2% of
descriptions); `and` 31 vs 15; over 35 words 5.4% vs 1.8% (commit bodies 11.6% vs 1.4%). Detector precision 1.0.

**S7 Parallelism.** Unchanged: list items in one grammatical form. Both sides keep a third of their 3+ item lists in
one form (36% vs 32%); no detector.

**S8 Polarity.** Unchanged: the positive form where one exists, no double negation (0.18 vs 0.05). Maintainers use
more plain negation (21.4 vs 16.0), so `doesn't` and `not` are not faults.

**S9 Clefts and existentials.** Catch wh-clefts (`What X is Y`), it-clefts (`It is X that`) and stance
extraposition (`It is worth noting/important that`). Existentials stay allowed: maintainers write "There is no
stdout_fd argument to this function." ([core-qrexec#142](https://github.com/QubesOS/qubes-core-qrexec/pull/142)) and
use `there is/are` 1.4 times per 1,000 words, we 0.16. Example: "What it loses are the restrictions the user
configured for it." ([qubes-issues#11396](https://github.com/QubesOS/qubes-issues/issues/11396)) → "It loses the
restrictions the user configured."

**S10 Noun stacks.** Three-noun compounds are normal technical English on both sides (1.4 vs 1.2). Unpack compounds
of four or more common nouns when they hide a relation: "in case of grant table entries shortage"
([vmm-xen#72](https://github.com/QubesOS/qubes-vmm-xen/pull/72)) → "when grant table entries run out". Data: 4+ nouns
0.07 vs 0.05 after names and tagging errors are removed. Detector actionable precision 0.14.

**S11 Parentheticals and dashes.** One parenthetical per sentence, none nested; no em or en dashes; an aside that
needs its own clause gets its own sentence. Example: "`get_qubes_clipboard()` in `qubes-gui-daemon`
(`xside.c:1025-1091`) has no upper bound and sends up to `10,000,000` bytes (`double-buffer.c:34`)."
([gui-agent-linux#278](https://github.com/QubesOS/qubes-gui-agent-linux/pull/278)) → "The clipboard handler in
qubes-gui-daemon has no upper bound and sends up to 10,000,000 bytes." Data: parentheticals 18.2 vs 11.3, two per
sentence 3.2 vs 1.0 (AUC 0.74); em dashes in conversation 1.4 vs 0.18 (other AI-assisted 1.5). Maintainers' spaced
hyphen (` - `, 1.8 to 3.2) is not flagged. Detector actionable precision 0.67 (parentheticals), 1.0 (dashes).

## Text level

**T1 Information structure.** The first sentence carries the point in a main clause: what breaks, what changes, or
the answer. Catch a prepositional frame before it (`On Qubes OS 4.3, ...`, `On main, ...`, `After an upgrade from
R4.2, ...`, `Without inst.ks, ...`). A condition clause first (`When X, Y fails`) is fine; maintainers use it. The
release goes at the end or on its own line. Example: "On Qubes OS 4.3, pressing Ctrl+Alt+L in dom0 opens the "Log out
user" dialog" ([desktop-linux-xfce4#39](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/39)) → "Pressing
Ctrl+Alt+L in dom0 opens the "Log out user" dialog instead of locking the screen (Qubes OS 4.3)." Data: frame first in
15.3% vs 1.8% of PR descriptions; 45% of maintainers' PR descriptions and 56% of their commit bodies have no prose at
all, and the title or subject line carries the point. Detector actionable precision 0.83.

**T2 Thematic progression.** Each sentence's subject picks up the previous sentence: a pronoun, the same noun, or the
text's topic. Reorder so the known element is the subject and the new information comes last. Data: linking pronoun
subjects 23% vs 9% of PR-description sentences (replies 48% vs 28%, reviews 42% vs 9%); subjects new to the text 19%
vs 38%. Measured (`THEME`), no detector.

**T3 Cohesion.** Combine repeated terms (W9) with pronoun links (W7) and plain connectives (W6). Our texts link by
repeating nouns (12% vs 7% of subjects) and seldom by pronouns or connectives.

**T4 Speech acts.** Ask with a question; request with `Please` or an imperative; never phrase a request as an offer or
a condition. Example: "let me know if you want a QubesDB lookup too and what path to use."
([core-agent-windows#21](https://github.com/QubesOS/qubes-core-agent-windows/pull/21)) → "Do you want a QubesDB lookup
too? If so, which path?" Data: comments opening with a question 15% vs 1%; questions 9.4 vs 0.4 per 1,000 words.

**T5 Register.** Terse and interactive: contractions (descriptions 9.0 vs 3.3, commit bodies 9.0 vs 0.65), plain
intensifiers, first person. A one-word acknowledgement (`Thanks.`, `Good point.`) is the maintainers' own form (in
2-4% of their comments). Catch helpdesk openers and closers: "Feel free to close anything in the queue that isn't
worth review time" ([vmm-xen#230](https://github.com/QubesOS/qubes-vmm-xen/pull/230)), "I am happy to rebase or close
any" ([desktop-linux-manager#363](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/363)). Data: phatic
openers 4.4% vs 11.9% and closers 1.7% vs 11.9% of PR replies. The detector also flags maintainers' acknowledgements
(actionable precision 0.4 overall, 0.8 on ours).

**T6 Redundancy.** The text is not its own subject: state the behaviour or use the imperative. Example: "This change
removes the thread from the list before its message is shown."
([qubes-manager#485](https://github.com/QubesOS/qubes-manager/pull/485)) → "Remove the thread from the list before its
message is shown." Data: `This PR/change ...` as subject in 31% vs 3.5% of PR descriptions. Our first sentences
repeat the title less than theirs (3% vs 12%), so that part of the rule holds. Detector actionable precision 0.64.

**T7 Scope of claims.** Scope each claim to its evidence and give it its modality (W4); keep the run narration (what
was tested, where, with what result) in the verification paragraph and the folds. Data: evidence verbs (`verify`,
`confirm`, `reproduce`, `test`, `show`) 13.4 vs 5.1; past simple 17.7 vs 9.2.

## What to change in the skill

D0 keeps its codes. Replace W4, W7 and W10 with the reversed rules above; narrow W5 and S9 to their caught lists;
sharpen W1, W6, S2, S4, S5, S6, S11 and T1-T7 as written above; soften W2, W8, S1, S3 and S10 to the patterns above;
keep W3 (with its idioms allowed), W9, S7 and S8; add W11 and W12; and add to D6 row 1 that a text is also checked
for missing modality, pronoun links and questions where the type calls for them (replies and reviews), not only for
banned constructions. The detectors give warnings for a judge to read; none of them is a pass or fail gate.
