# Facts for the prose step: QubesOS/qubes-core-admin#1023

Written by the code author (Claude Fable 5.2) on 14 Dec 2026 after the shape round said "ship" for
tree 0fb89e09. Sources: the final diff, the lab logs of 14 Dec and the unit logs named below. The
body now on the PR is not a source; the last section lists what it gets wrong for the new commit.

## State of the PR

- Open, base `main` d6f47cb4, head 84dc557e (one commit, 33 insertions). No review, no inline
  comment, no comment by a person (one Codecov comment). Read 14 Dec 20:02 UTC.
- The revision replaces that commit with one new commit: e510096e, tree 0fb89e09, 33 insertions
  (7 in `qubes/api/misc.py`, 26 in `qubes/tests/api_misc.py`). Same design, every line written again.
- Main today (a9419362) has no limit; the branch merges cleanly there and
  `qubes/tests/api_misc.py` passes on the merge (23 passed).

## Fact list (D1.1). V = visible, F = fold, P = proof folder only, X = leave out

1. Symptom (V, first sentence, no code name): a qube can keep qubesd busy for many seconds with one
   request, and make `qubes.xml` grow. While qubesd is busy, other callers wait: `qvm-ls` in dom0
   waited 16 to 22 s in the lab runs.
2. Who and when (V): any running qube. The default policy allows `qubes.FeaturesRequest` from every
   qube (`qubes.FeaturesRequest * @anyvm dom0 allow`). The qube first writes thousands of entries
   under `/features-request/` in its own QubesDB (about 23 to 50 s for 20,000 in the lab).
3. Cause (V): qubesd reads each requested feature with its own QubesDB call inside its event loop.
   An extension then sets every requested `supported-rpc.*` feature whose value is 1, and qubesd
   saves them in `qubes.xml`, for app qubes and disposables too.
4. The change (V): a request with more than 1024 features is refused before any value is read. The
   qube's call ends with exit code 2, and qubesd logs `ProtocolError('Too many features requested')`.
5. Why this design (V only as one clause, or X): the handler is where the list enters qubesd, and
   one check there bounds both the reads and what is stored. Reading all values in one call would
   not bound what is stored; a cap in the extension would leave the reads. Why 1024: the four
   templates counted on 12 Dec request 70 to 83 features (debian-13-xfce 70, fedora-44-xfce 74,
   whonix-gateway-18 79, whonix-workstation-18 83).
6. Verification (V: one or two sentences and at most one small table; F: the runs):
   - Qubes OS 4.3.2 lab, 14 Dec, `qubes-core-dom0` packages installed in dom0: stock 4.3.53, a
     build of unmodified main d6f47cb4, a build of this commit (tree 0fb89e09; the installed
     `misc.py` has the sha256 of the branch's file, bb512bf8), stock again. Requests sent by the
     normal user of an app qube.

     | Request | stock 4.3.53 | unmodified main | this commit |
     |---|---|---|---|
     | 20,000 features | 22.5 s, `qvm-ls` waits 21.7 s, `qubes.xml` +1.19 MB | 16.7 s, `qvm-ls` waits 16.2 s, +1.19 MB | refused in 0.5 s, `qvm-ls` at most 0.14 s, nothing stored |
     | 1025 features | accepted, 1025 stored | accepted, 1025 stored | refused in 1.0 s, nothing stored |
     | 1024 features | accepted in 1.6 s | accepted in 1.0 s | accepted in 1.3 s, 1024 stored |
     | the qube's own post-install scripts (70 features) | 42 `supported-rpc.*` stored | 42 stored | 42 stored |

     After the stock package was restored, 20,000 features took 21.0 s again.
   - Unit tests on the commit: 23 passed in `qubes/tests/api_misc.py`. With the check removed only
     `test_004_features_request_too_many` fails; with `<=` turned into `<` only
     `test_005_features_request_max` fails (`logs/1023-final-arms.txt`).
   - black passes; mypy reports no issues; pylint reports only five Sphinx import errors that the
     test container has on main as well (`logs/ci2-new-1023.log`). GitLab CI runs the full lint.
7. Limits (V: at most one; the first is the one a reviewer would ask about):
   - A request with exactly 1024 features still takes about one second (0.9 to 1.6 s in the lab),
     and a qube can repeat it. The listing of the keys itself is not bounded.
   - The seconds are from a nested lab whose outer host has KSM on (dom0 has it off). They show the
     order of magnitude. A bare-metal run without KSM from 12 Dec is in the earlier proof folder
     (`bm-cross-20000.log`): a request from a qube whose QubesDB held 60,000 such entries kept
     another qube's call waiting 24.2 s.
   - release4.3 has the problem (the stock 4.3.53 runs above), but the commit doesn't apply there:
     the handler differs and `enforce()` takes no reason on 4.3. No 4.3 patch is part of this PR.
   - Not tested: real hardware in the 14 Dec run; a template sending its request during a package
     upgrade (the 70-feature case runs the same scripts by hand); a dom0 with the rest of 4.4.
8. References:
   - No qubes-issues ticket exists, so no `Fixes` line.
   - #1022 fixes a separate problem with the same requests (the event sent to `admin.Events`
     listeners). #1023 limits the number of features, not their size, so both are needed.
   - Proof folder for this revision: `proof-for-publish/QubesOS__qubes-core-admin__1023` in the
     lane dir (to be published by the judge; README.md there). Earlier folder, first version:
     https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ad8449b9b08116d13cde1e12920967a89034e66d/proofs/QubesOS__qubes-core-admin__features-request-limit/README.md

## Title

`Limit the number of features in qubes.FeaturesRequest [bug:low]`: the commit subject plus the tag
the PR has. The kind stays `bug`: what was shown is a stall and a larger file (availability only),
and nothing here argues for a security label. This lane did not re-judge the priority.

## Trailer facts

- Model line, from the records (attribution.json of RESUBMIT-ATTRIB, this lane's transcripts, the
  council summaries):
  finding by Claude Fable 5.2 (12 Dec);
  verification by Gemini 4 Carbon (12 Dec runs) and Claude Fable 5.2 (14 Dec runs);
  patch by Claude Fable 5.2 (14 Dec; it replaces the 12 Dec patch, which Gemini 4 Carbon wrote);
  review by Claude Opus 5.5 (12 Dec), and by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
  (14 Dec, council rounds 1 to 4);
  text by the model of the prose step.
- `Written with AI assistance.` last.

## Folds for the new body (one per run, role names, from the proof folder)

1. Before, stock 4.3.53: `features-stock-before.log`.
2. Before, unmodified main: `features-main-unpatched.log`.
3. After, this commit: `features-patched.log`.
4. Stock restored: `features-stock-after.log`.
5. Unit tests and lint: `unit-arms.txt`, `lint.txt`.

## What the body on the PR gets wrong for the new commit

- It names `MAX_FEATURES_REQUEST` and the reason "Too many requested features"; they are
  `MAX_REQUESTED_FEATURES` and "Too many features requested" now.
- Its pasted log has package names with an internal tag (`u7vbase`, `u7v84dc557e`) and the commit
  84dc557e, and its numbers are from the 12 Dec run of the old commit.
- It gives a 4.3 form of the check; that form is not part of this PR and was not run again.
- It has 441 visible words, opens with a code name, lists several untested items and has no
  `Models used:` line.
