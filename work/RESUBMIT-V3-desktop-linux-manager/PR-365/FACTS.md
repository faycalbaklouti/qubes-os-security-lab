# QubesOS/qubes-desktop-linux-manager#365: facts for the text

Written by Claude Opus 5.5 from the final branch (commits b5aad4b fix, 4528f2a test; tree c99c7c8faf1c623a332c8de0ae0a842b478da6ec) and this lane's proof page. One fact per line; the prose step decides what is visible.

1. Symptom: with the image clipboard on `main` (qubes-gui-daemon and qubes-gui-agent from `main`), copying text with Global Config's "Copy system information to global clipboard" button or the updater's copy button leaves the previous image ready to paste. After an image copy in one qube, the next paste into another qube delivers that old image instead of the copied text.
2. Who and when: only with the image clipboard, which is on `main` and not in a release; released 4.3 GUI packages copy text only.
3. Cause: the copy helper used by both buttons replaces the text but keeps the clipboard metadata of the previous operation, and qubes-guid reads that metadata to decide whether a paste sends text or an image.
4. Change: the helper writes the metadata of the dom0 text copy, as qui-clipboard already does for its own dom0 copy. The metadata writer moves from qui-clipboard into the shared GTK helpers module, so both use one writer; qui-clipboard's own copy and clear now call it there.
5. Why this design: deleting the old metadata would also fix the paste, but qubes-guid uses the metadata's timestamp to discard replies to older copy requests, and a missing file disables that check. A second copy of the writer would leave two places writing one record.
6. Side effect: with a record present, qui-clipboard reads it instead of guessing from file sizes, so a dom0 copy of 65,000 bytes or more no longer shows "size exceeded" from that guess. That's how qui-clipboard's own dom0 copy already behaves.
7. Overlap: HW42's open QubesOS/qubes-desktop-linux-manager#361 changes qui-clipboard's dom0 copy; `git merge-tree` shows no conflict between the two branches.
8. Verification, live (16 Dec): bare-metal Qubes OS 4.3.2, dom0 with qubes-gui-daemon built from `main`, two throwaway qubes with qubes-gui-agent built from `main`. A dom0 package built from `main` doesn't install on 4.3, so the gtk_utils part of the change was backported onto `v4.3.26` and built as an RPM from the repository's spec file (the qui-clipboard part needs `main`'s image clipboard code, which 4.3.26 doesn't have). For each package: copy a 400x300 image in one qube, press Global Config's copy button, paste into the other qube.
   - Official 4.3.26-1: the record still names the first qube, and the other qube receives `IMAGE 400x300`.
   - With the change: the record says `"vmname":"dom0"` and the paste delivers the text (`TEXT 'Brand: GIGABYTE\nModel: ...'`).
   - Official again: the image again.
   - Regression: a text copy and paste between the two qubes after the dom0 copy works; a second dom0 copy after a text paste pastes the text; qui-clipboard shows its usual "Copied 323 bytes" notification for the dom0 copy.
   - The screenshots are on the proof page; the screen also shows windows and a leftover confirmation prompt of other test sessions.
9. Verification, unit and CI (this lane, Fedora 41 image with the commands of `.gitlab-ci.yml`): fix commit alone 446 passed, 1 skipped; with the test 447 passed, 1 skipped; pylint 10.00/10, mypy and black clean on both. The new test fails on `main`'s code (a copy of it that also creates the path constant fails at the record's owner, the committed test stops earlier because the constant doesn't exist), passes on the branch and fails with the fix commit reverted. qui-clipboard's own dom0 copy and clear write byte-identical records with `main` and with the branch (checked in the CI image).
10. Not covered live: the updater's copy button (same helper); qui-clipboard's own dom0 copy and clear with the moved writer (that code exists only on `main`); a copy of 65,000 bytes or more.
11. Proof page: PROOF_URL.
12. References: none (no issue). `Related to #361` only if the writer thinks it helps.
13. Disclosure sentence: added by the lane at assembly.
