# Responses, council EXP-U45-01-FABLE-A2 round 2 (prose)

Author of these answers and of the revised texts: anthropic/claude-opus-5-5 (16 Dec, after anthropic/claude-fable-5-1 declined mid-turn). The end-to-end run the round-2 draft waited for ran on 15 Dec 22:48-23:56 UTC; every RESULT and TRACE slot is now filled from its logs (proof folder `logs/`), and FACTS.md was rewritten from those logs. `git diff --shortstat` of the code is unchanged (1 file, 33 insertions, 39 deletions for the fix; 43 insertions for the tests): the tree is still 556e3130, the shape-reviewed one. Only the commit messages changed, and the branch is now two commits (fix, then tests) per the 15 Dec rule.

Outcomes: F = fixed in the text, R = rejected with reason, K = kept (critic agreed).

## openai/gpt-6.3-astra

| Point | Outcome |
|---|---|
| B1 visible grounds report an unobserved result | F. The run is done. The visible clause now states one observed result: on Qubes OS 4.3.2 with qubes-ansible 1.4.3 the restored qube's service ran a command as root in the target and read its inventory variable. The comparison of 1.4.3, main, this branch and main again is in the spoiler table and the folds. |
| B2 table omits the variable result | F. The table's last column reports the restored qube's log entry with the variable and `id -u`; each arm fold quotes `example_var: from-the-inventory` and `archive received from dom0`. |
| B3 failed-start limitation states a source finding as runtime fact | F. Visible: the live 4.3.53 result in plain past/present, and "qubesd should delete it" for 4.3.55 with the commit named. Spoiler: "Not tested: qubesd 4.3.55, so the sentence about it comes from the source of QubesOS/qubes-core-admin@3b2dcc1b". Tag checked: 3b2dcc1b is in v4.3.54...v4.3.55, not in v4.3.53...v4.3.54. |
| B4 one fold mixes baseline and revert | F. Six plain folds in run order: 1.4.3, main before, this branch, main again, normal use with the management qube and failed cases, tests and black. |
| NB title/subject term | F. Title and commit subject say "disposable". |
| NB opening repeats the cause | F. The lookup sentence is gone; the first sentence states the behaviour once. |
| NB backup and management-qube scope wording | F. "keeps the names even with `--paranoid-mode`"; precondition and the management-qube exception are two short sentences next to each other. |
| NB naming sentence, drop #50 | F for #50: dropped. It would also be wrong now: the open QubesOS/qubes-mgmt-salt#50 keeps the fixed name and fails when it is taken (snapshot diff, 16 Dec 19:10 UTC). R for moving the name format to the commit only: whoever maintains a policy or script that matched the old name needs the new format, so it stays as one clause. "If a qube with the new name exists anyway, qubesd refuses to create it" replaces "is taken". |
| NB cleanup rationale | F. "Currently a failure while adding the qrexec rules leaves the disposable running, and with a new disposable per run each such failure would leave one more behind." |
| NB ownership, cleanup trade-off, tests | K. The text claims only completed setup steps are undone; the failed start is the separate limitation. |
| NB spoiler intro, service description, normal use | F. Split into short sentences; provenance, the service, the leftover checks and the untouched restored qube each have their own sentence. |
| NB commit message | F. "So a restored qube named disp-mgmt-<target> gets root in <target>, a qube outside the backup, when dom0 next runs a play for that target." |
| NB references and disclosure | K. `Related to QubesOS/qubes-issues#11412` in the PR, bare `QubesOS/qubes-issues#11412` in the commit. The disclosure is now the one-sentence form with the models from the transcripts and council records. |

## ai-gateway/gemini/gemini-4-neon

| Point | Outcome |
|---|---|
| B1 visible 4.3.55 claim | F, as Astra B3. |
| B2 table lacks the variable | F, as Astra B2. |
| B3 spoiler lacks management-qube package provenance, the repository name and the main baseline | F. "as shipped in R4.3 `current`"; the management qube used `qubes-ansible-admin` built from the VM spec; the management-qube play is reported on main and on this branch. |
| B4 spoiler lacks the leftover checks and hides that the policy-failure cleanup rests on a mocked test | F. Leftover disposables, root shell grants and policy lines, and the halted restored qube are reported. The policy-failure cleanup now also has a live observation: in the first management-qube runs adding the rules failed (root-owned policy file left by the dom0 runs as root); main left `disp-mgmt-managed` running, this branch left nothing (`logs/mgmt-*.policy-setup-failed.log`). |
| B5 fold calls the pre-fix main run a revert | F, as Astra B4. |
| B6 placeholders, pre-run claims, model line | F. No RESULT or TRACE left. PROOF_URL stays on purpose: the publisher replaces it with the permalink (JUDGE-QUEUE README). The model line is replaced by the one-sentence disclosure. |
| NB length and repetition | F in part. The lookup sentence is cut. The visible text still carries the grounds, two behaviour changes and one limitation, each in the fewest sentences I found; the round-3 cut pass decides the rest. |
| NB 36-word naming sentence with #50 | F. Split, #50 dropped. |
| NB tense for main | F. Present tense ("Currently ... leaves"). |
| NB leak motivation | F, as Astra NB cleanup. |
| NB paranoid-mode phrasing and the management-qube qualifier | F. Concessive "even with"; "Plays from a management qube aren't affected, because the policy helper grants rules only to disposables that the management qube created." |
| NB spoiler D0 defects | F. Rewritten: no sentence over 35 words, no semicolons, at most two identifiers in most sentences. |
| NB DispVM vs disposable | F. |
| NB commit message: attacker control and compatibility | F. The commit says the backup author chooses names and private volumes, and that a policy or script naming disp-mgmt-<target> no longer matches. |
| NB S6 warning on the model line | F. The line is gone; the disclosure sentence keeps the established form of our recent PRs, and its S6 warnings are answered in SUMMARY.md. |
| NB "a later step", fold title | F. "a later setup step" in both texts; the fold is "Tests and black". |

## ai-gateway/gemini/gemini-4-carbon

| Point | Outcome |
|---|---|
| B1 run not done, placeholders | F. Four arms, normal use, management qube on main and the branch, failed start on 4.3.53, both test sets and black all ran or were re-run; the host was restored to its baseline (`logs/revert.log`). |
| B2 arm narration in visible text, impact incomplete | F. One clause covers both effects (root command and inventory variable); the arms are in the spoiler. |
| B3 4.3.55 unqualified; untested-suite scope | F. Modal plus spoiler note; "The other modules of `tests/qubes/` didn't run either." |
| B4 variable column; model line accuracy | F. Variable reported. Models from transcripts: verifier EXP-U45-ver ran on Claude Opus 5.5, Claude Fable 5.2 and GPT 6.3 Astra (Astra made 14 tool calls in its attempt 2, so it did part of the verification); that goes on the proof page per step. The PR sentence names code, text and review models only. |
| NB code decisions | K. Shape WARN (72 changed non-test lines) answered in SUMMARY.md: +33/-39 in one class, the diff removes more than it adds, round 5 shape said ship for this tree. |
| NB title, folds, issue reference | K, fold renamed. |
| NB "the policy helper" should name the script | R. A qubes-ansible maintainer knows the helper; naming `qubes-ansible-manage-policies` would put a third identifier in that paragraph (W11). |
| NB other visible D0 defects | F. Concessive phrasing, present tense for main, active "If a qube with the new name exists anyway". |
| NB spoiler D0 defects, repository name | F. |
| NB commit message D0 | F. |
