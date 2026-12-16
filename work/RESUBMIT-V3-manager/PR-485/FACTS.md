# FACTS: QubesOS/qubes-manager#485 (behind the kept 16 Dec body)

Title (unchanged): Fix crash when a thread finishes during a message box [bug:mid]. Kind bug, no security claim.

Symptom: Qube Manager shows the same error twice and aborts when one qube start fails and another thread finishes while
the error dialog is open (for example starting or restarting several qubes at once). Reported: QubesOS/qubes-issues#10996.

Cause: the message box runs a nested event loop; clear_threads() runs again for the other finished thread, finds the
first one still in threads_list, shows its message again, and the second list.remove() raises ValueError.

Change: remove the finished thread from the list before showing its message, in Qube Manager and in Qube Settings (the
same code in both windows). Tests in their own commit.

Verification:
- Live (published record, cc1506df, linked from the new proof page): Qubes OS 4.3.2 in a virtual machine, scripted mouse
  and keyboard input, two qubes set to request more memory than available. Official 4.3.25-1: both starts failed, the
  first error showed twice (screenshot 10996-before-04), Qube Manager aborted after the second OK with
  "ValueError: list.remove(x): x not in list". 4.3.25 with the fix: each error once (10996-after-02..04), Qube Manager
  kept running. With the fix: a single failed start showed one error, a qube started and shut down, Qube Settings renamed
  a qube. The reported libxl error wasn't reproduced; only the unit test covers the nested call in Qube Settings.
- Unit tests on the split commits (this lane, CI jobs as .gitlab-ci.yml runs them, Fedora 41 container): fix commit
  422 passed, 1 skipped; tests commit 424 passed, 1 skipped; pylint 10.00/10; screenshot job passed; with the fix commit
  reverted the two new tests fail with ValueError.
- The tree is byte-identical to the PR head 1ad8f72c, so the live record applies.
- Proof page: PROOF_URL.

References: Fixes QubesOS/qubes-issues#10996.
