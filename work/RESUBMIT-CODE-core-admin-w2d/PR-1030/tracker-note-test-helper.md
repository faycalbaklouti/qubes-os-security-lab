# The dom0 home restore test leaves its directory behind if restore fails

Status: tracker only, nothing is sent. It is a weakness in a test helper, not a bug users can hit. The helper is
`backup_restore_dom0_home()`, which serves the two integration tests that the revision of
QubesOS/qubes-core-admin#1030 adds. It doesn't change what the tests prove, and it showed up in no run.

## What happens

The helper registers the removal of the new `~/home-restore-*` directory after the restore returns:

```python
        old_restore_dirs = set(glob.glob(restore_pattern))
        self.restore_backup()
        (restore_dir,) = set(glob.glob(restore_pattern)) - old_restore_dirs
        self.addCleanup(shutil.rmtree, restore_dir)
```

The restore client creates that directory before it extracts dom0 home. If the restore fails after that point,
the test fails, as it should, and the copy of dom0 home stays on the test machine. One way to get there is a
failure of the chown that the client runs on the restored directory. The client then logs an error, the test
fails on the logged error, and the cleanup is never registered. The next dom0 backup on that machine includes the
leftover directory.

## Why it is not changed in the PR

It needs a failure of restore itself. No state of the end-to-end run produced one: not the stock package, not the
package with the change, not the stock package again. The effect is one leftover directory on a test machine
after a test that already failed. Handling it means more code in the helper for a path nobody has seen fail.

## Fix, if a maintainer wants it

Register a cleanup before the restore that removes the `home-restore-*` directories that are new since the
helper started. It must keep the difference to directories that existed before, and never remove every
`home-restore-*`.

## Also seen: the fixture's own backup directory

The helper writes its backup outside dom0 home, to `/var/tmp/test-backup`. The existing `test_100` does the same.
By then the fixture has already created its own backup directory in the home of the user who runs the tests. At
the end the fixture removes only the directory the test points to. The empty one stays until the next test starts
and removes it. This is the existing behaviour of `test_100`, not something the change adds.

Models used: finding by Gemini 4 Neon and GPT 6.3 Astra, analysis by Claude Fable 5.2, text by Claude Fable 5.2.

Written with AI assistance.
