# Round 1 responses (plan), author anthropic/claude-opus-5-5

The critic agrees with C. Changes are in the section "Decision after ben's request" of PLAN.md.

## Blocking

1. Affected version: **accepted.** `v4.3.54` is 271eeb6a (12 Dec 12:17); the #1005 merge 8c29e525 (12 Dec 19:00) is
   only in `v4.3.55` (d092db8b). `git merge-base --is-ancestor 8c29e525 271eeb6a` fails, against d092db8b it
   succeeds. PLAN.md now says 4.3.55; FINDINGS.md, the proof README, the PR text and the queue item are corrected
   the same way. fepitre's guivm tag commit b4afe92a is in 4.3.54, so that FINDINGS row stands.
2. Finding 2: **accepted.** Now the observation: six LVs named after the qube with it Halted after the cancelled
   start, three after a normal shutdown; the count doesn't say which LVs or why, and the start's failure handling
   doesn't stop storage for every stage even for ordinary exceptions. The cause claim is gone.
3. What ran: **accepted.** No A2 build ran. The section now names the two experimental backports (B1t, B2, neither
   with 0124bd1b), says which finding was seen on which, that I expect 0124bd1b to leave those paths as they are
   because it only changes how `respond()` ends, and compares only with signed 4.3.55 (the arm logs start with their
   `rpm -q` line; 4.3.53 isn't claimed). The protocol harness (`cancel_reply_check.py`), the adapted respond() diff
   and `run2.log` go into the proof folder. Also corrected while checking: on 4.3.55 the outside-destroy case and
   the late kill fail within a second with the qrexec agent error, not after the 60 s timeout (arm-B0v2 and arm-C
   timestamps); the proof page had this wrong too.
4. Paired job run on an exclusive machine: **rejected for now, with the reason, and the text narrowed instead.**
   No exclusive 4.3 machine is reachable: aws3 and e2e1 time out from this host, aws4's address answers with a
   different host key (so it isn't ours any more, or was rebuilt, and I won't accept the key), and the bare-metal
   machines are shared. Session 6 showed what a qubesd-stopped run does there: another lane's Admin API calls went
   to our test process and our cleanup destroyed its two domains (logged on that machine). openQA doesn't run
   release4.3 PRs by itself: #1005 got codecov and review comments but no openQA summary. So the PR's testing fold
   says exactly what ran on which package and that the job wasn't run as a whole, the PR doesn't call the job
   verified, and the queue item asks the posting judge to request an openQA run of the dispvm job on the PR. If the
   orchestrator gets an exclusive lab before posting, the same session script runs the job on both packages.

## Non-blocking

- Two routes to one cycle (finding 1): accepted; PLAN.md describes them as two routes, release4.3's through our
  `_domain_stopped_future` wait, main's through the lock in `remove_from_disk()`.
- Finding 3 within its window, main untested: accepted as written.
- Transport wording for ben: the reply says "the connection closes and the client gets an error, as on main". The
  harness shows EOF; qubesadmin's `_parse_qubesd_response(b'')` raises `QubesDaemonAccessError`, so the client
  reports an error by code. Kept; the reply was already final and marked ready when this round ended, and it
  claims nothing beyond EOF plus that code path.
- Lock scope: accepted; C is now described as waiting for a start before the membership check, for every caller.
- Two reproductions kept apart: accepted; the net qube scenario is described as the outcome that breaks the job
  (untracked running qube, three LVs), the openQA log as the evidence for the "in use" exception; the unit arms and
  the matching container failures are listed.
- Title and publication plan: accepted. Title "Wait for a start in progress in DispVM.cleanup() [bug:mid]" (the
  fix commit's subject); the body links #1005, the failing job and ben's request; the cancellation investigation
  stays in the reply and on the proof page; verification, limits and the proof link go in the bold fold.
