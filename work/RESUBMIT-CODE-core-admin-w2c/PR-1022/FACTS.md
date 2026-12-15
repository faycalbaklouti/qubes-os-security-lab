# Facts for the prose step: QubesOS/qubes-core-admin#1022

Written by the code author (Claude Fable 5.2) on 14 Dec 2026 after the shape round said "ship" for
tree 6b71803c. Sources: the final diff, the published proof of 12 Dec, the client source and the
unit logs named below. The body now on the PR is not a source; the last section lists what must
change in it.

## State of the PR

- Open, base `main` d6f47cb4, head c15d3ca2 (one commit, 13 insertions and 1 deletion). No review,
  no inline comment, no comment by a person (one Codecov comment). Read 14 Dec 20:02 UTC.
- The revision replaces that commit with a commit of the same tree (6b71803c). Only the commit
  message differs: no tool co-author trailer, and a narrower, corrected text. Code and test are
  unchanged.
- Main today (a9419362) still sends the event; the branch merges cleanly there and
  `qubes/tests/api_admin.py` passes on the merge (300 passed, 5 skipped).

## Fact list (D1.1). V = visible, F = fold, P = proof folder only, X = leave out

1. Symptom (V, first sentence, no code name): a qube can stop dom0's `qvm-start-daemon` with one
   request. Qubes started after that get no GUI or audio daemon until the user logs in again.
2. Who and when (V): any running qube. The default policy allows `qubes.FeaturesRequest` from every
   qube.
3. Cause (V): `admin.Events` forwards the internal `features-request` event. qubesd builds its
   `untrusted_features` argument from what the qube writes to its QubesDB, and sends it as one
   field. With 24 values of 3000 bytes the field is 72 KB. An event listener in qubesadmin reads a
   field with a 64 KiB limit and gets `LimitOverrunError`, and its reconnect loop catches only
   `OSError` and `QubesDaemonCommunicationError`.
4. The change (V): `features-request` joins the internal events that `admin.Events` doesn't send
   (one name added to the tuple in `QubesMgmtEventsDispatcher.vm_handler`). Extensions inside qubesd
   still get the event.
5. Why this design (V as one clause; a maintainer would ask): Marek's 354aa14c ("api/admin: don't
   send internal events in admin.Events") added that list. `features-request` is documented as an
   event for extensions (`doc/qubes-features.rst`). A client-side fix would leave data a qube
   controls in every listener's stream.
6. The one behaviour change a reviewer should know (V, one clause): `qvm-events` in dom0 no longer
   shows `features-request`, from `qubes.FeaturesRequest` or from `qubes.NotifyTools`. The
   `domain-feature-set:*` events that follow a request are still sent.
7. Verification (V: one or two sentences and at most one small table; F: the runs):
   - Live, 12 Dec, Qubes OS 4.3.2 lab: stock `qubes-core-dom0` 4.3.53, then the same version built
     with this one-line change (commit 3bc2c0e9 on v4.3.53; not a package built from tree
     6b71803c). The request came from the normal user of an app qube. Stock: an `admin.Events`
     listener and `qvm-start-daemon --watch` end with `LimitOverrunError`, and the qube gets no
     "Starting GUI" when restarted. With the change: both keep running, later events arrive, and
     qubesd's own handler of the request still runs.
   - Unit tests on the new commit, 14 Dec: 299 passed, 5 skipped in `qubes/tests/api_admin.py`.
     With `admin.py` of the base, `test_278_events_skip_features_request` fails
     (`logs/1022-final-arms.txt`).
   - black passes; mypy reports no issues; pylint reports only five Sphinx import errors that the
     test container has on main as well (`logs/ci2-new-1022.log`). GitLab CI runs the full lint.
8. Limits (V: at most one):
   - In the live run `qvm-start-daemon` ran against Xvnc (that dom0 has no monitor) and was given
     the qube's name instead of `--all`. It is the same event loop. The tray widgets were not run.
   - The 64 KiB limit of the client is not changed. #1023 limits the number of features, not their
     size, so it doesn't replace this change.
9. References:
   - No qubes-issues ticket exists, so no `Fixes` line.
   - release4.3 is affected, and the commit applies there cleanly.
   - Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b9992e0f1a5119f676c7867eb9b2ed9a76ee214/proofs/QubesOS__qubes-core-admin__features-request-events/README.md

## Title

`api/admin: do not send features-request on admin.Events [bug:mid]`: the commit subject plus the
tag the PR has (the PR title says "don't"; the commit subject says "do not", as on 12 Dec). The kind
stays `bug`: what was shown is that a dom0 service stops (availability only).

## Trailer facts

- Model line, from the records (attribution.json of RESUBMIT-ATTRIB, this lane's transcripts, the
  council summaries):
  finding by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon (lane EXP-U5, 12 Dec; shares of
  the lane's messages 41%, 33% and 26%);
  verification by Claude Opus 5.5 (12 Dec live run) and Claude Fable 5.2 (14 Dec unit arms);
  patch by Claude Opus 5.5 (the line and the test, 12 Dec), kept after review by Claude Fable 5.2;
  commit message by Claude Fable 5.2;
  review by Claude Opus 5.5 (12 Dec), and by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and
  Claude Opus 5.5 (14 Dec, council rounds 1 to 4);
  text by the model of the prose step.
- `Written with AI assistance.` last.

## Folds for the new body

1. Live run, stock then with the change: the trace of the proof folder (`traces.md`).
2. Unit tests on the new commit: `logs/1022-final-N-branch.log` and
   `logs/1022-final-A-base-code-branch-tests.log` of this lane.
Lab qube names in the traces become role names.

## What must change in the body on the PR

- "and any other qubesadmin `admin.Events` listener" says more than was shown. The run showed
  `qvm-start-daemon` and one listener ending. A listener gets a qube's events only if its filters
  and the policy cover that qube.
- The offer of a client change ("if you want it as well") goes: one PR, one problem.
- 328 visible words, a pasted traceback and a table. Host details are in the visible text.
- No `Models used:` line.
