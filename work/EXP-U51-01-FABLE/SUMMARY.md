# EXP-U51-01-FABLE: summary

The submission for finding EXP-U51-01 goes out as two posts, in this order. The council chose the order in round 7, and all three critics agreed. The ticket is posted: the judge opened it as QubesOS/qubes-issues#11416 on 15 Dec at 12:49:46 UTC (https://github.com/QubesOS/qubes-issues/issues/11416). The PR on QubesOS/qubes-mgmt-salt-dom0-virtual-machines, with `Fixes QubesOS/qubes-issues#11416`, is queued now as `JUDGE-QUEUE/items/EXP-U51-01-FABLE-pr.json`. Nothing was posted, pushed or mailed from this lane. The model record at the end says which model did each step.

## What goes where

1. Posted: `EXP-U51-01-FABLE-issue`, opened by `post_apply.py` as QubesOS/qubes-issues#11416 (`JUDGE-QUEUE/done/EXP-U51-01-FABLE-issue.md`). In the GitHub snapshot of 13:08 UTC it is open, with the labels `P: default` and `needs diagnosis`, and has no comment and no linked item.
   - Template: "Bug report (Markdown template)". `post_apply.py` `qubes_issues_template()` gives this template for a `[sec:low]` title; it gives the Minor one only to `[bug:low]`.
   - Title: `sys-gui keeps global write access after its permissions are lowered to ro [sec:low]`.
   - Body: `planned/issue-body.md`, sha256 `67b29796de7f824e722555f666c604cf68a10b5cc4cceea702f433462e54b402`. It has no placeholder. It links the published test record at tracker commit `001b2a06`.
   - It has no `PR:` line and gets no later edit, because the PR's `Fixes` line links the two.
   - No @ben-grande mention (D3.10): 8 of the last 12 commits to `qvm/template-gui.jinja` are marmarek's, none are ben-grande's, and the topic is not disposables.
2. Queued now: `JUDGE-QUEUE/items/EXP-U51-01-FABLE-pr.json` (sha256 `f9a2566e1c6c674fcc71d73f0e9280aaaad3a3ab98a45aa42d725aff46ba3408`, copy in the lane dir), a new PR against `main`, not a draft.
   - Title: `Remove stale global permissions of interface qubes [sec:low]`. Branch `gui-global-permissions`, base `main` at `e0836d5424d9`.
   - Head commit `1b75990bbdc767e9c7b9eed73998c64f8f1c2bd5` with tree `af8ca7f581a7fdd41994033969cd7b267706592d`, the tree that the shape round cleared (`git diff 465165c9 1b75990b` is empty). The commit was re-made with `git commit-tree` from `patch/commit-msg-final.txt`, whose last line is now `Fixes QubesOS/qubes-issues#11416`. Author and committer are `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, the author date is kept, and the commit is unsigned and has no trailer.
   - Bundle: `bundle/gui-global-permissions.bundle`, sha256 `6ff339371611423d122d9ea1bac64dd4c9a9c992f12157703bfd605d9dd6c233`, head `1b75990b`, prerequisite `e0836d5424d9`. In a fresh depth-50 clone of upstream `main` it verifies and holds that one commit. The old bundle (head `465165c9`) is kept as `bundle/gui-global-permissions-465165c9.bundle.prev`.
   - The PR text is `planned/pr-body.md`, sha256 `720563d22424d566f008be1f4fc04194fd583bf24fdc3976a3a5adf96e9ebf28`. It differs from the text cleared in round 6 only by placeholder substitution: the five proof links and the issue number (`checks/pr-body-vs-round-6.diff`, 12 changed lines).
   - The commit cherry-picks cleanly onto `release4.3` `823040c3` (checked again on 15 Dec). The result has tree `f5e23870e69e615744960e2ce0aeb413bd288cba`, the tree of the tested `release4.3` build.
3. No qubes-doc change. The GUI domain page says the permissions "can be adjusted to `ro`" in pillar data and gives the setup and revert commands. With the fix, a change made after the setup, and a revert followed by a new setup, both follow pillar (checks 4 and 9). So the documented steps are right once the fix ships. QubesOS/qubes-doc#1779 (fepitre, adds `developer/system/gui-domain.rst`) is a different file and stays untouched. What the revert itself leaves behind is in a tracker note (below).

## Security grounds

The attacker controls `sys-gui`, an interface qube. After the user lowered that qube's global permissions from `rwx` to `ro` in pillar and applied the state again, the attacker can still create qubes and set global properties in dom0 through the Admin API, using the 22 services that the default policy routes to `include/admin-global-rwx`. The boundary is the interface qube to dom0. The precondition is the opt-in GUI domain formula, with `admin-global-permissions` lowered or removed after the first setup. With `ro` set before the first setup, the same call is refused (control run, exit code 126). On Qubes OS 4.3.2 with the signed stock package 4.3.19-1, after the change to `ro` and a state run with exit code 0, `admin.vm.Create.AppVM` and `admin.property.Set` called from `sys-gui` succeeded. `sys-gui-gpu` and `sys-gui-vnc` call the same macro and render the same states; they were not set up, and the ticket names only `sys-gui`.

## Proof

Five packages were installed one after another on one private Qubes OS 4.3.2 system, and the same 15-check script ran for each. The test RPMs were built with the source steps of qubes-builderv2 and `rpmbuild` in a Fedora 41 container. Published at tracker commit `001b2a06` (`proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/`); its README, fetched anonymously on 15 Dec, is byte-identical to the lane's copy.

| Package | `sys-gui` lines left in `admin-global-rwx` after `rwx` to `ro` | create a qube from `sys-gui` | set a global property | checks failed |
|---|---|---|---|---|
| stock 4.3.19-1 (signed package from the Qubes repository) | 3 | exit 0, qube created | exit 0 | 11 of 15 |
| main `e0836d5424d9` (4.4.0) | 3 | exit 0, qube created | exit 0 | 11 of 15 |
| the fix, tree `af8ca7f581a7` | 0 | exit 126, `Request refused` | exit 126 | 0 of 15 |
| the fix reverted `0df0adc035a3` (same tree as main) | 3 | exit 0, qube created | exit 0 | 11 of 15 |
| the fix on release4.3 `12331ef0feb8` (4.3.19) | 0 | exit 126, `Request refused` | exit 126 | 0 of 15 |

The test builds came from commit `3a2e74eb83aa`. After that, only the commit message changed, which gave `465165c9589d` on the same tree. The PR commit `1b75990b` again changes only the message.

Each of these keeps working with the fix, and each has a passing check:

- a new `rwx` setup
- a dry run that writes nothing, and an unchanged second run that changes nothing
- the key removed
- other entries, owner, mode, directory content and the policy linter
- `rwx` set again, another value, and the pillar top disabled
- the revert followed by a new `ro` setup, and `ro` back to `rwx`
- the three callers rendering the same states
- a qube named `sys.gui` next to `sys-gui`

Of 492 policy decisions, only the 66 for the 22 global write services change with `ro`; 48 more for global read services change when the key is removed.

The ticket's steps were run as written on the stock package, and the qube was created (`ticket-steps.log`; the ticket's fold equals it line for line). The control run, with `ro` before the first setup, was refused (`ro-first.log`). The stock log's step 4 shows that after `rwx`, then `ro`, then removing the key, both include files keep three `sys-gui` lines. The ticket's sentence about `admin-global-ro` rests on that step.

Not covered, as the README says: `sys-gui-gpu` and `sys-gui-vnc` were rendered, not set up; the in-qube part of the formula and a login to the `sys-gui` session; sound; a 4.4 system (the main package was installed on 4.3.2). Package freshness: dom0 followed `current` and had no pending update on 14 Dec. `security-testing` offered only kernel 6.18.66-2, which this test doesn't involve. KSM was on at the host of the test system; nothing here depends on timing or memory accounting.

## Duplicates and related threads

- Our side (repeated on 15 Dec at 10:30 and 11:07 UTC, `plan-checks/dup-search-20261215*.json`, and again at about 13:30 UTC before the PR item): `docs/submissions.md`, the JUDGE-QUEUE items, claimed, done and held dirs, and the GitHub snapshot (the last one taken at 13:08 UTC). Nothing covers stale admin-global entries except our own #11416, which the PR fixes. Our fork has no branch `gui-global-permissions`.
- Upstream: `repo:QubesOS/qubes-issues "admin-global-rwx"` gives 6 results, none about entries that stay after a lower permission. The 14 Dec searches in `logs/dup-search-upstream*.json` found the same. The target repository's open PRs don't touch lines 55 to 84 of the macro.
- QubesOS/qubes-issues#8154 ("Issue installing GUI domain") is a user's install problem with a management template and later GPU passthrough. It is unrelated.
- QubesOS/qubes-issues#11323 (ours, closed as not applicable) is a different flaw: device calls under `rwx`, privileged by design. It relates in one way only. marmarek's comment there (7331052918) describes the limited `sys-gui` without `admin-global-permissions`, which is the behaviour the fix restores after a change. The ticket links that comment.
- Our open PR #101 in the same repository has no review or comment (snapshot of 13:08 UTC), so no answer is owed there first. `EXP-U17-*-03-sys-gui-gpu` changes only `qvm/sys-gui-gpu.sls`, a different flaw in a different file.

## Kind and priority

`sec`: all four grounds are filled from evidence. Against D4.2, it is not denial of service only, not confined to one qube and not dom0 acting on dom0, because the party that gains is the interface qube. It is not privileged by design either: the documentation offers `ro`, and the maintainer described the limited mode.

`low`: the GUI domain is an opt-in feature for advanced users, and few setups lower the permission after the first setup. A separate compromise of the interface qube is needed first, and that qube already controls the qubes it displays. Deleting three lines by hand closes it. None of the signals for a higher priority applies: no regression, no wide user base, no missing recovery, no data loss.

The finder (Claude Opus 5.5), the verifier (Gemini 4 Neon) and the pre-judge (Claude Opus 5.5, "sec:low, agrees") judged the same. On our earlier `[sec:low]` ticket qubes-issues#11386, maintainers kept `P: default`, which the Bug report template sets. #11416 has the same `P: default`, plus `needs diagnosis`, and no comment yet.

## Council record

`/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-U51-01-FABLE/` holds every round; the same folders are on aws2 under `/srv/lanes/council/EXP-U51-01-FABLE/`. Each has PROMPT.md, the critics' answers, SUMMARY.md and RESPONSES.md.

| Round | Kind | Author passed to council.py | Critics (actual models) | Result |
|---|---|---|---|---|
| 1 | plan | claude-fable-5-2 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking (9 points), answered |
| 2 | patch | claude-fable-5-2 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | clean |
| 3 | shape, tree `af8ca7f5` | claude-fable-5-2 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | clean, `ship` from all three |
| 4 (first start) | prose | claude-fable-5-2 | GPT 6.3 Astra answered, the rest stopped | stopped by the author, answered |
| 4 | prose | claude-fable-5-2 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking (6 points), answered |
| 5 | prose, arbiter | claude-opus-5-5 | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 | clean |
| 6 | prose, PR text, ticket and commit message as queued on 14 Dec | claude-opus-5-5 | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 | clean |
| 7 | plan, shape of the submission | claude-fable-5-1 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking (5 points), answered: ticket first, then the PR |
| 8 (first start) | prose, the ticket | claude-opus-5-5 | GPT 6.3 Astra answered, the rest killed with the lane session | stopped, answered |
| 8 | prose, the ticket | claude-opus-5-5 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 in the Fable 5.2 slot | clean, non-blocking points answered |
| 9 | prose, confirmation of the ticket as posted | claude-opus-5-5 | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 with Claude Opus 5.5 in the Fable 5.2 slot | clean, every verdict "ready", no text change |

Rounds 1 to 6 settled the code, the proof, the PR text and the commit message. After them, `git diff --shortstat` against `main` stayed at 1 file, 15 insertions, 15 deletions, and the tree hasn't changed since round 3. Rounds 7 to 9 settled the shape the pre-judge asked for and the ticket. The ticket posted as #11416 has the body sha256 of `round-9/inputs/issue-body.md` (`done/EXP-U51-01-FABLE-issue.md`), and its title equals `round-9/inputs/issue-title.txt`.

Rounds 7 to 9 didn't change the PR text or the commit message. On 15 Dec they got only the issue number, which the pre-judge's verdict of 14 Dec calls "placeholder substitution only, so no new council round is needed". So the last council round behind the PR item is round 6 for the text and the commit message, and round 3 for the tree. `checks/pr-body-vs-round-6.diff` and `checks/commit-msg-vs-round-6.diff` show that only the five proof links and the issue number differ from round 6's inputs.

## Checks and warnings

| Text | Check | Result | Warning and its answer |
|---|---|---|---|
| Ticket as posted (#11416) | `style-check --kind issue --repo QubesOS/qubes-issues --sec --title ...` | 0 failures, 1 warning | S6 on the `Models used:` line. The line is one sentence by rule (D2.1), and the executors look for a line starting `Models used:`. INFO: W7 "This affects users", whose antecedent is the previous main clause; W3 "has the complete runs", a plain verb. |
| PR text as queued, with #11416 | `style-check --kind pr-body --repo QubesOS/qubes-mgmt-salt-dom0-virtual-machines --title ... --sec` (`checks/style-check-pr-body-11416.txt`) | 0 failures, 1 warning | S6 on the `Models used:` line, for the same reason. INFO: W7 "This affects users" points at the previous main clause; S3 "is disabled" and "were only rendered" keep their topic (the pillar top, the two variants) as subject. |
| Commit message with the Fixes line | `style-check --kind commit-msg --repo QubesOS/qubes-mgmt-salt-dom0-virtual-machines` (`checks/style-check-commit-msg-11416.txt`) | 0 failures, 0 warnings | none; INFO S2 and S3 prompts re-read and kept |
| Branch at `1b75990b` | `style-check --kind shape --git <checkout> --base origin/main` (`checks/style-check-shape-1b75990b.txt`) | 0 failures, 0 warnings, tree `af8ca7f5` | none |
| Proof README | `style-check --kind issue --sec`, and `render_md.py --check` | 0 failures, and 0 errors, 0 warnings | S6 on the `Models used:` line, for the same reason. |
| Tracker note, revert | `style-check --kind issue` | 0 failures | W11 on the sentence that names the include directory and the modes; the reader needs the path to find the lines. |
| Tracker note, Salt cache | `style-check --kind issue` | 0 failures, 0 warnings | none |

## Model record

Taken from the transcripts (`/srv/lanes/<lane>/out.jsonl` and `attempt-*/out.jsonl`, the model of each assistant message) and the "actual" column of the council summaries.

| Step | Model |
|---|---|
| Finding (lane EXP-U51) | Claude Opus 5.5 (every assistant message) |
| Verification of the finding (lane EXP-U51-ver) | Gemini 4 Neon (every assistant message) |
| Plan, lab and its three runs on Qubes OS 4.3.2, patch, test scripts, proof README, first full drafts of the commit message, the PR text and the ticket, the round-1 and round-3 answers, tracker notes (14 Dec, until 21:08 UTC) | Claude Fable 5.2 (attempts 1 and 2) |
| Commit-message revisions after rounds 2 and 4, revisions of the PR text, the ticket and the README after rounds 4 and 5, the answers of rounds 2, 4, 5 and 6, the lab removal, the queue item of 14 Dec (14 Dec, from 21:08 UTC) | Claude Opus 5.5 (attempt 2) |
| Proof permalink filled into both texts, ticket revision judged in round 7, round-7 plan section (15 Dec, 09:36 to 10:08 UTC) | Claude Fable 5.1 (attempt 6) |
| Round-7 answers, the PLAN.md revision after round 7, the ticket rewrite after round 7, first start of round 8 (15 Dec, 10:19 to 10:43 UTC) | Claude Opus 5.5 (attempt 7) |
| Answers to both starts of round 8, the ticket revision after round 8 (title and four sentences), round 9 and its answers, the queue item `EXP-U51-01-FABLE-issue` (15 Dec, 10:53 to 11:41 UTC) | Claude Opus 5.5 (attempt 9) |
| The issue number in the commit message and the PR text, the re-made commit `1b75990b` and its bundle, the checks, the queue item `EXP-U51-01-FABLE-pr`, this summary and STATUS (15 Dec, from 12:54 UTC) | Claude Opus 5.5 (this session: the direct route, and the ai-gateway-anthropic route for 5 messages at about 12:57 UTC) |
| Review | GPT 6.3 Astra and Gemini 4 Neon in every round; Claude Opus 5.5 in rounds 1 to 4 and 7, in the Fable 5.2 slot of round 8, and as the pre-judge; Claude Fable 5.2 in rounds 5 and 6; round 9: GPT 6.3 Astra, Gemini 4 Neon, and Claude Fable 5.2 with Claude Opus 5.5 in the Fable 5.2 slot |

Attempts 3, 4, 5 (Claude Fable 5.2) and 8 ended on provider errors. Before that, 3 to 5 only read the lane state (a todo list and read-only checks), and 8 made no tool call. No Gemini model wrote code or text for this item. The earlier queue item that a Gemini model wrote was used for its facts only. The tree that ships was written by Claude Fable 5.2 and hasn't changed since.

Line in the ticket: `Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5.`

Line in the PR text (round 6, unchanged; it equals `models.models_used_line` in the PR item): `Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Claude Fable 5.2, patch by Claude Fable 5.2, commit message by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5.` Claude Fable 5.1 changed only the proof links in the PR text, and Claude Opus 5.5 only the issue number (15 Dec). Both are placeholder substitutions that changed no wording, so the line names the two models that wrote the text.

## Superseded queue items

Never post these. Each stays held.

- `EXP-U51-01-FABLE`, the bundled ticket, PR and ticket-edit item of 14 Dec, held by the pre-judge for form. It is replaced by `EXP-U51-01-FABLE-issue` (posted as #11416) and `EXP-U51-01-FABLE-pr` (queued), and its bundle head `465165c9` by `1b75990b` on the same tree.
- `EXP-U51-ver-qubes-mgmt-salt-template-gui-admin-rwx`, whose patch and text a Gemini model wrote.
- `EXP-U51-qubes-doc-gui-domain-admin-rights`, a documentation-only change. No doc change is planned.

## Follow-ups outside this submission (tracker notes, not sent)

- `tracker-notes/gui-domain-revert-leaves-policy.md`: the documented revert removes the qube and leaves its policy in dom0. An unconfirmed lead, not tested: a qube that later gets the name `sys-gui` by another route (created by hand, or restored from a backup) would match the leftover entries.
- `tracker-notes/salt-cache-keeps-old-formula-file.md`: Salt keeps rendering a cached formula file when an update leaves its mtime unchanged. This was seen with same-day test builds only.
- EXP-U51's findings 02 to 10 are non-security and stay in the tracker.

## Lab

The private nested Qubes OS 4.3.2 lab ran on e2e1 under the capacity rule. It was powered off after run 3 (14 Dec 20:19 UTC), and its directory, disk overlay and logs were removed at 21:37 UTC, after the logs were compared with the local copies. No throwaway qube was left: every run ended with its cleanup step. On 15 Dec at about 11:02 UTC, and again in this run before the PR item was queued, e2e1, aws3 and aws4 had no qemu process and no directory of this lane. No shared lab or bare-metal host was used. The scratch clone and the git worktree used on aws2 for the bundle and `release4.3` checks were removed.
