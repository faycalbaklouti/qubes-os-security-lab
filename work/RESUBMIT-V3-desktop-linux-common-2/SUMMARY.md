# RESUBMIT-V3-desktop-linux-common-2: summary

Lane model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5; Fable 5.2 access is constrained), session of 16 Dec
from 07:42 UTC, transcript /srv/lanes/RESUBMIT-V3-desktop-linux-common-2/out.jsonl on aws2 (all assistant messages
claude-opus-5-5, no refusal fallback). skills loaded: qubes-code-quality, qubes-description-quality,
clear-human-communication, qubes-submission-council 2026-12-16T07:48Z. guide read: qubes-desktop-linux-common
2026-12-16T07:48Z. No context compaction in this session.

| PR | keep or rewrite | commits | diff vs main, before -> after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#84](https://github.com/QubesOS/qubes-desktop-linux-common/pull/84) `[bug:low]` | rewrite (`pr-revision`), every line written in this session | 1 -> 2: fix 80a749c7 (tree 87990ce2), then test a0447901 (tree 6a89d029) | 2 files +95 -1 -> 2 files +24 -1 (3 non-test lines) | CI job per arm: main 22 OK; fix 22 OK; final 23 OK; new test on main FAILED; fix reverted FAILED; basename() variant FAILED; pylint 10.00/10 each | proof-for-publish/QubesOS__qubes-desktop-linux-common__84-revision (bare-metal run on perf3bm, tree 6a89d029; CI and build logs; full-screen captures) | JUDGE-QUEUE/items/RESUBMIT-V3-desktop-linux-common-2-PR-84.json |

## PR #84

- State read: PR open, head 4f674781, base main 992d022c (still the tip), no review and no human comment (only
  Codecov), so there is no reply_file. Title unchanged.
- No duplicate: docs/submissions.md has #84 itself and the closed issue qubes-issues#11324; no other PR of ours or
  anyone's covers it; no held or done item for #84 in JUDGE-QUEUE.
- Earlier rework RESUBMIT-CODE-desktop-linux-common-w2 (15 Dec) left a one-commit revision and a proof run but no
  council round and no queue item. Its transcript isn't on aws2, so nothing of its code was reused; its PLAN and
  DECISION were read as input (DECISION.md says so).
- Decision (PR-84/DECISION.md): the owner is `Appmenus.appicons_create()`, where entries become paths. The fix keeps
  the `'/' not in x` filter, drops the empty-entry guard (not needed for the bug), and uses a one-line comment. One
  test on the class's setUp fixtures replaces 91 test lines; distinct base names make a basename() variant fail too.
  Path-separator check on menu entries: 0 places on base, 1 on head.
- Council, code item COUNCIL/RESUBMIT-V3-desktop-linux-common-2-PR-84 (critic openai/gpt-6.3-astra each round):
  round 1 plan blocking (3 points: trace folds, screenshots, eligibility; all answered, two accepted), round 2 patch
  clean (two commit-message points taken, tree unchanged), round 3 shape `ship` on tree 6a89d029 (TREE recorded, no
  edit afterwards). Shortstat unchanged through rounds 2 and 3.
- Council, body item COUNCIL/RESUBMIT-V3-desktop-linux-common-2-PR-84-body: three cut-only prose rounds, all clean,
  reader 0 open points. Round 2 because I merged the Testing fold to five sentences, round 3 because I made the
  disclosure sentence say where the tests ran. The final body is round 3's cut-body.md byte for byte.
- End to end: perf3bm, bare-metal Qubes OS 4.3.2, KSM off, under /root/e2e/LOCK, 08:03-08:05 UTC; arms main,
  revision, main again. Blue qube's icon: OVERWRITTEN / UNCHANGED / OVERWRITTEN; normal and empty menu-items the same
  in every arm. Signed 4.3.1 restored, rpm -V clean, 0 qubesd tracebacks, 0 test qubes left. A first run at 08:00
  had the same results but black captures (dom0 screensaver), so it was run again with the display woken; both logs
  are on the proof page. Captures checked by eye: the Firefox icon in the blue qube's folder is red on main, blue
  with the revision (another lane's Windows qube window is visible in the background, not covering Thunar).
- Deviation from plan: the screenshot pair is not embedded in the body, only on the proof page, linked from the
  Testing fold ("Logs and screenshots: PROOF_URL"), because the publisher fills PROOF_URL with one permalink.
- Release4.3 has the same code; not part of this PR, not tested.
- No new tracker note: nothing out of scope came up.

## style-check

| text | result | WARN answered |
|---|---|---|
| branch (`--kind shape`) | 0 FAIL, 0 WARN, tree 6a89d029 | - |
| commit 1, commit 2 (`--kind commit-msg`) | 0 FAIL, 0 WARN each | - |
| body.md (`--kind pr-body`) | 0 FAIL, 3 WARN | `lead`: the first sentence names `menu-items` and `qvm-appmenus --update`, the feature and command a maintainer of this package greps for; a cut-only round kept it. W12 on the example sentence: the example path and "the other qube's Firefox icon" are the decisive fact. S6 on the disclosure sentence: the user's rule fixes its one-sentence form, and it must say who did what and where. |
| proof README (`--kind issue`) | 0 FAIL, 6 WARN | `lead` and W12 on the opening: it names the user-visible effect in plain words. W11 x3: the CI commands and the `menu-items` values are what a reader types to reproduce. S6 long sentence on the shots line: one sentence pointing at a folder. |
| proof folder file names | `git check-ignore`: only the `!proofs/**/*.log` allow rule matches, nothing ignored | - |

## Models

| step | model |
|---|---|
| finding (9-12 Dec) | unknown (RESUBMIT-ATTRIB/attribution.json) |
| old head code and text, first end-to-end proof | Claude Opus 5.5 (attribution.json) |
| earlier reviews of the old head | Gemini 4 Carbon, Claude Opus 5.5 (attribution.json) |
| decision, plan, code, tests, commit messages, CI runs, RPM builds, end-to-end run, FACTS, proof README, disclosure sentence | Claude Opus 5.5 (this lane) |
| plan, patch, shape critique | GPT 6.3 Astra |
| PR body draft | claude-opus-5-5 (prose_writer.py) |
| cuts and reader checks (3 rounds) | GPT 6.3 Astra |
| kind judgement | original unknown; `[bug:low]` kept by Claude Opus 5.5 (this lane) |
