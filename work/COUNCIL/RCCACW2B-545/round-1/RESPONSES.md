# Responses, RCCACW2B-545 round 1

Author: Claude Opus 5.5, 15 Dec 2026. Outcomes: fixed in the owner, fixed with a new branch (only if reproduced on the built package), out of scope (own tracker item), or rejected with evidence. Diff against the base before the round (PR head 553dbb36 vs 9bd168a0): 6 files changed, 117 insertions, 12 deletions. After (revision a08ed319 vs e0746d6): 2 files changed, 74 insertions (10 non-test lines).

## GPT 6.3 Astra

BLOCKING 1, the re-raise in `_handle_volume_data()` can abort the remaining archives through `handle_dir()`. Rejected, with evidence. A format-4 backup stores each volume as its own file archive, `vmNN/<volume>.img` (qubes-core-admin `qubes/backup.py`, `get_files_to_backup()`: `FileToBackup(volume.export, subdir, name + ".img", ...)`). For such an archive the worker runs the handler in a separate import process (`ExtractWorker3.__run__`: `if inner_name in self.handlers:` starts `multiprocessing.Process`), so the re-raise ends only that process. `handle_dir()` calls handlers directly only for whole-directory archives (`<dir>/.`), and format 4 writes none. Shown live on Qubes OS 4.3.2: in a two-qube backup whose first qube misses its second chunk, the revision exits 1 and still restores the second qube completely (sha256 of its file matches); `test_030` shows the same continuation with the real worker.

BLOCKING 2, the proof stops at source trees. Partly accepted. The revision ran from its source tree on a live Qubes OS 4.3.2 dom0, against main, the revision reverted and the installed 4.3.36 tool, with throwaway qubes and real backups. A 4.3 package of it would be a different change: `release4.3` (57a4b6c, 4.3.36) doesn't contain 31cea81 from #520, which is what turns the worker's exit code into "Error extracting data, restored qubes may be incomplete". FACTS.md states this as a limit, and that restores with `--paranoid-mode` were not run.

BLOCKING 3, the issue corrections omit #11402. Accepted, out of scope for this lane: issue texts are edited by the judge. The queue item lists the three bodies that describe the old #545: #11402 ("records each failed archive and raises `Failed to extract: ...`"), and #11383 and #11401, which name #545 as their fix.

NON-BLOCKING:
- One flag in `ExtractWorker3`, the importer checked after joining, the joined process cleared, a non-zero exit after the queue, the parent's existing message reused: fixed in the owner, exactly so.
- Keep the import diagnostic when only the import fails: fixed. An import-only failure keeps the import process's own message ("Failed to restore volume ...", "Inner tar error for dom0-home") and adds no "unable to extract files ... tar output" line with empty tar output, which the PR's version printed.
- Two real-worker tests, the second through the volume handler after reading the stream; three arms, the slow suite and pylint on base and revision: done. `test_031` calls `_handle_volume_data()` after the stream is read. Both tests fail on main and with the fix reverted and pass with it; CI's commands (`ENABLE_SLOW_TESTS=1 xvfb-run ./run-tests`, pylint) give the same 2 errors as main and 10.00. One limit, recorded in DECISION.md: with only the exit-code check removed, `test_031` can still pass when `check_processes()` sees the dead import process first, which is the other place that sets the flag; with only the re-raise removed it fails.
- Keep compressed and uncompressed qube and dom0 cases and `--verify-only`, check contents, don't claim a repair: done live (sha256 of the restored files; the truncated restores leave a 92434944-byte dom0 file of 157286400 and an empty private volume with every tree).
- "#5393 is a user's report of exactly this": removed from the plan.
- "no attacker" for the `qubes.xml` bound: reworded; the bound matters only for a backup an attacker made, which `--paranoid-mode` restores in a disposable.
- "Also needs changes 4's verify-only handlers to be useful": removed; the plan now says C would decide the open design question on #3498.
- The long sentence about the flag: rewritten as a list.
- "Honest restores", "dispvm (paranoid) restores": now "restores of complete backups" and "restores with `--paranoid-mode`".
- The plan opening with the inventory: the PR text is written by the prose step from FACTS.md, which starts with the symptom; the inventory stays in the plan.
- Target main, one commit, subject, `[bug:low]`, `Fixes QubesOS/qubes-issues#11402`: done, with the subject `backup: do not report success if an archive failed`. `backup:` is marmarek's prefix for this package ("backup: fix expat import"), and the subject says what the commit achieves (ben-grande on #457). Signing is the judge's step.

CHOICE: B, amended. Taken: B.
