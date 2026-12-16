# Round 2 (patch) responses, QubesOS/qubes-app-linux-split-gpg2#43

Author: Claude Opus 5.5. Critic: openai/gpt-6.3-astra, `RESULT: clean`, no blocking points, verdict "ready after the non-blocking changes". Reviewed: the series `54964ff9` (trees `3e6bc24d`, `349e0464`, `cebb9a7e`).

`git diff --shortstat origin/main...` before this round: 3 files changed, 93 insertions(+), 1 deletion(-). After: the same; this round changed two commit messages and no file.

## NON-BLOCKING

1. Commit 1's subject says "decrypt", but the test shows forwarding to the agent, not a successful decryption. Accepted: the subject is now `tests: check PKDECRYPT with a restricted encryption subkey` (58 characters, the same form as commit 3's subject). The body already says what is checked.
2. The comment in `refuse_wrong_key_usage()` ("gpg tries every RSA key and goes on after an error") overstates the search. Rejected for this branch: the comment is in the shipped server module, and the module stays byte-identical to the one built and tested end to end (installed module prefix `f7dd5dc5846d28a8`). The comment is there to explain why the refusal keeps the connection open, and that part is what the scratch runs show: gpg 2.4 sends `SETKEY <primary>` and `PKDECRYPT`, gets the error and goes on to the subkey (`logs/verify/scratch-hidden-c3.log`). The critic notes the same ("not a reason to change the tested implementation"). The precise wording is in the commit message.
3. Put the captured gpg error into the skip reason of `test_016`. Rejected for this branch, for the same reason: `test_server.py` ships in the package (`%{python3_sitelib}/splitgpg2` in `rpm_spec/split-gpg2.spec.in`), so a changed skip message means a final tree other than the one tested end to end. The skip can hide nothing on GnuPG 2.4: the test runs and passes on 2.4.4 and on Debian 13's 2.4.7, and it fails when `r` is removed (`logs/verify/mut-no-r-test016.log`). On Debian 12 it skips with GnuPG 2.2.40, which rejects the usage name (`gpg: -:6: invalid usage list`, `logs/deb12/renc-batch-keygen.log`).
4. Keep the two keygrip lookups, the socket fixture, `try`/`finally` and the prompt assertions. No change.
5. Keep the one capability field, `er` and `sca`, the named error code. No change.
6. Keep `fake_respond()` as in `command_SCD()`. No change.
7. Commit 2 doesn't say that keys missing from the keyring stay unchecked with `allow_keygen`. Accepted: the message now says "Keys missing from the keyring are allowed only with allow_keygen and stay unchecked." It says nothing about who created such keys.
8. Commit order, subjects, structure. No change.
9. Keep the live RSA results, the ed25519 primary-key failure (the same in every arm) and the separate signing-subkey check apart in the texts. Accepted for FACTS.md and the proof README.

CHOICE: C as revised after round 1; the final tree stays `cebb9a7ef9a86da0a785fa02c7d4e98b763c670d`.
