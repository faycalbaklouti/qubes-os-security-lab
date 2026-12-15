Title: Disallow --trusted-key

A client can send `--trusted-key KEYID` with a request that checks the trustdb. GnuPG then stores the key as ultimately trusted in the backend's `trustdb.gpg`. Later `--verify` requests from every client of that backend report `TRUST_ULTIMATE` for that key's signatures. `gpg --update-trustdb` and `--check-trustdb` don't remove it; only resetting that key's ownertrust does.

This removes `--trusted-key` from the allowed options. sops passes it on every encryption, which is why it was allowed in d1b3dff. `gpg-client-wrapper` now sends `--always-trust` in its place. That has the same effect for the request and stores nothing, and clients could already send it.

Behaviour change: a caller that runs `qubes-gpg-client --trusted-key` directly now gets "Forbidden option: --trusted-key". sops 3.13.3 can't use `qubes-gpg-client` directly anyway (it passes `--yes`), so sops users go through the wrapper.

Fixes QubesOS/qubes-issues#<ISSUE>

Tested between real qubes on Qubes OS 4.3.2 with RPMs built from main and from this branch (GnuPG 2.4.9, fedora-44 template): backend qube plus two client qubes, real qrexec policy. Logs: <PROOF_URL>

| | main | this PR |
|---|---|---|
| client B verify after client A's `--trusted-key` | `TRUST_ULTIMATE` | `TRUST_UNDEFINED` |
| same, client A uses an unpatched client binary | n/a | refused by the backend |
| sign, verify, encrypt, decrypt, `git commit -S` | works | works |
| sops encrypt + decrypt through the wrapper | works, recipients left ultimately trusted | works, nothing stored |

`src/test_trust_options.py` (`make -C src check`) covers the same with real GnuPG and a temporary GNUPGHOME. Not run: the GUI mail client tests in `tests/`.

Written with AI assistance.
