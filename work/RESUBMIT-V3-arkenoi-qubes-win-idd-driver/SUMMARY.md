# RESUBMIT-V3-arkenoi-qubes-win-idd-driver: summary

Lane run on 16 Dec 2026, 03:31-04:50 UTC, on Claude Opus 5.5. The writer gate fell back from Fable 5.2 at start
(`family.note`), and the transcript has 536 assistant messages, all `anthropic/claude-opus-5-5`, with no refusal
fallback. PR #11 was rewritten, end-to-end tested in three arms, and queued as a `pr-revision`.

| PR | keep or rewrite | commits | diff against `main`, before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [arkenoi/qubes-win-idd-driver#11](https://github.com/arkenoi/qubes-win-idd-driver/pull/11) `[sec:low]` | rewrite: the old commit was Gemini 4 Neon's, and on current `main` it would break `quick-upgrade.sh` | 2 (`cd78dfa9` policy, `86360ad2` dom0/15), replacing `66b6a872`; tree `378c6916` (shape round 3: ship) | `23 insertions(+), 38 deletions(-)` before, `18 insertions(+), 39 deletions(-)` after | bare-metal Qubes OS 4.3.2 in three arms (`main`, branch, branch reverted): both bugs on `main` and the reverted branch, both refused on the branch, 7 must-keep-working checks pass in all arms; CI offline suites give the same 100 pass / 4 fail (no `pwsh`) on `main` and each commit | `proof-for-publish/arkenoi__qubes-win-idd-driver__11-r2/` (to publish; `body.md` has `PROOF_URL`) | `JUDGE-QUEUE/items/RESUBMIT-V3-arkenoi-qubes-win-idd-driver-PR-11.json` |

## What changed and why

- Commit 1 scopes the management qube's tag rules. mgmt/10 drops its `@anyvm` tag block; its per-tag rules for the
  kit's three tags stay. dom0/12 allows Set and Remove only on `@tag:created-by-$DEV`, and List on that tag and on
  `win-idd-testbed`. Tag names stay open, because the harness sets `win-idd-subject` (added 12 Dec) on the qube it
  creates, and the old diff's "only `+win-idd-testbed`" would have broken that.
- Commit 2 drops the title fallback of `local.WinWindowShot`. The GUI daemon sets `_QUBES_VMNAME` on every qube window,
  so the fallback could only match dom0 windows. An agent-less HVM's stubdomain window is still captured (shown).
- No tests were added: the repository forbids new suites (CLAUDE.md), and no CI job reads these files.
- Decision, owner note and must-keep-working list: `PR-11/DECISION.md`. Options and choice: `PR-11/PLAN.md`.
  Duplication counts, size reason and review triage: `NOTES.md`.

## Council record

| Item | Round | Kind | Critic (actual model) | Result |
|---|---|---|---|---|
| `...-PR-11` | 1 | plan | GPT 6.3 Astra | 5 blocking, all answered; the split into two PRs was rejected with evidence, and tag Set and Remove were narrowed |
| `...-PR-11` | 2 | patch | Gemini 4 Neon (GPT 6.3 Astra failed, empty answer) | 2 blocking, both answered: runs done, commit 2 reworded |
| `...-PR-11` | 3 | shape | GPT 6.3 Astra | ship, 0 blocking, tree `378c69163daf419565f80035d44542234a970b2f` (`TREE_HASH`) |
| `...-PR-11-body` | 1 | prose | GPT 6.3 Astra (cuts and reader) | clean; 14 cuts taken, 2 required facts restored (`RESPONSES.md`) |

Every `RESPONSES.md` is in `COUNCIL/<item>/round-<n>/` on the lab host.

## Models for each step

| Step | Model |
|---|---|
| finding | unknown (attribution.json and DEEP-ATTRIB) |
| verification | Claude Opus 5.5: lane L7-e2e-windows on 12 Dec, and this lane's runs |
| code | Claude Opus 5.5 (this lane). Replaced: Gemini 4 Neon's first patch |
| review | earlier: unknown; this lane: GPT 6.3 Astra (plan, shape, prose) and Gemini 4 Neon (patch) |
| text | PR body by Claude Fable 5.1 through `prose_writer.py`; cuts and reader check by GPT 6.3 Astra; disclosure sentence and two restorations by Claude Opus 5.5. Commit messages, FACTS.md, push.md and the proof README by Claude Opus 5.5 |
| kind judgement | GPT 6.3 Astra and Gemini 4 Neon (SEC-KIND-SWEEP), confirmed by Claude Opus 5.5 (SEC-KIND-XFAM) |
| tests | Claude Opus 5.5 (this lane) |

## Checks and warnings

- `style-check --kind commit-msg`: both commits 0 failures, 0 warnings.
- `style-check --kind shape`: 0 failures, 1 warning. `size`: 53 changed non-test lines, but 39 of the 57 changed lines
  are deletions, and no smaller change closes both bugs (`NOTES.md`).
- `style-check --kind pr-body` on `body.md`: 0 failures, 1 warning. S6 flags a semicolon in "mgmt/10 loses its four
  `@anyvm` tag rules; its per-tag rules ... stay". The writer joined what goes and what stays in one file, and a
  cut-only round doesn't reword, so it stays.
- `style-check --kind issue` on the proof README: 0 failures, 0 warnings. No proof file name matches the tracker's
  `.gitignore`.
- A simulated apply works: upstream `main` at depth 50, then `git bundle verify`, fetch, tree `378c6916` and merge
  base `8f8725a5`.

## For the judge and the orchestrator

- Issue #10's queued edit (`RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10`, held at 03:56 UTC) describes the old
  head. It says the management qube "can then set only the `win-idd-testbed` tag", and its fold quotes head
  `66b6a872`. Both stop matching once this revision is pushed, so that lane should update them and link the new proof
  page.
- Upstream `main` moved 5 commits past the branch base (to `7d5ef69a`). None touches the three files, and the branch
  merges cleanly, so it was not rebased.
- Shared screen on the test host: a dialog of another test lay over two of the images the service returned. It is
  blurred in the published copies, and the README says so. The full-screen captures are kept out of the proof folder
  for the same reason.
- Lab hygiene: the five throwaway qubes and the two dom0 tools were removed (`dnf history undo 40`, logged in
  `SWAP.log`). During another lane's package swap the run waited for `/root/e2e/LOCK`, and each run log shows stock
  `qubes-core-dom0-4.3.53` at every lock.

## Tracker notes (not for a PR)

`TRACKER-NOTES.md` has two non-security bugs. First, dom0/12's unquoted heredoc runs words from its comments when the
script is installed. Second, dom0/15's no-match message can blame the wrong cause.

## Hold fix, 16 Dec 07:17-07:30 UTC (Claude Opus 5.5)

The pre-judge held PR-11 (automatic round 1) because the item had no `title_file`. The live title was Gemini 4
Neon's. The item now has `title_file` `PR-11/title.txt`, and that file is in `planned`:
`testbed: scope the management qube's tag rules and drop window title matching [sec:low]`. The tag is unchanged.

| Item | Round | Kind | Critic (actual model) | Result |
|---|---|---|---|---|
| `...-PR-11-title` | 1 | plan | GPT 6.3 Astra | 3 blocking. Fixed: the old option C claimed "stop screenshots of dom0 windows", but `local.WinFullScreen` still returns the whole screen. Rejected with reasons: the 2 body points, because the body was already cleared by its own prose round and by the pre-judge |
| `...-PR-11-title` | 2 | prose (cut-only, reader) | GPT 6.3 Astra | clean, 1 cut taken ("stop matching windows by title" became "drop window title matching") |

- The title options and the choice are in `PR-11/PLAN.md`, section Title. The answers are in `COUNCIL/...-PR-11-title/round-{1,2}/RESPONSES.md`.
- `style-check --kind pr-body --title "<new title>"` on `body.md`: 0 failures, 1 WARN. It is the same S6 semicolon
  as above, in the body the pre-judge cleared, and it stays (`PR-11/style-title.txt`).
- The item's `models` now records the title: Claude Opus 5.5 wrote it, with one cut by GPT 6.3 Astra. The title
  council is added to `review` and `council_record`.
- `push.md`'s Title row now names the new title. That changes push.md's hash in `proof_placeholders_replaced`; the
  proof links in it are unchanged.
