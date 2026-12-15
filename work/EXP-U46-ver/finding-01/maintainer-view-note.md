# Maintainer-view note and C8 / D6 check (EXP-U46-ver, finding-01)

## C1.2 three-line maintainer note

1. **Owning layer and trust domain:** `api/gitlab_api.py` (`run_test` and `run_test_pr`) is the server-side boundary where untrusted GitLab `publish:repo` ZIP archives enter the openQA server (`geekotest:www`, `/var/lib/openqa/factory/repo`).
2. **Existing helpers and stdlib:** Python stdlib `zipfile`, `stat`, `tempfile`, `shutil`, and `pathlib.PurePosixPath` replace the external `unzip` subprocess and remove the need for external `find`, eliminating parser differentials and external binary assumptions.
3. **Sibling call sites:** Both `run_test` and `run_test_pr` duplicated the exact same download/unzip/rename block; `run_test_iso` streams a raw ISO file and does not unpack archives. Consolidating both callers into `unpack_repo_artifact(job_url, buildid)` fixes both paths together.

## C0.1 one sentence per hunk

- Hunk 1 (imports): adds stdlib modules (`shutil`, `stat`, `zipfile`, `zlib`, `PurePosixPath`) needed for pure-Python ZIP validation and staged extraction.
- Hunk 2 (`_resolve_repo_symlink` and `unpack_repo_artifact`): validates archive paths, modes, and relative in-tree regular-file symlinks before extracting into a mode-`0700` staging directory with `finally` cleanup and atomic `os.rename` publication.
- Hunk 3 (`run_test`): replaces the duplicated direct `unzip`/rename block with a call to `unpack_repo_artifact`, returning HTTP 400 on invalid archives.
- Hunk 4 (`run_test_pr`): replaces the second duplicated direct `unzip`/rename block with the same call to `unpack_repo_artifact`.

## C3.1 size justification (97 insertions, 26 deletions; net +71 non-test lines)

A shorter post-`unzip` `find -type l` check (EXP-U46's `b7290b44`, +31/-26) failed in two real ways when tested end to end:
1. It broke real production `qubes-core-qrexec` (`18935130851`) and multi-PR `qubes-continuous-integration` artifacts with HTTP 400 because Arch Linux `repo-add` legitimately creates `repo/vm/archlinux/pkgs/qubes-test.db -> qubes-test.db.tar.gz` and `qubes-test.files -> qubes-test.files.tar.gz`.
2. It was bypassed by putting a symlink ahead of an entry that causes `unzip` to exit non-zero (e.g. `leak_db.txt` + `leak_db.txt/trigger_rc2`, exit code 2), which raised `CalledProcessError` before `find` / `rmtree` ran and left the symlink published in `TARGET_REPO_DIR`.

Validating ZIP entries before disk extraction, staging in a mode-`0700` temp dir with `finally` cleanup, allowing only relative regular-file symlinks whose lexical walk never leaves `repo/` (blocking `repo/a/link -> ../../repo/key.pub` across the rename), and publishing atomically via `os.rename` is the smallest complete fix without those flaws.

## C8 code checklist (lane checks; judge completes row 12 signing and independent cross-family review)

1. Accountable hunk reasons: yes (above).
2. Allowed to send: yes (demonstrated security issue crossing PR artifact -> openQA server boundary; zero duplicates on GitHub, `submissions.md`, or `JUDGE-QUEUE` after withdrawing EXP-U46's flawed item).
3. Reproduced on current `main` (`75ca7bdbab520b1d09b50c30da3a412c19de3ac1`): yes (`raw-logs/openqa-three-arm-e2e.log`).
4. Owning layer / existing helpers / sibling call sites: yes (above).
5. Non-test diff size counted and justified (>30 lines): yes (97+/26-, justified above).
6. Every hunk needed: yes.
7. Must-keep-working list passed (real `qubes-core-admin` and `qubes-core-qrexec` artifacts + `run_test`): yes.
8. Lint/compile (`pyflakes` 4.1.0, `python3.12 -m py_compile`): yes, zero new warnings.
9. Three-arm test result (stock -> fix -> revert): yes (`raw-logs/openqa-three-arm-e2e.log`).
10. Run in real openQA + Apache2 environment (openSUSE Leap 15.6 container): yes; production host not queried.
11. Commit style (56-char `api:` subject, no title tag, no `Co-authored-by`): yes.
12. Author identity `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`: yes; unsigned bundle ready for judge GPG signing.
13. Code reads like neighbours, no issue-shaped comments: yes.
14. Review revisions: n/a (new PR).
15. Mailing-list patch: n/a.
16. D6 description check: 237/250 visible words (Para 1: 42/60, Para 2: 69/70, Para 3: 47/60, Para 4: 42/60, Para 5: 4/10), 3x3 table, 4 folds, 0 internal vocab hits, ends with `Written with AI assistance.` — PASS.
