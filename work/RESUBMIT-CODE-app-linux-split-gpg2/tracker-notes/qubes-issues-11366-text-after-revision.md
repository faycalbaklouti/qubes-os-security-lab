# QubesOS/qubes-issues#11366: issue text to update after the #43 revision

Status: needs an issue-edit item by the prose lane, after the revision of QubesOS/qubes-app-linux-split-gpg2#43 is pushed. This lane writes no issue text.

Our issue text says, under Additional information: "With the PR (`58cda62`), `SETKEY` on the `[S]` subkey returns `ERR 67108989 Wrong key usage <GPG Agent>`, while normal decryption with the `[E]` subkey and signing approved at the prompt still work." Its Expected behavior says split-gpg2 "rejects `SETKEY`/`PKDECRYPT` on keys without encryption (`e`) capability".

With the revision, `SETKEY` answers `OK` and the `PKDECRYPT` (or `PKSIGN`) that follows is refused with `ERR 67108989 Wrong key usage`, before any prompt. Restricted-encryption (`r`) keys may decrypt too. Normal decryption and approved signing still work (proof folder `QubesOS__qubes-app-linux-split-gpg2__43-revision`).

The issue's facts about the bug itself (stock behaviour, the forged signature, the preconditions) stay correct. Per the user's rule of 3 Dec, the text is updated in place, not with an "EDIT:" note, and ben's mention rule doesn't apply (the issue is already open).
