# QubesOS/qubes-core-admin#1015: facts for the text

Written by Claude Fable 5.2 on 14 Dec 2026 and brought up to date by Claude Opus 5.5 (a refusal-fallback
turn) with the results of the third run, the integration test and the qubesd restart case. Every fact comes
from the final commit, the unit and CI logs and the live runs of 14 Dec. Each line is one fact; the prose step
decides what is visible. `<PROOF_URL>` stands for the tracker permalink of
`proofs/QubesOS__qubes-core-admin__1015/README.md` once the judge has published the folder
`proof-for-publish/QubesOS__qubes-core-admin__1015/`.

## Security grounds (this is a `sec` item)

- Attacker: untrusted content or code in a disposable, for example a file or link the user opens there. It
  controls what runs inside that disposable.
- Boundary: the firewall rules the user set for the disposable template, which the net qube enforces. The
  disposable reaches destinations that those rules block.
- Precondition: preloaded disposables are on for that disposable template, and its firewall was changed while
  one was waiting. Preloading is on by default on machines with at least 15 GB of memory: the initial setup of
  Qubes OS 4.3 preselects it
  (https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194,
  https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L623).
- Shown: on Qubes OS 4.3.2 with qubes-core-dom0 4.3.53, a `drop` rule was put first in the firewall of a
  disposable template. The next `qvm-run --dispvm` ran in the preloaded disposable that had been waiting, and
  all 3 pings to an address beyond the net qube were answered. With the commit the request ran in a new
  disposable and none was answered. On the stock package again, all 3 were answered.
- Kind and priority: the cross-family kind check of 14 Dec confirmed `[sec:mid]` (queue item
  SEC-KIND-XFAM-QubesOS-qubes-core-admin-1015). Its judge applied it at 21:05 UTC: the title now ends in
  `[sec:mid]` and a "Security grounds" paragraph opens the old body. The revision's text replaces that body
  and has to open with the grounds again.

## The D1 list

1. Symptom: after you tighten the firewall of a disposable template, the next disposable started from it can
   still use the old rules. qubesd hands out a preloaded disposable that copied the rules before the change.
2. Who and when: anyone who uses preloaded disposables and changes the firewall rules of their disposable
   template. Only the disposables that were already preloaded at that moment are affected, so one request per
   waiting disposable. Qubes OS 4.3 is affected (shown on 4.3.2), and so is `main`.
3. Cause: a preloaded disposable copies its disposable template's firewall rules when it is created.
   `DispVM.is_preload_outdated()` compares volumes, one feature and properties with the disposable template,
   not the firewall, so `request_preload()` sees nothing wrong with it.
4. The change: `is_preload_outdated()` also reports a firewall that differs from the disposable template's.
   `request_preload()` then discards that disposable, and the request takes another preloaded disposable or,
   if none is current, a normal one. One commit, +32: 3 lines in `qubes/vm/dispvm.py`, 6 lines in the
   existing unit test, and an integration test of 23 lines next to its three siblings.
5. Why this design (only if a maintainer would ask):
   - The comparison sits in the one function that both callers ask, and reuses `Firewall.__eq__`.
   - It doesn't replace preloaded disposables at the moment the rules change, as the property handler does
     for properties. On the stock package that refresh path discards a disposable that is still starting
     (qubesd logs "Start failed" and "Task exception was never retrieved") and makes a request that waits
     for it stall, 333 s in our run. Adding a `firewall-changed` trigger would add one more way into it.
     Whether the maintainers want that trigger as well is a question for them.
   - Tags aren't compared, although the issue names them: a disposable can carry tags its disposable template
     doesn't have (`tag-created-vm-with`), so a plain comparison would call every new preloaded disposable
     outdated.
6. Verification, three separate results:
   - Live, 14 Dec, Qubes OS 4.3.2, `qubes-core-dom0` built from v4.3.53 plus the commit, three runs (stock,
     with the commit, stock again): the result under "Shown" above. qubesd logs "Discarding preloaded
     disposable as it has firewall: rules". The must-keep-working checks give the same result in all runs: a
     request with unchanged rules uses the preloaded disposable, the list refills, a property change replaces
     the waiting disposable, normal disposables and ordinary qubes follow their rules. `<PROOF_URL>`
   - Rules changed while a preloaded disposable was still starting: nothing happens at that moment; the next
     request discards it. Rules changed while a request was waiting for a starting disposable: the request
     completes in that disposable, after 38 s (stock: 37 s).
   - Integration test, in dom0 with the repository's runner on the v4.3.53 package, one template
     (fedora-44-xfce): `test_022_preload_discard_outdated_firewall` fails on the stock code ("'disp4368'
     unexpectedly found in ['disp4368']": the request got the outdated preloaded disposable), passes with the
     commit, fails again on the stock code. `test_021`, its neighbour, passes in both runs it was part of.
   - Unit: `test_024_is_preload_outdated` passes with the commit, fails with `qubes/vm/dispvm.py` from `main`
     (`{} != {'firewall': ['rules']}`), passes again. The same three results on the `release4.3` cherry-pick.
   - CI's commands on the commit: black, pylint (10.00/10, no message), mypy as on `main`; the full unit suite
     fails only in tests that also fail on `main` in the test container.
   - The journals of runs 1 and 2 have the same two "Start failed" and "never retrieved" pairs at the same
     points. The script caused them both times: it set `preload-dispvm-max` to 0 while a preloaded disposable
     was still starting.
7. Limits:
   - A request that was made before the rules changed keeps the disposable it had taken, like a disposable
     that isn't preloaded.
   - After a qubesd restart, the next request discards a waiting preloaded disposable of a disposable template
     that has its own rules, and starts a normal one instead, once per restart. Run live on both packages:
     copied rules aren't saved (our open #1000), so after the restart qubesd reads the waiting disposable's
     firewall as `accept`, while the firewall qube still has the copied `drop` and `accept`. Stock hands that
     disposable out (0 of 3 pings, because the firewall qube kept the copied rules); with the commit it is
     discarded and a new disposable answers 0 of 3.
   - Tags of the disposable template still aren't followed (the other half of the issue).
   - A rule that expires while a preloaded disposable waits isn't noticed. Copied firewalls have no expiry
     timer for any disposable; that is our open #999.
   - `main` wasn't installed; the live run used v4.3.53 with the commit cherry-picked. The three changed lines
     are the same on both.
8. References: `QubesOS/qubes-issues#11372` as a bare line in the commit message, not `Fixes`, because the
   tag half stays open. 4.3: affected; the commit cherry-picks onto `release4.3` (d092db8b) and v4.3.53
   without a conflict. Related: our open #999 (expiry of copied rules) and #1000 (copied rules aren't saved).

## State of the branch

- New commit `cc29073ee897201cc840939cf8faa991adb35798` on `main` 54618967, tree
  `e5f5982c9f76e4bcc771abc1b3c15f988cb38728`. It replaces `cf724bf8` (one commit) with one force-push. The
  test packages were built from 5b05328b, which has the same tree.
- `git diff --shortstat` against the base: +88 in 4 files for the PR today, +32 in 3 files for the revision.
  Outside tests: 42 lines today, 3 in the revision.
- PR title after the push: the commit subject plus the tag, "Discard preloaded disposables with outdated
  firewall rules [sec:mid]". The title now on the PR is "dispvm: refresh preloads on template firewall or tag
  change [sec:mid]"; the tag half is gone from the PR.
- No review and no comment by a person on the PR (one Codecov bot comment) or on the issue.

## Corrections other texts need

- The PR body of 12 Dec describes the old commit: tags, the refresh on change, the lab qube names of that run,
  and a paragraph on an unhandled exception that it attributes to the PR. The stock package logs the same
  exception (TRACKER-NOTES.md, note 4). All of it is replaced, including the grounds paragraph of 21:05 UTC,
  whose facts reappear above with the new run's numbers.
- QubesOS/qubes-issues#11372 (ours): its Expected section names the mechanism and asks for tags and a refresh
  on change. After this PR the firewall half is fixed at hand-out time and the tag half stays open; the issue
  should say so. Its title keeps `[sec:mid]`, the same tag as the PR.

## Models (for the model line)

| Step | Model |
|---|---|
| finding | not recorded (the attribution record names no session) |
| patch | Claude Fable 5.2 (this commit); the commit it replaces was written by an unrecorded session |
| verification | Claude Fable 5.2 (unit arms, CI, the three live runs and the integration tests of 14 Dec); Claude Opus 5.5 (the qubesd restart case, in a refusal-fallback turn; the script is Fable's); earlier: Claude Opus 5.5 (live run of 12 Dec on the old commit), Claude Fable 5.2 and Gemini 4 Carbon (advisory reviews) |
| review | council RCW2B-1015, six rounds: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5; the two shape rounds by Gemini 4 Neon, Claude Opus 5.5 and Gemini 4 Carbon (round 5) and Gemini 4 Neon and Claude Opus 5.5 (round 6); kind check by Claude Opus 5.5 (SEC-KIND-XFAM) |
| text | to be written; the current body is by Claude Opus 5.5 and Gemini 4 Neon. The proof README is by Claude Fable 5.2, brought up to date by Claude Opus 5.5 |
