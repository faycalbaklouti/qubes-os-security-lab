# Push plan: QubesOS/qubes-core-admin#999, fork branch `fix/firewall-expire-reload`

> **STATUS GATE FOR JUDGE (14 Dec 16:15 UTC):**
> - **Code/patch (`b9dea620`, tree `66e8a93b`): READY.** Written by Claude Fable 5.2, verified by full unit/lint/backport reruns on `b9dea620` and bare-metal live run (identical production blobs), and passed `COUNCIL/REV-999-SHAPE` round 3 (`RESULT: clean`, 3/3 `ship`, 0 blocking points, byte-identical patch `5fd893c0...`).
> - **Public texts (`pr-body.md`, `reply.md`, `traces.md`, `proof/README.md`): NOT READY TO POST YET.** `COUNCIL/REV-999-TEXT` round 1 (`plan`) finished `RESULT: blocking` (10 blocking points: 5 GPT, 5 Gemini, 0 Opus). Immediately after round 1 finished, a provider failure moved this lane onto `ai-gateway/gemini/gemini-4-neon`, which per standing user rules must not write submitted prose or user-facing docs. A **Claude Fable 5.2 (or Claude Opus 5.5) writer lane** must complete `REV-999-TEXT` (see `TEXT-HANDOFF.md`) before the judge pushes, edits the body, or posts the reply.

One revision that replaces the PR's single commit. The PR head is `cbb0d31331fbda6254abc3334a99444c07b8b0e8`
(base `d6f47cb4`). The new commit sits on current upstream main and is unsigned; author and committer are
`faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. It has no `Co-authored-by` trailer (the old
commit had one).

Not before `2026-12-15T11:43:00Z`: one day after the maintainer's remark (Marek, status room, 14 Dec 11:42 UTC).
His last review on the PR itself is older (11 Dec 19:37 UTC).

| | commit | tree |
|---|---|---|
| parent: upstream `main` | `54618967645f712a6cab3f412b29584d8a2a75d1` | `c9dbf7f3efadc83537246938ee3a10dfd3362946` |
| `firewall: schedule rule expiry on load and clone` | `b9dea620aa5313c03e1ee24a959e08c4feabbf35` | `66e8a93b8dc23cb6823d4fa5112b6f765243a8ed` |

Push only this tree. It is the tree the shape review passed and the one the unit tests and lint ran on. The live
test ran the backport of the commit's earlier revision to `v4.3.53` (`434fe072e932662154d4045b588f4cebc5211dba`).
The backport of this commit (`e48622683f81e0fec49b26fc9d0b382fb9570b6b`) differs from it only in
`qubes/tests/vm/mix/net.py` and the commit message; `backport-equivalence.txt` in the proof folder has the diff and
the blob hashes (`qubes/firewall.py` `66aaaaf3...` and `qubes/vm/mix/net.py` `1997b9da...` are identical).

## Files in this directory

| file | what | sha256 |
|---|---|---|
| `qubes-core-admin-999-rev.bundle` | ref `refs/heads/fix/firewall-expire-reload`, needs `54618967` | `292e1352dbeb4d68573302392a8b985769318c962441f68554413970bf10f3ad` |
| `0001-firewall-schedule-rule-expiry-on-load-and-clone.patch` | the same commit as a patch | `5fd893c07c6667e48900d2c842d4e83248dc742f789aae3d38c28db5d2a3f16e` |
| `pr-body.md` | draft PR body (Fable 5.2, pre-REV-999-TEXT rewrite; needs Fable/Opus pass before posting) | |
| `reply.md` | draft reply (Fable 5.2, pre-REV-999-TEXT rewrite; needs Fable/Opus pass before posting) | |

`git am` of the patch onto `54618967` gives the same tree as the bundle (checked).

## Council records

1. **Code shape council:** `/srv/qubes-lab/runs/completion-20261212/COUNCIL/REV-999-SHAPE/` (copy of
   `/srv/lanes/council/REV-999-SHAPE/` on `aws2`). Author: `anthropic/claude-fable-5-2`.

| round | kind | commit | patch sha256 | tree | critics | result |
|---|---|---|---|---|---|---|
| 1 | shape | `8369478a` | `2fd3b1c4...` | `26583ee5...` | GPT 6.3 Astra: shrink, Gemini 4 Neon: ship, Claude Opus 5.5: shrink | blocking (2 points, same test) |
| 2 | shape | `8ec7b5cc` | `f2ec5285...` | `66e8a93b...` | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5: ship | clean (0 blocking) |
| 3 | shape | `b9dea620` | `5fd893c0...` | `66e8a93b...` | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5: ship | clean (0 blocking) |

Each round folder has `SUMMARY.md`, the three answers, `RESPONSES.md` (written by Claude Fable 5.2; every point
answered) and `TREE`. The patch file in `round-3/inputs/` is byte for byte the patch in this directory
(`5fd893c07c6667e48900d2c842d4e83248dc742f789aae3d38c28db5d2a3f16e`). No separate plan round was run before the code
was written (the code preceded the council rule; the options weighed are recorded in `PLAN.md` and `NOTES.md`).

2. **Text council (incomplete — blocks posting):** `/srv/qubes-lab/runs/completion-20261212/COUNCIL/REV-999-TEXT/`.
   Round 1 (`plan`) finished `RESULT: blocking` (10 blocking points: 5 GPT, 5 Gemini, 0 Opus). See
   `COUNCIL/REV-999-TEXT/round-1/HANDOFF.md` (copy of `TEXT-HANDOFF.md`) for the next Fable 5.2 / Opus 5.5 writer
   lane to finish `RESPONSES.md`, revise `pr-body.md` and `reply.md` (plus minor proof/trace updates), and run prose
   and reply council rounds to `RESULT: clean`.

## Steps (after a Fable 5.2 / Opus 5.5 writer lane completes `REV-999-TEXT` clean)

1. Read the PR again (head, body, edit history `userContentEdits`, every review and comment). If the head is no
   longer `cbb0d313`, or a maintainer wrote something new, stop and follow their latest word. At 16:03 UTC on 14 Dec
   the head was `cbb0d313` and the newest comment was 11 Dec 19:43 UTC (`logs/final-recheck.txt`).
2. In a clone of the fork with upstream fetched:
   `git fetch <bundle> fix/firewall-expire-reload:rev999-judge`, then check that `git rev-parse rev999-judge` is
   `b9dea620...`, `git rev-parse rev999-judge~1` is `54618967...` and `git rev-parse rev999-judge^{tree}` is
   `66e8a93b...`.
3. If upstream `main` moved since `54618967`, run
   `git log 54618967..origin/main -- qubes/firewall.py qubes/vm/mix/net.py qubes/tests/firewall.py qubes/tests/vm/mix/net.py`.
   Empty: rebase onto the new main and check that `git range-diff 54618967..rev999-judge origin/main..HEAD` shows the
   commit unchanged. A rebase changes the tree, so it needs a new shape round. Not empty: hold the item and say so;
   the lane rebases and tests again.
4. Sign the commit without changing its tree: `git checkout rev999-judge && git commit --amend --no-edit -n -S`
   (key `C639016166787AC6`), then check `git rev-parse HEAD^{tree}` equals `66e8a93b8dc23cb6823d4fa5112b6f765243a8ed`
   and `git log -1 --format='%an <%ae> | %cn <%ce>'`.
5. Run the gate on the signed checkout and paste its output into the judge note:
   `style_check.py --kind shape --git <checkout> --base origin/main --repo QubesOS/qubes-core-admin --body pr-body.md --pr QubesOS/qubes-core-admin#999`
   (and `--kind pr-body`, `--kind reply`, `--kind commit-msg`). The lane's run is in `logs/style-check.txt` (0 FAIL;
   one sentence per WARN is in `NOTES.md`, section "Checked against the repository's guide").
6. `git push --force-with-lease=fix/firewall-expire-reload:cbb0d31331fbda6254abc3334a99444c07b8b0e8 <fork remote> HEAD:fix/firewall-expire-reload`
7. Rename the PR to the commit subject plus the tag:
   `firewall: schedule rule expiry on load and clone [sec:mid]`. The old title names a resync step the commit no
   longer has.
8. Publish `proof-for-publish/QubesOS__qubes-core-admin__999/`. It replaces the proof of the old head in the
   tracker folder of the same name. Replace `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/README.md` (and any per-fold log placeholders) in the final
   council-cleaned `pr-body.md` with the published commit permalink(s), and replace the PR body in one in-place edit.
9. Post the final council-cleaned `reply.md` (either in review thread `discussion_r4892618763` or top-level, as
   decided by the Fable/Opus writer in `REV-999-TEXT`).

## Model records for the disclosure lines

| step | model | record |
|---|---|---|
| finding | not recorded | `RESUBMIT-ATTRIB/attribution.json`, item #999 (third-pass finding H05A-02 of 1 Dec: ledger 08 logged the hunter lane ID but not the model; 29 Nov-1 Dec omo files are in a workstation backup, not on `aws`/`aws2`) |
| verification | Claude Fable 5.2 | this lane: live 4.3.2 run, unit tests and lint on `b9dea620`; 100% `anthropic/claude-fable-5-2` across attempt-2 (175 messages) and attempt-3 up through `REV-999-SHAPE` round 3 |
| verification | Claude Opus 5.5 | earlier proof of the old head, lane `L4-e2e-net` (`RESUBMIT-ATTRIB/attribution.json`) |
| patch | Claude Fable 5.2 (after a draft by Claude Opus 5.5) | attempt-2 (Fable 5.2) wrote all edits in a fresh worktree from `origin/main` after reading attempt-1's uncommitted Opus 5.5 draft (`logs/earlier-draft-not-used.diff`; 60 of 111 added lines — 19/32 prod, 41/79 test — match lines in that draft verbatim); attempt-3 (Fable 5.2) deleted `test_190_domain_load_firewall`, renamed `test_191`, and amended the commit message |
| review | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | council `REV-999-SHAPE` rounds 1-3 (clean), plus `REV-999-TEXT` round 1+ |
| text | pending Fable 5.2 / Opus 5.5 prose pass | current `pr-body.md` and `reply.md` drafts were written by Fable 5.2 before fallback; final posted texts must come from a Fable 5.2 / Opus 5.5 writer completing `REV-999-TEXT`. Gemini 4 Neon wrote only internal handoff/queue/summary notes after fallback, zero submitted code/prose or user-facing docs. |

Our #1036 needs no change: its commit applies as it is on this revision and on main, and its test passes in both
places (`logs/stack-1036.txt`).
