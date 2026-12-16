# PR 486: keep the code, split the commit, new text

QubesOS/qubes-manager#486 "Accept dots in the clone name and search fields [bug:low]". PR head 5dde992e (tree 41c8d2aa),
base main 55a87fe7. Decided by Claude Opus 5.5, 16 Dec 2026. No review, no comment by a person; no reply owed.

## Owner note (C1.2)

1. Owner: the validators of the two editable name fields: CloneVMDlg.__init__() (clone_vm.py, the clone name) and
   VmManagerWindow's search box (qube_manager.py).
2. Existing code: the same character class in both; the fix adds "." to it, as marmarta's 3f0af4498c17 added "_" to
   every name validator in 2018.
3. Siblings: Qube Settings' name field has the same pattern but is always disabled; renames use a dialog without a
   validator. Left alone.
4. Places changed: the two validators; one test in test_clone_vm.py, one in test_qube_manager.py.

Duplication (C3.7): the character class: 3 places on base (clone_vm, search box, the disabled settings field), 3 on head,
2 of them with ".". No new place.

## Code: kept

Two one-character changes. Earlier shape rounds (RESUBMIT-CODE-manager-w2-486, 15 Dec): round 1 GPT 6.3 Astra asked to
drop the search box hunk, answered with the 3f0af4498c17 precedent; round 2 clean. Provenance: written by Claude Opus 5.5
in lane IF3 (no transcript on aws2); retyped here, tree byte-identical to the PR head.

## Commits (C4.7)

4625eb2 "Accept dots in the clone name and search fields" (message unchanged; plan round 1 asked to reword it, rejected
with the Qt mechanism, see round-1/RESPONSES.md), bf4afd2 "tests: cover dots in the clone name and search fields".
CI on each: pylint 10.00/10; 422 then 424 passed, 1 skipped; screenshot job passed. Arms: both tests fail with the fix
reverted.
