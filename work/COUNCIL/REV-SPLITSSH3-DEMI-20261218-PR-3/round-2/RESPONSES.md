# Round 2 responses (patch), author Claude Fable 5.1 (refusal fallback for Claude Opus 5.5)

Critic: GPT 6.3 Astra. Reviewed tree: d0cca072c22a (fix ebeaee3, tests c3f46e1). Revised tree: 4f35db1bff0e (fix 9219516, tree 27c0d8158a21; tests 0cbc1cf). `git diff --shortstat main`: before 9 files +165 -39 (106 non-test lines), after 9 files +171 -39 (108 non-test lines): the NUL check (+3, `import errno` +1) and a shorter file header (-2); tests +4.

## Blocking

1. `load-keys` dies on a NUL byte in an option file (`ValueError: embedded null byte` from `subprocess`, not an `OSError`), so the service would exit and restart every 5 s. Fixed in the owner: `read_options()` raises `OSError(errno.EINVAL, "embedded null byte", path)` when an option contains a NUL, so the existing per-key handler prints `<file>: embedded null byte` and skips that key; the CLI stops there, the service goes on. Reproduced before the fix and shown after it in the harness as user `nobody` against a real ssh-agent (tmp/sem/sem.out case 15: default mode exit 1 and an empty agent, `--ignore-errors` loads `b_plain` and `c_life`). The integration test test_090 gets the NUL file as its third case (`printf -- '-c\0\n' >`), with the second key present: reload must fail, name the file and leave the agent empty. The service side of the same per-key path is covered by test_100 (dangling link) and by the harness.
2. No fixed or reverted integration run yet. Fixed in the proof, not the code: the round ran on purpose before the fix arms, so that a code change would not waste a lab run. The remaining driver steps run the rebuilt packages on Fedora 44 (enforcing) and Debian 13: the fix commit alone (8 existing tests), the branch (11 tests, both templates), the shipped package again with the three new tests (fail again), plus the client scenario with the loader's SELinux domain (`ps -Z`, audit exec records), AVC denials and the option-file probe. Results go on the proof page before the texts are written.

## Non-blocking

3. Read the key file incrementally instead of whole. Rejected: files in `identities.d` are keys of a few KB; an incremental scan adds code for no user-visible difference (code skill C3.4), and the outcome (key or not) is the same as `grep -q`.
4. `ssh-add`'s success messages now reach the journal in service mode; use `-q` there. Rejected, with the change named in the commit message: the loader's own errors and `ssh-add`'s errors must reach the journal (they say why a key is missing), and tying `-q` to `--ignore-errors` would give that flag a second meaning. The success lines are the vault's own service saying which keys it loaded, in a journal only root reads; the commit body now says "ssh-add's messages now reach the journal".
5. Keep `lstat()` plus the real read, bytes, literal globbing, sorted order and `--`. Accepted; that is the code.
6. Size, one implementation, VM packaging only. Accepted; unchanged.
7. Tests: the removed lines are the extracted poll loop; keep the helpers and the three tests. Accepted; unchanged apart from point 1.
8. Commit 1 wording (W2/W11). Accepted: "Add load-keys, a Python program that loads the keys of one directory, and have both scripts call it."
9. Commit 1 (S6/T7), the CLI sentence. Accepted: "When split-ssh scans the directory it stops at the first key that fails to load and exits non-zero, as it already did when ssh-add failed."
10. Commit 1 (W7/S3/T7), "nothing in the service's own domain touches ~/.ssh any more" is too broad (`install -d` on the key directory). Accepted: "the start script no longer reads the option files itself."
11. Commit 2 (S3/T3), three "Check that" sentences. Accepted: "Check that the agent service enforces a key's confirmation option. An option file that exists but can't be read must stop 'split-ssh reload' before the next key and be named in its error; the service must report it, skip that key and load the others."
12. Subjects and bare issue references pass; keep them; verification and disclosure stay in the PR body. Accepted.

Also changed on my own account: the four-line header of `load-keys` is now two lines (what the program does); pylint on the file reports only the docstring and module-name conventions (C0114, C0116, C0103), as on the reviewed tree; black, mypy --strict and py_compile are clean; shellcheck shows only the pre-existing SC2015.
