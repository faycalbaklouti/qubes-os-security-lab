# EXP-U45-02-FABLE: split_gpg playbook asks before a client imports keys

Done. The PR (title, body, one-commit bundle) is queued for a judge as `JUDGE-QUEUE/items/EXP-U45-02-FABLE.json`. The last council round (7, arbiter) is clean, the posted files are byte-identical to that round's inputs (body sha256 `9c3fe65e...`), the shape round (3) is clean for tree `0713fb8d`, and lab `u4502` is removed. Patch and texts were written by Claude Fable 5.1 (plan, first commit) and Claude Opus 5.5 (revision, tests, texts), because Fable 5.2 was unavailable at the writer gate.

## What goes where

| | |
|---|---|
| Channel | new PR on QubesOS/qubes-ansible-collections, base `main` |
| Title | `split_gpg: ask before a client imports keys into the vault [sec:low]` (tag provisional for the priority judge) |
| Branch | `fix/split-gpg-import-ask`, one commit `a86acc0099e360be27ad15a7ef724949a0bf6d40`, tree `0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187`, on `main` `71aa2456e23875fcb8353af684811cb7d800d214`; unsigned (the judge signs), author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers |
| Files | `texts/pr-body.md` (body with folds, sha256 `9c3fe65e68c397da31862e2c700866ec45a739624633c6aa3ac6c4ea7e2d64ca`), `texts/pr-title.txt` (the title is also in the queue item), `out/qubes-ansible-collections-split-gpg-import-ask.bundle` (sha256 `ff04fc07...`), `out/0001-...patch` |
| Proof | `proof-for-publish/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/` (README by Claude Opus 5.5); the body uses `PROOF_URL` (README permalink), `PROOF_BASE/...` for plain links to log files (the publisher fills in the folder's blob path) and `https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/<folder>/02-prompt-target-list.png` for the screenshot (the publisher fills in the tracker commit) |
| Queue item | `JUDGE-QUEUE/items/EXP-U45-02-FABLE.json` |
| Diff | `playbooks/templates/split-gpg.policy.j2` 1+/1-, `tests/verify-split-gpg.yml` 7+ |

Security grounds: the attacker controls one split-GPG client qube that the playbook configured (split GPG is meant to protect the vault from a compromised client); with the collection's `allow` rule it adds its own key to the vault's keyring with no dom0 prompt; the vault is a separate qube that the other clients use to check signatures, so another client then gets `GOODSIG` (trust undefined, "not certified" warning) for attacker-signed data and `git verify-commit` exits 0. Precondition: the collection's split GPG playbook with two or more clients on one vault; opt-in, and `qubes-ansible-setup` is in no R4.3 repository (checked 15 Dec 13:24 UTC), so only users who install the collection from source. Shown live on Qubes OS 4.3.2 (stock, patched, reverted, no-collection arms below). Qubes OS itself ships no rule for `qubes.GpgImportKey`, so without the collection the call is denied.

## Duplicate check (15 Dec 13:1x UTC)

QubesOS/qubes-ansible-collections has PRs #1 to #4 and no issues (anonymous API, all states); none touches the import rule; open PR #4 (fepitre, audiovm/guivm) touches neither `split-gpg.policy.j2` nor `verify-split-gpg.yml`. `org:QubesOS GpgImportKey` (21 results): nothing about the collection. Ours: `tracker/docs/submissions.md` (12:52 UTC) has only qubes-issues#11398 and #11366 on split-gpg, both different mechanisms; RESUBMIT-20261214/ACTIONS.md has nothing on this; the only queue item is the finder's held one this item supersedes. Upstream `main` is still `71aa245` (commit feed, 15 Dec).

## Proof results (private nested lab, Qubes OS 4.3.2, KSM on at L0, dom0 boot_id 4ee5ac55)

| Arm (dom0 policy) | Import from `personal` | dom0 qrexec log | `work`: verify, `git verify-commit` |
|---|---|---|---|
| no collection rule (Qubes OS default) | refused, rc 126 | `denied: no matching rule found` | not run |
| package from `main` 71aa245 | imported, no prompt | `allowed to vault-gpg` | `NO_PUBKEY` rc 2 / rc 1 before, `GOODSIG` (TRUST_UNDEFINED) rc 0 / rc 0 after |
| package from the branch a86acc0, prompt cancelled with Escape | refused, rc 126 | `denied: denied by the user` | `NO_PUBKEY` before and after |
| same, vault picked and OK clicked (wrapper import) | imported | `allowed to vault-gpg` | `GOODSIG` rc 0 / rc 0 |
| same, normal use from `work` | list, sign, verify rc 0 | `qubes.Gpg+: work -> @default: allowed to vault-gpg`, no prompt | |
| package from `main` again | imported, no prompt | `allowed to vault-gpg` | `NO_PUBKEY` before, `GOODSIG` after |

CI (`tests/verify-split-gpg.yml` via the split GPG steps of `tests/test.yml`): fails at the new assertion on `main` plus the new check (tree 4bbdb207, the same tree as the branch with its template line reverted), passes on the branch. The whole `tests/test.yml` failed on unmodified `main` (1 run) and on the branch (3 runs), always in the split SSH part with client qubes missing qrexec's 120 s start timeout on this nested lab; in branch run 2 both split GPG policy checks passed. Lint (`yamllint`, `ansible-lint` 26.11.1, CI's shellcheck pipeline): same output on both trees apart from the header line. Screenshots: `01` prompt as it opens (cancelled import), `02` Target list with only `vault-gpg` (accepted import; the one in the PR), `03` vault chosen, OK enabled; all full-screen QMP captures, visually checked.

## Council record

| Round | Kind | Critics (actual model) | Result | Responses |
|---|---|---|---|---|
| 1 | plan | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, answered (option A) | round-1/RESPONSES.md |
| 2 | patch | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (Fable 5.2 slot) | blocking, answered (commit message, test line) | round-2/RESPONSES.md |
| 3 | shape, tree 0713fb8d | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon: ship (Fable slot ran as Opus 5.5 and returned nothing: not done) | clean | round-3/RESPONSES.md, TREE.txt |
| 4 | prose | GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon timed out) | blocking, 7 points, all answered | round-4/RESPONSES.md |
| 5 | prose | GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon timed out) | blocking, 2 points, all answered (whole-file runs on `main` and branch, raw image URL) | round-5/RESPONSES.md |
| 6 | prose | GPT 6.3 Astra (Gemini 4 Neon returned nothing, Gemini 4 Carbon timed out) | incomplete, 1 point (branch run 1 trace, README wording), answered | round-6/RESPONSES.md |
| 7 | arbiter (prose, `--question`) | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon: all `ready` | clean, 0 blocking; optional points answered, text frozen | round-7/RESPONSES.md |

Council files: aws2 `/srv/lanes/council/EXP-U45-02-FABLE/round-N/` and the lab host `/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-U45-02-FABLE/round-N/`. The code was written by the Anthropic family (Fable 5.1, Opus 5.5); its shape review (round 3) came from OpenAI and Google models.

## Style checker

- PR body (`--kind pr-body --repo QubesOS/qubes-ansible-collections --title ...`): 0 FAIL. WARN S6 on the `Models used:` line: the line has the prescribed one-line form (D2.1), so it stays one sentence. INFO S3 on "isn't certified": certification status is the point of that clause. INFO words: 406 visible words against the repository's 5-word median; a `sec` PR carries its four grounds and the verification sentence (D2.3, D4.1), and nothing else is visible.
- Commit message (`--kind commit-msg`): 0 FAIL. WARN prefix "`split_gpg:` is not among this repository's prefixes": the repository guide (section 5) counts three `split_gpg:` commits, so it is the repository's own prefix for this playbook.
- Branch (`--kind shape --git <checkout> --base origin/main`): 0 FAIL, 0 WARN, tree `0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187`, 0 changed non-test code lines by its count (the change is one word in a Jinja template).
- Proof README (`--kind issue --title "Split GPG clients add keys to the vault without a prompt in dom0 [sec:low]"`): 0 FAIL. WARN S6 on the `Models used:` line, as above.

## Model record (from the transcripts)

| Step | Model(s) | Source |
|---|---|---|
| Finding (EXP-U45) | Gemini 4 Neon (123 assistant messages), Gemini 4 Carbon (58), Claude Opus 5.5 (57) | aws2 `/srv/lanes/EXP-U45/out.jsonl` |
| Verification (EXP-U45-ver) | verdicts, lab checks and summary by Claude Opus 5.5 (126 tool turns); Claude Fable 5.2 (57 tool turns) and GPT 6.3 Astra (14) did reads that ended in errors or refusals (93 and 58 errored turns) | aws2 `/srv/lanes/EXP-U45-ver/out.jsonl` and attempts, its SUMMARY.md |
| Plan (round 1) and first commit `6eb4e5c` | Claude Fable 5.1 (attempt 2; Fable 5.2 unavailable at the writer gate) | `attempt-2/out.jsonl` |
| Revised commit `a86acc0` (subject, body, test line), responses to rounds 1-3 | Claude Opus 5.5 (attempt 3; Fable 5.2 and 5.1 unavailable) | `attempt-3/out.jsonl` |
| Attempt 1 | Claude Fable 5.2: 20 turns in a row ended in an error, no output | `attempt-1/end.reason` |
| Live tests (all arms, CI runs, lint, screenshots) | Claude Opus 5.5 (attempt 3 and this session) | `attempt-3/out.jsonl`, `out.jsonl` |
| PR title and body, proof README, this summary | Claude Opus 5.5 (this session; writer gate at 13:09 UTC: Fable unavailable) | `out.jsonl` |
| Council critics | rounds 1-2: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5; round 3: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; rounds 4-5: GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon timed out); round 6: GPT 6.3 Astra only (incomplete); round 7 (arbiter): GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | `council/EXP-U45-02-FABLE/round-*/SUMMARY.md` |

`Models used:` line in the body: Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5, Claude Fable 5.2 and GPT 6.3 Astra, patch by Claude Fable 5.1 and Claude Opus 5.5, tests by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

## Superseded

- `JUDGE-QUEUE/items/EXP-U45-qubes-ansible-collections-gpg-import-key-ask-pr.json` (finder's item, Gemini-written patch and text, held in `held/` since 14 Dec): superseded by `EXP-U45-02-FABLE`; never post it.
- `EXP-U45/proof-for-publish/QubesOS__qubes-ansible-collections__split-gpg-import-key-ask/`: superseded by this lane's proof folder; don't publish it.

## Notes and follow-ups (tracker only)

- `tests/cleanup.yml` removes the test qubes and the cloned template but leaves the policy files the playbooks wrote (`30-split-gpg-ci-vault-gpg.policy` stayed after each CI run). In CI the test machine is thrown away, so there is no user impact; not worth a PR.
- The prompt's screenshot in the body is `02-prompt-target-list.png`, linked as `https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/02-prompt-target-list.png`; `01` and `03` stay in the proof folder.
- The whole `tests/test.yml` can't pass on this nested lab for either tree: test qubes cloned from the template keep qrexec's 120 s start timeout, as in upstream CI, and miss it here. The PR says so in two sentences; upstream CI on its own machine will show the real result.
- Body size: 60,901 characters, about 62,100 after the publisher fills in the links (GitHub's limit is 65,536). The lint fold carries the commands, exit codes and warning lines, with links to the complete outputs.
- Lab `u4502` (aws3, booted by this lane at 09:49 UTC): stopped cleanly (`qvm-shutdown --all`, `poweroff`) and its folder `/srv/e2e/u4502` removed at 16:56:54 UTC on 15 Dec; no `qubes-u4502` process left. The `u45w` lab on aws4 belongs to EXP-U45-01-FABLE and was not touched.
