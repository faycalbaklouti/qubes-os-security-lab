# Facts for the prose step: QubesOS/qubes-core-admin#1019

Written by the code author (Claude Fable 5.2) on 14 Dec 2026 after the shape round said "ship" for
tree 47280d1d. Sources: the final diff, the published proof of 12 Dec and the unit logs named
below. The body now on the PR is not a source; the last section lists what it gets wrong for the
new commit.

## State of the PR

- Open, base `main` d6f47cb4, head 4ab58507 (one commit, 21 insertions and 2 deletions). No review
  and no inline comment. The only comment by a person is ben-grande's CI command
  `PipelineRetryFailed` (12 Dec 17:04 UTC). Read 14 Dec 20:02 UTC.
- The revision replaces that commit with one new commit, tree 47280d1d, 21 insertions and 2
  deletions. The two changed lines of `qubes/api/admin.py` are the same as on the PR (the file has
  the same sha256, 6de92912). New: the firewall test (renamed, one assert more, one line less) and
  the commit message.
- Main today (a9419362) still has the bug; the branch merges cleanly there and
  `qubes/tests/api_admin.py` passes on the merge (300 passed, 5 skipped).

## Fact list (D1.1). V = visible, F = fold, P = proof folder only, X = leave out

1. Symptom (V, first sentence, no code name): on main, deleting the last firewall rule of a qube
   fails with "expected payload". `qvm-notes --delete` fails with the same error.
2. The consequence with the most weight (V, one sentence): cloning a qube whose rule list is empty
   fails (`qvm-clone` exits 1), and restoring such a qube from a backup reports "Failed to set
   firewall" and exits 0. Both leave the new qube with the default rule `action=accept`, while the
   source qube had an empty list, which blocks all traffic.
3. Who and when (V): users of main, the 4.4 development branch. 4.3 is not affected: release4.3 has
   no such check.
4. Cause (V): since 0843cf91 ("Use correct internal exception"), `admin.vm.firewall.Set` and
   `admin.vm.notes.Set` are declared with `wants_payload=True`, so qubesd refuses an empty payload
   before the handler runs.
5. The change (V): both use `wants_payload=None`, as `admin.vm.feature.Set` does for a value that
   may be empty. The handlers are unchanged and treat an empty payload as on 4.3.
6. Why this design (X, or one clause): the declaration is the only place that decides whether an
   empty payload reaches a handler. The other methods declared with `wants_payload=True` (12 in
   `qubes/api/admin.py`, `qubes.NotifyUpdates`, `internal.vm.volume.ImportEnd`) take values that
   are never empty.
7. Verification (V: one or two sentences and one table of at most 3 rows; F: the runs):
   - Live, 12 Dec, Qubes OS 4.3.2 lab: `qubes-core-dom0` built from main d6f47cb4 without and with
     the change, client 4.3.36. The file installed in the "with" run is the file of the new tree
     (same sha256), so the run was not repeated. Results (proof README, result table):
     `qvm-firewall Q del --rule-no 0` after `reset`: error and the rule stays, then an empty list;
     `qvm-notes --force --delete Q`: error, then cleared; `qvm-clone` of a qube with an empty list:
     exit 1 and `action=accept` on the clone, then an empty list; restore of a 4.3 backup of that
     qube: "Failed to set firewall", then an empty list. Deleting a rule that isn't the last one
     works in both runs, and a bad rule is refused in both.
   - Unit tests on the new commit, 14 Dec: 299 passed, 5 skipped in `qubes/tests/api_admin.py`.
     With `admin.py` of the base, `test_587_firewall_set_empty` and `test_notes_set` fail with
     `ProtocolError: expected payload` (`logs/1019-final-arms.txt`).
   - black passes; mypy reports no issues; pylint reports only five Sphinx import errors that the
     test container has on main as well (`logs/ci2-new-1019.log`). GitLab CI runs the full lint.
8. Limits (V: at most one):
   - The clone and restore results show the rule list of the new qube, not traffic: the test qubes
     had no net qube.
   - Not tested: real hardware, the Notes tab of Qube Manager, the Salt `qvm.firewall` state.
9. References:
   - `Fixes QubesOS/qubes-issues#11400` (our issue).
   - Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md
     Its README and unit files still name the test `test_580a_firewall_set_empty`; the name is
     `test_587_firewall_set_empty` now.
   - The body on the PR quotes a review on #881 about `wants_payload` and empty values
     (https://github.com/QubesOS/qubes-core-admin/pull/881#discussion_r3913791073). Copy the wording
     from that page if the quote is kept; this lane could not fetch it.

## Title

`Allow empty payload in firewall.Set and notes.Set [bug:mid]`: the commit subject plus the tag the
PR has. This lane did not re-judge kind or priority. One fact for whoever does: fact 2 above, on
main only.

## Trailer facts

- `Fixes QubesOS/qubes-issues#11400`.
- Model line, from the records (attribution.json of RESUBMIT-ATTRIB, this lane's transcripts, the
  council summaries):
  finding: not recorded (the attribution record names no finder);
  verification: the 12 Dec live run is not attributed in the record; the 14 Dec unit arms are by
  Claude Fable 5.2;
  patch: the two production lines and the notes case are by Claude Opus 5.5 (12 Dec), kept after
  review by Claude Fable 5.2; the firewall test and the commit message are by Claude Fable 5.2;
  review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (14 Dec, council
  rounds 1 to 4);
  text by the model of the prose step.
- `Written with AI assistance.` last.

## Folds for the new body

1. Before, main d6f47cb4: `trace-before.txt` of the proof folder.
2. After, main with the change: `trace-after.txt`.
3. Unit tests on the new commit: `logs/1019-final-N-branch.log` and
   `logs/1019-final-A-base-code-branch-tests.log` of this lane (the fold on the PR shows the old
   test name).
The lab's qube names in those traces (`e2e-fw44-*`) become role names.

## What the body on the PR gets wrong for the new commit

- It names `test_580a_firewall_set_empty`, in the visible text and in the unit fold.
- It has 372 visible words, a five-row table, three untested items and a paragraph about how the
  restore was run. Host and Xen versions are in the visible text.
- It has no `Models used:` line.
