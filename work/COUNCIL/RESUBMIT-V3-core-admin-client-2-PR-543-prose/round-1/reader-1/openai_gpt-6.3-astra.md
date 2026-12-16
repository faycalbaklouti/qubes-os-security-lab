1. A malicious backup can give a restored qube Admin API permissions intended only for the restore process. The fix makes dom0 remove the two restore tags once the restore disposable exits.

2. Users who restore an untrusted backup with `--paranoid-mode` can end up with a qube that can list all their qubes without their permission. That access persists until the next paranoid restore clears the tag.

3. Dom0 removes `backup-restore-mgmt` and `backup-restore-storage` from restored qubes after the restore disposable exits.

4. Paranoid mode assumes the backup can control the restore disposable, so dom0 cannot rely on the disposable to filter those tags.

5. Does cleanup also run after a failed or interrupted restore? Can a restored qube exercise those permissions before cleanup? Do both tags get removed without disturbing unrelated tags or legitimate restore operations?

6. I would skim the disclosure: “Written with AI assistance: AI models found the bug, wrote the fix, the test and this description, and ran the tests on a bare-metal Qubes OS 4.3.2 machine and in the CI container, with no step checked by hand.”

7. Yes. I’d want to see that the same restored qube loses access after the fix, that both tags are covered, and that an ordinary paranoid restore still succeeds.
