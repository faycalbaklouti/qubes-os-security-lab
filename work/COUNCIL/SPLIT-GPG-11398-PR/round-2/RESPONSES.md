# Round 2 (patch) responses, SPLIT-GPG-11398-PR

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (the only valid critique).
Reviewed tree: 9857bc7 (tree 12c43196). Revised tree: 591be64 (tree dc7edf09).
`git diff --shortstat 7cf7339`: before 3 files, 118 insertions, 2 deletions; after 3 files, 121 insertions,
2 deletions. The wrapper shrank by 2 lines (the short-option regex is gone); the tests grew by 5 lines for B2 and
N3, which asked for them.

## Blocking

B1. "`--always-trust` discards the key ID and applies to every recipient" - REJECTED, with evidence.
Outcome (d): the case is reachable only with a caller that passes `--trusted-key` together with other
recipients, and no known caller does that. sops is the reason the option was allowed (d1b3dff, 2020), and sops
calls gpg once per recipient with one `-r <fingerprint>` (getsops/sops `pgp/keysource.go`,
`encryptWithGnuPG`). For that call `--always-trust` has exactly the effect sops asks for. The case where it
differs is the one marmarek settled pragmatically on #61: after objecting that gpg "could do a different thing
than the application requested", he accepted the wrapper's narrowed handling with "In practice, I don't expect
any application to use anything else than UTF-8, so maybe not a huge issue. And if somebody prove us wrong, we
can reconsider then." The clearly different case, a verification, is refused (round 1). Matching recipients to
the trusted key needs a second recipient parser in bash (`-r`, `-R`, `--recipient`, `--hidden-recipient`,
`--encrypt-to`, `--hidden-encrypt-to`, `=` and attached forms, groups), which is the duplicated grammar the
critic's own N2 asks to avoid (C3.7), and a caller can already ask for `--always-trust` itself (allowed since
2015), so nothing new is granted. The difference stays documented: the wrapper comment says that sops names one
recipient per call, and the commit message says that `--always-trust` covers all recipients of the request.

B2. "The tests check computed validity rather than stored ownertrust" - ACCEPTED, fixed in the tests.
`backend_trust()` now returns the fingerprint and the pair (validity, ownertrust) from the backend's `pub`
record (fields 2 and 9 of `--with-colons`). `import_key_without_trust()` asserts that neither is `u` before the
request, and both tests compare the pair after the request with the pair before. Both fields are checked
because the GnuPG versions differ: the live 4.3.2 run (GnuPG 2.4.9) shows `u` in both fields after the
request, and the earlier harness record says GnuPG 2.4.4 resets the ownertrust entry on the next request but
keeps the validity.

B3. "The supplied evidence doesn't establish that the packaged fix works across versions" - ACCEPTED.
Runs on bare-metal Qubes OS 4.3.2 with the built RPMs: stock, patched and reverted builds of the two-client
trust change, the stock client binary against the patched backend, normal use with a real sops 3.13.3 round
trip, both mixed-version combinations, and the integration tests in three arms plus the full `TC_00_Direct`
class on the patched build. The upgrade order goes into the commit message and the PR text: with only the
backend updated, sops encryption through an old wrapper fails until the client qube's template is updated.

B4. "The mandatory commit-message check is incomplete (spaCy missing)" - REJECTED as a finding about the text.
The missing spaCy was in the critic's sandbox. On the lane host the checker ran with its linguistic detectors
(the `[high]` D0 findings it prints come from them): `style-check --kind commit-msg` exits 0 with
"0 failures" for both messages. Output is in the lane notes; the only warnings are S11 on the `--` of GnuPG
option names, which have to stay as spelled.

## Non-blocking

N1. Enforcement point - AGREED, kept.
N2. Repeated translation for the two argument forms; separate short-option grammar - PARTLY ACCEPTED.
The short-option regex is removed: `-e` and `--encrypt` now set the flag in one arm, and a group such as `-ea`
with `--trusted-key` is refused, which is safe. The two arms for `--trusted-key=*` and `--trusted-key` stay:
that is the file's idiom for every option with an argument that it drops or maps (`--command-fd`,
`--photo-viewer`, `--keyserver-options`, `--log-file`, `--output`, `--sign-with`).
N3. Match sops' argument forms; check the listing's exit status - ACCEPTED. The wrapper test passes
`-r <fingerprint> --trusted-key <last 16 hex digits>`, and `backend_trust()` asserts the exit status first.
N4. "A client could make the backend trust any key in its keyring." - ACCEPTED: "A client qube that may use the
backend can make it ultimately trust a key in its keyring."
N5. Delete "Remove --trusted-key from the allowed options." - ACCEPTED; the action is now in "The backend now
refuses the option".
N6. "gpg stores nothing" overstates - ACCEPTED: "without changing the backend's trust in them" (the runs check
validity and ownertrust).
N7. Reason for refusing other uses - ACCEPTED: "because there the replacement would change how gpg reports trust".
N8. "sops fails" implies all operations - ACCEPTED: "sops encryption through the old wrapper fails ... until the
client qube's template is updated too" (decryption sends only `-d`).
N9. Test commit message narrates test names - ACCEPTED: rewritten to the behaviour it protects.
