BLOCKING: none
NON-BLOCKING:
- Smallest fix | Both callers must unpack without restoring arbitrary symlinks, recreate only same-directory links to regular files, and publish the validated repository. The diff does that in one place.
- State ownership | `unpack_repo_artifact()` owns download (`api/gitlab_api.py:306-310`), extraction and link classification (`312-319`), validation and link creation (`320-338`), and publication (`341-342`). `run_test()` and `run_test_pr()` delegate at lines 382 and 597. Neither duplicates the filter or changes scheduling.
- Existing helpers | I searched the supplied module and patch for `artifacts/download`, `iter_content`, `zipfile`, `unzip`, `symlink`, `TARGET_REPO_DIR`, `rename` and scheduling functions. The helper reuses `TARGET_REPO_DIR` (`api/gitlab_api.py:30`). No existing extraction helper or applicable unit fixture appears in the supplied source or repository guide.
- Deletions | None. Keep both extraction passes and the separate `islink()` check at `api/gitlab_api.py:334`. `isfile()` follows symlinks, so removing that check would admit link chains. No tests were added or changed, and no guard-only tests need removal. ([docs.python.org](https://docs.python.org/3/library/os.path.html))
- Behaviour beyond the bug | `api/gitlab_api.py:312-342` drops stored modes and timestamps, publishes only the `repo/` subtree, and replaces an existing empty destination directory where the former `mkdir()` failed. A nonempty destination still fails. These are consequences of the extraction and publication change. No unrelated operators, configuration defaults or existing tests change. ([docs.python.org](https://docs.python.org/3/library/os.html))
- Verification | The supplied source matches the patch's destination blob `bd3e47b` for the recorded tree `e407fbde02ddf49a6655b1862e340c435581597d`. I reviewed the recorded test results in `DECISION.md:44-46`; I did not rerun them.

CHOICE: n/a
VERDICT: ship
