# split-gpg2: hidden-recipient decryption fails with GnuPG 2.2 clients

Status: tracker note only (non-security, found while testing QubesOS/qubes-app-linux-split-gpg2#43; no user report found). Not part of that PR.

## What breaks

A client qube with GnuPG 2.2 (for example a Debian 12 template, gnupg 2.2.40) can't decrypt a message whose recipient key IDs are hidden (`gpg --throw-keyids`, or `--hidden-recipient`) through split-gpg2. Normal decryption works.

## How to see it

On unmodified `main` `c72f19ce`, in a Debian 12 container with gnupg 2.2.40, using the repository's `TC_Server` fixture (scratch test `unit/test_scratch_hidden.py` in the proof folder of the #43 revision): generate an RSA key in the server home, encrypt to it with `--throw-keyids`, decrypt through split-gpg2.

```
RESULT decrypt exit 2 stdout b'' stderr gpg: error getting version from 'scdaemon': User defined error code 1
C >>>: SCD GETINFO version
```

gpg 2.2 sends `SCD GETINFO version` while it searches for the anonymous recipient. `command_SCD()` accepts only `SERIALNO` and `SERIALNO openpgp` and raises `Filtered` for anything else, which closes the connection, so the search ends with "No secret key". With GnuPG 2.4.4 the same decryption works (it doesn't ask scdaemon on that path).

## What a fix would need

`command_SCD()` would answer `SCD GETINFO version` with the same "No SmartCard daemon" error it already gives for `SERIALNO`, instead of closing the connection. Not written or tested.

## Records

- Log: `unit/hidden-recipient-main-gpg2.2.40-debian12.log` in `proof-for-publish/QubesOS__qubes-app-linux-split-gpg2__43-revision/`.
- Found by Claude Opus 5.5, lane RESUBMIT-CODE-app-linux-split-gpg2, 15 Dec 2026.
