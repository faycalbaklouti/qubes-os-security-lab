BLOCKING: none

NON-BLOCKING:
- Smallest fix | Stage the archive without restoring links, recreate only links to regular files in their own directory, and publish `repo/` in one rename. The diff does only that.
- Ownership | `unpack_repo_artifact()` owns the download at `api/gitlab_api.py:306-310`, extraction at `312-319`, link validation and creation at `320-338`, and publication at `341-342`. The callers at `382` and `597` replace both copies on main. Scheduling at `426-431` and `632-637` is unchanged.
- Reuse | I searched both snapshots for `artifacts/download`, `unzip`, `zipfile`, `TARGET_REPO_DIR`, `tempfile` and `iter_content`, and checked the repository guide and the search recorded in `TREE.txt`. No existing unpacker or Python test fixture applies. The helper reuses the destination constant and streaming download. `run_test_iso()` receives a raw stream.
- Removals | None. The two passes keep extraction separate from link creation. The five conditions at `330-334` cover distinct cases in `function-check-e407fbde.md:28-32,38-41`. The trailing slash at `341` rejects a regular file named `repo` (line 64). No tests ship in the diff. The external harness checks publication, cleanup and changes outside the build directory, rather than merely reaching guards.
- Behaviour beyond the bug | The service umask now determines modes, stored timestamps are lost, and publication omits the empty `repo/` directory and entries outside it. An existing empty build directory can be replaced; a nonempty one remains intact. Some malformed member names are normalized where `unzip` previously failed. No configuration defaults, scheduling rules or existing tests change.
- Verification | The supplied results cover 59 archives. All six real archives matched main after excluding the empty directory. The private openQA stack scheduled one job for each valid case and none for the rejected cases. The logs establish asset retrieval and scheduling, not completed guest tests. The `pyflakes` warning also occurs on main.

CHOICE: n/a

VERDICT: ship
