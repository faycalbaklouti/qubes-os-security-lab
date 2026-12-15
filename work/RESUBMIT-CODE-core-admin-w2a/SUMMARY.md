# RESUBMIT-CODE-core-admin-w2a: summary

Task: bring our open PRs QubesOS/qubes-core-admin #997, #1006, #1007, #1010 and #1011 in line with the rules of
14 Dec 2026, as their code author. Lane dir: this folder on the lab host; mirror on aws2 at
/srv/lanes/RESUBMIT-CODE-core-admin-w2a/lane. Nothing was pushed, posted or mailed by this lane. Written on 15 Dec
2026 at 21:32 UTC by Claude Opus 5.5 (the lane's writer while Fable 5.2 access is constrained).

## Result

| PR | decision | `git diff --shortstat` against the base, PR head and revision | tests | proof | queue item |
|---|---|---|---|---|---|
| [#997](https://github.com/QubesOS/qubes-core-admin/pull/997) | rewrite, smaller | `1 file changed, 7 insertions(+)` and `1 file changed, 4 insertions(+)` | qrexec's policy parser, three arms; live three-arm run on bare-metal Qubes OS 4.3.2 with the rebuilt dom0 RPM and the #703 guest packages (14 Dec, 18:03 to 18:06 UTC) | `proof-for-publish/QubesOS__qubes-core-admin__997-revision/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-w2a-997.json` (pr-revision); shape round 4 clean, tree `0a3e698a` |
| [#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006) | no revision now: the rewrite failed a live check | `3 files changed, 1218 insertions(+), 21 deletions(-)` and, not sent, `2 files changed, 149 insertions(+), 1 deletion(-)` | unit three arms and five mutations; CI's commands; live sessions 2, 5, 7 and 8 on bare metal (14 and 15 Dec) | nothing to publish; logs in `PR-1006/logs/` | none; reason in `PR-1006/DECISION.md` |
| [#1007](https://github.com/QubesOS/qubes-core-admin/pull/1007) | withdraw | `2 files changed, 95 insertions(+)` and no diff | no tree ships; the bare-metal measurements of the earlier proof | earlier proof, linked in the item | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-w2a-1007-withdraw.json` (pr-withdraw) |
| [#1010](https://github.com/QubesOS/qubes-core-admin/pull/1010) | withdraw | `2 files changed, 36 insertions(+)` and no diff | no tree ships | earlier proof, linked in the item | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-w2a-1010-withdraw.json` (pr-withdraw) |
| [#1011](https://github.com/QubesOS/qubes-core-admin/pull/1011) | rewrite, much smaller | `3 files changed, 1093 insertions(+), 31 deletions(-)` and `2 files changed, 45 insertions(+)` | unit three arms and seven mutations and CI's commands on the final commit; cherry-picks onto v4.3.53 and release4.3; live three-arm run of the 4.3.53 backport on bare metal (15 Dec, 14:24 to 14:37 UTC), whose handler is the final code (equal `ast.dump`) | `proof-for-publish/QubesOS__qubes-core-admin__1011-revision/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-w2a-1011.json` (pr-revision); shape round 7 clean, tree `1639582a` |

## Shape rounds, and the reason where none ran

- #997: round 4 (shape) on tree `0a3e698ab6af4112d8b9b214e3daf44ae83248a9`: clean, GPT 6.3 Astra, Gemini 4 Neon and
  Claude Opus 5.5 all "ship" (council record `COUNCIL/RESUBMIT-w2a-PR997/round-4/`, `TREE.txt` there).
- #1011: round 6 (shape) on tree `6ac87370` asked for two removals, both made (the test reuses the fixture's
  `self.nonetvm`; a wrong two-line comment in the handler is gone). Round 7 (shape) on tree
  `1639582a813d90a49a97c4634d232844aa784698`: clean, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon all "ship"
  (`COUNCIL/RESUBMIT-w2a-PR1011/round-7/`, `TREE.txt` there). The reviewed patch is byte for byte the queued one.
- #1006: no shape round, because no tree ships. The rewrite failed the plan's own must-keep-working check before
  a shape round: in session 8 a qube that suddenly allocated memory swapped about twice as much as with the
  signed package, and in one of four tries its allocating process was killed (PR-1006/DECISION.md).
- #1007 and #1010: no shape round, because no tree ships (withdrawals, each with clean plan rounds).

## What the last two sessions did (15 Dec)

Attempt 11, 14:39 to 17:17 UTC:
- Checked what the earlier runs had started: sessions 6 and 7 on perf3bm had finished and restored the signed
  package, the #1011 patch round 4 had died with its session, and no other job of this lane was running.
- #1011: answered patch rounds 4 and 5 (both incomplete), changed only the commit message, built the proof folder
  from the live run (session 6), checked the release4.3 cherry-pick and the package contents, ran shape round 6,
  made its two removals and ran the unit arms, CI's suite and lint on the result.
- #1006: ran a controlled check of step R1 (session 8). It showed the regression, so #1006 gets no revision and
  no queue item; tracker note in TRACKER-NOTES.md section 6.
- Removed every test qube of this lane on perf3bm (13 qubes). The provider failed from 17:11 UTC.

This session, from 21:11 UTC:
- Checked the state directly (NOTES.md, "Ninth session"): nothing of this lane running anywhere, the signed
  package on perf3bm, the five PRs unchanged on GitHub, upstream main still fb2b66d8.
- #1011: answered shape round 6, rebuilt the bundle and patch for 1f6843f5, ran the commit-message and shape
  checks, ran shape round 7 (clean), refreshed the proof folder and DECISION.md, FACTS.md, push.md and PLAN.md,
  and queued the item.
- FACTS.md of #1011 now places testing facts in the bold "Testing and verification" spoiler, as marmarek asked on
  15 Dec (description skill D1.2 and D2.6).
- Removed this lane's test container `w2a-fc41` on aws2 (created 14 Dec 13:56 UTC, mounting only this lane's
  `src`).

## Which model wrote what

Source: the `model` field of each assistant message in the transcripts on aws2
(`/srv/lanes/RESUBMIT-CODE-core-admin-w2a/attempt-*/out.jsonl` and `out.jsonl`). The lane ran on Claude Fable 5.2
on 14 Dec (attempts 1 to 3; attempt 5 made two reads on 15 Dec), on Claude Fable 5.1 on 15 Dec 09:53 to 10:08 UTC
(attempt 7: reads and a notes header), and on Claude Opus 5.5 from 15 Dec 10:36 UTC (attempts 8 to 11 and this
session). The 15 Dec writer rule lets Fable 5.1 or Opus 5.5 write while Fable 5.2 access is constrained.

| PR | code and commit message | decision, facts, push plan, proof README, queue item |
|---|---|---|
| #997 | Claude Fable 5.2 | Claude Fable 5.2; push.md steps 1 and 3 reworded by Claude Opus 5.5 on 15 Dec 10:46 UTC |
| #1006 | the rewrite (not sent) by Claude Fable 5.2 | plan by Claude Fable 5.2; the 15 Dec DECISION.md and FACTS.md, sessions 7 and 8 and tracker note 6 by Claude Opus 5.5 |
| #1007, #1010 | no code | Claude Fable 5.2 |
| #1011 | design, first code and message by Claude Fable 5.2; the round-3 to round-6 changes (test, error message, commit message, the two removals of shape round 6) by Claude Opus 5.5 | 14 Dec texts by Claude Fable 5.2; the 15 Dec DECISION.md, FACTS.md, push.md, proof README, live run and queue item by Claude Opus 5.5 |

Critics in the council rounds: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (each round's
SUMMARY.md lists who answered; Opus 5.5 is not a critic on rounds it wrote). Gemini models only reviewed.

## The Gemini span of 14 Dec, and the files rewritten after it

The span: on 14 Dec at 16:08:57 UTC, after an "out of credit" answer from Anthropic, the retry engine moved
attempt 1 to ai-gateway/gemini/gemini-4-neon. Gemini answered 14 turns from 16:09:01 to 16:19:15 UTC, and the
attempt ended at 16:19:36 (the orchestrator's note gives 16:08:57 to 16:16). No later attempt had a Gemini turn
(checked again for attempt 11 in this session: Claude Opus 5.5 only).

Gemini wrote no decision, patch, commit message, FACTS or push note, bundle or queue item. Rewritten by Claude
Fable 5.2 after the span (14 Dec, 16:20 to 16:36 UTC):

- NOTES.md: Gemini's section "Model-fallback audit" was removed and replaced by "Provider fallback, 16:09-16:19
  UTC, and the redo".
- STATUS: rewritten (the orchestrator had already replaced the copy on the lab host).

Kept as a labelled record, not used for any deliverable: `gemini-internal-notes/` (HANDOFF-FOR-FABLE.md and
three outputs of its scripts). Moved aside on aws2 and not reused: its scripts, prototype variants of
`systemstate.py` and an RPM it built (`/srv/lanes/RESUBMIT-CODE-core-admin-w2a-scratch/gemini-span-16h09-16h19/`).
Its leftovers in the test container were removed. On the bare-metal host it ran read-only checks only.

## Live runs and lab state

- All live runs: perf3bm, bare-metal Qubes OS 4.3.2, KSM off, under `/root/e2e/LOCK`, each swap logged in
  `/root/e2e/SWAP.log`. After every session the signed `qubes-core-dom0-4.3.53-1.fc41` was back, `rpm -V` printed
  only the mode flag on /var/run/qubes as before, and the property names in qubes.xml were as before.
- One incident, 14 Dec 20:02 to 20:11 UTC: qubesd on perf3bm was down for 8 min 51 s after an arm with a build of
  main (main's qubesd needs a newer libvirt than Qubes OS 4.3.2 has). Details and the change of method: NOTES.md.
- Throwaway qubes: the 13 `e2e-w2a-*` qubes were removed on 15 Dec at 15:47 and 16:32 UTC, by exact name, each
  logged in SWAP.log. Checked again at 21:31 UTC: none on perf3bm, signed package, `rpm -V` as before. Nothing of
  this lane runs on perf3bm, perf2bm, aws3, aws4 or the standing labs, and no council or check job of this lane
  runs on aws2. The test container `w2a-fc41` was removed at 21:31 UTC.

## Open points for the orchestrator and the judge

- All five items are non-security (`feat:mid`, `perf:mid`, `perf:low`, `bug:low`, `bug:low`). The user stopped
  non-security submissions on 14 Dec; the items are revisions or withdrawals of our open PRs, prepared because
  this task asks for them, so the judge decides whether to act on them.
- Proof folders to publish: `proof-for-publish/QubesOS__qubes-core-admin__997-revision/` and
  `proof-for-publish/QubesOS__qubes-core-admin__1011-revision/` (the latter replaces the 14 Dec folder, kept in
  `PR-1011/earlier-39d53465/`). `style-check --kind issue` on the #1011 README: 0 failures, 4 warnings (the
  sentence naming the test qubes' roles, two file lists, the fixed form of the model line).
- #997 depends on QubesOS/qubes-core-agent-linux#703 (open, head 47c7d183, read at 21:27 UTC). Another lane
  is working on #703 today; push.md step 1 makes the judge check at push time that #703 still uses the service
  name `qubes.ConnectUDP` with a `+PORT` argument.
- #1011 owes two texts after the push, both to be written by the prose step from `PR-1011/FACTS.md`: the PR
  description and one comment on QubesOS/qubes-issues#11365 that corrects our 11 Dec statement about `netvm` and
  `ip` changes.
- #1006: the held item `REBASE-1006-revision` (the timer-based design of the PR head) was not tested in session
  8's scenario; it should stay held until that check runs on the design that would be sent.
- Not run live for #997 and #1011: a build of main (see the incident above); both are covered on main by unit
  tests or the policy parser and by CI's commands.
- `not_before` is empty in all items: no person other than us commented on #997, #1007, #1010 or #1011, the last
  comment by another person on #1006 is from 10 Dec, and the 14 Dec rule dropped fixed waits.
- Tracker notes for things outside the five PRs: `TRACKER-NOTES.md` (the qmemman significance formula, an
  empty-payload refusal in main's Admin API, the cases #1011 leaves open, and the #1006 finding).

## Where things are

- Lane notes with every session's checks: `NOTES.md`. Per PR: `PR-<n>/DECISION.md`, `PR-<n>/FACTS.md`, and for
  the items that ship code `PR-<n>/push.md`, the bundle, the patch and `commit-msg.txt`.
- Council records: `/srv/lanes/council/RESUBMIT-w2a-PR<n>/` on aws2, copied to
  `/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-w2a-PR<n>/`.
- Queue items: `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-w2a-{997,1007-withdraw,1010-withdraw,1011}.json`, with
  copies in `queue-items/` here.
