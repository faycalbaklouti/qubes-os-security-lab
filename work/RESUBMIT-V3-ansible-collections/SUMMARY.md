# RESUBMIT-V3-ansible-collections: QubesOS/qubes-ansible-collections#5 brought to the 15 Dec standards

Done. The one listed PR has a decision, clean plan, patch and shape rounds, a new body from `prose_writer.py` with a cut-only round, and a queue item: `JUDGE-QUEUE/items/RESUBMIT-V3-ansible-collections-PR-5.json` (kind `pr-revision`). Writer and code author in this lane: Claude Opus 5.5 (Fable access constrained; `PI_MODEL=claude-opus-5-5`, route anthropic, then from about 04:05 UTC the ai-gateway-anthropic route of the same model).

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-ansible-collections#5](https://github.com/QubesOS/qubes-ansible-collections/pull/5) `[sec:low]` | rewrite with the same lines: the posted code came from a lane on lanes4 with no readable transcript, and its one commit held the test | 1 commit (`9bd6c82`) becomes 2: fix `ef07f8a2` (tree `76ed08b2`), then test `79c25d9e` (tree `0713fb8d`, the tree of the posted head and of the 15 Dec live runs) | `2 files changed, 8 insertions(+), 1 deletion(-)` before and after | per commit (16 Dec): CI lint same as `main`; the fix commit installs the same files as the final one; the dom0 policy check of `tests/verify-split-gpg.yml` fails on `main` plus only the new check (rc 2) and passes on the final commit; live runs of 15 Dec on Qubes OS 4.3.2 for the final tree | `proof-for-publish/QubesOS__qubes-ansible-collections__5-rev/` (new; links the published 15 Dec folder at tracker `85ba428b`) | `RESUBMIT-V3-ansible-collections-PR-5.json`, `pr-revision`, head `79c25d9e`, tree `0713fb8d` |

## What changed and why

The code is the one I would write, so the lines stay byte for byte: `playbooks/templates/split-gpg.policy.j2` is the only place that grants `qubes.GpgImportKey` (`git grep`: 1 hit on base, 1 on head), and `allow` becomes `ask` there, keeping `target=` and adding no `default_target=`. The test is one `ansible.builtin.assert` task in the existing dom0 policy play of `tests/verify-split-gpg.yml`, reusing its `_gpg_policy` slurp. What changed: every line was written again in this session (the posted commit came from lane EXP-U45-02-FABLE, which ran on lanes4 and left no readable transcript), the test went into its own commit after the fix, the fix commit message was written again, and the body was regenerated from FACTS.md. Reasons and the options left out (removing the rule, a new variable, a README change): `PR-5/DECISION.md` and `PR-5/PLAN.md`.

Because the final tree equals the tree of the 15 Dec live runs (`0713fb8d`), and `main` plus only the test is the tree of the failing CI-check arm (`4bbdb207`), the published end-to-end proof still holds and was not repeated. This lane added the checks the commit split needs, on each commit, and a proof page for the revision that maps the new commits to the tested trees and quotes the decisive lines with links to the 15 Dec logs.

## The body

`PR-5/body.md` (5,616 characters, 271 visible words; the posted body had 64,365) was written by `prose_writer.py` in a clean context from `PR-5/FACTS.md`, the final two-commit patch and three example bodies (`PR-5/examples/SOURCES.md`: #1 of this repository, and marmarek's QubesOS/qubes-ansible#43 and #25). The first run left out the `tests/test.yml` caveat and had a seven-sentence testing fold, so FACTS.md got a "Required in the text" list and the writer ran once more. The visible text is the problem, the security grounds and the cause and change; the bold Testing and verification fold has five sentences and the screenshot; four plain folds quote the decisive lines only (40 lines, all verbatim in the published logs). The cut-only round applied 12 cuts. I restored two facts that cuts had changed: gpg's warning is about the key, and the whole `tests/test.yml` didn't finish on that test machine (it didn't "time out" as a whole). The last sentence is mine, from the records: "Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand." There is no `Fixes` or `Related to` line: no issue exists for this rule, and qubes-issues#11398 is a different mechanism in split GPG itself. The title stays; no reply, since nobody asked for the change.

## Code checks (qubes-code-quality C8)

| # | Check | Result |
|---|---|---|
| 1 | guide read before the first edit | `NOTES.md`: `guide read: qubes-ansible-collections` at 03:4x UTC; first commit about 04:05 UTC |
| 2 | allowed to send | rework of our own open security PR, no review to answer, QubesOS accepts disclosed AI-assisted work, the repository is active (`.qubesbuilder` present), no duplicate (below) |
| 3 | reproduced on current `main` | `main` is still `71aa2456` (`git ls-remote`, 04:18 UTC); the 15 Dec runs used the package built from that commit |
| 4 | owner note | `PR-5/DECISION.md`, "Why the same lines": owner, existing fixture, places changed |
| 5 | duplication counts | `qubes.GpgImportKey` rule: 1 place on base, 1 on head; assert tasks reading `_gpg_policy`: 1 on base, 2 on head (a separate task on purpose, so a failure names the broken rule; round 1, non-blocking point 2) |
| 6 | review findings triaged | `RESPONSES.md` of rounds 1 to 3; `git diff --shortstat` unchanged in every round |
| 7 | changed non-test lines | 1 template line (1 insertion, 1 deletion); 7 test lines; every hunk needed |
| 8 | lint, tests, packaging | CI lint on each commit: `yamllint` rc 0, `ansible-lint` 0 failures and the same 6 `jinja[spacing]` warnings as `main`, shellcheck selection matches no file; no packaging file changes (the spec ships `playbooks/` whole) |
| 9 | three arms | `main` plus the test fails (rc 2); the final commit passes (rc 0); the final commit with the template line reverted is tree `4bbdb207`, the same as the first arm |
| 10 | built as shipped, live before and after | 15 Dec, Qubes OS 4.3.2: packages from `main` and from tree `0713fb8d`, stock, patched (cancel, accept), normal use, reverted, no rule |
| 11 | commit messages | `style-check --kind commit-msg`: 0 FAIL, 1 WARN each (prefix, answered below); no trailers; author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` |
| 12 | shape review | round 3, GPT 6.3 Astra: ship for tree `0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187` (`round-3/TREE.txt`); `style-check --kind shape`: 0 FAIL, 0 WARN |
| 13 | signed tree equals reviewed tree | for the judge; `PR-5/push.md` checks both trees after signing |
| 14 | revisions | nobody asked for a change; the diff did not grow |
| 15 | mailing-list rules | n/a |

## Council

| Item | Round | Kind | Critic (actual model) | Result |
|---|---|---|---|---|
| RESUBMIT-V3-ansible-collections-PR-5 | 1 | plan | GPT 6.3 Astra (gpt-6.3-astra) | blocking, 3 points, all answered (one fold per run; say the whole `tests/test.yml` didn't finish; a proof page for the new commits) |
| RESUBMIT-V3-ansible-collections-PR-5 | 2 | patch | GPT 6.3 Astra (gpt-6.3-astra) | clean; 2 commit-message wording points applied |
| RESUBMIT-V3-ansible-collections-PR-5 | 3 | shape, tree `0713fb8d` | GPT 6.3 Astra (gpt-6.3-astra) | clean, ship. Two earlier attempts produced no critique: one stopped before any critic ran (a context file was being rewritten by my own re-check), one got empty answers from all three critics after 6 s; kept as `round-3-incomplete-1` |
| RESUBMIT-V3-ansible-collections-PR-5-body | 1 | prose, cut-only with reader test | GPT 6.3 Astra (gpt-6.3-astra), cut and reader | clean: 12 cuts applied, the reader restated the lead; 2 facts restored, nothing deleted from the reader's skim list because each sentence holds a required fact (RESPONSES.md) |

Council files: aws2 `/srv/lanes/council/<item>/round-N/` and the lab host `COUNCIL/<item>/round-N/`. The code author is Anthropic (Claude Opus 5.5); every critic was OpenAI.

## Model record (from the transcripts and records)

| Step | Model(s) | Source |
|---|---|---|
| Finding | Gemini 4 Neon (116 assistant messages), Gemini 4 Carbon (53), Claude Opus 5.5 (54) | aws2 `/srv/lanes/EXP-U45/out.jsonl`, counted in this lane (messages without errors); `RESUBMIT-ATTRIB/attribution.json` predates the PR and has no entry |
| Verification of the finding and kind | Claude Opus 5.5 (127 messages); Claude Fable 5.2 and GPT 6.3 Astra turns ended in errors or refusals | aws2 `/srv/lanes/EXP-U45-ver/out.jsonl` and `attempt-1` to `attempt-7`, that lane's SUMMARY.md |
| Live runs of 15 Dec (all arms, CI check, lint, screenshots) | Claude Opus 5.5 | lane EXP-U45-02-FABLE's transcript-based record (its transcripts were on lanes4 and can't be read) |
| Per-commit checks of 16 Dec | Claude Opus 5.5 | this lane, aws2 `/srv/lanes/RESUBMIT-V3-ansible-collections/out.jsonl` |
| Code: template line, test task, both commit messages | Claude Opus 5.5, written again on 16 Dec | this lane's transcript; the replaced first version: Claude Fable 5.1 and Claude Opus 5.5 per EXP-U45-02-FABLE's record |
| Plan, decision, facts, responses, proof page of the revision, queue item | Claude Opus 5.5 | this lane's transcript |
| PR body | Claude Opus 5.5 through `prose_writer.py` (clean context, two runs; `MODEL.txt` claude-opus-5-5 both times); disclosure sentence by Claude Opus 5.5 in this lane | `PR-5/body-writer-1.MODEL.txt`, `PR-5/body-writer-2.MODEL.txt` |
| Reviews | earlier: EXP-U45-02-FABLE council (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5), EXP-U45-02-FABLE-A2 council (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon), the judge of 15 Dec (Claude Opus 5.5); this lane: GPT 6.3 Astra in every round | council SUMMARY.md files, `verdicts/EXP-U45-02-FABLE-A2.json` |
| Kind judgement `sec:low` | Claude Opus 5.5 (EXP-U45-ver), agreed by the judge (Claude Opus 5.5), kept in this lane | `verdicts/EXP-U45-02-FABLE-A2.json`: "sec:low, agrees" |

The queue item's `models` field carries the same record, one key per step.

## Duplicate check (16 Dec, 03:4x to 04:18 UTC)

This is a rework of our own open PR, so there is nothing to duplicate as long as no other item covers it. The repository has PRs #1 to #5 and no issues (`git ls-remote`: `refs/pull/1` to `refs/pull/5`); open PR #4 (fepitre, audiovm/guivm, 25 files) touches neither file. `docs/submissions.md` lists only #5 for this repository. The judge queue holds only the superseded EXP-U45 items for this rule (held, or done when #5 was posted); no prejudge note names the repository.

## Style checker (every WARN answered)

- PR body (`--kind pr-body --repo QubesOS/qubes-ansible-collections --title "split_gpg: ask before a client imports keys into the vault [sec:low]"`): 0 FAIL, 0 WARN (`PR-5/style-pr-body.txt`). INFO S2 on the opener's eight-word subject: it is the cut critic's wording, which removed the T1 warning on the writer's framing opener. INFO W7 on "This requires the optional split GPG playbook": its antecedent is the attack in the two sentences before.
- Commit 1 and commit 2 (`--kind commit-msg`): 0 FAIL, 1 WARN each, "`split_gpg:` is not among this repository's prefixes". The checker's data is incomplete: `main` has three `split_gpg:` subjects (`c83494b`, `f915211`, `15f86a0`), and the repository guide (section 5) lists the prefix.
- Branch (`--kind shape --git <checkout> --base origin/main`): 0 FAIL, 0 WARN, tree `0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187` (`PR-5/shape-check.txt`). It counts 0 changed code lines because it doesn't count YAML or Jinja; the real size is 1 template line and 7 test lines.
- Proof README of the revision (`--kind issue`): 0 FAIL, 0 WARN.

## For the judge and the publisher

- Publish `proof-for-publish/QubesOS__qubes-ansible-collections__5-rev/` (README by Claude Opus 5.5, checks, scripts, patches; 112 KB of text; `git check-ignore` matched no file) and put its README permalink where `PR-5/body.md` says `PROOF_URL`. The README links the logs and the screenshot of the published 15 Dec folder at tracker `85ba428b`; leave that folder as it is.
- `PR-5/push.md`: re-check the PR head (`9bd6c82`) and `main` (`71aa2456`), fetch the bundle, check both trees, sign with C639016166787AC6, force-push with a lease, edit the body in place.
- Second family: the finding was mostly Gemini, and its verification and the live runs were Claude Opus 5.5, as the judge noted on 15 Dec. The code and text author here is Claude Opus 5.5; every critic of this lane was GPT 6.3 Astra.

## Files (lab host `RESUBMIT-V3-ansible-collections/`)

`NOTES.md`, `SUMMARY.md`, `STATUS`; `PR-5/`: `DECISION.md`, `PLAN.md`, `FACTS.md`, `body.md` (final), `body-r1.md` (round input), `body-writer-1.md` and `body-writer-2.md` with their `MODEL.txt`, `commit-msg-1.txt`, `commit-msg-2.txt`, `patches/`, `final.diff`, `qubes-ansible-collections-5.bundle`, `push.md`, `checks/` (scripts and outputs), `shape-check.txt`, `style-*.txt`, `examples/`, `make_item.py`, `RESUBMIT-V3-ansible-collections-PR-5.json` (copy of the queue item); `proof-for-publish/QubesOS__qubes-ansible-collections__5-rev/`.

No VM or qube was started by this lane; the policy checks ran on aws2 in a private mount namespace and left its `/etc` unchanged.
