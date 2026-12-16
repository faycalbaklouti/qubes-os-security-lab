# Tracker note: the parts dropped from qubes-core-admin-client#545

These changes were in #545 until 16 Dec and are not resubmitted (non-security findings stay in the tracker). The old head 553dbb36 holds the code.

- scrypt parameters of the backup header bounded before decryption, with a new --ignore-scrypt-limits option (QubesOS/qubes-issues#11401): a crafted header keeps scrypt busy for a long time before the passphrase is checked. CPU only, no security impact claimed.
- 32 MiB limit on the decompressed qubes.xml: a separate problem from the exit code.
- Missing-volume check for format-4 --verify-only (QubesOS/qubes-issues#11383, part of #3498): depends on the open design question in #3498 (check the volumes listed in qubes.xml, or add a file list to new backups).
- Discard handlers for --verify-only: needed by the check above.
- Also found while narrowing: a volume import that fails inside _handle_volume_data() while tar succeeds is only logged and the restore still succeeds.
