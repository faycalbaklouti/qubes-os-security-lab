# qubes-core-admin and qubes-core-admin-linux: first-pass test evidence

This page records how the first versions of two dom0 admin patches were tested. They are `qubes-core-admin.patch` and `qubes-core-admin-linux.patch`. Both were revised in the second review pass on 30 November 2026, and the first versions are no longer in this folder.

`qubes-core-admin.patch` was rebuilt on current upstream and tested again ([second-pass evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-core-admin/summary.md)). `qubes-core-admin-linux.patch` keeps the same code, and only its author line was corrected ([authorship](../verification/adversarial-review/second-pass/patch-evidence/authorship/summary.md)). The findings M1 to M6 and L1 to L3 are from the first-pass [source report](../audit/phase1/core-admin.md).

## Results of the first versions

### `qubes-core-admin.patch`

Commit `dbaf566` on the branch `fix/security-hardening`, with base `525f223`, became this patch, for findings M1 to M4 and L1 to L3. Before the fix, 7 of 7 tests failed on `main`. After it, 7 of 7 tests passed, and `bash -n qubes.ConnectTCP` was OK.

### `qubes-core-admin-linux.patch`

Commit `30276f8` on the branch `fix/security-hardening`, with base `27643ac`, became this patch, for findings M5 and M6. Before the fix, 2 of 2 tests failed on `main`. After it, the 2 new tests and the existing `test_qube_connection.py` passed, and `bash -n qubes-dom0-update` was OK.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
