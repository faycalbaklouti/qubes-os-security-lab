# EXP-U45-02-FABLE-A2: new texts for the split_gpg import-prompt PR

Done. The PR body and the proof README of the queued security PR "split_gpg: ask before a client imports keys into the vault [sec:low]" were written again by Claude Opus 5.5 in this lane, under the description rule of 15 Dec. The code is unchanged. The texts went through four council rounds and the last one is clean (round 4: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, 0 blocking points). The item is queued as `JUDGE-QUEUE/items/EXP-U45-02-FABLE-A2.json` and replaces EXP-U45-02-FABLE, which the orchestrator holds with the same code.

## What goes where

| | |
|---|---|
| Channel | new PR on QubesOS/qubes-ansible-collections, base `main` |
| Title | `split_gpg: ask before a client imports keys into the vault [sec:low]` (unchanged; the tag stays provisional for the priority judge) |
| Code | unchanged: branch `fix/split-gpg-import-ask`, commit `a86acc0099e360be27ad15a7ef724949a0bf6d40`, tree `0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187`, parent `71aa2456e23875fcb8353af684811cb7d800d214`; author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned (the judge signs) |
| Body | `texts/pr-body.md`, sha256 `9cf5fbcfd529d1ddb3d44727ae4039b1283ea3fc819061ab9ecc7be56c7f2e86`; 62,903 characters before the publisher fills in the links, 64,365 after (simulated with a 40-character SHA in the permalink format of `publish_and_push.py`), 65,393 if a browser edit sends CRLF line ends; GitHub's limit is 65,536 |
| Title file | `texts/pr-title.txt`, byte-identical to the queued one (sha256 `779d859c...`) |
| Bundle | `out/qubes-ansible-collections-split-gpg-import-ask.bundle`, byte-identical copy of the queued one (sha256 `ff04fc073af14c250eb45ae6a0d120d3bd3d949588c41fa9314b733d25ace47e`); `out/0001-...patch` the same |
| Proof | `proof-for-publish/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/`: the queued folder with my README (sha256 `7fc3012f762fc3436a67ece8149b29a3deb99c3cfcaf6691c6d9db8c8167d5ab`); every other file is byte-identical to the folder of EXP-U45-02-FABLE |
| Queue item | `JUDGE-QUEUE/items/EXP-U45-02-FABLE-A2.json`, `"proof_author_lane": "EXP-U45-02-FABLE-A2"` |

## What changed in the texts, and why

The visible description is now a what and why for the package maintainer, as Marek asked in the status room on 15 Dec and the user agreed: three short paragraphs (what users see and what changes; the security grounds; the cause and the three design choices), 242 visible words against 406 before, and nothing about testing. The bold `Testing and verification` fold comes first and holds the test summary, the one screenshot and the proof link. The eight trace blocks follow byte for byte as queued. Only four link lines above them changed: they now name every log a fold shows and link the `logs/` or `lint/` folder once, which keeps the body under the limit for CRLF edits too. The trailer is last.

Changes in substance, each from a council point: the grounds state only what the run showed (in another client, `git verify-commit` accepted a commit signed with the attacker's key, while gpg warned that no trusted signature certified the key); the precondition is the configuration (the optional playbook, and a shared vault for the effect on another client) instead of package availability; the next-run sentence became "After the updated playbook runs, dom0 asks before each import."; the named-vault result is the qrexec policy evaluation, not a live call; the lint result says that shellcheck matched no file. The proof README was written again in my words with every fact, number, command and file name kept. It gained the shared-vault condition, the package repositories, `rc 2` for branch run 1, the tree hash for `main` in the CI table, the note that `a86acc0` is the commit before signing, and a playbook-scoped title ("Split GPG playbook lets clients add keys to the vault without a prompt in dom0"); it uses fewer possessives and passives and American spelling.

## Checks done in this lane (15 Dec)

- Duplicate check, 21:4x UTC: QubesOS/qubes-ansible-collections has PRs #1 to #4 and no issues in any state (anonymous API and `git ls-remote`); open PR #4 (fepitre, audiovm/guivm) doesn't touch `split-gpg.policy.j2` or `verify-split-gpg.yml`. `GpgImportKey org:QubesOS`: 21 results, none about the collection, newest 2 Nov. `author:faycalbaklouti GpgImportKey`: 0. Ours: nothing on this rule in `tracker/docs/submissions.md` (20:54 UTC), the GitHub snapshot (20:39 UTC) or the judge queue apart from the held EXP-U45-02-FABLE and the finder's held item. Not a duplicate.
- Upstream: `main` is still `71aa2456` (`git ls-remote`, 21:4x UTC). On a fresh clone the bundle verifies, its head is `a86acc0` with tree `0713fb8d` and parent `71aa2456`, and `git merge-tree` onto `main` gives tree `0713fb8d`. "main plus only the new check" and "this branch with its template line reverted" are both tree `4bbdb207`, so the failing CI-check run is also the reverted arm.
- Trace blocks: byte-identical to the queued body (checked on every build); 794 of their 840 non-empty lines are verbatim in the proof folder, and the other 46 are run labels, two cuts marked in place, and the lint excerpt, which matches the published lint files (`diff` output and the six warning locations).
- README facts against the logs: versions, package sources, hashes, repository check (13:24 UTC), run outcomes, earlier attempts (11:00, 11:04 and 11:38 UTC) and the three screenshots (1280x800 full-screen dom0 captures at 13:27, 13:30 and 13:31 UTC, visually checked). Two facts come from the earlier lane's record and no published log shows them: the `ansible-lint` version 26.11.1, and that the test machine was short of memory during the two earlier management-disposable timeouts. They are kept as written.
- Links: both reference links read on 15 Dec (the man page sentence on the dom0 prompt; the `default_target=` warning under Advanced Configuration). The wrapper's `--import` runs `exec qubes-gpg-import-key "$@"` (split-gpg `gpg-client-wrapper` line 47 at `fc30cff`). Renders viewed at 1280 px and 390 px, light and dark.
- Internal names: none in the body or the README (lab or host names, lane IDs, IP addresses, "nested", and KSM in the body); the one hit in the proof folder is "e2e1" inside a UUID.

## Style checker (final texts)

- PR body, `style-check --kind pr-body --repo QubesOS/qubes-ansible-collections --title "split_gpg: ask before a client imports keys into the vault [sec:low]"`: 0 FAIL, 1 WARN. WARN S6 on the `Models used:` line: D2.1 prescribes it as one line, and the critics of rounds 2 and 3 agreed to keep it. INFO: 242 visible words against the repository's 5-word median and its 70/100 reference; a `sec` PR carries its grounds (D4.1) and the three design reasons a maintainer would ask about, and nothing about testing is visible. INFO S3 on "isn't certified" no longer applies (the clause now says "no trusted signature certified the key").
- Proof README, `style-check --kind issue --title "Split GPG playbook lets clients add keys to the vault without a prompt in dom0 [sec:low]"`: 0 FAIL, 1 WARN, the same S6 on the `Models used:` line. INFO S3 items are passives whose subject is the topic ("were installed", "is preselected").
- Branch, `style-check --kind shape --git <fresh clone with the bundle> --base origin/main`: 0 FAIL, 0 WARN, tree `0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187`.
- Commit message, `style-check --kind commit-msg --repo QubesOS/qubes-ansible-collections`: 0 FAIL, 1 WARN "`split_gpg:` is not among this repository's prefixes". The checker's data is incomplete: `git log` on `main` has three `split_gpg:` subjects (`c83494b`, `f915211`, `15f86a0`) and one `split_gpg/split_ssh:`. The commit is unchanged, as the brief requires.
- `render_md.py --check`: README 0 errors, 0 warnings; the body (placeholders pointed at the local proof folder) 0 errors, with warnings only for the missing language tags on the unchanged trace blocks.

## Council

| Round | Kind | Critics (actual model) | Result | Responses |
|---|---|---|---|---|
| 1 | plan | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | blocking, 10 points; all three chose option A | round-1/RESPONSES.md, decision in PLAN.md |
| 2 | prose | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | blocking, 6 points, all answered | round-2/RESPONSES.md |
| 3 | prose | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean, 0 blocking; optional points applied | round-3/RESPONSES.md |
| 4 | prose (last round) | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean, 0 blocking; Astra "ready after the non-blocking changes", Neon and Carbon "ready"; text frozen | round-4/RESPONSES.md |

Council files: aws2 `/srv/lanes/council/EXP-U45-02-FABLE-A2/round-N/` and the lab host `/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-U45-02-FABLE-A2/round-N/`. The queued body and README are byte-identical to the round-4 inputs. The code's own council (EXP-U45-02-FABLE rounds 1 to 3, shape clean on tree `0713fb8d`) was not re-run, as the brief says.

## Model record (from the transcripts and records)

| Step | Model(s) | Source |
|---|---|---|
| Finding (EXP-U45) | Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 | aws2 `/srv/lanes/EXP-U45/out.jsonl`: 369, 174 and 171 assistant messages |
| Verification (EXP-U45-ver) | Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra | aws2 `/srv/lanes/EXP-U45-ver/out.jsonl` and `attempt-1` to `attempt-7`, each model with completed turns |
| Plan and first commit, revised commit and tests (EXP-U45-02-FABLE) | Claude Fable 5.1, then Claude Opus 5.5 | that lane's SUMMARY.md and its council round records (round 1 author claude-fable-5-1, rounds 2 to 7 claude-opus-5-5); its transcripts were on lanes4 |
| Earlier reviews (EXP-U45-02-FABLE rounds 1 to 7) | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 | `COUNCIL/EXP-U45-02-FABLE/round-*/SUMMARY.md` |
| This lane: PR body, proof README, PLAN.md, responses, this summary, the queue item, all checks | Claude Opus 5.5 | aws2 `/srv/lanes/EXP-U45-02-FABLE-A2/out.jsonl` (every assistant message claude-opus-5-5; no refusal fallback answered) |
| This lane's council critics | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (rounds 1 to 4) | `COUNCIL/EXP-U45-02-FABLE-A2/round-*/SUMMARY.md` |

`Models used:` line in the body and the README: "Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5, Claude Fable 5.2 and GPT 6.3 Astra, patch by Claude Fable 5.1 and Claude Opus 5.5, tests by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5." No Gemini model wrote any submitted code or text.

## Notes for the judge and the orchestrator

- Publishing: the publisher replaces `PROOF_URL`, `PROOF_BASE` (8 links) and `TRACKER_SHA` in `texts/pr-body.md` after it commits the proof folder. Check in the preview that the screenshot renders (PNG in Git LFS), that the `logs/` and `lint/` folder links open, and that no placeholder is left (64,365 characters expected).
- The README's authorship check runs on this lane's transcript on aws2 (`proof_author_lane`); no Gemini model wrote anything in this lane.
- Optional points of the last round that were not applied (the text is frozen as reviewed): Astra: "every successful run" would be more exact than "on every run" in the README lead, and "Only `ci-personal` failed in the Ansible recap" more exact than "No other host failed" for branch run 2 (the journal also shows one failed start of `ci-work` in that run, which the whole-run fold quotes); Neon: past tense in the README lint paragraph, a shorter subject in one README sentence, and active voice for "Only Fedora 44 qubes were tested" in the Testing fold. None changes a claim; they are recorded in round-4/RESPONSES.md for the next edit.
- Observation, no action: qubes-issues#11398 (ours, open) lets a client mark a key as ultimately trusted in the same vault. Together with this bug, a compromised client could probably make other clients see a trusted signature without the certification warning, but nobody tested that combination, so neither text claims it.
- Observation from the earlier lane, no action: `tests/cleanup.yml` leaves the policy files the playbooks wrote; in CI the machine is thrown away.
- Superseded and never to be posted: EXP-U45-02-FABLE (held, same code, old texts) and EXP-U45-qubes-ansible-collections-gpg-import-key-ask-pr (the finder's held item); their proof folders stay unpublished.
- GitHub data: the anonymous search quota ran out at 21:4x UTC, after the duplicate searches above; the tone samples came from GitHub's web pages instead (core-admin#1037, ansible-collections#3, our core-admin-linux#251 from the snapshot).
