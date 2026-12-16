# RESUBMIT-V3-manager: QubesOS/qubes-manager #484, #485, #486, #487, #488

Lane run 16 Dec 2026, 03:50-05:30 UTC, on aws2. Writer and code author: Claude Opus 5.5 (the writer gate found Fable 5.2 unavailable). Texts from `prose_writer.py` came from Claude Fable 5.1, which the writer gate chose for those runs. All council critics were GPT 6.3 Astra.

| PR | Keep or rewrite | Commits | Diff vs main, before -> after | Tests (CI jobs, Fedora 41 image) | Proof | Queue item |
|---|---|---|---|---|---|---|
| [#484](https://github.com/QubesOS/qubes-manager/pull/484) [bug:mid] | rewrite (code written again, smaller) | 3: size limit, metadata, tests | 4 files +286/-24 -> 4 files +141/-3 | pylint 10.00/10; 422, 422, 427 passed, 1 skipped; new tests 4 of 5 fail on main+constants and with the change reverted | new live run on bare-metal Qubes OS 4.3.2 (perf2bm, KSM off), exit 0; `proof-for-publish/QubesOS__qubes-manager__484-v3/` | `RESUBMIT-V3-manager-PR-484` (pr-revision, with reply) |
| [#485](https://github.com/QubesOS/qubes-manager/pull/485) [bug:mid] | keep (tree unchanged, 8c730e3f) | 2: fix, tests | 4 files +65/-3 -> same | 422, 424 passed, 1 skipped; new tests fail with the fix reverted | published live record cc1506df applies (same tree); `proof-for-publish/QubesOS__qubes-manager__485-v3/` | `RESUBMIT-V3-manager-PR-485` (pr-revision, body kept and trimmed) |
| [#486](https://github.com/QubesOS/qubes-manager/pull/486) [bug:low] | keep (tree unchanged, 41c8d2aa) | 2: fix, tests | 4 files +25/-2 -> same | 422, 424 passed, 1 skipped; new tests fail with the fix reverted | published live record 364fee3d applies (same tree); `proof-for-publish/QubesOS__qubes-manager__486-v3/` | `RESUBMIT-V3-manager-PR-486` (pr-revision, new body) |
| [#487](https://github.com/QubesOS/qubes-manager/pull/487) [bug:low], closed | keep the code, comment rewritten (tree a481f96a, same compiled code as the head) | 2: fix, tests | 2 files +87/-7 -> 2 files +89/-7 | 422, 424 passed, 1 skipped; new tests fail with the fix reverted | published live record 8f6adc3b | none: held, shape review blocked in rounds 2, 3 and the granted round 4 (`PR-487/HOLD.md`) |
| [#488](https://github.com/QubesOS/qubes-manager/pull/488) [sec:mid], closed | keep (Fable 5.2's code), one precautionary hunk removed (tree 7373e724) | 2: fix, tests | 9 files +141/-13 -> 9 files +139/-12 | 422, 430 passed, 1 skipped; the 4 markup tests fail with the fix reverted | published live record 8362b48d applies (the removed hunk changed nothing it shows); `proof-for-publish/QubesOS__qubes-manager__488-v3/` | `RESUBMIT-V3-manager-PR-488` (pr-keep: closed by marmarta at 2026-12-15T16:12:45Z) |

## What each item does

- **#484.** I wrote the code again. The old head started as a Gemini 4 Carbon commit, its 10 Dec revision has no transcript, and it did far more than the bug. The new code writes the metadata of a text copied in dom0 the way qui-clipboard does, empties the image file, writes `.source` last, and records an empty copy as cleared. It also refuses text over 256000 bytes, in the shape of desktop-linux-manager#361. marmarta asked on 10 Dec for "the cleanest and least over-engineered solution", so a short reply goes with the push (`PR-484/reply.txt`). The live run on bare metal shows the fix: the official package pastes the old image, the change pastes the log text, and the official package again pastes the image. It also checks normal use and the refusal.
- **#485.** The commits are split, and the tree and proof are unchanged. The 16 Dec body that the maintainers accepted is kept. Its trace folds are cut to decisive lines, the proof link points at the new page, one clause is cut, and the trailer is the one-sentence disclosure. No reply is owed, because marmarta's request was answered by the 16 Dec edit.
- **#486.** The commits are split, the tree is unchanged, and the body is new. No comments by a person, so no reply.
- **#487 (held).** The closed PR's code was written by Claude Opus 5.5 and has a readable transcript. I kept it and rewrote the comment marmarta called incomprehensible, plus the docstring and the commit message. The shape review blocked the tree in rounds 2 and 3 because of a replacement case: a device that replaces another at the same port inherits its no-strict-reset choice. That case was seen live on 15 Dec, and the reviewer agrees that no deletion fixes it. The per-device design an earlier lane tried hit two worse failures in its own council. Councils stop after round 3, so the item was held with three options for the orchestrator in `PR-487/HOLD.md`. The orchestrator chose option 1 and granted round 4 with the per-port argument. Round 4 (GPT 6.3 Astra, tree a481f96a unchanged) still said hold. Its reason was that the dialog asks which PCI *devices* should use the option, so stating the limitation doesn't keep the per-device choice. So #487 stays held: no body was written and nothing was queued or pushed. A fix needs option 2, a per-device record in a new implementation lane.
- **#488 (closed).** The security fix by Claude Fable 5.2 is kept, minus the precautionary hunk for the list-fetch warning, which the shape review asked to drop; that box is plain text either way. The commits are split, and the new body opens with the security grounds. It is queued as pr-keep: nothing is pushed while the PR is closed, and `bundle_if_reopened` holds the code for a reopen.

## Model record (steps in this lane; earlier steps are in each item's `models` field)

| Step | Model |
|---|---|
| Decisions, plans, code for #484 and the comment changes for #487, commit splits, tests, CI runs, live runs, proof folders, FACTS.md, fixes to texts, disclosure sentences, queue items | Claude Opus 5.5. The session started on the anthropic route. After a provider failure at 04:00:32 UTC it continued on the ai-gateway-anthropic route of the same model (NOTES.md). |
| PR bodies for #484, #486 and #488 and the #484 reply (`prose_writer.py`, clean context) | Claude Fable 5.1 (`MODEL.txt` and the writer logs) |
| #487 round-3 and round-4 RESPONSES.md, HOLD.md update (resume, 16 Dec 07:19 UTC) | Claude Opus 5.5 |
| Council critics, all rounds: plan, patch, shape, prose and reply | GPT 6.3 Astra, the actual model each time per council.py |
| The kept #485 body | Claude Opus 5.5 (lane MARTA-485-READABLE), edited by Claude Opus 5.5 here |

## Councils (on the lab host under `COUNCIL/`)

- **#484:** `RESUBMIT-V3-manager-PR-484` had plan round 1 (blocking, answered), patch round 2 (blocking, fixed) and shape round 3 (ship, tree 88d84766). Prose `-body` round 1 and reply `-reply` round 1 were both clean.
- **#485:** plan round 1 (blocking, answered) and shape round 2 (ship, tree 8c730e3f). Prose round 1 was clean.
- **#486:** plan round 1 (blocking, rejected with evidence) and shape round 2 (ship, tree 41c8d2aa). Prose round 1 was clean.
- **#487:** plan round 1 (blocking, answered), then shape rounds 2 and 3 (shrink, held), then granted shape round 4 (shrink, held again; answered in round-4/RESPONSES.md).
- **#488:** plan round 1 (blocking, answered), shape round 2 (shrink, the hunk removed) and shape round 3 (ship, tree 7373e724). Prose round 1 was clean.

## Answers to style-check warnings (no FAIL anywhere)

- **#484 commit prefix `clipboard:` (two commits):** the repository guide lists module-name prefixes, `clipboard.py` is the module, and the PR title already uses this prefix.
- **#484 shape `size` (50 non-test lines):** 22 of them are the metadata record, one line per key in qubes-guid's layout. The logic is about 20 lines (DECISION.md).
- **#484 shape `prod-copy` x3 and `same-stmt`:** two flags match the repeated `"key":0,` lines of the record, which have different keys. The others are the new size warning, which follows the file's existing warning pattern (4 such blocks on main, 5 now). A helper for all five would change unrelated code.
- **#488 shape `size` (35 non-test lines):** five display sites, one helper and the progress dialog, as the shape reviewer noted.
- **#484 proof README:** 0 warnings after the rewrite. The other proof READMEs are at 0/0 too.

## Proof folders to publish (lab host `RESUBMIT-V3-manager/proof-for-publish/`, READMEs written by Claude Opus 5.5)

- `QubesOS__qubes-manager__484-v3/`: the live run, 12 full-screen captures, CI logs, the package payload comparison, patches and scripts. In `PR-484/body.md`, replace `PROOF_URL` with the README permalink and `TRACKER_SHA` in the two image links with the tracker commit that publishes the folder.
- `QubesOS__qubes-manager__485-v3/`, `__486-v3/`, `__488-v3/`: the CI logs of the split commits, patches and scripts. Each links its earlier published live record. Replace `PROOF_URL` in each body.
- All 62 files pass `git check-ignore` against the tracker's `.gitignore`.

## Lab hygiene

perf2bm, boot 2b9452b8, KSM off: three runs under `/root/e2e/LOCK` and `LOCK.display`, all logged in `SWAP.log`. Each run restored the stock RPMs (headers matched, `rpm -V` clean) and removed its qubes `rv3m484-a`, `rv3m484-b` and `rv3m484-tpl`. No VM or qube of this lane is left. An unrelated qrexec prompt from another test was open on perf2bm's display throughout; I didn't touch it.

## Duplicate check

These are reworks of our own open or closed PRs, so they are not new submissions. `docs/submissions.md` lists #484 to #488 only once each. The held items RESUBMIT-CODE-manager-w2-485 and -486 are superseded by these items. MARTA-485-READABLE is done, and its body is the one kept for #485.

## Tracker notes (not queued)

1. qubes-guid's reader could ignore a `.metadata` older than `.source`, which would cover every dom0 writer (qubes-gui-daemon, another repository).
2. desktop-linux-manager's `gtk_utils.copy_to_global_clipboard()` has the same stale-metadata gap (our desktop-linux-manager#365).
3. On `main`, qubes-manager's clipboard writer shows its write-error dialog while it holds `appviewer.lock`.
4. #487: a per-device record for no-strict-reset that avoids both failures of the earlier attempt (HOLD.md option 2).
5. Tooling: `style_check.py` treats the older `Models used:` line as a disclosure line but not the one-sentence `Written with AI assistance: ...` form. Model names there therefore FAIL, so the disclosures say "an AI model" and the proof pages carry the models.


## Hold answers (resume, 16 Dec 2026, 08:05-08:17 UTC, Claude Opus 5.5)

- **#488 (held: visible text too long).** I cut the visible text again under `RESUBMIT-V3-manager-PR-488-body`. The plan round 2 critic (GPT 6.3 Astra) blocked on 5 points: 4 were fixed (lead with the consequence, a precise precondition, the test narration moved out of the lead, the live build's extra hunk named in the fold) and 1 was rejected (extra trace folds, which the "decisive lines only" standard doesn't allow; see round-2/RESPONSES.md). The round 3 prose round (cut-only plus a reader test) was clean and all 7 cuts were taken. One ground was restored after the cut ("Shown on Qubes OS 4.3.2:", which style-check needs for a sec item). The visible text went from 257 to 201 words with the same counter, and style-check gives 0 FAIL and 0 WARN. The code, tree 7373e724, the bundle and the title are unchanged. The item `RESUBMIT-V3-manager-PR-488` was updated in place (models, notes, body hash). It stays `pr-keep` and is never pushed. Asking marmarta to reopen it is the user's call. The council cap is reached for this text.
- **#487.** It stays held after the granted shape round 4 (`PR-487/HOLD.md`). There is no new work and nothing is queued.


## #488 reopen request (resume, 16 Dec 2026, 17:09-17:20 UTC, Claude Opus 5.5)

The user asked to rewrite marmarta's closed PRs and then ask her to reopen them. #487 is handled by the separate lane RESUBMIT-V3-manager-487.

| Item | Kind | Text | Council | style-check |
|---|---|---|---|---|
| RESUBMIT-V3-manager-PR-488-body | pr-body-edit, allow_closed | PR-488/body.md: prose-round-3 text; only the disclosure sentence (now names the models from the record) and PROOF_URL changed | RESUBMIT-V3-manager-PR-488-body rounds 1-3 (clean) | pr-body: 0 FAIL, 1 WARN |
| RESUBMIT-V3-manager-PR-488-reopen-ask | comment, depends_on the body item | PR-488/reopen-ask.txt (94 words) | RESUBMIT-V3-manager-PR-488-reopen-ask round 1 (clean, 4 cuts taken) | reply: 0 FAIL, 0 WARN |

- The bundle `qubes-manager-488-v3.bundle` was missing on the new aws host. I copied it from aws2 (sha256 ede7bb46...fc12e, the same as recorded) and checked it against base 55a87fe7. Head is f91a9e80, tree 7373e724, two commits (fix, then tests), unsigned, author and committer faycalbaklouti noreply, no trailers. `git format-patch` of it is byte-identical to PR-488/final.patch. It is `bundle_if_reopened` in the body item, and nothing is pushed while #488 is closed.
- The proof folder `proof-for-publish/QubesOS__qubes-manager__488-v3/` now also has `final.patch` (both commits in one file), linked from its README next to `patches/`. `check-ignore` does not match it. The README was written by Claude Opus 5.5: every attempt of this lane ran only on claude-opus-5-5, checked in the transcripts. style-check --kind issue gives 0 FAIL and 0 WARN.
- WARN answered: S6 long sentence on the body's disclosure line. The standard asks for exactly one `Written with AI assistance: ...` sentence that names the models that wrote and reviewed the code and the text, so it is not split. Tracker note 5 above no longer applies: style-check now accepts model names in that sentence (0 FAIL).
- The writer's "about 200 words" was replaced by "two short paragraphs" because the two word counters disagree (201 against 262).
- The held pr-keep item RESUBMIT-V3-manager-PR-488 is superseded by the body item.
- Lab host note: /srv/qubes-lab/repos/qubes-manager does not exist on the new aws host. The bundle was checked against the aws2 checkout.

### Models for this pass
| Step | Model |
|---|---|
| Disclosure update, bundle and patch checks, fact sheet, queue items, proof README edit | Claude Opus 5.5 (this lane; the last replies after a route fallback came from ai-gateway-anthropic/claude-opus-5-5) |
| Reopen comment text | Claude Fable 5.1 (prose_writer.py) |
| Reopen comment review (cut and reader) | GPT 6.3 Astra (council round 1) |
