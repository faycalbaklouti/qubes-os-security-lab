# REV-11378-MARMAREK-20261218, phase 1: facts for the reply to marmarek on QubesOS/qubes-issues#11378

Priority: maintainer (answers marmarek's comment of 2026-12-18T22:10:31Z). Nothing was queued, posted or mailed.

## Result

- State: marmarek's comment is the only comment on #11378, and nobody wrote after it; we haven't replied. The issue is
  open, with labels `C: core`, `P: default`, `needs diagnosis`, `pr submitted`, `affects-4.3`. qubes-core-qrexec#262 is open
  and not merged (head `683dcd65`), with no reviews; codecov is the only commenter.
- Live check (bare-metal Qubes OS 4.3.2, AMD, KSM off, `qubes-core-qrexec-dom0` 4.3.15-1.fc41). Under the one-service rule
  `policy.RegisterArgument +test.Service backend @anyvm allow target=dom0`, `KEY1` for `test.Service` was allowed and
  `test.Service+x` got `Request refused` (`exit=126`). Nothing was written, `qubes.GetDate` still worked and the policy parsed.
  Under the wildcard rule from step 4 of the issue, the `+x` registration went through, the policy stopped loading and
  `qubes.GetDate` was refused. After both files were removed, calls worked again. So the documented rule can't trigger the bug.
- Code: a `+` reaches the registered service name only under a rule that matches any argument (`policy.RegisterArgument *`,
  `* *`, a legacy 4.0 file `policy.RegisterArgument`), or under a rule naming the `+` name exactly. Argument matching is
  exact equality (`parser.py:1598-1600`). Line citations are in FACTS.md section 3.
- Proposed tag: `[bug:low]` (was `[bug:mid]`). See PRIORITY-QUESTION.md.

## Files (lab host, /srv/qubes-lab/runs/completion-20261212/REV-11378-MARMAREK-20261218/)

- `FACTS.md`: versions, commands and verbatim output, rule shapes with cited lines.
- `PRIORITY-QUESTION.md`: input for the skeptical priority judge.
- `run-raw.log`, `cleanup.log`: the raw run, with the throwaway qube names and the other qubes' journal lines.
- `proof-for-publish/QubesOS__qubes-issues__11378-one-service-rule/` (for the judge to publish): `README.md`, `run.log`,
  `steps.txt`, `run.sh`, `runsteps.sh`. None of these names match the tracker's `.gitignore` (`run.log` only hits the
  `!proofs/**/*.log` rule, which keeps it).

## Deviations and notes

- Qube names: Qubes allows at most 31 characters, so `e2e-rev-11378-marmarek-20261218-backend` (39) couldn't exist. The run
  used `e2e-rev11378-backend` and `e2e-rev11378-frontend`. The published copies use `backend`, `frontend` and
  `30-test.policy`, and the README says so. Eight journal lines from other qubes (from before the run) were dropped from
  the published log.
- On this host `clockvm` is empty, so `qubes.GetDate` prints no date: an allowed call shows only `exit=0`.
- dom0 restored: SWAP.log START 22:19:50Z and END 22:20:03Z, LOCK held throughout, `policy.d` and `rpm -V` the same as
  before, 0 qubes and 0 volumes left.

## Style check

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on the proof README: 0 failures, 0 warnings.
- With `--repo QubesOS/qubes-issues` the checker also applies the issue-template heading rule, which doesn't fit a proof
  README. The published 14 Dec README of this issue fails the same rule. Every other FAIL from that run (lab qube names,
  KSM sentence) was fixed.
- FACTS.md, PRIORITY-QUESTION.md and this file are internal lane notes, not texts to be posted.

## Models

| Step | Model |
|---|---|
| state check, live run, source reading | Claude Opus 5.5 |
| FACTS.md, PRIORITY-QUESTION.md, proof README, this summary | Claude Opus 5.5 |

From this lane's transcript: all 26 assistant messages are `claude-opus-5-5`, with no refusal fallback.


# Phase 2: retags and reply (2026-12-18, about 22:33 to 22:45 UTC)

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-18T22:33Z

Input: the priority verdict `PRIORITY-11378-20261218/VERDICT-PRIORITY.md` (Gemini 4 Neon): KIND bug, PRIORITY low, NEW_TAG [bug:low] for #11378 and #262.
State at 22:34Z (anonymous API): marmarek's comment is still the only one on #11378, and #262 is open at `683dcd65` with no reviews. Both live bodies match the GITHUB-SNAPSHOT copies byte for byte.

## Queued (JUDGE-QUEUE/items/, all with "priority": "maintainer")

| id | kind | what |
|---|---|---|
| REV-11378-MARMAREK-20261218-retag-issue | issue-edit | title `[bug:mid]` -> `[bug:low]`, nothing else; body = live body, sha256 fdc32c74e8e8bc4f6177382b6a84093b39c32da10997c5d31200542860211857 (3449 bytes) |
| REV-11378-MARMAREK-20261218-retag-pr262 | pr-body-edit | title only, through `title_file` (resubmit_apply.py PATCHes the title with the body); body = live body, sha256 9e96d7ad7674121dca598c1fb3eaaaff8161c4aae06ee026798ec677c3f65c1e (2477 bytes); no push, no reply |
| REV-11378-MARMAREK-20261218-reply | comment | p2/reply.md (sha256 9299d2ee...), proof = proof-for-publish/QubesOS__qubes-issues__11378-one-service-rule/, depends_on both retags |

pr-body-edit takes an optional `title_file` (JUDGE-QUEUE/README.md, resubmit_apply.py lines 234-236 and 505-515), so a title-only change works as the live body plus the new title.
The earlier RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11378 issue-edit was posted on 16 Dec with the same body sha256, so it doesn't conflict.

Reply text (final):

> Agreed. On 4.3.2 with qubes-core-qrexec-dom0 4.3.15, I limited registration to `test.Service` and could register an argument for it, but `test.Service+x` got "Request refused". Only a qube already trusted by a rule matching any argument can trigger the bug ([proof page](PROOF_URL)). I lowered the tag here and on QubesOS/qubes-core-qrexec#262 from [bug:mid] to [bug:low].
>
> Written with AI assistance (live check run by Claude Opus 5.5, reply drafted by Claude Fable 5.1, checked by GPT 6.3 Astra).

## Council (COUNCIL/REV-11378-MARMAREK-20261218-reply/round-1)

One round, cut-only plus reader, critic openai/gpt-6.3-astra: RESULT clean, 0 open reader points. Plan in p2/PLAN.md, answers in p2/RESPONSES.md (also in the round folder). All 4 reply cuts were accepted. The one title cut ("containing '+'" -> "with '+'") was rejected, because the retag changes only the tag. #262's title had no cuts.

## Style check (0 FAIL)

- reply: `--kind reply --repo QubesOS/qubes-issues`: 0 failures, 0 warnings (the draft's S6 and W11 warnings went away with the cuts).
- issue title with its unchanged body: `--kind issue --repo QubesOS/qubes-issues --title ...`: 0 failures, 1 warning. WARN lead (the first sentence names code): it's in the body, which marmarek quoted and which stays byte for byte.
- #262 title with its unchanged body: `--kind pr-body --repo QubesOS/qubes-core-qrexec --title ...`: 0 failures, 2 warnings. WARN S6 long_sentence and dash_semicolon, both in the body's disclosure line. The body stays byte for byte, because this item changes only the title.

## Models, phase 2

| Step | Model |
|---|---|
| state check, retag items, fact sheet, plan, cut decisions, this summary | Claude Opus 5.5 (this lane's transcript: 19 assistant messages, all claude-opus-5-5, no fallback) |
| priority verdict | Gemini 4 Neon (PRIORITY-11378-20261218) |
| reply text | Claude Fable 5.1 (prose_writer.py reported model=claude-fable-5-1) |
| council cut and reader (reply, both titles) | GPT 6.3 Astra |

Nothing was posted, pushed or mailed. The issue body text was not changed.
