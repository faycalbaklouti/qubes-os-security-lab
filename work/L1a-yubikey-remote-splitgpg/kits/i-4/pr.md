Title: Disallow --trusted-key

A client can send `--trusted-key KEYID` with a request that checks the trustdb. GnuPG then stores the key as ultimately trusted in the backend's `trustdb.gpg`. Later `--verify` requests from every client of that backend report `TRUST_ULTIMATE` for that key's signatures, until the trustdb is rebuilt.

This removes `--trusted-key` from the allowed options. sops passes it on every encryption, which is why it was allowed in d1b3dff. `gpg-client-wrapper` now sends `--always-trust` in its place. That has the same effect for the request and stores nothing, and clients could already send it.

Behaviour change: a sops setup that calls `qubes-gpg-client` directly instead of the wrapper now fails with "Forbidden option: --trusted-key". Wrapper callers that relied on `--trusted-key` for one recipient now get `--always-trust` for that request.

Fixes QubesOS/qubes-issues#<ISSUE>

`src/test_trust_options.py` (`make -C src check`) runs gpg-server with real GnuPG and a temporary GNUPGHOME, without Qubes. It sends `--trusted-key` straight to gpg-server and through gpg-client, checks that a later `--verify` still reports `TRUST_UNDEFINED`, and runs the command line sops builds through the wrapper.

| GnuPG | main | this PR |
|---|---|---|
| 2.4.5 (Fedora 41) | 4 of 5 fail, later `--verify` gives `TRUST_ULTIMATE` | 5 pass |
| 2.4.7 (Debian 13) | 4 of 5 fail, same | 5 pass |

Not tested between real qubes or with the GUI mail client tests in `tests/`.

Written with AI assistance.
