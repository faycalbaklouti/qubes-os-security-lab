# Lane notes: RESUBMIT-CODE-core-admin-w2a

Lane host: aws2 (qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Lab host for this lane dir: aws
(<lab-host>, boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725). Model: anthropic/claude-fable-5-2 (lane.conf, writer
lane). Local mirror of this directory on aws2: /srv/lanes/RESUBMIT-CODE-core-admin-w2a/lane.

skills loaded: qubes-code-quality 0970e874, qubes-submission-council 9fbe42c1, qubes-description-quality 0413a876, clear-human-communication a9195c2c, qubes-code-quality/references/repos.md 028134fd 2026-12-14T13:50:23Z

Also read before the first repository read: /srv/lanes/rules/{REVIEW-RULES,PROOF-RULES}.md,
DUP-999-ROOTCAUSE/INSTRUCTIONS.md (CG1-CG7, RV1-RV5, P1-P6), STYLE-CORE-ADMIN/repos/qubes-core-admin.md,
JUDGE-QUEUE/README.md, /srv/lanes/council.py. The merged repository guides are not installed under
qubes-code-quality/references/repos/ yet (checked 13:50 UTC), so the STYLE-CORE-ADMIN guide is the repository guide used.

## State read at the start (14 Dec 2026, 13:52-14:30 UTC)

Upstream main: 54618967 "Fix _check_reboot_counter name" (14 Dec 11:38 UTC). release4.3: d092db8b "version 4.3.55".

| PR | head | base (merge-base) | human activity | mergeable on main |
|---|---|---|---|---|
| #997 | 6a5c0d0a | afb19463 | none (codecov only) | yes |
| #1006 | 8b194aea | e27c86b6 | ben-grande review and comment 2026-12-10T18:46Z; our replies 18:52Z | no (conflicts in systemstate.py) |
| #1007 | 5ba01b24 | e27c86b6 | none | yes |
| #1010 | a25d39c9 | d6f47cb4 | none | yes |
| #1011 | a64b06fa | e27c86b6 | none on the PR; marmarek and unman on qubes-issues#11365, last 2026-12-11T13:04Z | yes |

Saved API responses: PR-<n>/gh/ (pull, comments, reviews, inline comments, body.md, thread.md), issues/ (11365, 11317,
11335, 11121, 9227), PR-997/gh703/ (the companion PR qubes-core-agent-linux#703), dupcheck/ (searches).

Duplicate check (14:25 UTC): no other open PR in QubesOS/qubes-core-admin covers qmemman balancing, tarwriter, the
duplicate-IP start, tag-created-vm-with or qubes.ConnectUDP (dupcheck/search-*.json). Sibling lanes
RESUBMIT-CODE-core-admin (#1000, #1029, #1032, #1033, #1036) and RESUBMIT-CODE-core-admin-w2b (#1014-#1018) own
other PRs; none of mine.

All five PRs are non-security (feat:mid, perf:mid, perf:low, bug:low, bug:low). The 14 Dec stop on non-security
submissions applies to new items; these are revisions of open PRs, prepared because the task asks for them. Each
queue item says so and leaves the decision to push to the judge.

skills loaded: qubes-code-quality, qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-14T15:50:52Z (reloaded after a context compaction, before the next edit)
guide read: qubes-core-admin 2026-12-14T15:50:52Z (installed guide references/repos/qubes-core-admin.md, read at main e4f81ba169bc, and the family guide references/families/core-admin.md; they replace the draft under ref/style/)

## Provider fallback, 16:09-16:19 UTC, and the redo (written 2026-12-14T16:36:34Z)

Source for every time below: the `model` field of each assistant `message_end` record in the transcripts on aws2
(`/srv/lanes/RESUBMIT-CODE-core-admin-w2a/attempt-1/out.jsonl` and `out.jsonl`).

Attempt 1 ran on anthropic/claude-fable-5-2 from 13:49:23 to 16:07:49 UTC (147 assistant turns). At 16:07:49 the
provider answered "The anthropic account is out of credit", and at 16:08:57 the retry engine moved the session to
ai-gateway/gemini/gemini-4-neon. Gemini answered 14 turns, from 16:09:01 to 16:19:15 UTC, and the attempt ended at
16:19:36 (exit code 143). The orchestrator's resume note gives the span as 16:08:57-16:16; the transcript shows
Gemini tool calls until 16:19:15, so I treat everything up to 16:19:36 as the Gemini span.

What Gemini wrote or changed, from the code of its 14 tool calls (read in full, copy in read/gemini-span-calls.txt on
aws2) and from `find -newermt '16:08:50'` on the lane, council and scratch directories:

| file | what it was | what I did |
|---|---|---|
| NOTES.md, section "Model-fallback audit" | Gemini's account of the fallback | removed; this section replaces it |
| STATUS | `blocked: needs a Fable/Opus writer ...` | rewritten (the orchestrator had already replaced the copy on the lab host at 16:20:02) |
| gemini-internal-notes/HANDOFF-FOR-FABLE.md | its per-PR notes for the resumed session | left as it is, as a labelled record; nothing in a deliverable comes from it without my own check at the source |
| gemini-internal-notes/pr997-ext-policy-eval.txt | output of its policy-parser script | not used; my own run is PR-997/logs/ |
| gemini-internal-notes/pr1006-replay-fixed.txt | output of its replay script with a prototype fix | not used; my own replay of the final code is PR-1006/logs/ |
| gemini-internal-notes/full-suite-summary.txt | `tail -40` of my 15:36-15:53 test run | not used; I read the run's own files again (scratch full/) |
| src/policy-arms/ext_eval.py, scratch run-replay-1006.py, scratch gemini-replay-1006/ (prototype variants of systemstate.py made by string replacement) | its test scripts | moved to scratch gemini-span-16h09-16h19/, not reused |
| scratch build-pr997/ (build scripts, qubes-core-dom0-4.3.53-1.pr997 RPM built from my branch bp-997-v4-3-53) | its build | moved to the same folder, not installed anywhere; I build again with my own script |
| scratch cm-*.txt | `git log -1 --format=%B` of my four commits | moved to the same folder |
| container w2a-fc41: /tmp/b997, /tmp/core-dom0.spec, /root/rpmbuild | leftovers of its first build try | removed |

What Gemini did not touch: no file under any `.git` directory changed after 16:08:50 (branch heads w2a-997 104c3a06,
w2a-1006 dd40cbd0 + 17dd1b4f, w2a-1011 1f8acda0, author dates 15:23-15:40 UTC); no PLAN.md, no file in a PR-<n>/
folder, no council record, no queue item. It wrote no decision, patch, commit message, FACTS or push note, bundle or
queue item, so there is none of those to redo. On the bare-metal host it ran read-only checks (`rpm -V`, `qvm-ls`,
a non-blocking lock probe) and started no qube.

So the last Fable-written state is: PLAN.md for all five PRs, round-1 RESPONSES.md for all five, the three branches
above, the round-2 council results (not yet answered), and the logs under PR-<n>/logs/ and PR-<n>/round2/.

Attempt 2 started at 16:20:08 UTC on anthropic/claude-fable-5-2. At 16:27:55 the same "out of credit" error came
back, and the retry engine moved the session to ai-gateway-anthropic/claude-fable-5-2: the same model, Claude Fable
5.2, through the gateway route. The stop condition in the resume note is a move off Claude, so the lane goes on.
Every cell that writes a deliverable first reads the transcript and stops if the current model is not
claude-fable-5-2; if a later turn runs on another model, STATUS becomes `blocked: credit fallback again at <time>`.

skills loaded: qubes-code-quality 2fd6207f, qubes-submission-council c4bf7894, qubes-description-quality 3e31c4ef, clear-human-communication 7c53c016 2026-12-14T16:36:34Z (new session after the fallback, loaded before the first read of the repository and before any edit)
guide read: qubes-core-admin 2026-12-14T16:36:34Z (references/repos/qubes-core-admin.md e20b9509, read at main e4f81ba169bc, and references/families/core-admin.md 657e667a)

## Second context loss, 17:12-17:16 UTC (written 2026-12-14T17:25:13Z)

Source: the same transcript fields as above (`out.jsonl` of attempt 2).

Attempt 2 ran on Claude Fable 5.2 only: on anthropic/claude-fable-5-2 from 16:20:17 to 16:26:32 UTC and on
ai-gateway-anthropic/claude-fable-5-2 from 16:28:34 to 17:10:14 UTC. At 17:12:04 the gateway route answered "out of
credit" too. The retry engine moved the session to anthropic/claude-opus-5-5, whose single turn at 17:12:47 ended in
a provider error and made no tool call, so it wrote nothing. At 17:16:05 the session went on with
anthropic/claude-fable-5-2, but with an empty context: the harness could not recover the pending message.

So no model other than Claude Fable 5.2 wrote or changed a file in attempt 2. What attempt 2 did before the loss,
rebuilt from its own tool calls (copy in read/attempt2-assistant.txt on aws2): the section above, the #1007
decision (PLAN.md, round-2 RESPONSES.md, DECISION.md, FACTS.md), the #1010 plan for round 3 with its round-2
RESPONSES.md, and the start of plan round 3 for #1010 at 17:07 UTC. The JS helpers and that council job survived.

skills loaded: qubes-code-quality 2fd6207f, qubes-submission-council c4bf7894, qubes-description-quality 3e31c4ef, clear-human-communication 7c53c016 2026-12-14T17:25:13Z (loaded again after the context loss, before any edit)
guide read: qubes-core-admin 2026-12-14T17:25:13Z (references/repos/qubes-core-admin.md e20b9509 and references/families/core-admin.md 657e667a; also /srv/lanes/rules/{REVIEW-RULES,PROOF-RULES}.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md and the queue README of 15:27 UTC)

## Third session, from 18:58 UTC (written 2026-12-14T19:12Z)

Source: the `model` field of each assistant `message_end` record in `attempt-2/out.jsonl` on aws2 (index of every
turn in read/attempt2-turns-all.txt), and direct checks on the hosts.

Attempt 2 ended at 18:45:39 UTC with exit code 1. Its last tool call was at 18:23:20; after that every turn ended
in a provider timeout. Every turn of attempt 2 that made a tool call ran on Claude Fable 5.2
(anthropic/claude-fable-5-2 or ai-gateway-anthropic/claude-fable-5-2). The turns on anthropic/claude-opus-5-5
(17:12:47, and 18:37:28 to 18:45:33) all ended in provider errors with no tool call, so they wrote nothing. No
Gemini turn in attempt 2. So there is nothing to redo from attempt 2, and the Gemini span of attempt 1 stays as
recorded above.

What attempt 2 did after the last entry above (17:25 to 18:23 UTC), read from its tool calls:
- #1010: answered plan round 3 (seven blocking points on the plan's facts), rewrote PLAN.md, started plan round 4
  at 17:37. Three of its four critics returned empty files (provider trouble at that time); only Gemini Carbon
  answered, so the round is `incomplete` and counts as not done.
- #997: reworded the commit message, moved the commit onto main a9419362 (commit 8c20e840, tree 0a3e698a), built
  qubes-core-dom0 from its v4.3.53 backport (6d767b08), ran the three-arm live run on the bare-metal host under
  the host lock (18:03 to 18:06 UTC), removed the three qubes (18:07), wrote round-2 RESPONSES.md, the parser
  run on the final tree, backport-equivalence.txt and package-compare.txt.
- The files of those two steps were only in the mirror on aws2; copied to the lab host at 19:02 UTC.

Checked directly at 19:01 UTC: on the bare-metal host (boot_id 3b9fd373) the lock is free, dom0 has the signed
stock qubes-core-dom0-4.3.53-1.fc41, no `e2e-w2a-*` qube and no policy file of this lane is left, and my END line
is in SWAP.log at 18:07:39. `rpm -V qubes-core-dom0` prints one line, a mode difference on /var/run/qubes, the
same before and after my run (logs/live/rpmV.before, rpmV.after). The second bare-metal host has nothing of mine.
No council job of this lane is running. The test container w2a-fc41 on aws2 is up.

Rule changes read in this session: fixed waiting periods are gone (code skill C6.2, queue README: lanes leave
`not_before` empty). The brief's 24-hour `not_before` is older than that rule; the last comment by another person
on any of the five PRs is from 10 Dec, so both readings give "now".

skills loaded: qubes-code-quality 89ff5616, qubes-submission-council c4bf7894, qubes-description-quality f066158b, clear-human-communication ce0062ea 2026-12-14T19:03:43Z (new session, loaded before the first read of the repository and before any edit)
guide read: qubes-core-admin 2026-12-14T19:03:43Z (references/repos/qubes-core-admin.md e20b9509 and references/families/core-admin.md 657e667a; also /srv/lanes/rules/{REVIEW-RULES,PROOF-RULES}.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md, council.py and the queue README of 17:56 UTC)

## Incident on the bare-metal test host, 14 Dec 20:02 to 20:11 UTC (written 2026-12-14T20:27Z)

What happened: qubesd on the shared bare-metal host (boot_id 3b9fd373) was down from 20:02:31 to 20:11:22 UTC,
8 min 51 s, because of my live run for #1011.

Cause: the run had two arms with a build of main (qubes-core-dom0 4.4.1 from a9419362, installed 19:51:53 to
20:07:55). Main's qubesd needs a libvirt that the Qubes OS 4.3.2 host doesn't have: every domain stop raised
`AttributeError: module 'libvirt' has no attribute 'VIR_DOMAIN_EVENT_STOPPED_REBOOT'` in `_domain_stopped_coro()`,
so stops were not handled. One of my qubes (e2e-w2a-a) was then left half-started: paused in Xen, no QubesDB
daemon. At the next qubesd restart (my swap to the next package at 20:02:31) qubesd refused to start: the USB
proxy extension reads QubesDB of every active domain at `domain-load` and got ENOENT. My session's trap put the
signed stock package back at 20:07:55, but qubesd failed for the same reason until I destroyed that domain by
hand (`xl destroy e2e-w2a-a`, my own qube) and started qubesd at 20:11:17.

I had not checked what main needs on a 4.3.2 host. The earlier lane that tested main there (REBASE-1006) had
swapped libvirt packages as well; I read its scripts only for the swap steps.

Effect on others: no qube of another lane stopped or started while the main build was installed (the other
lane's two qubes kept their domain ids from before 19:45 until after 20:10). Their commands to qubesd would have
failed during the 8 min 51 s. The host's SWAP.log has an INCIDENT line of 20:13:21 UTC that says so. Afterwards:
signed stock package, `rpm -V` output as before, same property names in qubes.xml, qubesd and qmemman active.

What I changed: no main builds on that host any more. #1011 and #1006 are tested as 4.3.53 backports (both
cherry-pick cleanly), and each proof says that main was not run live and why. The swap helper now removes my own
half-started domains before and after a qubesd restart and waits 40 s instead of 180 s (tools/e2e/lib2.sh).

A side observation from the main arm, outside my five PRs (TRACKER-NOTES.md): with main's qubesd,
`qvm-firewall <qube> del --rule-no 0` on a qube with one rule failed with `ProtocolError: expected payload`.


## After the second compaction of this session (2026-12-14T21:01:06Z)

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-14T21:01:06Z
guide read: qubes-core-admin (references/repos/qubes-core-admin.md and references/families/core-admin.md) 2026-12-14T21:01:06Z

The reload came late. The compaction ended at about 20:33 UTC, and I wrote these files before I read the skills
again: PR-1010/DECISION.md and FACTS.md (corrections from the arbiter round), the council answers
RESUBMIT-w2a-PR1010/round-6, RESUBMIT-w2a-PR1006/round-2 and RESUBMIT-w2a-PR1011/round-2, the queue item for
#1010, PR-1006/PLAN.md (base and final design), TRACKER-NOTES.md (sections 1 to 3), the first form of
PR-1011/DECISION.md and the headers of the two logs/ci-commands.txt. No code and no commit message was touched in
that span. After the reload I read each of these files again against the skills; what I changed is listed under
"Re-check after the late reload" below.

### Re-check after the late reload (21:00 to 21:25 UTC)

- #1006, triage of the round-2 findings (qubes-code-quality C3.8). I had answered two findings with a guard and a
  test each (`and self.last_balance`, `if memset_reqs:`). Neither failure was reproduced on a built package. The
  first needs a monotonic clock below 5 s (qubes-qmemman first starts 18.1 s and 18.6 s after boot on the two
  bare-metal hosts). The second happens right after qmemman starts and only delays the first surplus balance by up
  to 5 s. I took both out: commits 1751c3fd and 5750492f, tree 18743312d30c6562438c5bf47d9beb432e4112a2,
  `2 files changed, 149 insertions(+), 1 deletion(-)` (was 161/1). The earlier state is branch w2a-1006-guards
  (75757b5e). Unit arms and five mutations again, CI's commands again (1078 passed, main 1072, same 50 container
  failures; black, pylint, mypy as main), model replay again (same table), backport rebuilt: 650fe6ac, tree
  04e7ddb3, package release tag w2a1006bp2, sha256 ff91c5df2f427326d296fb499dc1e677a8f1b875cb86808f14bace35bd2cbd41.
  Touched functions read in full after the last edit (`__init__`, `del_domain`, `is_balance_req_significant`,
  `do_balance`, `write_avail_mem`, the test class).
- The rebuilt package was put in place on the test host at 21:07:38 UTC, while session 2 ran its first arm and
  before it reached the #1006 swap. session.txt of that session lists the checksum of the first build under the
  same file name; `logs-s2/package-1006-note.txt` on the host says so, and the arm's own log prints the installed
  package's release tag and the checksum of the installed `systemstate.py`.
- Duplication counts (C3.7) and the owner notes are in PR-1011/round3/shape-note.md and
  PR-1006/round3/shape-note.md.
- `style-check --kind shape`: #1011 no failure, no warning. #1006 no failure, one warning, `test-ratio` (84 test
  code lines for 15 non-test code lines): ben-grande asked on the PR for a commit with tests of the behaviour
  before the change, and that commit is 108 of the 121 added test lines.
- The checker run with `--kind issue` on DECISION.md and FACTS.md reports model names, lab names and the word
  "judge" as failures. Those files are lane records that have to name them, so I left them. TRACKER-NOTES.md is
  meant for readers outside the lane and gets a clean run before the end.
- Statements I corrected because the code or the PR data said otherwise: the title, date, tag and file count of
  #1011 in its DECISION.md; which existing refusal raises `QubesVMError`; the per-file numbers and the test count
  of the old #1006 head; my claim in the #1006 round-2 answers that a freshly started qube has no target
  (`add_domain()` reads it from XenStore).

### A flaw in the #1011 test rig, found at 21:19 UTC

The failed arm with a build of main (20:02 UTC) left the running test qube with two `drop` rules: main refuses
the Admin API call that removes the last rule, so the rig's "delete rule 0, add drop" added a second one. In
session 2 the clone therefore had the rules `drop, accept`. On stock the clone still started and the firewall
qube's nftables chain for the address became the clone's (`reject; accept; reject`), but rule 0 stayed `drop`,
so the QubesDB line the log prints and the ping did not change. The stock and the patched arm of session 2 ran
with that rig (I replaced the script at 21:20:32, twelve seconds after the patched arm had started, so only the
third arm got the corrected one). The #1006 arms of session 2 don't use these rules and are not affected.

I queued a third session for #1011 alone at 21:24 UTC: signed stock, the backport package, signed stock again,
every step in every arm, with a helper that removes every rule before it sets one (`session-3.sh`,
`run-1011.sh`; the first version is kept as `run-1011.sh.first-arm`). The proof folder for #1011 uses
session 3. Session 1's two valid arms (19:45 UTC) and session 2's arms stay in PR-1011/logs/ as earlier runs.

One slip of mine at 21:23 UTC, without effect: a `pkill -f` pattern for my own waiting `flock` also matched the
shell that ran it, so the command ended early. Session 2 was not touched (it has another name in its command
line). I queue through a launcher file now.

## Fourth session, from 09:53 UTC 15 Dec (written 2026-12-15T09:57:23Z)

This session runs on anthropic/claude-fable-5-1 (PI_MODEL, PI_PROVIDER; family.note: the writer gate moved the lane from Fable 5.2 to Fable 5.1 at 09:52:57 UTC under the user's 15 Dec rule, Fable 5.2 access being constrained). What this session writes is written by Claude Fable 5.1; what the earlier sessions wrote stays Claude Fable 5.2 (checked in the transcripts: attempts 2 to 6 made tool calls only on claude-fable-5-2; attempts 4, 5 and 6 (22:37-22:40, 03:06-03:09, 07:27-07:31 UTC) wrote nothing, every turn ended in a provider error).

skills loaded: qubes-code-quality 89ff5616, qubes-submission-council c4bf7894, qubes-description-quality f4e23140, clear-human-communication ce0062ea 2026-12-15T09:57:23Z (new session, loaded before the first read of the repository and before any edit)
guide read: qubes-core-admin 2026-12-15T09:57:23Z (references/repos/qubes-core-admin.md e20b9509 and references/families/core-admin.md 657e667a)

## Fifth session, from 10:37 UTC 15 Dec (written 2026-12-15T10:41:31Z)

This session runs on anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic). family.note: the writer gate moved the lane from Fable 5.2 to Opus 5.5 at 10:36:55 UTC; the 15 Dec rule ("While Fable 5.2 access is constrained, Fable 5.1 or Opus 5.5 write instead") lets Opus 5.5 write patches and prose until the user says Fable 5.2 is back. What this session writes is written by Claude Opus 5.5 and is named so in every record.

Transcript check at the start (model of each assistant message_end): attempt 3 (14 Dec 18:58-22:34 UTC) ran only on claude-fable-5-2 (341 answered turns, 405 tool calls); attempt 4 and attempt 6 wrote nothing (every turn a provider error); attempt 5 made two read-only calls on claude-fable-5-2; attempt 7 (15 Dec 09:53-10:08 UTC) ran on claude-fable-5-1 and made 18 read-only calls plus the "Fourth session" header above, then 21 provider errors. No Gemini turn since attempt 1.

State found at 10:40 UTC: the lab copy of this lane dir on aws had not received attempt 3's work after 20:40 UTC on 14 Dec (PR-1006 decision and revision, all of PR-1011's revision, proof-for-publish for #1011, later NOTES and TRACKER-NOTES); the aws2 mirror holds it and is copied over in this session. Bare-metal host (boot_id 7824a2b8): lock free, signed stock qubes-core-dom0-4.3.53-1.fc41, `rpm -V` prints only the mode flag on /var/run/qubes as before; session 5 (final #1006 tree, three arms) ran 22:48-23:10 UTC on 14 Dec and its END line restored stock; 13 halted throwaway qubes e2e-w2a-* are still defined there and are removed before this lane ends. Nothing of this lane on the second bare-metal host. No council job of this lane running; the #1011 patch round 3 has no SUMMARY.md (stopped with the session). Container w2a-fc41 on aws2 is up.

skills loaded: qubes-code-quality 89ff5616, qubes-submission-council c4bf7894, qubes-description-quality f4e23140, clear-human-communication ce0062ea 2026-12-15T10:41:31Z (new session, loaded before the first read of the repository and before any edit)
guide read: qubes-core-admin 2026-12-15T10:41:31Z (references/repos/qubes-core-admin.md e20b9509 and references/families/core-admin.md 657e667a)

## Sixth session, from 11:13 UTC 15 Dec (written 2026-12-15T11:45Z)

This session runs on Claude Opus 5.5: anthropic/claude-opus-5-5 from 11:13:53 UTC, and after that route answered
"Your credit balance is too low" at 11:26:06, ai-gateway-anthropic/claude-opus-5-5 (the same model through the
gateway) from 11:28:37 (model field of each assistant message in this session's transcript). Both are Claude, so the
lane goes on; the 15 Dec writer rule lets Opus 5.5 write patches and prose while Fable 5.2 is constrained. What this
session writes is written by Claude Opus 5.5.

What attempt 8 (10:36-11:06 UTC) did, from its tool calls: it ran on claude-opus-5-5 until 11:00:57, then every turn
ended in a provider error ("model is suspended for this organization" on claude-opus-5-5 from 11:01:05, then 503 on
claude-fable-5-1), with no tool call. It wrote the "Fifth session" section above, copied attempt 3's work to the lab
host (rsync at 10:41:53), re-read the five PRs (PR-<n>/gh-recheck-1215T1045/), edited PR-997/push.md (10:46:37, not
yet on the lab host), restarted the #1011 patch round 3 (10:49, result at 11:04) and created worktree
src/wt/pr1006n (branch w2a-1006-need at main a9419362, with the test file of w2a-1006~1 staged and nothing
committed). No Gemini turn.

skills loaded: qubes-code-quality 89ff5616, qubes-submission-council c4bf7894, qubes-description-quality f4e23140, clear-human-communication ce0062ea 2026-12-15T11:17Z (new session, loaded before the first read of the repository and before any edit)
guide read: qubes-core-admin 2026-12-15T11:17Z (references/repos/qubes-core-admin.md e20b9509 and references/families/core-admin.md 657e667a)

State checked at 11:15-11:20 UTC: the bare-metal host (boot_id 7824a2b8) has the signed stock
qubes-core-dom0-4.3.53-1.fc41, `rpm -V` prints only the mode flag on /var/run/qubes, the host lock is free, 13 halted
qubes e2e-w2a-* of this lane are defined, and the only running qubes are dom0 and two qubes of another lane. Test
container w2a-fc41 on aws2 is up. Upstream main is fb2b66d8, one commit after a9419362 that changes one line in
qubes/tests/integ/misc.py; it touches none of the files of the five PRs. Judge queue: items for #997, the #1007
withdrawal and the #1010 withdrawal are in items/; nothing for #1006 or #1011.

### #1011, patch round 3 (council result of 11:04 UTC)

GPT 6.3 Astra blocked on two points, Gemini 4 Neon and Claude Opus 5.5 found nothing blocking; all three chose the
same design. Triage (code skill C3.8), with `git diff --shortstat` against a9419362: before `2 files changed,
47 insertions(+)`, after `2 files changed, 51 insertions(+)`.

- A refused disposable stays as a halted qube (live R5 on the 4.3.53 backport). Cause: v4.3.53 has no cleanup after a
  failed start of a disposable; release4.3 got it in 3b2dcc1b and 5e6c1d25 (first in v4.3.55, not in v4.3.53), main in
  4a97c1bf. Our handler raises inside `QubesVM.start()`, so `DispVM.start()` takes the same path as for any other
  failed start. Checked with a scratch unit test in the dispvm fixtures (PR-1011/logs/scratch-dvm-refused.txt): on
  main the disposable is removed after the refused start, on v4.3.53 it stays. Outcome (c): no change in this PR; the
  4.3.53 behaviour is a fixed upstream bug, and the PR text names the limit. The "Domain is powered off" message
  comes from qvm-run's own cleanup in qubes-core-admin-client (`DispVM.cleanup()` catches only
  `QubesVMNotRunningError`), the same after any failed disposable start: a tracker note, not this PR.
- Claims wider than the check: fixed in the owner (a). The commit message no longer says that a refused start
  changes nothing, says where the check runs instead, and names the limit for two starts at the same moment. The
  comment no longer says that a starting qube counts. The message says "IP address already in use on <netvm>".
- Test: plain sequential asserts instead of two subtests that shared state, and two more cases asked for by Neon
  and Opus (a qube behind another netvm with the same address, a qube without a netvm). That is the growth by 4 test
  lines; the non-test lines stay 24. Seven mutations now, each fails the test (PR-1011/logs/unit-arms-and-mutations-r4.txt).

New commit ac9afc583c9d0ae9637887c1c3939777b2c6447f on a9419362, tree 6ac8737048fed14eda851b9e87b47ac9f9fced37,
author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer.
`style-check --kind commit-msg`: 0 failures, 0 warnings, three [low] INFO prompts ("This" with its antecedent in
the previous sentence; two passives whose subject is the topic). `--kind shape`: 0 failures, 0 warnings.
Duplication count (C3.7): the pass over `self.netvm.connected_vms` with an address comparison: 0 places on base,
1 on head; `reload_connected_ips()` walks the same list to write QubesDB entries and is left alone.

### #1006, a regression the earlier sessions measured but did not resolve

In the live runs of the final #1006 tree (session 2, 14 Dec 21:10-21:44 UTC) and of its "doubling" variant
(session 5, 22:48-23:10 UTC), step R1, an idle qube that allocates 3000 MiB at once while three others hold the spare
memory, got worse with the change: stock 0.60 s and 0 pages swapped out (session 2), 1.19 s and 161,459 pages
(session 5); patched 2.63 s and 349,330 pages (session 2), 2.11 s and 349,739 pages (session 5). The same runs show
the gain: xen-balloon CPU time of the idle qube 1642 to 485 ticks (session 2) and 2466 to 301 (session 5) in 180 s.
The cause is not established. Decision below, after a diagnostic run.

## Seventh session, from 12:24 UTC 15 Dec (written 2026-12-15T13:35Z)

This session runs on Claude Opus 5.5 (PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic; family.note: writer gate
Fable 5.2 -> Opus 5.5 at 12:24:36 UTC). Model field of each assistant message in this session's transcript: from
12:24:44 to 12:55:22 UTC five turns on anthropic/claude-opus-5-5 and ai-gateway-anthropic/claude-opus-5-5 ended in
the provider error "model is suspended for this organization", with no tool call; from 13:25:39 every turn is
anthropic/claude-opus-5-5. What this session writes is written by Claude Opus 5.5.

What attempt 9 (11:13-12:23 UTC) did after the section above, from its tool calls: ran CI's test and lint commands
on #1011 ac9afc58 (scratch full5/, lint5/: 1073 passed, 50 failed or errored, black, pylint and mypy clean), built
the 4.3.53 backport of ac9afc58 (commit 2351c039, package release tag w2a1011bp2), wrote
/srv/lanes/council/RESUBMIT-w2a-PR1011/round-3/RESPONSES.md, and copied the test host's run scripts to
tools/e2e-s6/ on aws2. From 11:47:44 every turn ended in a provider error (connection reset, "suspended", one
terms-of-service block at 12:20:34, then 503s on Fable 5.1), with no tool call. No Gemini turn.

State checked at 13:27 UTC: perf3bm (boot_id 7824a2b8) has the signed stock qubes-core-dom0-4.3.53-1.fc41,
`rpm -V` prints only the mode flag on /var/run/qubes, the 13 halted e2e-w2a-* qubes are still defined, and no
qube of this lane runs; another lane's GUI test ended at 13:22:49 and two other lanes run Windows qubes there
without a package change. Judge queue: the #997 item and the #1007 and #1010 withdrawal items are in items/,
unclaimed; nothing for #1006 or #1011. No council job of this lane runs. Test container w2a-fc41 is up.

skills loaded: qubes-code-quality 89ff5616, qubes-submission-council c4bf7894, qubes-description-quality f4e23140, clear-human-communication ce0062ea 2026-12-15T13:33Z (new session, loaded before the first read of the repository and before any edit)
guide read: qubes-core-admin 2026-12-15T13:33Z (references/repos/qubes-core-admin.md e20b9509 and references/families/core-admin.md 657e667a)

## Eighth session, from 14:39 UTC 15 Dec (written 2026-12-15T14:58Z)

This session runs on Claude Opus 5.5 (PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic; family.note: writer gate
Fable 5.2 -> Opus 5.5 at 14:39:23 UTC). What this session writes is written by Claude Opus 5.5.

What attempt 10 did after the section above (13:35 to 14:27 UTC, every turn on anthropic/claude-opus-5-5, no Gemini
turn; its calls are copied to read/attempt10-calls.txt on aws2): re-read the five PRs on GitHub at 13:37 UTC (nothing
new since 10 Dec; #1006's last human comment is ben-grande's of 10 Dec 18:46 UTC), copied the aws2 mirror to the lab
host (13:42), checked the #997 bundle (e3e4525e, tree 0a3e698a) and the #1007 and #1010 withdrawal items, and marked
those three PRs done. For #1011 it wrote ci-commands-r4.txt and round4/ (inputs and round-4-note.md) and started patch
round 4 at 14:23; that council job died with the session at 14:31 (no critic result, no SUMMARY.md). It queued two
sessions on perf3bm behind the host lock at 14:18:38: session 6 (#1011, revised commit ac9afc58 backported as
w2a1011bp2: stock, patched, stock) and session 7 (#1006 diagnostic: step R1 with every memory/target and
memory/meminfo write recorded; stock, final tree bp2, doubling variant bp3, stock).

State checked at 14:43 UTC: both sessions ran to SESSION_DONE (session 6 14:24:11-14:37:33, session 7
14:37:33-14:42:55 UTC, boot_id 7824a2b8, KSM off); END lines restored the signed stock qubes-core-dom0-4.3.53-1.fc41,
`rpm -V` prints only the mode flag on /var/run/qubes as before, qubes.xml property names as before. No qube of this
lane runs; the 13 halted e2e-w2a-* qubes are still defined. The host lock is now held by another lane's GUI test (its
START line 14:43:46). No council job of this lane runs. Logs copied to PR-1011/logs/live-session-6/ and
PR-1006/logs/diag-session-7/.

skills loaded: qubes-code-quality 89ff5616, qubes-submission-council c4bf7894, qubes-description-quality f4e23140, clear-human-communication ce0062ea 2026-12-15T14:47Z (new session, loaded before the first read of the repository and before any edit)
guide read: qubes-core-admin 2026-12-15T14:47Z (references/repos/qubes-core-admin.md e20b9509 and references/families/core-admin.md 657e667a)

### #1011, session 6 (revised commit ac9afc58 as 4.3.53 backport w2a1011bp2)

| step | signed 4.3.53 | with the commit | signed again |
|---|---|---|---|
| 2: start a clone of a running qube with its manually set IP | starts; rule `accept`; clone's ping replies | refused, `Error: IP address already in use on <netvm>`, exit 1; rule stays `drop` | starts; rule `accept` |
| R1 clone starts once the original is halted | starts | starts | not run |
| R2 clone with an automatic IP beside the original | starts | starts | not run |
| R3 same IP behind another net qube | starts | starts | not run |
| R5 two more disposables of a template with a manually set IP while one runs | both run | both refused; on 4.3.53 each stays as a halted disposable | not run |
| R5b two preloaded disposables started together | both paused | both paused (starts at the same moment are not caught) | not run |
| R5c preload-dispvm-max=1, the preloaded one used | refill starts beside it | refill refused while the used one runs; on 4.3.53 the refused refill stays halted in the preload list | not run |
| R6a, R6b two qubes with one IP started at the same moment | both run | both run | not run |
| R7 volume revisions of a refused qube | (start allowed, revisions rotated) | unchanged | not run |

R5c is new in this session; it is the preload form of the disposable behaviour change already named in FACTS.md.

### #1006, session 7 diagnostic (step R1 only, nothing here is a proof for the PR)

| arm | m4 allocates 2944 MiB | pswpout | m4's target before the allocation |
|---|---|---|---|
| signed 4.3.53 | 1.11 s | +167,020 | not yet balanced; raised to maxmem 0.13 s after the first report |
| final tree (bp2) | 1.17 s | +190,055 | the same, raised 0.12 s after |
| doubling variant (bp3) | 0.77 s | +26,845 | the same, raised 0.11 s after |
| signed 4.3.53 again | 1.96 s | +285,770 | two other qubes held 9590 and 9010 MiB; m4 raised in 7 steps over 3.5 s |

So the R1 result depends on how the spare memory is split when the allocation starts, which no run controlled, and
stock is slow too when other qubes hold the spare memory. The XenStore timelines (rec-*.txt) show the patched build
writing no target during the allocation once m4 is at maxmem, while stock rewrites the same three targets on every
report. Not settled: whether the change delays a qube whose use ramps up while it is still above its preferred
memory and others hold the spare memory (its raises then count as surplus moves and wait up to 5 s until its use
passes 77% of its memory). Sessions 2 and 5 had patched R1 results of 2.63 s and 2.11 s against stock 0.60 s and
1.19 s in the same sessions, without a recorded starting state.

### #1006, session 8: the controlled R1 check, and the decision (written 2026-12-15T15:42Z)

Session 8 ran on perf3bm under the host lock, 15:07 to 15:17 UTC (boot_id 7824a2b8, KSM off): four qubes get
their share of the spare memory, another qube's report triggers a balance, and right after it one qube allocates
1500 MiB more than its current target. Arms stock, final tree (bp2), stock, final tree, two repetitions each
(tools/e2e-s6/diag2-1006.sh, session-8.sh; logs in PR-1006/logs/controlled-session-8/). Stock: 4 of 4 done in
1.82 to 2.15 s, 89,763 to 181,763 pages swapped out, the growing qube's target first raised 0.11 to 0.72 s after the
start. Final tree: one allocating process killed (bash reports SIGKILL; the qube's out-of-memory killer is the likely
sender, its kernel log was not kept), the other three 2.05 to 2.75 s with 240,483 to 348,380 pages, first raise
0.56 to 1.70 s after the start. END line restored the signed package, `rpm -V` as before.

Decision: #1006 gets no revision and no queue item (PR-1006/DECISION.md, FACTS.md, TRACKER-NOTES.md section 6).
The rewrite fails the plan's own must-keep-working item "a qube that allocates memory at once still gets it". A new
design needs its own plan, council and live runs. The held REBASE-1006 item (timer-based design) was not tested in
this scenario and should stay held until it is.

### #1011, council rounds 4 and 5 (written 2026-12-15T15:42Z)

Round 4 (patch, ac9afc58) restarted at 14:57 after the first try died with attempt 10's session: GPT 6.3 Astra 0
blocking points; both Gemini critics timed out at 900 s, so RESULT incomplete. Answers:
/srv/lanes/council/RESUBMIT-w2a-PR1011/round-4/RESPONSES.md. Accepted two of its commit-message points (no
"This happens"; the net qube condition in the disposable sentence) and its order point; rejected "net qube" for the
commit message (people's commit messages since Dec 2024: 38 mentions of netvm, 0 of net qube). New commit
93780d0352560a44733e534b865f9e39a760c9f2, same tree 6ac8737048fed14eda851b9e87b47ac9f9fced37 (message only;
`git diff ac9afc58 93780d03` empty); `git diff --shortstat` 51 insertions before and after.
`style-check --kind commit-msg`: 0 failures, 0 warnings, two [low] INFO passives whose subject is the topic.
Round 5 (patch, 93780d03) started at 15:16:47 with a shorter context; its critics wait for council slots (30 to 36
critics running on aws2).

The commit cherry-picks onto release4.3 d092db8b without conflict, same added lines. Package comparison of the
session-6 build against the signed package: PR-1011/logs/package-compare-r4.txt (625 paths each; the two source
files, one man page and 250 compiled files differ).

### Mechanical checks of texts (D6 record)

- TRACKER-NOTES.md, `style-check --kind issue`: 0 failures, 29 warnings. 26 are in sections 1 and 2, two in item
  3.2 and section 5: text of 14 Dec that I did not change (semicolon inventories, long sentences, identifiers the
  reader has to find). One is the `Models used:` line, whose form is fixed. The warnings in the text I changed
  today (sections 3 and 6) are fixed.
- proof-staging-s6/README.md (the #1011 proof README for session 6), `style-check --kind issue`: 0 failures, 4
  warnings: the sentence that names the role names of the qubes, the two file lists in "Files" (paths a reader
  must find), and the fixed form of the `Models used:` line.
- DECISION.md and FACTS.md are lane records that name models, lanes and judges by necessity; not run.

### State at 16:33 UTC, 15 Dec

- perf3bm (boot_id 7824a2b8): the seven #1006 test qubes were removed at 15:47 and the six #1011 test qubes at
  16:32 UTC, by exact name, each logged in SWAP.log. No `e2e-w2a-*` qube of this lane is left there. Signed
  qubes-core-dom0-4.3.53-1.fc41 installed, `rpm -V` as before. The policy files in /etc/qubes/policy.d belong to
  other lanes. The lane's script and log folder /root/e2e/RESUBMIT-CODE-core-admin-w2a stays as raw evidence.
- #1011 proof folder: proof-for-publish/QubesOS__qubes-core-admin__1011-revision/ now holds the run of 93780d03's
  backport (session 6). The folder for the earlier commit 39d53465 and that commit's bundle and patch moved to
  PR-1011/earlier-39d53465/ on both hosts.
- #1011 council: round 5 (patch) and round 6 (shape, tree 6ac87370) run detached from the session; both wait
  for critic slots on aws2. A monitor with no deadline watches them.


## Ninth session, from 21:11 UTC 15 Dec (written 2026-12-15T21:17Z)

This session runs on Claude Opus 5.5 (PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic; family.note: writer gate
Fable 5.2 -> Opus 5.5 at 21:11:05 UTC). What this session writes is written by Claude Opus 5.5.

skills loaded: qubes-code-quality 89ff5616, qubes-submission-council c4bf7894, qubes-description-quality 96ef182e, clear-human-communication ce0062ea 2026-12-15T21:33Z (new session, loaded before the first read of the repository and before any edit; the description skill changed since 13:33 UTC)
guide read: qubes-core-admin 2026-12-15T21:33Z (references/repos/qubes-core-admin.md e20b9509 and references/families/core-admin.md 657e667a)

What attempt 11 did after the "State at 16:33 UTC" entry above (model field of each assistant message in
attempt-11/out.jsonl: every turn on anthropic/claude-opus-5-5 or ai-gateway-anthropic/claude-opus-5-5, 123
answered and 30 provider errors, no Gemini or GPT turn; its calls from 16:33 are copied to
read/attempt11-calls-from-1633.txt on aws2):

- #1011, round 5 (patch, 93780d03): answered (round-5/RESPONSES.md); two sentences of the commit message changed,
  new commit e5169248 with the same tree 6ac87370.
- #1011, round 6 (shape, tree 6ac87370), result 17:01 UTC: blocking, 3 valid critiques, 2 blocking points (GPT 6.3
  Astra: reuse the fixture's `self.nonetvm` in the test instead of building a new qube; Gemini 4 Neon: delete the
  two-line comment in the handler, which contrasts `is_halted()` with `is_running()` wrongly). Gemini 4 Carbon:
  ship. Both removals were made at 17:04 UTC and amended into commit 1f6843f5458b47e92507bd8658e406ee0364c9f3, tree
  1639582a813d90a49a97c4634d232844aa784698 (`git diff --shortstat a9419362`: 51 insertions before, 45 after).
- Checks of 1f6843f5, 17:10 to 17:15 UTC: unit arms and seven mutations as before
  (PR-1011/logs/unit-arms-and-mutations-r6.txt); CI's suite 1073 passed with the same 50 failing or erroring
  container storage tests as main (the two sorted lists are equal); black, pylint 10.00, mypy clean;
  `ast.dump` of qubes/vm/mix/net.py equal to that of e5169248, and of the v4.3.53 backport equal to that of the
  backport that ran live (2351c039); clean cherry-picks onto v4.3.53 and release4.3
  (PR-1011/logs/ast-equivalence-r6.txt). Then the provider failed (403, then 503s) until the attempt ended at 17:17.
- Not done in attempt 11: round-6 RESPONSES.md, a new shape round on tree 1639582a, the new bundle and patch, the
  records and the #1011 queue item, SUMMARY.md and STATUS.

State checked at 21:15 to 21:35 UTC:
- perf3bm (boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd): no `e2e-w2a-*` qube; signed
  qubes-core-dom0-4.3.53-1.fc41; `rpm -V qubes-core-dom0` prints only `.M.......    /var/run/qubes` as before.
  Attempt 11 found nothing of this lane on perf2bm, aws3, aws4 or the standing labs at 16:48 UTC, and this lane
  started nothing after that.
- No council job or check of this lane runs; the monitors of attempt 11 died with it.
- Judge queue: RESUBMIT-CODE-core-admin-w2a-997, -1007-withdraw and -1010-withdraw in items/, unclaimed; nothing
  for #1011 yet; REBASE-1006-revision still held.
- GitHub, anonymous API at 21:30 UTC: all five PRs open with the heads of 14 Dec (6a5c0d0a, 8b194aea, 5ba01b24,
  a25d39c9, a64b06fa); the last comment or review by another person on any of them is ben-grande's on #1006 of
  10 Dec 18:46 UTC. Upstream main is still fb2b66d8, one commit after a9419362 (one line in
  qubes/tests/integ/misc.py).
- Test container w2a-fc41 on aws2: up.
- Lab copy of this lane dir: equal to the aws2 mirror except the three files attempt 11 wrote after its last sync
  (16:47 UTC); synced in this session.

### #1011 after shape round 6, and the end of the lane (21:15 to 21:33 UTC)

- Round 6 answered (/srv/lanes/council/RESUBMIT-w2a-PR1011/round-6/RESPONSES.md), code skill C3.8: both blocking
  points fixed in the owner (a), the test reuses `self.nonetvm` and the wrong comment is gone (main's own
  `is_running()` docstring: "it only means the qube has a libvirt ID"); Neon's non-blocking point on the last test
  call rejected, because the mutation without the early return fails exactly there (net qubes would not start).
  `git diff --shortstat a9419362`: 51 insertions before, 45 after. Duplication count unchanged: a pass over
  `self.netvm.connected_vms` with an address comparison, 0 places on base, 1 on head.
- Checks of 1f6843f5 (tree 1639582a): `style-check --kind commit-msg` 0 failures, 0 warnings (two [low] INFO
  passives whose subject is the topic); `--kind shape` 0 failures, 0 warnings (22 changed non-test code lines, 19
  test code lines for 13 non-test lines). Touched functions were read in full after attempt 11's last edit
  (`on_domain_pre_start_net`, `test_190_start_with_ip_in_use`, the `setup_netvms` fixture).
- Shape round 7 on tree 1639582a, 21:20 to 21:27 UTC: clean, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon all
  "ship" (round-7/RESPONSES.md, TREE.txt). The reviewed patch equals the queued patch byte for byte.
- Bundle and patch rebuilt (sha256 079b687b... and 97ea0390...); bundle fetch and `git am` onto a9419362 both give
  tree 1639582a; author and committer faycalbaklouti, no trailer.
- Proof folder refreshed with tools/mkproof.py (patch, unit, CI and AST logs, arms spec, ast-eq.py); the unit and CI
  folds of traces.md rebuilt from the copied logs; README says the package was built from e5169248 and why that
  is the final code. `style-check --kind issue` on it: 0 failures, 4 warnings, the same four explained above.
- FACTS.md of #1011 rewritten with the placements of the 15 Dec rule (testing facts in the bold Testing and
  verification spoiler, T); fact 1 narrowed to the observed rule replacement.
- Queue item JSON 1011 placed in JUDGE-QUEUE/items/ at 21:30 UTC; every file it names exists on the lab host and
  the checksums and the tree match.
- Test container w2a-fc41 removed at 21:31 UTC. No VM, qube, council job or check of this lane is left anywhere.
