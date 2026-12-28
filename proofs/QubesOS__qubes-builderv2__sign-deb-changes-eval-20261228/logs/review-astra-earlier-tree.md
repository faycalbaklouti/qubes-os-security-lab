## Part A. Shape review

Reviewed tree `ed9d2f4bfcdadc72fb3f4bc90b4aa6f3d8233d98`, confirmed against the requested base. The diff adds 34 production lines and 93 test lines across two commits.

1. **Smallest change.** Validate the signing inputs immediately before invoking `debsign`. The diff does this at `qubesbuilder/plugins/sign_deb/__init__.py:72–100,174`. The filename comparison and regular-file checks serve distinct purposes. A general Debian control-file parser would be unnecessary machinery.

2. **State ownership.** `source_deb/__init__.py:185–198,375–385` owns the validated source name. `build_deb/__init__.py:221–226,393–408` derives and records the other filenames. The signing plugin consumes those names rather than reconstructing them. The signing-input check occurs zero times on base and once on HEAD. There is no duplicated signing schedule or filename policy.

3. **Existing helpers and fixtures.** I searched for `debsign`, changes-file helpers, symlink and regular-file helpers, signing fixtures, and source-hash lookups. `common.py:72–87` validates filename syntax, not membership in a build's recorded outputs. `sanitize_line()` at `common.py:111–121` is correctly reused for diagnostics. `executors/container.py:46–65` implements executor-specific symlink rules, not this signing contract. The tests reuse `config` and `home_directory` (`tests/test_plugins.py:70–76`, `tests/conftest.py:131–141`).

4. **Removals.** Remove the single-caller method boundary at `sign_deb/__init__.py:72,174`, retaining its validation in the existing per-build loop. C3.2 explicitly rules out new single-caller helpers absent a maintainer request. I would retain both validation branches, the shared fixture, and the positive and negative tests.

5. **Beyond the bug.** The regular-file requirement also rejects previously accepted symlinked artifacts. This is consistent with the stated defensive contract. No unrelated configuration, publishing, or executor changes.

**Verdict: `shrink`**, solely for C3.2. No additional production machinery is warranted.

## Part B. Correctness and compatibility

- **a) SHOULD-FIX — parser description.** `sign_deb/__init__.py:87–95` describes the scan as what `debsign` does. The Python scan actually applies a broader rejection policy than the range-based, first-match selection at `debsign:746–759`. Its comment should not imply exact equivalence. I did not conduct adversarial bypass discovery or certify equivalence for arbitrary byte sequences.

- **b) Existing safeguard scope.** `debsign:706–722` derives both child names from `.changes` in this invocation. `fixup_control:413–472` updates checksum records using the child path and calculated digests. The patch validates the recorded child-name contract; I did not independently audit additional injection paths.

- **c) No confirmed false positive in ordinary output.** `source_deb/scripts/debian-parser:327–353` separates the epoch and preserves the revision, consistent with local `dpkg-genchanges:276–284`. Native and quilt sources share the `.dsc` naming path. Debug packages have different suffixes. Debian's `FieldsCore.pm:942–964` orders description and changelog text before checksums and files. This is source inspection, not a live pbuilder matrix.

- **d) No wrong test found.** I ran the supplied tests with real `debsign` on isolated Git snapshots:

  | Snapshot | Passed | Failed |
  |---|---:|---:|
  | Base with new tests | 1 | 10 |
  | Reviewed HEAD | 11 | 0 |

  The base failures were five marker assertions, two incorrect-error assertions and three missing symlink rejections (`tests/test_plugins.py:292–303`). Normal signing passed on both. Fixtures isolate artifacts and keyrings; no timing dependency was apparent.

- **e) No additional confirmed legitimate regression.** Existing repository hard links remain compatible.

**BLOCKER:** None established within the reviewed scope. **NIT:** None. The adversarial parser and injection review remains incomplete; this is not a security sign-off. No checkout files were edited or external services contacted.
