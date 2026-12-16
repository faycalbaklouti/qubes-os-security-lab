# Responses, round 1 (plan), PR 545

BLOCKING
1. Forced cleanup can still report success. Accepted, fixed in the owner: cleanup_tar2() treats terminate=True as a failure too. Every caller that passes terminate=True does so after a failure (check_processes(), the unexpected-chunk path, the QUEUE_ERROR cleanup at the end of __run__), so the condition is "terminated, tar non-zero, or the joined import process non-zero". One flag, set in that one branch. A regression case for the unexpected chunk is added.
2. Installed-package proof. Accepted: the fix is backported onto release4.3 (v4.3.36), built as RPMs and installed on a Qubes OS 4.3.2 dom0 (stock 4.3.36 before, the build after, stock again after), and run on uncompressed backups of dom0's home and of a qube, each repacked without its second chunk, a compressed backup with a broken chunk, the intact backups (restored contents compared by sha256) and --verify-only of the intact backups. Named as a 4.3 backport. Source-tree runs are dropped.
3. Visible claim. Accepted: "qvm-backup-restore can exit successfully after the extraction worker reported an error"; the non-zero worker exit after the remaining archives; no GUI claim (not tested). The import path where tar exits 0 and the volume import fails inside _handle_volume_data() stays as it is and is named as a limit in the spoiler.
4. Folds. Accepted.

NON-BLOCKING
- Worker boolean, exit 1 after __run__(), no extra traceback. Accepted, as planned.
- Import status separate from tar; clear import_process; dom0 test handler consumes the stream before raising; no re-raise in the volume handler. Accepted, all four.
- Existing fixture, check recovered bytes. Accepted: tests in TC_00_BackupRestore under self.restore.tmpdir, checking the bytes the good archive's handler received. CI on main and each commit.
- Title. Partly accepted: `backup/restore: exit with an error when extraction fails [bug:low]`, which names the exit behaviour (#457) and fits 60 characters; the same subject on the fix commit.
- #5393 wording. Accepted: "A user reported a similar failure in QubesOS/qubes-issues#5393."
- XML limit rationale. Accepted: "addresses a separate problem"; the stale fix references on #11383 and #11401 go to the orchestrator.
- Terminology. Accepted: "intact backups", "before the fix, with the fix and with the fix reverted".
