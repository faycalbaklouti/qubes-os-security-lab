# SecureDrop Inbox against a hostile server: three minor bugs, four known gaps, and the checks that held

The SecureDrop Inbox code from its main branch ran against a stand-in Journalist API serving hostile and malformed data. It accepted an unencrypted message and file. A negative size caused a download to fail. It stored a file name with a right-to-left override character and failed a valid file with a long gzip header. The path checks, the handling of malformed encrypted data and the 5 MB request limit of `sd-proxy` held.

None of this is a security issue, because only the server or `sd-proxy` can send such data. The [audit notes][notes] give the reason for each finding. The client code ran in a test driver, not in the shipped Inbox app.

## Setup

| | |
|---|---|
| System | SecureDrop Workstation on Qubes OS 4.3 in a KVM virtual machine, with the versions in the [live checks][setup] |
| Client | the Inbox's own modules from `app/src/main` of `securedrop-client` `main` at [`72630be6`][sc], in a test driver |
| Stand-in server | [scripts/u58_mock_api.py][mock], run in `sd-proxy` on `127.0.0.1:18080`, with `SD_PROXY_ORIGIN` pointed at it |
| Real parts | the qubes, the qrexec calls from `sd-app` to `sd-proxy` and `sd-gpg`, the `sd-proxy` program, and split GPG |
| Analysis host | Ubuntu with GnuPG 2.4.4, Node 18.19.1 and Bun 1.4.4, for two small checks |

The driver, [scripts/u58_sync_driver.ts][driver], imports the Inbox's modules for config, crypto, storage, the database, the proxy, sync and the download queue. It was built with Bun into one program and ran in `sd-app`, with the test home folder `/tmp/u58_home`. Split GPG used a throwaway submission key in `sd-gpg`.

KSM was on at the KVM host and off in dom0. No result here depends on timing or memory.

The stand-in server gave its items fixed IDs: `11111111-1111-4111-8111-1111111111NN` for the file name tests and `22222222-2222-4222-8222-2222222222NN` for the malformed data. Items below use the last three characters of each ID. Log status 3 means complete and 7 means failed.

## Findings

### A message or a file that was never encrypted is accepted

The message `204` and the file `205` were made with the store command of GnuPG, which wraps data without encrypting it. Both were stored as complete, with the message text `U58_UNENCRYPTED_LITERAL_MESSAGE_PACKET` ([sync log][sync], lines 1025 and 1026).

The client checks the error output of GnuPG only when it isn't empty ([crypto.ts lines 445 to 449][c445] for messages, [line 640][c640] for files). For the outer layer it reads the `DECRYPTION_KEY` status line but doesn't require it ([line 474][c474]). GnuPG 2.4.4 decrypts such output with exit code 0 and no error output. It prints neither `DECRYPTION_KEY` nor `DECRYPTION_OKAY` as a status line ([GnuPG check][gpg], lines 2 to 8). The first bytes, `a3 01`, are a compressed-data packet around the literal data.

A fix must treat empty error output on the outer layer like unexpected output, or require a `DECRYPTION_KEY` status line there.

### A negative or huge file size breaks the download timeout

Item `209` claimed a size of -1000000000 bytes. Its download failed with `RangeError: The value of "timeout" is out of range. It must be an unsigned integer. Received -29975000` (sync log, lines 1712 and 1030).

The schema accepts any number as a size ([schemas.ts lines 72 and 83][schema]). `getRealisticTimeout()` turns it into milliseconds ([timeouts.ts lines 21 to 29][timeout]). The result becomes the `timeout` option of the download process ([queue.ts line 471][queue], [proxy.ts line 216][p216]).

A size above about 71.6 GB gives a timeout over 2^31 - 1 milliseconds. Node and Bun set such a timer to 1 ms. In the [timeout check][spawn], a child process got SIGTERM after 9 ms on Node 18.19.1 and after 14 ms on Bun 1.4.4. Electron's own Node was not run.

A fix must accept only non-negative integer sizes and clamp the computed timeout.

### File names with Unicode format characters, and gzip headers over 1 KB

Item `107` has the file name `report\u202efdp.txt`. The escape stands for a right-to-left override, U+202E. The file was stored (sync log, line 621). Item `10c` is a valid gzip file whose 1020-byte extra field pushes the file name past the first 1024 bytes. It failed (line 626).

The path check rejects control characters but not format characters such as U+202E ([storage.ts line 44][storage]). The gzip header reader stops at 1024 bytes ([crypto.ts line 828][c828]). An honest server sends neither. It cleans file names with `secure_filename()` and writes the files with `gzip.GzipFile`, which adds no extra field ([store.py at 69452b5, lines 297 to 330][store]).

A fix must reject both `\p{Cf}` and `\p{Cc}` in file names and read the gzip header through the end of the name.

GitHub warns about bidirectional Unicode text on the sync log, because its line 621 contains U+202E.

## Already known

| What the run showed | Code at `72630be6` | Where it is known |
|---|---|---|
| A 20 MB JSON response passed through `sd-proxy` and was stored (sync log, lines 1065 and 1068) | `sd-proxy` reads the whole body ([main.rs line 191][m191]) | this tracker: [advisory 55][a55], row 6, whose [patch][patch] caps such responses at 10 MB |
| A 28,515-byte file became 20,971,520 bytes after gunzip (line 1028) | no cap on the gunzip output ([crypto.ts lines 783 to 792][c783]) | the same patch, with a 500 MiB cap |
| `sd-proxy` refused a malformed `x-request-id` but passed the same value as `X-Request-ID` (lines 1069 and 1070) | the header is looked up only under its lowercase name ([main.rs line 120][m120]) | the same patch, which compares the names without case |
| A streamed 200 response that starts with `{` was parsed as JSON, and the item failed (line 1029) | the first byte decides ([proxy.ts line 234][p234]) | upstream accepted this trade-off in [securedrop-client#3734][3734], and the proposal [#3660][3660] is open |

Upstream's own test of the request ID says "under any header-name casing", but it tries the same lowercase name twice ([main.rs lines 392 and 393][m392]). With the uppercase name, `sd-proxy` logs `-` as the request ID ([line 266][m266]) and forwards the header.

## A repeat: deleting a source and adding it back with a new key

The stand-in server deleted source S1 and added it back with a new key. Only the new key could decrypt the next reply (`"decrypted_by_key_b":true`, `"decrypted_by_key_a":false`, sync log, line 1142). Changing the key of a stored source in place was refused with `sources key material is immutable` (line 1158). Upstream tracks the delete-and-add case in [securedrop-client#3776][3776], which is open and which its author calls "not a security issue".

## Checks that held

| Check | Result | Sync log lines |
|---|---|---|
| Source IDs and designations that hold paths, in the index | rejected by schema validation | 186 to 197 |
| The file names `../../escape.txt`, `/etc/u58_abs_escape.txt`, `subdir/nested.txt`, `..`, `.`, a name with an ANSI escape, and `...gpg`, which leaves `..` once `.gpg` is removed | all refused, and no file outside the item's folder | 615 to 620, 625, 627 |
| Corrupt data, a wrong ETag, symmetric encryption, and data that isn't gzip | each item failed | 1022 to 1024, 1027 |
| 500 sources and 500 items | synced in 4.8 seconds | 1049 |
| A request over 5 MB to `sd-proxy` | refused | 1071 |

## Not covered

- The shipped Inbox app, which runs in Electron with its own Node.
- A real SecureDrop server, and the connection to it over Tor.
- What the Inbox window shows for these items.

## Files

| File | What it holds |
|---|---|
| [logs/01-client-sync-hostile-api.log][sync] | the whole run: the scenarios of the stand-in server, the client's output, and one result line per item |
| [logs/check-f02-gpg-literal.log][gpg] | how GnuPG reports `--store` output passed to `--decrypt` |
| [logs/check-f03-spawn-timeout.log][spawn] | the timeout formula and the timer on Node and Bun |
| [scripts/u58_item1_runner.py][runner] | the dom0 script that set up and ran the test |
| [scripts/u58_mock_api.py][mock] | the stand-in server, with every scenario |
| [scripts/u58_sync_driver.ts][driver] | the client driver |
| [scripts/check_f02_gpg_literal.sh][gpgsh], [scripts/check_f03_spawn_timeout.js][spawnjs] | the two checks |

The scripts are kept as they ran on a throwaway test system. Don't run them on a system you use: they change settings of `sd-proxy` and run programs in `sd-app`.

## How the logs were prepared

The logs and scripts are as they ran, with one replacement: the work folder in dom0 reads `/root/test/` in the dom0 script. Names with `u58` or `U58`, such as the test markers, the test home folder and the token of the stand-in server, come from the internal name of the audit and stay as they were.

[notes]: ../../docs/audits/exp-u58-2026-12-15.md#why-none-of-the-findings-is-a-security-issue
[setup]: ../freedomofpress__securedrop-workstation__live-checks-2026-12-15/README.md#setup
[a55]: ../../advisories/02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md
[patch]: ../../patches/verified/expansion/c1-top-community/freedomofpress__securedrop-client.patch
[sync]: logs/01-client-sync-hostile-api.log
[gpg]: logs/check-f02-gpg-literal.log
[spawn]: logs/check-f03-spawn-timeout.log
[runner]: scripts/u58_item1_runner.py
[mock]: scripts/u58_mock_api.py
[driver]: scripts/u58_sync_driver.ts
[gpgsh]: scripts/check_f02_gpg_literal.sh
[spawnjs]: scripts/check_f03_spawn_timeout.js
[sc]: https://github.com/freedomofpress/securedrop-client/tree/72630be6f5c6b82df7a14c21273e08b33e7db009
[c445]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/app/src/main/crypto.ts#L445-L449
[c474]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/app/src/main/crypto.ts#L474
[c640]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/app/src/main/crypto.ts#L640
[c783]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/app/src/main/crypto.ts#L783-L792
[c828]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/app/src/main/crypto.ts#L828
[schema]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/app/src/schemas.ts#L72-L83
[timeout]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/app/src/main/timeouts.ts#L21-L29
[queue]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/app/src/main/fetch/queue.ts#L471
[p216]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/app/src/main/proxy.ts#L216
[p234]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/app/src/main/proxy.ts#L234
[storage]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/app/src/main/storage.ts#L44
[m120]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/proxy/src/main.rs#L120
[m191]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/proxy/src/main.rs#L191
[m266]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/proxy/src/main.rs#L266
[m392]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/proxy/src/main.rs#L392-L393
[store]: https://github.com/freedomofpress/securedrop/blob/69452b5/securedrop/store.py#L297-L330
[3660]: https://github.com/freedomofpress/securedrop-client/pull/3660
[3734]: https://github.com/freedomofpress/securedrop-client/pull/3734
[3776]: https://github.com/freedomofpress/securedrop-client/issues/3776

Models used: finding and live run by Gemini 4 Neon, second review by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
