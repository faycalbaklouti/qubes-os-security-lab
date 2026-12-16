BLOCKING: none

NON-BLOCKING:
- Smallest fix | Reject names containing `/` or equal to `..` before the signing pipeline starts. The production diff does only that.
- State ownership | `qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo:36` owns the directory used to resolve names. `checksums()` at lines 38–40 selects the section once in source. Lines 44–48 validate names; lines 58–63 read them again to hash files. The separate pass lets validation failure stop the script before GPG runs at line 64.
- Existing helpers | I searched the supplied writer, signing plugin, script, fixtures and repository guide. The writer uses `basename` at `rpmbuildinfo:110`. The guide identifies Python's `is_filename_valid()` at `qubesbuilder/common.py:72`, which the shell script cannot call directly. The patch reuses the existing `sed` expression and `tests/conftest.py:131–141` fixture.
- Deletions and tests | Keep both rejection cases at `tests/test_scripts.py:755–759`. They check exit status and preservation of the original file. Lines 747–753 verify a real signature and the present package's digest despite a missing package. None tests only a guard.
- Scope | Drop the claim that a missing package “is skipped” at `tests/test_scripts.py:746`. The existing `stat` failure at `update-rpmbuildinfo:61` can end the hashing loop. The test establishes that signing succeeds when the last package is missing. No existing operator, default or test changes.

CHOICE: n/a

VERDICT: ship
