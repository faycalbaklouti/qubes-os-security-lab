When a backup archive is broken or truncated, qvm-backup-restore logs "unable to extract files for ..." but still prints "-> Done." and exits 0. The restored qube may be incomplete. This affects compressed and uncompressed backups of qube volumes and dom0's home directory.

The extraction worker logs the failure, continues with the remaining archives and exits 0. restore_do() sees only that exit code. The worker now records the failure when logging it and exits 1 after processing the remaining archives. restore_do() then reports "Error extracting data, restored qubes may be incomplete", and qvm-backup-restore exits non-zero.

An archive counts as failed if tar or the data import process exits non-zero, or if tar is forcibly terminated (only after a failure). The import check matters for dom0's home in an uncompressed backup. There the extract step is "cat", which can exit 0 even when the import fails.

A failed volume import in _handle_volume_data() is still only logged if tar succeeds. I'd fix that separately.

[collapsed: Testing and verification]

[collapsed: Qube backup missing its second chunk (4.3.36 + #520)]

Fixes QubesOS/qubes-issues#11402
Related to QubesOS/qubes-issues#5393

Written with AI assistance: AI models found the bug, wrote the fix, the tests and this description, and ran the tests on a Qubes OS 4.3.2 system and in the CI container, with no step checked by hand.
