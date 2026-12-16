# Responses, RESUBMIT-V3-manager-PR-484 round 1 (plan)

Author: Claude Opus 5.5 (writer gate; Fable 5.2 unavailable). Critic: GPT 6.3 Astra, 5 blocking points, 8 non-blocking.
`git diff --shortstat origin/main`: before this round 4 files, +127/-3 (10ecfbf); after 4 files, +129/-3 (b90011d). The two
added lines are the brace assertion asked for in non-blocking point 3; production code is the same size (reordered).

## Blocking

1. `.source` written before `.metadata`. Accepted, fixed in the owner (outcome a). `copy_text_to_qubes_clipboard()` now
   writes `.bin`, empties `.image`, writes `.metadata`, and writes `.source` last. A failed metadata write now leaves
   `.source` naming the previous owner, so qubes-guid never applies dom0's policy to a stale image. The metadata is still
   newer than `.bin` and `.image`, which qui-clipboard's reader requires (`getmtime(METADATA) >= data mtime`). Commit
   message 2 says so in one clause.
2. Permissions dropped without checking the launcher. Accepted as a check, no code (outcome d for the umask). Live run 1
   (perf2bm, Log Viewer started as `user` through `systemd-run --uid=user`, `.metadata` removed first) created
   `qubes-clipboard.bin.metadata` as `user:qubes 644`, next to qubes-guid's own `.source` and `.xevent` (`user:qubes 664`)
   (run1/live-v3.log). qubes-guid, qui-clipboard and Log Viewer all run as that user in dom0 and in a GUI domain, so the
   owner can rewrite it. Live run 2 checks that qubes-guid rewrites it on the next qube copy (`guest_copy` waits for the
   source qube's name in `.metadata`). A copy run under sudo is not a supported use; the umask stays out (C3.3).
3. The base arm errors at fixture setup. Partly accepted. On `main` the fixture can't patch `CLIPBOARD_IMAGE` and
   `CLIPBOARD_METADATA` because main has no such files, so the tests error (`logs/ci-484-arm-base.log`: 4 errors). The
   reverted arm keeps the constants and restores main's `copy_text_to_qubes_clipboard()`: 3 of 4 fail on assertions
   (stale image kept, metadata not written, both oversized copies written; the 256,000-byte copy passes as it should)
   (`logs/ci-484-arm-revert.log`). Adding `create=True` would change nothing on the shipped tree, where the attributes
   exist; it would be test code that serves only this experiment, so it isn't added (outcome d).
4. The live comparison doesn't isolate the change; the #278 consequence isn't shown. Accepted. The official package is
   built from `release4.3` 15f8d8e (tag v4.3.25-1), and the test build is that commit plus the three commits, with
   `clipboard.py` byte-identical to the PR branch (release4.3's `clipboard.py` equals main's). The proof adds a payload
   comparison of both RPMs. The GUI daemon and agents stay fixed within each comparison (main builds for the image arms,
   4.3 packages for the text arm). The #278 consequence is cited as that PR's code, not as a live result; the live claim
   is limited to the writer's refusal (300,000 bytes refused, clipboard files unchanged).
5. Folds conflated. Accepted: bold Testing and verification spoiler (environment, before/after, regression, limits,
   one full-screen screenshot pair, proof link), then plain folds with the decisive lines of each run.

## Non-blocking

1. Owner and deletions: accepted, as done.
2. Keep the record and the 32-bit timestamp; link the reference writer and parser in the proof: accepted.
3. Single-line JSON passes the line check: accepted, `lines[0] == "{"` and `lines[-1] == "}"` asserted.
4. Size limit as its own commit, the #278 dependency stated: accepted; commit 1 names #278 and #361; the refusal test
   checks that the previous clipboard stays.
5. Package lists vs #451: checked with `git merge-tree`: #451 already conflicts with main in debian/install,
   rpm_spec/qmgr.spec.in, test_backup.py and test_vm_settings.py; this branch adds no conflict to those.
6. Open the description with the symptom: accepted for FACTS.md and the body.
7. Commit 2 wording: accepted ("With image support in the global clipboard, ... A copy from Log Viewer leaves that file
   unchanged, so ... the next paste still sends that image").
8. Dialog wording with the limit: rejected. The three sibling messages in this function say "... Qubes clipboard!", and
   Simon Gaiser's #361 uses "Text in dom0 clipboard is too big!"; "Text is too big for Qubes clipboard!" follows both.
9. Reply: accepted; the reply only says what changed in the code since 10 Dec.

## Decision

Option B: the shipped tree is b90011d (tree 2b1b404f). Next: patch round 2, then the shape round on the final tree.
