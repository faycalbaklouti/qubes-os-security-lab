When one archive of a backup is broken or truncated, qvm-backup-restore logs "unable to extract files for ..." but still prints "-> Done." and exits 0. The restored qube may be incomplete while the restore says it succeeded. This affects compressed and uncompressed backups, for the volume of a qube and for the home directory of dom0.

The extraction worker logs the failed archive and goes on with the next one, but then exits 0. restore_do() only sees the worker's exit code, so it never learns about the failure. With this change the worker records the failure where it already logs it. It still processes the remaining archives, then exits 1. restore_do() then reports "Error extracting data, restored qubes may be incomplete", and qvm-backup-restore exits non-zero.

An archive counts as failed if tar exits non-zero, if tar is forcibly terminated (which only happens after a failure), or if the data import process exits non-zero. The import check matters for dom0's home in an uncompressed backup. There the extract step is "cat", which can exit 0 even when the import fails.

One case is still only logged: a volume import that fails inside _handle_volume_data() while tar succeeds. I think that needs a separate fix.

<details><summary><strong>Testing and verification</strong></summary>

I tested on a Qubes OS 4.3.2 dom0 with RPMs built from 4.3.36 plus #520, with and without this fix. I used backups of a qube (compressed and uncompressed) and of dom0's home, each missing its second data chunk. Before the fix, each restore printed "-> Done." and exited 0; after it, each exited 1. Intact backups still pass --verify-only and restore with exit 0, and the restored files match the originals. The two new unit tests fail on main and with the fix reverted, and pass on this branch. I did not test --paranoid-mode restores or the message in the GUI restore tool. Full logs: PROOF_URL

</details>

<details><summary>Before and after: restore of a qube backup missing its second chunk (4.3.36 + #520)</summary>

Before:
```
qubesadmin.backup.extract: ERROR: unable to extract files for .../vm22/private.img.000
qubesadmin.backup: -> Done.
exit=0
```

After:
```
qubesadmin.backup.extract: ERROR: unable to extract files for .../vm22/private.img.000
qvm-backup-restore: error: Error extracting data, restored qubes may be incomplete: unable to extract the qubes backup. Check extracting process errors.
exit=1
```

</details>

Fixes QubesOS/qubes-issues#11402
Related to QubesOS/qubes-issues#5393

Written with AI assistance: AI models found the bug, wrote the fix, the tests and this description, and ran the tests on a Qubes OS 4.3.2 system and in the CI container, with no step checked by hand.
