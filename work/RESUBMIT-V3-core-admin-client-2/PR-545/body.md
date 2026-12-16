When a backup archive is broken or truncated, qvm-backup-restore logs "unable to extract files for ..." but still prints "-> Done." and exits 0. The restored qube may be incomplete. This affects compressed and uncompressed backups of qube volumes and dom0's home directory.

The extraction worker logs the failure, continues with the remaining archives and exits 0. restore_do() sees only that exit code. The worker now records the failure when logging it and exits 1 after processing the remaining archives. restore_do() then reports "Error extracting data, restored qubes may be incomplete", and qvm-backup-restore exits non-zero.

An archive counts as failed if tar or the data import process exits non-zero, or if tar is forcibly terminated (only after a failure). The import check matters for dom0's home in an uncompressed backup. There the extract step is "cat", which can exit 0 even when the import fails.

A failed volume import in _handle_volume_data() is still only logged if tar succeeds. I'd fix that separately.

<details><summary><strong>Testing and verification</strong></summary>

I tested RPMs built from 4.3.36 plus #520 with and without this fix on Qubes OS 4.3.2 dom0. I used backups of a qube (compressed and uncompressed) and of dom0's home, each missing its second data chunk. Before the fix, each restore printed "-> Done." and exited 0; after it, each exited 1. Intact backups still pass --verify-only and restore with exit 0, and the restored files match the originals. The two new unit tests fail on main and with the fix reverted, and pass on this branch. I did not test --paranoid-mode restores or the message in the GUI restore tool. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-admin-client__545-rework/README.md

</details>

<details><summary>Qube backup missing its second chunk (4.3.36 + #520)</summary>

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
