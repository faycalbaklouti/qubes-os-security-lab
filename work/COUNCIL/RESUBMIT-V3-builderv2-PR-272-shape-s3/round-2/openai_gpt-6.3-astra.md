BLOCKING: none

NON-BLOCKING:
- Smallest fix | Reject `..` and names containing `/` before the signing pipeline. The diff does only that.
- Ownership | `update-rpmbuildinfo:36` owns the signing directory. `checksums()` at lines 38–40 selects the records once in source. Lines 44–48 validate names; lines 58–63 read them again to compute digests and sizes. The separate pass is necessary because GPG determines the signing pipeline's exit status.
- Reuse | Searched `qubesbuilder/` for `Checksums-Sha256`, `update-rpmbuildinfo` and `is_filename_valid`, and `tests/` for signing fixtures and the key fingerprint. The existing selector is reused. `common.py:72` imposes stricter filename rules. The test reuses `tests/conftest.py:132–141` and the RPM key from `tests/builder-ci.yml:27`.
- Deletions | None. `tests/test_scripts.py:746–753` checks a real signature and digest with a missing package listed. Lines 755–759 check failure and preservation of the original file for both invalid names. Neither case merely exercises a guard.
- Scope | No changes to operators, defaults or existing tests. Invalid names now fail before signing. Missing packages remain nonfatal, and empty checksum sections retain their previous behavior.

CHOICE: n/a

VERDICT: ship
