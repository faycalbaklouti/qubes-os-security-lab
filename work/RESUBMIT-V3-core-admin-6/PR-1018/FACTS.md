# QubesOS/qubes-core-admin#1018: facts for the PR text

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-6) on 16 Dec 2026 from the commit, the Sphinx and
docutils runs of 14 Dec and the Read the Docs log. PROOF_URL stands for the tracker permalink of
proof-for-publish/QubesOS__qubes-core-admin__1018-r2/README.md. The commit and title don't change.

## The change

- Symptom: in the API documentation built from release4.3, the get_power_state() entry has lost its table of
  return values. Four of the nine states are left as running text, and the "See also" box is gone. Sphinx
  reports "Unexpected indentation" and "Malformed table. No bottom table border found." for that docstring.
- Who: anyone reading or building the 4.3 API documentation. Nothing changes at run time.
- Cause: the release4.3 cherry-pick of "Adjust for pylint 4.2" (our #1008) removed nine docstring lines in
  qubes/vm/qubesvm.py, the table header and the rows for Halted, Transient, Running, Paused and Suspended. On
  main that commit doesn't touch the docstring, so main isn't affected and there is nothing to cherry-pick.
- Fix: puts the nine lines back. The file is byte-identical to its state before the cherry-pick. One commit,
  docs only, so there is no test commit: the Sphinx build exercises the docstring, and a unit test would only
  restate its text.
- Why release4.3: only that branch is broken.

## Verification (for the Testing and verification fold)

- 14 Dec 2026, Sphinx 9.2.0 HTML build of doc/ in a Fedora 41 container, on release4.3 d092db8b (4.3.55),
  then d092db8b merged with the commit, then d092db8b again. Command:
  python3 -m sphinx -b html -q -d <doctrees> doc <html>
- Decisive lines: before and after the undo, the build prints
  "qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:11: ERROR: Malformed table." and the
  rendered entry has no table; with the commit it prints nothing for get_power_state and the entry has one
  table with 10 rows (header and nine states) and the "See also" box.
- The merge is clean, and the module still imports with the commit.
- The project's Read the Docs check on the PR is red for one warning, "toctree contains reference to
  nonexisting document 'qubes-api'", which release4.3 has without the PR too; that build prints nothing for
  get_power_state.
- The proof page links the full-screen captures of both rendered pages from 12 Dec.
- Proof: PROOF_URL

## References

- Repairs the release4.3 cherry-pick of #1008. No qubes-issues ticket.

## Disclosure facts (the sentence is added by the lane)

The records don't say which model found the broken table (found during our AI-assisted audit); Claude Opus 5.5
wrote the commit; Claude Fable 5.2 ran the Sphinx builds of 14 Dec in a container.
