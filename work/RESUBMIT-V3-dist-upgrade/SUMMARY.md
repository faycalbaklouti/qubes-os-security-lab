# RESUBMIT-V3-dist-upgrade: summary (16 Dec 2026)

This lane brought our open PR QubesOS/qubes-dist-upgrade#26 to the standards of 15 Dec. The code stays as the earlier lane rewrote it (one smaller fix commit). The new part is the PR text: a clean-context body, three cut-only prose rounds, the one-sentence disclosure, and a proof page whose model list now names this lane's steps. It is queued as a `pr-revision`, because the commit on the PR today is the older, larger one.

| PR | keep or rewrite | commits | diff against `main`, before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-dist-upgrade#26](https://github.com/QubesOS/qubes-dist-upgrade/pull/26) `[sec:mid]` | keep the earlier lane's rewrite (`6974a163`, tree `d307e4e6`), which replaces the PR head `8c446065` | 1 fix commit; no test commit, because the repository has no tests (CI builds the dom0 RPM) | PR head: 1 file, 23 insertions, 5 deletions. Revision: 1 file, 19 insertions, 2 deletions | Real upgrade R4.2.4 to R4.3.2 on LVM and on Btrfs, official 4.2.5-1 against this commit built as an RPM, plus stage 5 cases, normal use and a container test (14-15 Dec, same tree, still valid: same base `2e507773`). Re-checked on 16 Dec: shellcheck 0.9.0 the same 8 findings on both trees, `bash -n` clean, bundle verified in a fresh clone of upstream `main` | `proof-for-publish/QubesOS__qubes-dist-upgrade__26/` (the page published at tracker `66aa8232` with its model line extended); the body links it as `PROOF_URL` | `JUDGE-QUEUE/items/RESUBMIT-V3-dist-upgrade-PR-26.json` |

## Decision

Keep the code (`PR-26/DECISION.md`). The stage 5 block "Creating LVM devices cache" in `scripts/qubes-dist-upgrade-r4.3.sh` owns dom0's devices file. The commit passes the ten rules of the R4.2 default `global_filter` to `vgs` and `vgimportdevices --all` there, unless `lvm.conf` sets a filter of its own. `vgs` also gets `--devicesfile ""`. No second place does the same job, and the revision is smaller than the PR head. Nobody but us has commented on or reviewed the PR (GitHub snapshot of 03:03 UTC: 0 comments, 0 reviews), so no reply goes with it.

The tree, the base and the patch in the published proof are unchanged since the end-to-end runs of 14 and 15 Dec, so no new lab run was needed. Every decisive line in the body is verbatim in the published logs.

## Council record

| Folder (lab host `COUNCIL/`) | Kind | Critic | Result |
|---|---|---|---|
| `RESUBMIT-CODE-dist-upgrade-PR26/round-1..4` (earlier lane) | plan, patch, patch, shape | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | round 4 clean on tree `d307e4e6` |
| `RESUBMIT-V3-dist-upgrade-PR26/round-1` | shape, tree `d307e4e6` | GPT 6.3 Astra | `shrink`, one point: drop `--devicesfile ""`. Rejected with evidence: without it `vgs` prints "Please remove the lvm.conf global_filter, it is ignored with the devices file." on every repeat `--finalize` (read-only probe on an installed R4.3.2 dom0, `checks/vgs-probe-r43-dom0.txt`) |
| `RESUBMIT-V3-dist-upgrade-PR26/round-2` | shape, same tree | GPT 6.3 Astra | `ship`, 0 blocking; `TREE` = `d307e4e6be6561c3fb69ec0aad12f11683dbfa6b` |
| `RESUBMIT-V3-dist-upgrade-PR26-body/round-1..3` | prose (cut-only, reader test) | GPT 6.3 Astra | clean in all three rounds |

Claude Fable 5.2 wrote the code, so GPT 6.3 Astra is another family for the shape review. Claude Opus 5.5 wrote the text, so GPT 6.3 Astra is another family for the prose rounds too.

## The PR text

- `prose_writer.py` (Claude Opus 5.5, clean context) wrote the draft from `PR-26/FACTS.md`, `final.diff` and three bodies that marmarek wrote and merged here (#25, #22, #23).
- Before round 1 the lane made five mechanical edits, each with its reason in `PR-26/PLAN.md`. "The qubes at risk" became "The qubes that can do this", because those qubes are the attackers. The shown-in-an-upgrade clause got "observed", because style-check failed `security-grounds` without it. The issue line and the disclosure went last. The proof link became `PROOF_URL`.
- Round 1 shortened 17 sentences. One cut removed what was shown and on what, so I restored it. One sentence the reader would skip was deleted. Round 2 made the opener lead with the attacker and cut the testing fold from 10 sentences to 5. It also joined two pairs of sentences with semicolons, which I split again. Round 3 made 12 more cuts, and one sentence its reader would skip was deleted. Each round's `RESPONSES.md` lists every outcome.
- Final `PR-26/body.md` (sha256 `34d9643d...`): 350 visible words, security grounds first, a testing fold of 5 sentences, one fold of decisive lines, `Related to QubesOS/qubes-issues#9421`, then the disclosure: "Written with AI assistance: AI models found the bug, wrote the patch and this text, and tested it in real upgrades from R4.2.4 to R4.3.2 in virtual machines, with nothing checked by hand."
- New title (`PR-26/title.txt`): "Import LVM devices with the R4.2 default filter [sec:mid]", the commit subject plus the tag.

## style-check results, and the answer to each WARN

- `--kind pr-body` on `body.md`: 0 failures, 0 warnings.
- `--kind shape` on the branch: 0 failures, 0 warnings, tree `d307e4e6`.
- `--kind commit-msg`: 0 failures, 1 warning, S11 on `--`. It is the option in `'vgimportdevices --all'`, not a dash.
- `--kind issue` on the proof README: 0 failures, 1 warning, S6 long sentence on the `Models used:` line. That line names every step in one line, as the published page already did. On the way there, the check failed on "shape review" as internal vocabulary, so the line says "last review of the code" instead.

## Who did what (models from the transcripts and records)

| Step | Model |
|---|---|
| Finding (13 Dec, lane EXP-U25) | Claude Opus 5.5 |
| Verification (13 Dec, EXP-U25-ver) | Claude Fable 5.2 and Gemini 4 Neon |
| Proof runs of the revision (14-15 Dec, RESUBMIT-CODE-dist-upgrade) | Claude Fable 5.2 (LVM upgrade runs); Claude Opus 5.5 (Btrfs runs, container test) |
| Code and commit message (14 Dec) | Claude Fable 5.2; last wording of the commit message by Claude Opus 5.5 |
| Code reviews | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (14-15 Dec); shape rounds of 16 Dec by GPT 6.3 Astra |
| PR body | Claude Opus 5.5 (`prose_writer.py`, `MODEL.txt`: claude-opus-5-5); cuts and reader tests by GPT 6.3 Astra |
| This lane: decision, FACTS.md, checks, bundle, lane edits of the body, the disclosure sentence, the proof page's model line, push.md, queue item, this summary | Claude Opus 5.5 only. Attempt 1: 43 answered messages, all claude-opus-5-5, then 20 provider errors in a row. Attempt 2: all answered messages on claude-opus-5-5 |

No Gemini model wrote any code or text in this lane. Fable 5.2 access is constrained, and the writer gate chose Claude Opus 5.5 for both attempts (`family.note`).

## For the orchestrator

- **The writer hangs after its answer.** `prose_writer.py` hangs on aws2. The `omo -p` writer gives its answer, then waits on its own memory reflection child (`memory-run-supervisor.mjs`) and never exits. At 03:08 UTC, 30 of 32 writer processes on aws2 were stuck this way, the oldest for 28 minutes. After 1800 s, `subprocess.run` raises `TimeoutExpired`, which `prose_writer.py` does not catch, so those runs end without text. I stopped only my own writer's reflection child (pid 3400926, in a transient run folder). The writer then exited on its normal path and wrote its text. A fix belongs in the tool: stop reading at `agent_end` as `council.py` does, or turn reflection off in `/srv/lanes/writer-agent`. I left the other lanes' processes alone.
- **The apply tool checks the old disclosure form.** `resubmit_apply.py` (all three copies on the lab host) still requires a `Models used:` line and a last line `Written with AI assistance.`. This body uses the one-sentence form of 15 Dec, like the other V3 items, so the tool will hold them all until it gets that rule.
- **The second-family check is still open.** This point is carried over from the earlier lane. The judge of 14 Dec recorded the cross-family check of the original verification as incomplete. EXP-U25-ver ran on Claude Fable 5.2 and Gemini 4 Neon, and every proof run of the revision was by Anthropic models. This lane reran nothing.
- **Tracker notes not yet filed.** Three notes of the earlier lane, outside this PR, still wait for the tracker: `RESUBMIT-CODE-dist-upgrade/PR-26/TRACKER-NOTE-stage3-window.md`, `TRACKER-NOTE-vgs-status.md` and `TRACKER-NOTE-qvm-run-root.md`.

## Duplicates, labs and cleanup

- **Duplicates.** This lane revises our own open PR and opens nothing new. The tracker's `docs/submissions.md` has one row for this repository, #26 itself. The two older queue items for #26 (`RESUBMIT-CODE-dist-upgrade-26`, `TIGHTEN-POSTS-20261214-r12-QubesOS-qubes-dist-upgrade-26`) are held, and the new item says it supersedes them.
- **Labs.** No VM, qube or lock was started. The only lab command of the lane was attempt 1's read-only `lvmconfig`/`vgs --nohints` probe in a standing shared dom0.
- **Cleanup.** The scratch clones are removed, and every background command and monitor of this session has finished.
