# QubesOS/qubes-desktop-linux-manager#363: facts for the text

Written by Claude Opus 5.5 from the final branch (commits b6207a7 fix, e942a20 test; tree f97668588633a3800c426f279ca6a8b58eba5f47) and the proof pages. One fact per line; the prose step decides what is visible.

1. Symptom: Qubes Update stops showing later update results after a qube reports an infinite progress value. On 4.3 the row of that qube stays at its last progress (10% in the test) with no result icon, while the dialog still reaches "Update finished". On `main` the page stays at "Update in progress..." with Next disabled (shown in a container test, not live).
2. Who and when: only when a qube's update agent reports `inf` (or a value like `1e999`) as progress. No user report. A broken or hostile template can do it; `qubes-vm-update` passes the value on.
3. Cause: the progress handler converts the value with `int(float(...))` and skips the line only on `ValueError`. For infinity `int()` raises `OverflowError`, which ends the coroutine that reads `qubes-vm-update`'s stderr, so the progress and results of all later lines are lost.
4. Change: catch `OverflowError` in the same `except` clause that already skips lines it can't parse. One line.
5. Why this design: the clause already skips unparsable values (including `nan`, which raises `ValueError`); a range check or clamp would change finite values the bug doesn't involve.
6. Verification, live: bare-metal Qubes OS 4.3.2. A dom0 package built from `main` doesn't install on 4.3, so the one-line change was backported onto `v4.3.26` and built as an RPM from the repository's spec file. Two throwaway templates reported progress on their update agent's stderr: 10, inf, 50, 100 and 25, 50, 75, 100. The real `qubes-update-gui` ran on dom0's screen with the official 4.3.26-1 package, the patched one, and the official one again.
   - Official (both runs): GUI log `Exception in thread Thread-2 (read_stderrs):` and `OverflowError: cannot convert float infinity to integer`; the row of the template that reported inf stays at 10% with no result icon.
   - Patched: no traceback; both rows get their result icon.
   - Regression: an update where every value is finite (the second template alone) gives the same result with all packages.
   - Screenshots (full dom0 screen): official again `363-official-again-mixed.png`, patched `363-patched-mixed.png`.
7. Verification, unit and CI (this lane, Fedora 41 image with the commands of `.gitlab-ci.yml`): the fix commit alone passes the existing suite (446 passed, 1 skipped); with the test commit 447 passed, 1 skipped; pylint 10.00/10, mypy and black clean on both commits. The new test fails on `main`'s code, passes on the branch and fails with the fix commit reverted.
8. Not covered: a real update with network access; finite values outside 0-100 (they don't stop the reader).
9. Proof page: PROOF_URL (this lane's page with the CI log and the decisive lines; it links the full live run in `proofs/QubesOS__qubes-desktop-linux-manager__363-r2`).
10. References: `Related to QubesOS/qubes-core-admin-linux#250` (ours, stops `qubes-vm-update` from passing such values on). No issue.
11. Disclosure sentence: added by the lane at assembly.
