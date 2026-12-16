BLOCKING: none

NON-BLOCKING:
- Smallest fix | Reject names containing `/` or equal to `..` before hashing any listed file. The production diff does only that.
- Ownership and duplication | `qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo:37` extracts the section once. Lines 40–44 validate names; lines 54–59 read the same records to compute digests and sizes. Keep both passes: GPG can mask a failure inside the hashing pipeline at line 60.
- Existing helpers | I searched the supplied signing plugin, buildinfo writer, fixtures and repository guide for filename checks, checksum extraction and GPG setup. The writer uses `basename` at line 110. The Python `is_filename_valid()` and `deep_check()` handle different inputs. The test reuses `PROJECT_PATH` and `tests/conftest.py:132–141` for the signing keyring.
- Deletions | None. The empty-list check at line 54 prevents `printf` from introducing a blank record. `tests/test_scripts.py:729–758` exercises real signature verification, the expected digest, missing-package compatibility, rejection and preservation of the original file. Neither rejection case merely checks a guard.
- Behaviour beyond the bug | No options, defaults or existing tests change. Missing packages retain the existing behaviour. The recorded dummy-psu run signs two of six entries on both main and the revision.
- Proof wording | Remove “signs nothing” from `PROOF-README.md:3,7–8`. `qubesbuilder/plugins/sign_rpm/__init__.py:153–161` signs the RPMs before invoking the buildinfo script at lines 175–177. Only the rejected buildinfo remains unsigned.

CHOICE: n/a

VERDICT: ship
