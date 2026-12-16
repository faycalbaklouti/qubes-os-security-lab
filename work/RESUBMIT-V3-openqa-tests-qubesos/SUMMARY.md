# RESUBMIT-V3-openqa-tests-qubesos: summary

One PR, QubesOS/openqa-tests-qubesos#70 (`api: refuse unexpected symlinks in a repo artifact [sec:low]`). The code and the commit stay as they are. The description is new: `prose_writer.py` wrote it from the fact sheet, and two cut-only prose rounds checked it. Queue kind `pr-keep`.

| PR | keep or rewrite | commits | diff before and after (`git diff --shortstat` against `main` 75ca7bdb) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#70](https://github.com/QubesOS/openqa-tests-qubesos/pull/70) | keep (`PR-70/DECISION.md`) | 1, unchanged: `077adcd` (signed), tree `e407fbde` | before: 1 file changed, 47 insertions(+), 26 deletions(-); after: the same (same commit, same tree) | the repository has no tests or CI; `py_compile` passes and pyflakes gives the same single warning on base and head; the end-to-end proof of 14 Dec on this tree holds (main, fix, fix reverted, three real archives, function check of 59 archives) | [tracker 4c136ed6](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4c136ed641f0215b16a3496d547ee3b059851530/proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/README.md), unchanged | `JUDGE-QUEUE/items/RESUBMIT-V3-openqa-tests-qubesos-PR-70.json` |

## Security grounds (for the judge)

The attacker is the author of a pull request on a repository that the openQA trigger API accepts, with no write access to it. They probably control the repo archive that the API unpacks: in the three projects checked, GitLab builds a merge of the pull request with the CI configuration of that merge. The boundary is the build directory that the web server publishes, against the other files of the openQA server. The precondition is an `openQArun` comment from an allow-listed user. Shown on a test openQA instance (openSUSE's openQA container image, not openqa.qubes-os.org): a symlinked `repo` moved server files into the published build, where the web server served them, and symlinks to `/etc` and to openQA's configuration files were published. The tag stays `[sec:low]`, as the independent review and the judge set it on 14 Dec.

## Decision

Keep. The code is Claude Fable 5.2's (lane EXP-U46-FABLE-PR, 14 Dec, checked in its transcript). One helper owns the unpacking that `main` does in two copies: each counted expression has 2 places on base and 1 on head. No smaller change fixes both effects, and the repository has no tests to split into their own commit. Details: `PR-70/DECISION.md`.

## Council record

| round | kind | reviewed | result | critic | answers |
|---|---|---|---|---|---|
| shape 1 | shape | tree `e407fbde` (commit `077adcd`) | clean, `ship`, 0 blocking | GPT 6.3 Astra | `COUNCIL/RESUBMIT-V3-openqa-tests-qubesos-PR-70-shape/round-1/RESPONSES.md`, `TREE.txt` |
| plan 1 | plan | `PR-70/PLAN.md` | 3 blocking points, all about the text, accepted | GPT 6.3 Astra | `COUNCIL/RESUBMIT-V3-openqa-tests-qubesos-PR-70-plan/round-1/RESPONSES.md` |
| plan 2 | plan | `PR-70/PLAN.md` revised | 1 blocking point (two more trace folds), accepted | GPT 6.3 Astra | `COUNCIL/RESUBMIT-V3-openqa-tests-qubesos-PR-70-plan/round-2/RESPONSES.md` |
| prose 1 | prose (cut-only, reader test) | `PR-70/body-round1.md` | clean, 16 cuts, lead restated; 15 taken, 1 rejected (W12) | GPT 6.3 Astra | `COUNCIL/RESUBMIT-V3-openqa-tests-qubesos-PR-70-body/round-1/RESPONSES.md` |
| prose 2 | prose (cut-only, reader test) | `PR-70/body-round2.md` | clean, 7 cuts, lead restated; 6 taken, 1 rejected (fold length) | GPT 6.3 Astra | `COUNCIL/RESUBMIT-V3-openqa-tests-qubesos-PR-70-body/round-2/RESPONSES.md` |

The plan's decision is at the end of `PR-70/PLAN.md`. There was no third plan round: both rounds' points were accepted and applied, and the skill decides after the plan round. The body after the prose rounds (`PR-70/body.pre-holdfix-1.md`, sha256 `35da31398e414da1839cf3a770908c875cca46b0620f6a0a62a717e73abb6e5a`) is round 2's cut text with one rejected cut, as its RESPONSES.md records. Hold fix 1 below replaced its `PROOF_URL` placeholder: `PR-70/body.md`, sha256 `18b4203a823dd2c6b10c515202e5014b51c4d46bdbb7d2b77b1a77761cf1f3d1`. The rounds of the first post (lane EXP-U46-FABLE-PR, 14 Dec, 12 rounds including the shape round 4 on the same tree) are in `COUNCIL/EXP-U46-FABLE-PR/`.

The writer ran five times in a clean context, each run after a fix to the fact sheet. I never edited a writer's text. NOTES.md says why runs 1 to 4 were not used: two errors that came from my fact sheet, a style-check FAIL on the security grounds, and claims beyond the evidence.

## Model record

From the transcripts on aws2 (`/srv/lanes/<lane>/out.jsonl`, counted by the model field of each assistant message with text or a tool call) and the council records. RESUBMIT-ATTRIB/attribution.json has no entry for this PR: the PR was opened on 14 Dec at 22:02 UTC, after RESUBMIT-ATTRIB (14:51 UTC) and DEEP-ATTRIB (15:40 UTC) ran. So every earlier step below comes from the lane transcripts, and none is `unknown`.

| step | model | source |
|---|---|---|
| finding | Gemini 4 Neon (24 messages), Gemini 4 Carbon (3), Claude Opus 5.5 (18) | lane EXP-U46, 14 Dec |
| verification of the finding | Gemini 4 Neon (59 messages); Claude Fable 5.2 answered the first 6 and then declined | lane EXP-U46-ver, 14 Dec |
| independent review and kind judgement `[sec:low]` | Claude Opus 5.5 (47 messages) | lane EXP-U46-PR-REVIEW, 14 Dec |
| code (the commit, reused unchanged) | Claude Fable 5.2: the four edits of `api/gitlab_api.py` and the commit are `anthropic/claude-fable-5-2` messages | lane EXP-U46-FABLE-PR, 14 Dec |
| proof of the shipped tree (function check, three passes on the openQA instance, compile and pyflakes) | Claude Fable 5.2 | lane EXP-U46-FABLE-PR, 14 Dec |
| council of the first post (12 rounds, shape round 4 on tree `e407fbde`) | critics GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon, Claude Fable 5.2 | `COUNCIL/EXP-U46-FABLE-PR/` |
| judge of the first post | Claude Opus 5.5 | `JUDGE-QUEUE/verdicts/EXP-U46-FABLE-PR.json` |
| this lane: decision, owner note, plan, fact sheet, council answers, push notes, queue item, disclosure sentence, compile and pyflakes re-run | Claude Opus 5.5 (all assistant messages `anthropic/claude-opus-5-5`, no fallback turn) | `/srv/lanes/RESUBMIT-V3-openqa-tests-qubesos/out.jsonl` |
| this lane: PR description | Claude Opus 5.5 through `prose_writer.py` in a clean context (5 runs, all `claude-opus-5-5`; run 5 taken) | `PR-70/writer.out`, `PR-70/writer.try*.out` |
| this lane, hold fix 1: `PROOF_URL` replaced with the proof README permalink, item updated | Claude Opus 5.5 (this session: `PI_MODEL=claude-opus-5-5`) | `PR-70/PLAN.md`, "Hold fix 1" |
| this lane: shape round on tree `e407fbde`, plan rounds 1 and 2, prose rounds 1 and 2 | GPT 6.3 Astra | `COUNCIL/RESUBMIT-V3-openqa-tests-qubesos-PR-70-*/` |

The code author (Claude Fable 5.2) and this lane's shape critic (GPT 6.3 Astra) are of different families. So are the text author (Claude Opus 5.5) and the plan and prose critics (GPT 6.3 Astra).

## Mechanical checks and the answer to every WARN

- `style-check --kind pr-body` on `PR-70/body.md`: 0 failures, 0 warnings; 251 visible words against the repository's reference of 90 typical and 160 long (information only). The security grounds come first, and the facts the long reference would cut are required: the inference, the precondition, the behaviour change.
- `render_md.py --check` on `PR-70/body.md`: 0 errors, 0 warnings.
- `style-check --kind commit-msg` on the commit: 0 failures, 1 WARN (`'api:' is not among this repository's prefixes`). The prefix stays: marmarek uses `api:` for this file in 10 commits on `main`, among them 500709b, which changed the same lines, and the repository's guide lists it.
- `style-check --kind shape --git <checkout> --base origin/main`: 0 failures, 1 WARN (73 changed non-test lines, C3.1). 26 of them are the two removed copies that the helper replaces, and no smaller change fixes both effects (DECISION.md).
- Proof folder: unchanged, already published at tracker commit 4c136ed6, so it needs no new `--kind issue` check or `check-ignore` run.

## For the judge

- Nothing to push. The branch, commit and signature stay; only the body changes (`PR-70/push.md`). The title stays.
- No reply: nobody asked for a change.
- No duplicate: this is the rework of our own open PR, and no other RESUBMIT lane or queue item names this repository.
- Every number and claim in the body appears in the proof README it links, or verbatim in the published logs. The title, the tag and the proof link are unchanged.
- Follow-up that stays with the orchestrator, not in this PR: the API takes the PR head when it handles a queued `openQArun`, not the head the requester reviewed (`run_test_pr()` on `main`; noted by lane EXP-U46-FABLE-PR and its independent review).

## Hold fix 1 (16 Dec, pre-judge verdict of 04:57 UTC)

- `PROOF_URL`: fixed. The testing fold now ends with the permalink of `proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/README.md` at tracker 4c136ed6, and the page answers HTTP 200. That line is the only change, against `PR-70/body.pre-holdfix-1.md`. style-check: 0 failures, 0 warnings. render_md.py: 0 errors. No new plan or prose round was run, because no sentence was written or cut (`PR-70/PLAN.md`, "Hold fix 1").
- Proof page model list: left for the orchestrator, as the item's notes say. The lane can't write the tracker, and `models_step.py` writes the 'Models used for each step' table from the item's `models` field. It skipped this item because `verdicts/RESUBMIT-V3-openqa-tests-qubesos-PR-70.json` exists. Run `models_step.py RESUBMIT-V3-openqa-tests-qubesos-PR-70` (or supersede the verdict) before the next pre-judge. The `models` field has one key per step and records this fix in `text`. Whether the 14 Dec one-line `Models used:` line comes off the proof README is also the orchestrator's decision. Other pages the tool has listed keep it.
- The item file is updated in place (`body_sha256_at_queue` `18b4203a823dd2c6b10c515202e5014b51c4d46bdbb7d2b77b1a77761cf1f3d1`). It is newer than the verdict.

## Hold fix 2 (16 Dec, pre-judge automatic round 2)

- The body is now prose round 2's cut text, byte for byte. That includes cut 4, which splits the before-run sentence of the testing fold, as the pre-judge and `ORCHESTRATOR-DECISIONS.md` (09:42Z) ask. The fold has six sentences plus the link, which that decision accepts. The decision also settles plan round 2, which ended blocking with its one point applied.
- The only difference from `COUNCIL/RESUBMIT-V3-openqa-tests-qubesos-PR-70-body/round-2/cut-body-round2.md` is the single `PROOF_URL`. It is now the permalink of `proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/README.md` at tracker 135db2a4, the commit that added the per-step model table, as the item's `proof` field already said. The lane wrote and cut nothing by hand, so it ran no new plan or prose round. The previous body is kept as `PR-70/body.pre-holdfix-2.md`.
- New body sha256 `0d361e1e5d10b412cf555faa63555c11e6a199e190860634e907023f19674239`. style-check pr-body (title unchanged): 0 failures, 0 warnings (`PR-70/style-body.holdfix-2.txt`). render_md.py --check: 0 errors, 0 warnings (`PR-70/render-check-body.holdfix-2.txt`).
- Code, commit 077adcd, tree e407fbde, branch and title are unchanged, and the kind stays `pr-keep`. The item file was updated in place at 10:03:54Z, with `models.text` recording this fix (Claude Opus 5.5, this lane).

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #70 | keep (body only) | 1, unchanged (077adcd) | 1 file, +47 -26 / same | compile and pyflakes, base and head; earlier e2e on the test openQA instance still holds (same tree) | tracker 135db2a4, proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/README.md | JUDGE-QUEUE/items/RESUBMIT-V3-openqa-tests-qubesos-PR-70.json (pr-keep) |
