# Backup restore from a local path: outer-archive symlinks

When dom0 restores or verifies a backup read from a local path, a crafted outer archive can make the restore write a decrypted chunk through a symlink into any dom0 file the user can write. The fix opens each chunk and its output one path component at a time with `openat` and `O_NOFOLLOW`, so a symlinked file or a symlinked directory is refused. The output is created with `O_EXCL`, and `tar -ixvk` keeps chunks that are already decrypted.

Pull request: [QubesOS/qubes-core-admin-client#575](https://github.com/QubesOS/qubes-core-admin-client/pull/575), fixing [QubesOS/qubes-issues#11483](https://github.com/QubesOS/qubes-issues/issues/11483).

## Commits

Both commits are OpenPGP-signed with RSA key `B0DB4EF9700ECD61DE927F40C639016166787AC6`. Signing changed neither blobs nor trees, so each signed commit has the same tree as the unsigned review commit.

| Commit | Signed | Unsigned review commit | Tree |
| --- | --- | --- | --- |
| base | | `e25f8150ed96` | `ededa56114db` |
| fix | `8756871b3c47` | `2b6cd49cb9ce` | `cca46640efa8` |
| tests | `a4896e9a6ba2` | `5615c1c2978c` | `a80f84d53d40` |

## Live test on Qubes OS 4.3.2 dom0

| Item | Value |
| --- | --- |
| Release | `qubes-release-4.3-6.fc41` |
| Package under test | `python3-qubesadmin-4.3.35-1.fc41` |
| Tools | `scrypt-1.3.3-1.fc41`, `tar-1.35-4.fc41` |

The fix hunk was applied directly to the installed `restore.py` of `4.3.35`. Afterwards the file was put back and its SHA-256 matched the stock package. A full RPM rebuild was not done.

| Test | Before the fix | After the fix |
| --- | --- | --- |
| Leaf symlink, `qvm-backup-restore --verify-only` | `victim_bytes: 38472 OVERWRITTEN: True` | fails closed with `[Errno 17] File exists: 'user.000'`, `OVERWRITTEN: False` |
| Directory symlink `dom0-home -> victim-dir` | `DIR_SYMLINK_RESULT=ALLOWED files=['user.000']` | refused with `[Errno 20] Not a directory: 'dom0-home'` |
| Normal real dom0 backup, `--verify-only` | not run | `rc: 0` |

The directory-symlink case calls `BackupRestore._verify_and_decrypt` on the live dom0 directly. GNU `tar 1.35` does not extract through a directory symlink, so the command line cannot reach that path. The regression run verified a real backup with `qvm-backup-restore --verify-only`. It passed no `--dom0-home` option, even though the banner in the log says so.

## Unit tests and lint

| Check | Result |
| --- | --- |
| `qubesadmin.tests.backup.restore` | 13 of 13 pass |
| Same tests on `main` | 7 failures (`test_041`, `test_042` and five subtests of `test_043`) |
| `qubesadmin/tests/backup` | 52 of 52 pass |
| `pylint` | 10.00/10 |

## Files in this folder

- [`0001-Do-not-write-backup-chunks-through-outer-archive-sym.patch`](0001-Do-not-write-backup-chunks-through-outer-archive-sym.patch): the fix commit.
- [`0002-tests-check-symlinks-and-bad-names-in-backup-chunk-p.patch`](0002-tests-check-symlinks-and-bad-names-in-backup-chunk-p.patch): the test commit.
- [`trees.json`](trees.json): commit and tree IDs of the unsigned review commits.
- [`live-qubes-4.3.2-v2.log`](live-qubes-4.3.2-v2.log): the full dom0 run.
- [`pytest-pylint.log`](pytest-pylint.log): unit tests with and without the fix, plus the lint run.
- [`review-carbon.md`](review-carbon.md): the cross-family code, shape, test and prose review.

<details><summary>Models used</summary>

| Step | Model |
| --- | --- |
| Earlier issue and PR audit | Claude Opus 5.5 |
| Fix, tests and prose | Claude Sonnet 5.5 |
| Review of the earlier revision (code and tests) | Gemini 4 Neon |
| Critique of the current code and tests | GPT 6.3 Astra |
| Cross-family review of the current code, shape, tests and prose | Gemini 4 Carbon |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the code, tests and this page, GPT 6.3 Astra and Gemini 4 Carbon reviewed them, and nothing was checked by hand.
