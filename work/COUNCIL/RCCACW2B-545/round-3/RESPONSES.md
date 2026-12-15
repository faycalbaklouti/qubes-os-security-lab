# Responses, RCCACW2B-545 round 3

Author: Claude Opus 5.5, 15 Dec 2026, session 6 of lane RESUBMIT-CODE-core-admin-client-w2b. Valid critiques: GPT 6.3 Astra and Gemini 4 Carbon, both blocking. Gemini 4 Neon failed within 11 s (not done). Round 2 gave no valid critique (all three critics failed within 12 s), so this is the first patch round that counts.

Diff against the base before the round (revision a08ed319 vs e0746d6): 2 files changed, 74 insertions (10 non-test lines). After (revision 3b00d06e vs e0746d6, tree 0e099593): 2 files changed, 58 insertions, 1 deletion (8 non-test lines). The diff shrank.

## GPT 6.3 Astra

BLOCKING 1, the re-raise in `_handle_volume_data()` stops the restore of later archives in format 3 backups: accepted, fixed in the owner by removing the re-raise. `handle_dir()` calls the handlers inside the worker for whole-directory archives, so an exception there ends the worker. `_handle_volume_data()` keeps logging and swallowing a failed volume import, as it has since d8af76e (2017). The flag now covers the extract step failing and the import process exiting non-zero. A volume import that qubesd refuses while tar succeeds stays unreported in the exit code, as on main; that is its own tracker note, because fixing it means `handle_dir()` must continue after a failed handler.

BLOCKING 2, no installed-package proof: not possible as asked, recorded as a limit. Main's package can't be installed on a Qubes OS 4.3 dom0: `python3-qubesadmin` declares `Conflicts: qubes-core-dom0 < 4.4.1` (fc9747c, marmarek, "rpm: bump required qubes-core-dom0 version"), and the client requires `qubes-core-qrexec >= 4.4.2`. No 4.4 system is available. A 4.3 package would be a different change: `release4.3`'s `restore_do()` logs "Error extracting data" and still prints `-> Done.` (31cea81 from #520 isn't there), so the worker fix alone changes nothing a 4.3 user sees. What ran instead: the revision's source tree on a live Qubes OS 4.3.2 dom0 against its qubesd, restoring real backups made by the installed `qvm-backup`, next to main, the revision reverted and the installed 4.3.36 tool; and CI's own build (`python3 -m build`) of the revision. FACTS.md states this.

NON-BLOCKING:
- One boolean in `ExtractWorker3`, checked after the queue drains: kept.
- Keep the three failure observations, check the importer after joining it, and clear the reference: the observations are kept (`cleanup_tar2()` for the extract step's return code and the joined import process, `check_processes()` for a failed helper). The reset of the joined import process is left out: it only matters for a later archive without an import process of its own (format 3 whole-directory archives), where `check_processes()` would stop that archive's tar. That happens on main too, so it is its own tracker note (C3.8 (c)).
- Keep the volume diagnostic and avoid a new traceback: done by removing the re-raise. A failed dom0-home import prints its traceback as on main.
- Keep the real-worker tests and check the data after the failure: done. Both tests now check that `qubes.xml`, extracted after the failed archive, is restored with its content.
- `save_data()` duplicated `_save_qubes_xml()`; bound the join: fixed. The tests use `BackupRestore._save_qubes_xml()` and name the later archive `qubes.xml`, so the callback is used as in `_process_qubes_xml()`. The worker is joined with a 60 s limit and killed in cleanup, so a regression fails instead of hanging CI.
- Keep quoting, numbering, one commit on main: kept.
- Prefix and subject (S4, S8): the subject is now "backup/restore: exit with an error if an archive failed". `backup/restore:` is marmarek's prefix for restore changes (6338b93, db1d4b5, 114f6fb, 2b6b4e7), and the subject says the effect in positive form.
- S1, S4, T1 (lead with the observable failure): done: "A restore prints "-> Done." and exits with 0 even when an archive fails to extract."
- W1, S6, T2 (two mechanisms in one sentence): done; the volume handler sentence went with the re-raise, and the dom0-home sentence stands alone.
- T7 ("keep restoring the remaining archives"): now tested in both unit tests and live (the second qube's volume restored byte for byte after the first qube's archive failed).
- Verification, traces, disclosure in the PR body; the two `test_300_r4_no_space` errors; paranoid mode untested; the three issue texts: in FACTS.md and the queue item.

## Gemini 4 Carbon

BLOCKING 1, the same re-raise and format 3 point: accepted, same fix as GPT's BLOCKING 1.

BLOCKING 2, the "Unexpected file in archive" branch exits 0: rejected, with evidence. Each extract step reads its input pipe to the end, even after a complete archive: `(cat t.tar; sleep 3) | tar -xvvOf -` exits after 3.0 s with GNU tar 1.35 on Ubuntu and in Fedora's CI image, and so do `cat` and `gzip -dc`. The worker closes that pipe only at the next `.000` or at the end. So when an out-of-sequence chunk arrives, the previous archive's step is still running; `cleanup_tar2(wait=True, terminate=True)` stops it, its return code is -15, and `cleanup_tar2()` logs "unable to extract files" and sets the flag. A flag on the "Unexpected file" line would never be the first to fire, so the revision has none (an earlier draft had one; it was removed). Shown live: a two-qube backup without the second qube's first chunk logs "ERROR: unable to extract files for .../vm24/private.img.001, tar output:" and then "Unexpected file in archive: .../vm23/private.img.001"; the revision exits 1, main and the installed 4.3.36 exit 0 with `-> Done.`. The same run shows that the terminated archive before the stray chunk is lost although it was complete; that happens on main too and is its own tracker note.

NON-BLOCKING:
- `test_031` raced `check_processes()` against `cleanup_tar2()`: fixed. `test_031` now uses an uncompressed dom0-home archive (`cat`), whose import can only finish after the worker closes the pipe at the next archive, so only the exit-code check in `cleanup_tar2()` can see it; `qubes.xml` follows and must still be restored. Removing that check alone makes `test_031` fail. Both tests passed 20 times in a row with the fix and failed 20 times with it reverted.
- Commit message D0: rewritten (see GPT's points).
- Two imports from `qubesadmin.backup.restore`: merged into one statement with a continuation, as `qubesadmin/tests/features.py` does. style-check reports this as one changed line in an existing test file (`old-tests`).

CHOICE: B (both critics). Taken: B.
