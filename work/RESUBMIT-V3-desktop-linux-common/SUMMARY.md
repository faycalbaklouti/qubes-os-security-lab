# RESUBMIT-V3-desktop-linux-common: summary (rewrite after the pre-judge hold, 16 Dec)

Lane model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5; Fable 5.2 access is constrained). Session of 16 Dec from
04:49 UTC, transcript /srv/lanes/RESUBMIT-V3-desktop-linux-common/out.jsonl on aws2.
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council
2026-12-16T04:50Z. guide read: qubes-desktop-linux-common 2026-12-16T04:50Z. No context compaction in this session.

| PR | keep or rewrite | commits | diff vs main, before -> after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#83](https://github.com/QubesOS/qubes-desktop-linux-common/pull/83) `[perf:low]` (was `[perf:mid]`) | rewrite (`pr-revision`), all lines written again in this session | 1 -> 2: fix 37488048 (tree 3718339e), then test c562cfca (tree 7a92541d) | PR head 2 files +114 -6 -> 2 files +18 (3 non-test lines); held branch was +21 | CI job per commit: main 22 OK; fix 22 OK; both 23 OK; fix reverted FAILED; 3 broken variants of the check FAILED; pylint 10.00/10 each | proof-for-publish/QubesOS__qubes-desktop-linux-common__83-revision (new bare-metal run on tree 7a92541d, CI and build logs) | JUDGE-QUEUE/items/RESUBMIT-V3-desktop-linux-common-PR-83.json (updated in place 05:43Z, then for the title tag on 16 Dec after 10:21Z) |

## PR #83

- Hold answered: round 2 of the 15 Dec plan council now has RESPONSES.md (COUNCIL/RESUBMIT-CODE-dlc-w2-83/round-2),
  with every point of GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon answered.
- Code written again in this session on a fresh branch from main 992d022c. The fix is the same 3 lines (same tree
  3718339e). The test changed to answer the round-2 points. It stops the GUI qube stand-in and checks the
  `menu-update-pending-for` queue for a disposable with auto_cleanup, a named disposable and an app qube without
  `auto_cleanup`. Variants without the klass check, without the auto_cleanup check, or with the check moved below the
  queueing all fail it now. It keeps a private event loop, because the module also runs in core-admin's test process.
- State: PR open, head 9428ee94 (unchanged), base main 992d022c, no review or human comment, so there's no reply_file.
  git merge-tree with #81 and release4.3 is clean.
- Council v4 (COUNCIL/RESUBMIT-V3-desktop-linux-common-PR-83-v4): round 1 patch clean (5 non-blocking points
  answered, commit messages changed, trees unchanged), round 2 shape `ship` on tree 7a92541d (TREE recorded, no
  edit afterwards), round 3 prose cut-only clean.
- End to end: the tree changed, so I ran it again. The swap lock on perf3bm was held by lane U45A2's hold loop
  (6 h), so the run went to perf2bm (bare metal, Qubes OS 4.3.2, KSM off), 05:04-05:33 UTC, arms main / revision /
  main again. A disposable with auto_cleanup went from 2 updates to 0, a preloaded one from 2 to 0, and the named
  disposable and normal-use checks stayed the same. The signed 4.3.1 packages were restored, `rpm -V` clean, 0 test
  qubes left. Two qubesd error kinds also occur on main and are recorded on the proof page: a `FileExistsError` race
  in qvm-appmenus `appicons_create()` (new tracker note PR-83/TRACKER-NOTE-appicons-makedirs-race.md) and failed
  preload startup checks on that host.
- Body: a fact changed (timing, 4 runs per arm, too few to show a difference), so prose_writer.py wrote it again
  (claude-opus-5-5), then one cut-only round (GPT 6.3 Astra). After the cut I fixed two whitespace slips and restored
  one fact (the writer's "too small to measure" said more than the data). The disclosure sentence is unchanged and
  still true. No Fixes/Related line, because there's no issue.
- Old records of the held version are in PR-83/prev-rv3/ (body, FACTS, DECISION, push.md, queue item, proof).
- Hold of automatic round 2 (title tag): the priority judge said `[perf:low]`, so PR-83/title.txt now holds
  `appmenus: skip updates for auto-cleanup disposables [perf:low]` and the item has title_file and title_suffix set.
  Plan round (clean, 2 non-blocking points answered) and title cut round (clean) are in
  COUNCIL/RESUBMIT-V3-desktop-linux-common-PR-83-title. Code, tree, bundle, body and proof are unchanged. Session of
  16 Dec from 10:21 UTC, Claude Opus 5.5.

## style-check

| text | result | WARN answered |
|---|---|---|
| branch (`--kind shape`) | 0 FAIL, 0 WARN, tree 7a92541d | - |
| commit 1, commit 2 (`--kind commit-msg`) | 0 FAIL, 0 WARN each | - |
| body.md (`--kind pr-body`) | 0 FAIL, 3 WARN | T1 on the cut's lead ("Before starting a disposable with auto_cleanup, ..."): the condition says which disposables are meant, and reordering it would be a rewrite that a cut-only round doesn't allow. W11 on the `default-menu-items` sentence: a maintainer greps for those option and feature names, and there's no shorter plain-word form. S6 on the disclosure sentence: the user's rule fixes its one-sentence form. |
| proof README (`--kind issue`) | 0 FAIL, 8 WARN | `models-line` x1 and S6 x2 on the model list: the per-step model list is required, and this is the proof page. `lead`: it names qubesd, the component, in plain words. W11 x4: the CI commands, image, build script, package names and exception are what readers need to reproduce and grep the logs. |
| proof folder file names | `git check-ignore`: only the `!proofs/**/*.log` allow rule matches, nothing ignored | - |

## Models

| step | model |
|---|---|
| finding and first version of #83 (8-10 Dec) | an earlier lane, not in this lane's records |
| plan critique (15 Dec) | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon |
| answers to plan round 2, code, tests, commit messages, RPM builds, CI runs, end-to-end run, DECISION/FACTS/proof README, tracker note | Claude Opus 5.5 (this lane) |
| patch and shape critique | GPT 6.3 Astra |
| PR body draft | claude-opus-5-5 (prose_writer.py) |
| cut | GPT 6.3 Astra; whitespace and one fact restored by Claude Opus 5.5 |
| priority verdict ([perf:low]) | Claude Opus 5.5 (lane PRIORITY-qubes-desktop-linux-common-83) |
| title change: plan, title.txt, records | Claude Opus 5.5 (this lane, session from 10:21 UTC) |
| title plan critique and title cut | GPT 6.3 Astra |

## Notes

- No GitHub, mail or Matrix action. I started no subagents (only council.py and prose_writer.py).
- VMs: perf2bm throwaway qubes e2e-rv3dlc-red, -dvm, -dvm2, -nd, -tpl and their disposables were all removed (the run
  log shows 0 left), and the SWAP.log START/END lines are written. Nothing was started on perf3bm (the queued run
  was stopped before it took the lock).
- The comment in proof build/build.sh stays: it tells a reader of the published script what its inputs are.
