# Responses, round 2 (patch), QubesOS/qubes-core-admin#1030

Author: Claude Fable 5.2. Result of the round: 3 valid critiques, 1 blocking point (GPT), accepted. It changes
the decision: the tree is no longer kept. The fix (five deleted lines) and the changed assertion in `test_613`
stay exactly as in the PR; the two integration tests are reworked and get smaller. New head `3f507235`, tree
`585ed1c430dacd0f18cc34c5c4af47efbb474996`, on `main` `a9419362`.

## openai/gpt-6.3-astra

| Point | Answer |
|---|---|
| B1 `open(path, "w")` plus `addCleanup(os.unlink, path)` can overwrite and then delete an existing file in dom0 home | Accepted, fixed in the code that owns it, with no new branch. The PR's own helper `make_dom0_home_file()` is removed. Both tests now call the suite's `create_local_file()` (`qubes/tests/__init__.py`, marmarek, `984a070f`), which maintainers' integration tests use for fixed-name files in dom0 at five call sites, with `mode="x"`. An existing file makes `open()` raise before the cleanup is registered, so it is neither truncated nor removed, and `test_102` knows the file it checks was created by the test, as root. |
| N1 keep the deletion in `Backup.get_files_to_backup()`, reject R3 | Kept. |
| N2 keep the `test_613` change | Kept. FACTS.md says the old assertion required the chown call. |
| N3 separate integration tests, reject R1 | Kept. |
| N4 four account lookups; prefer R2 if it reduces the code, without a new fixture | Accepted. Each test looks the dom0 user up once and passes the `pwd` entry to `backup_restore_dom0_home()`. Two lookups instead of four; the integration tests are 48 lines instead of 59. |
| N5 the restored directory is not removed if `restore_backup()` fails | Not changed (triage outcome d): the directory is left only when restore itself fails after creating it, which happens in no arm of the run, and the effect is one leftover directory on a test machine after a test that already failed. The helper still removes only the directory this restore created, never every `home-restore-*`. Recorded in the tracker note. |
| N6 the client rejects a user-name mismatch, keep the user name in the path | Accepted, and my round-1 answer was wrong on this. I checked `qubesadmin/backup/restore.py` on client `9bd168a0`: `Dom0ToRestore.username` is the basename of the archived home, and a mismatch with the local user makes dom0 home a problem entry unless `ignore_username_mismatch` is set. So whenever the restore runs, the two names are equal. The path keeps the user name (`user_info.pw_name`); the item is removed from the tracker note. |
| N7 subject and `backup:` prefix | Kept. `git log` on `main` has 130 subjects starting with `backup:`, 98 of them by marmarek; the checker's prefix list holds only the four most frequent. Recorded in the lane note. |
| N8 to N11 commit body | Accepted. Two sentences for the two effects; "qubesd runs" names the agent; "couldn't read some root-owned files"; no article before the program; the conclusion is stated. |
| N12 failure first, no test inventory | Kept. |

## anthropic/claude-opus-5-5

| Point | Answer |
|---|---|
| N1 name who runs the chown | Accepted: "qubesd runs "sudo chown -R <user>" on dom0 home first, also when the client only asks for the backup summary (admin.backup.Info)." |
| N2 two propositions in sentence 1 | Accepted, split. |
| N3 state the conclusion | Accepted: "So the chown is no longer needed." |
| N4 GUI symptom in the PR body | In FACTS.md for the prose step. |
| N5 prefix WARN | Recorded, see GPT N7. |
| N6 4.3 clause | In FACTS.md: `release4.3` has the same chown. |
| N7 the two latent faults, "if the tree changes" | The tree changed, so: the `test_102` docstring now says what the test proves ("Root-owned file in dom0 home keeps its owner and is restored"). The path keeps the user name, see GPT N6. |
| N8 disclosure | In FACTS.md and push.md: the fix and the changed assertion are as Claude Opus 5.5 wrote them in lane REPLY-8867; the two integration tests are Opus 5.5's, reworked by Claude Fable 5.2 in this lane (14 lines added, 24 removed against the PR's head); the commit message is by Claude Fable 5.2. |
| N9 an Anthropic critique is not the independent shape review | Agreed. The shape round's OpenAI and Google verdicts are the ones that count. |

## ai-gateway/gemini/gemini-4-neon

| Point | Answer |
|---|---|
| N1 prefix, the word "backup" twice | Kept, see GPT N7. The subject is the PR's title today, and `backup:` is how this file's commits are titled. |
| N2 sentence 1 | Accepted, split. |
| N3 "runs the tar as root" names only tar | Accepted: "Now qubesd reads dom0 home as root", which covers the summary call as well. |
| N4 the changed existing test | Recorded in the lane note and in FACTS.md: the removed `assert_called_once()` asserted the chown call this commit deletes. |
| N5 provenance of the kept lines | In push.md: the judge checks the REPLY-8867 transcript before pushing. |
| N6 the failed-chown case in my round-1 answer | Accepted, the tracker note is corrected: if restore's own chown fails, the client logs an error, `restore_backup()` fails on it, and the cleanup is never registered. Still outcome d. The other two test-only items are resolved as said under GPT N6 and Opus N7. |

## Other changes in this round

- `test_103`'s docstring is one line and no longer carries the issue URL; the commit message has the `Fixes` line.
- The commit is rebased onto `main` `a9419362`.

## Size

`git diff --shortstat`: before this round (`e4f81ba1..5b3a5b02`, the PR's tree) 3 files, +60 -6. After
(`a9419362..3f507235`) 3 files, +49 -6. The tree changed, so the earlier end-to-end run no longer covers it; the
three arms are run again on a package built from this revision.
