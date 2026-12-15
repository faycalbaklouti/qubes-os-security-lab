# RESUBMIT-PROSE-core-admin-w2d: lane notes

Writer: Claude Opus 5.5 (anthropic/claude-opus-5-5, PI_MODEL=claude-opus-5-5). The writer gate found Claude Fable 5.2
unavailable at the start of both runs (family.note, 12:56 and 13:35 UTC), so this lane runs on Opus 5.5 and names it
as the text author and as council.py --author.

skills loaded: qubes-description-quality, qubes-code-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review (not read, posting mechanics are the judge's), guide qubes-core-admin.md 2026-12-15T13:55:23Z

Resume: the first run (attempt-1, 12:56-13:10 UTC) ended after 21 errored turns; it had copied the inputs to scratch and
written no text. Nothing was running (no VMs, builds or monitors belong to this lane).

## Inputs checked (2026-12-15T13:55:23Z)

- Code lane STATUS done; queue items RESUBMIT-CODE-core-admin-w2d-{1025,1026,1030}.json (kind pr-revision, all three
  rewritten, none skipped or held).
- Proof permalinks in the items exist in the tracker and are on origin/main: 36a89112 (1025), f8afe7f9 (1026),
  2244aefa (1030). The "not published yet" field in the items is older than those commits.
- SEC-KIND-XFAM/final has no record for #1025, #1026 or #1030: the kind stays bug, the tag stays [bug:mid] on all
  three. No title.txt (the title changes of #1025 and #1026 are the code lane's, in push.md, with the same tag).
- GITHUB-SNAPSHOT taken 13:08:50Z: only Codecov comments on the three PRs, no review, no quoted text.
- Duplicates: these are revisions of our own open PRs; nothing new is opened.

## Fold edits

The folds are the code lane's traces.md at the published permalink, with two kinds of lab bookkeeping cut under a
marker in the traces' own style (D6 row 8): the cat /sys/kernel/mm/ksm/run check (3 lines) and the package-lock and
device-mapper block at the end of the swap (7 lines). #1030's traces have neither. The full logs on the proof page
keep those lines.

## Recovery on 15 Dec

skills loaded: clear-human-communication, qubes-code-quality, qubes-description-quality, qubes-maintainer-review, qubes-submission-council, qubes-core-admin.md 2026-12-15T14:35:37Z

`openai/gpt-6.3-astra` recovered the work and checked the evidence. The assistant message records in
`out.jsonl` name Claude Opus 5.5 for all three plans, descriptions, captions, model lines and style runs.
The configured writer name alone is not the source of this attribution. The recovery did not edit the PR text.

The three killed shells were superseded. The replacements already had round 1 underway. Each used PLAN.md
as context, not as a plan artifact. The separate plan checks are retrospective; do not report that they ran
before the drafts. The lab council paths relative to the run directory are:

| PR | Plan | Prose |
|---|---|---|
| 1025 | COUNCIL/RESUBMIT-PROSE-core-admin-w2d-1025-plan/round-1 | COUNCIL/RESUBMIT-PROSE-core-admin-w2d-1025/round-1 |
| 1026 | COUNCIL/RESUBMIT-PROSE-core-admin-w2d-1026-plan/round-1 | COUNCIL/RESUBMIT-PROSE-core-admin-w2d-1026/round-1 |
| 1030 | COUNCIL/RESUBMIT-PROSE-core-admin-w2d-1030-plan/round-1 | COUNCIL/RESUBMIT-PROSE-core-admin-w2d-1030/round-1 |

The 14:13:10 UTC snapshot shows all three PRs open, each with one Codecov comment and no review.
Queue heads match the four supplied patches (two commits for 1026). All are revisions. No kind changes.
Local and lab SHA-256 sums matched for the three bodies, their round copies and their checker outputs.
The council inputs match the bodies byte for byte. The three saved check runs exited 0 with no warnings.
I checked the changes against FACTS.md, the original attribution records, the folded traces and the two
wizard images. The stock image shows the permission error; the rebuilt image lists dom0's user home.
No new Qubes tests were run in this prose lane.

### Trace completeness for the writer

The trace files supplied for the PRs already had cuts before the extra housekeeping cuts above. Every
marked file exists at the linked proof commit. Do not call the inline output unabridged.

* 1025: the three published live runs alone total 68,354 characters. The supplied folds omit 70 menu lines
  and 256 traceback lines. They also include generated disposable names in the journal. Distinguish those
  names from the role names of fixtures when checking D6. Preserve the relevant failure and success output.
* 1026: the three main live runs alone total 115,273 characters, before the separate named disposable runs.
  The supplied folds omit 481 lines of restore output. The passing test covered the default template, while
  the live run covered the default disposable template. The separate test_000 timeout is in the proof.
* 1030: the supplied folds omit 15 lines of ordinary restore output in 10 places. All 10 markers match a
  unique pair of adjacent lines in the original files at 2244aefa. Restoring those lines in place of the
  markers costs only 6 characters (60,274 total). They fit. This needs attention before the final review.

The original attribution records list a human report for each PR. For 1025 and 1026 they list unknown
original text and review contributors as well as Gemini 4 Carbon on later text. The evidence for the latter
is a follow-up reply; do not claim Gemini wrote either original PR body. For 1030 the older steps are all
attributed to Opus. The recovery checks count as GPT 6.3 Astra review, not authorship of the PRs.

## Second recovery turn (Claude Opus 5.5, 14:49 UTC)

The transcript names `claude-opus-5-5` (provider ai-gateway-anthropic) for this turn, so text changes from
here on are by the lane's writer, Claude Opus 5.5.

The three plan checks first ran as monitor commands, which are killed at their one-hour deadline and would
have left a running critic behind. They were stopped at 14:50 UTC before any critic started (each round
folder held only PROMPT.md and inputs) and started again at 14:51 UTC as background sessions with the same
command. Logs: PR-<n>/plan-council-round-1.log. The three prose rounds are the original background runs.

Critic capacity: council.py holds 48 slots on this host, and RESUBMIT items start a critic only while fewer
than 42 run (COUNCIL_BULK_RESERVE 6). At 14:49 UTC 48 critics ran, all for other lanes. The reserve stays as
configured: it keeps slots for security writers and owed replies.

Model line: for 1025 and 1026, attribution.json's own line is "text by Gemini 4 Carbon and unknown
(original)". No recorded session wrote the body at creation; the Gemini 4 Carbon session drafted a later
edit (basis: queue item R3-qubes-issues-11402-backup-followup, "drafted the edit"). The drafts say "the text
was by Gemini 4 Carbon and unknown", which is that line, so it stays. No first-version text remains.

1030 folds: the 15 restorable lines go in together with the fixes from prose round 1, so that one round 2
covers both changes. Staged as PR-1030/body-restored.md (60,274 characters, no cut marker left, visible text
and trailer unchanged); body.md stays the round-1 artifact until then.

### Planned for round 2, with the critics' points

- All three unit folds: the summary says "CI's lint and test modules". The lint commands are the CI jobs'
  apart from output options (`-v --diff --color` for black, `--junit-xml` for mypy, the PYTHONPATH prefix),
  but the test run covers the four touched modules with the loop-device pools unavailable, while CI's
  `checks:tests` runs the whole suite (guide section 3). New summary: "black, pylint, mypy and four unit
  test modules" (not "touched": #1026's commits don't touch those four modules). Earlier core-admin prose
  rounds (#1000 round 3, #1029 round 3) blocked on the same overstatement.
- Staged at 15:16 UTC by Claude Opus 5.5 (transcript: claude-opus-5-5, ai-gateway-anthropic) as
  PR-<n>/body-next.md, the base for round 2: the new fold summary in all three, and for 1030 also the 15
  restored lines. body.md stays the round-1 artifact until the round-1 answers are in.
- Style check of the three body-next.md (15:24 UTC): run through `tools/style-check`, the wrapper with the
  spaCy environment and the lab-name denylist. Output saved as PR-<n>/style-check-next.txt, byte for byte
  the round-1 style-check.txt (same SHA-256): 0 failures, 0 warnings. A direct `python3 style_check.py` run
  skips both the linguistic detectors and the denylist, so it doesn't count as the D6 check.
- 1025 tracebacks (15:40 UTC, Claude Opus 5.5): all 33 cut markers in the folds map to one place each in the
  published logs at 36a89112. The 8 traceback blocks (256 lines, 3 distinct call paths) are the failure
  evidence: they show the disposable copying its template's tags, `domain-tag-add` firing, and the lookup in
  `set_guivm_on_created_by` failing. Restored in body-next.md: 62,237 characters, 3,299 under GitHub's
  65,536 limit. The 25 application-menu markers (70 lines, 7,827 more characters) stay, because both together
  don't fit. Wrapper check unchanged (0 failures, 0 warnings).
- 1026 keeps its 74 markers (481 lines of restore-client output): the body has about 5,900 characters left.

### Round 1 answers so far (15:51 UTC)

- 1025: Gemini 4 Carbon returned an empty answer (1 byte), so it counts as failed. With Opus as author there is
  no spare critic; GPT 6.3 Astra and Gemini 4 Neon must both answer for two families.
- 1030: GPT 6.3 Astra, 3 blocking points (dom0-user scope, backup destination, cut markers) and 10
  non-blocking. All three blocking points hold against the README and logs and are fixed in body-next.md;
  answers in PR-1030/RESPONSES-round-1.md (draft until the round's other critics answer). The visible text
  grew from 327 to 359 words through the two scope clauses.
- Two of Astra's 1030 points apply to the other drafts as written ("Qubes OS 4.3 is affected too", where no
  other release appears, and a bare proof permalink), and 1025 had "needs a small manual fix", which FACTS.md
  doesn't show (it says the cherry-pick conflicts in the surrounding lines and the guarded line is the same).
  Fixed in the body-next.md of 1025 and 1026 at 15:53 UTC; wrapper check 0 failures, 0 warnings.

### Round 1 answers, second batch (16:00 to 16:40 UTC, Claude Opus 5.5)

- 1025 prose: Gemini 4 Neon, 4 blocking (model line, "rebuilt with this change" against the conflicting
  cherry-pick, "qubesd sends an empty response", the verification paragraph) and 5 non-blocking. All are
  answered in PR-1025/RESPONSES-round-1.md (draft until GPT 6.3 Astra answers).
- 1030 prose: Gemini 4 Carbon, 5 blocking (merged patch and verification credit, "affected too", "both
  times", the control run in the rebuilt fold, the truncated `test_613`). Answered in PR-1030/RESPONSES-round-1.md
  (draft until Gemini 4 Neon answers).
- 1025 plan: finished, RESULT blocking (3 valid critiques, 10 blocking points). Answered in
  COUNCIL/RESUBMIT-PROSE-core-admin-w2d-1025-plan/round-1/RESPONSES.md (both hosts); the choice (B) is recorded
  at the end of PR-1025/PLAN.md.
- 1026 plan: Gemini 4 Neon, 5 blocking. Answered in PR-1026/RESPONSES-plan-round-1.md (draft until GPT 6.3 Astra
  and Gemini 4 Carbon answer).
- Model line: the first-version credits stay, from attribution.json as the brief says, and the line now keeps
  this revision apart from the first version. The proof README of 1025 says "No record says which model wrote
  that first version"; attribution.json was written later and matches 25 of the first commit's 41 added lines
  to a Claude Opus 5.5 session. The verification entry of 1025's first version points at a queue item for
  qubes-issues#11402 that names the client#545 proof folder, which the first 1025 body doesn't cite; the patch
  session's title ("Opus 5.5 rework+E2E+publish Track B #9963") supports the same model. Follow-up for the
  attribution lane.
- S6 warning on the model line of 1026 and 1030 (first sentence 36 words): kept. The sentence lists four steps
  with their models in the disclosure's form; it is long only because each model name is three or four words,
  and the shorter merged form was what Gemini 4 Carbon blocked on 1030.
- qubes-issues#9256 read at 16:15 UTC: its "Actual behavior" is `admin.vm.tag.Set` raising
  `KeyError: 'disp-backup-restore'` in `set_guivm_on_created_by`, the path the commit guards, so `Fixes` holds.
- Stale comments: no queue item covers our three comments on qubes-issues#8618, #9963 and #9256 (FACTS.md of
  1025, "Text that the revision makes stale"). The 1026 queue item's notes cover issuecomment-7659648635 on
  #8481; TIGHTEN-POSTS-20261214-r19 covers the #8867 comment. Listed in SUMMARY.md as follow-ups.
- Round 2 context: PR-<n>/attribution-entry.json (the PR's entry from attribution.json) goes in with FACTS.md,
  the patches and the proof README, so the critics can check the model line.

### Round 1 answers, third batch (16:48 to 17:05 UTC, Claude Opus 5.5)

- 1026 prose: GPT 6.3 Astra, 3 blocking (cut restore output, the probe commands as logged, the model line).
  Checked in the proof scripts at f8afe7f9: the `run` helper prints commands without their quotes (the grep in
  scripts/26-cases.sh is quoted), and the probe's `exit ${PIPESTATUS[0]}` comes after a bare `echo`, so it is
  always 0. Fixed with a note in the first trace fold; the recorded output is unchanged. Restoring all cut
  restore output would add about 50,800 characters, so the cuts stay and each fold links its raw log.
  Answers in PR-1026/RESPONSES-round-1.md (draft until the round's other critics answer).
- All three drafts: each fold now starts with a direct link to its raw log or log folder at the proof commit
  (21 links, every path checked with git cat-file at its commit, all three commits on origin/main), and the
  unit folds say "in a Fedora 41 container", as each proof README's unit section says.
- Sizes: 1025 63,579 characters (about 1,950 left under 65,536), 1026 62,119, 1030 62,297.
- Wrapper checks of body-next.md: 1025 0 warnings; 1026 and 1030 one warning each, S6 on the model line.
- work/run_round.sh starts a prose round on body-next.md with FACTS.md, the patches, PLAN.md, the proof README,
  attribution-entry.json and the RESPONSES files as context; run it as a background session.
- Other blocking points seen on #1000, #1029 and #1032: claims beyond the runs (T7), repeated facts across
  paragraphs, trailer order, and model names without a source. Re-read each draft for these against FACTS.md
  before round 2.
