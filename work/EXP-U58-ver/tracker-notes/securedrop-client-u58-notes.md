# SecureDrop Workstation: export and sync bugs without security impact (EXP-U58, verified by EXP-U58-ver)

Status: tracker only. None of these crosses a qube boundary. Non-security submissions are stopped (user decision, 14 Dec), and none of them has a user report upstream. Code references are to securedrop-client main `72630be6f5` and securedrop-workstation main `b7f8edbd55` (both still the heads of main on 15 Dec 2026).

## 1. Export to a drive whose label contains " at " goes to the wrong place (securedrop-export)

What breaks: `CLI._mount_volume()` reads the mountpoint from `udisksctl mount` output with the pattern `"Mounted .* at (.*)"` (`export/securedrop_export/disk/cli.py:336`). The first `.*` is greedy, so for a drive labelled `USB at .` the parsed mountpoint is `.`. `write_data_to_device()` (cli.py:413) then copies the export into `/home/user/sd-export-<time>` inside sd-devices, unmounts and locks the empty drive, and reports `SUCCESS_EXPORT`. If the text after the last " at " doesn't name an existing directory (for example `Work at Home`), the export fails with `ERROR_EXPORT`.

Who is affected: a journalist whose export drive has " at " in its filesystem label. The silent case needs that text to name an existing directory in sd-devices' home directory (`.`, `Desktop`, `Documents` and so on). Labels where it names no existing directory, such as `Work at Home`, fail with an error instead.

Why it isn't a security issue: the plaintext stays in sd-devices, a networkless named disposable that already holds it in `/tmp` during every export, and whoever chose the label gains nothing.

Evidence: a live three-arm run in a private nested Qubes OS 4.3.2 lab with a real `make dev-all` install (EXP-U58 `live-logs/02-usb-export.log`, `02b-usb-disk-hashes.log`). A pexpect 4.9.0 check with main's own patterns parsed `.`, `Home` and `Desktop` (EXP-U58-ver `logs/check-f01-mount-parse.log`).

What a fix needs: take the mountpoint from the end of a line that starts with `Mounted /dev/<device> at /`, require it to be absolute, and use a raw string. The finder's prototype used a non-raw string and raised a `SyntaxWarning`; it is Gemini's work and must not be sent. Any patch is written by Fable 5.2 and gets a three-arm proof.

Proposed tag: `[bug:low]`.

## 2. An unencrypted OpenPGP message is accepted as decrypted (securedrop-client app)

What breaks: `decryptMessage()` and `decryptFile()` skip `isExpectedGpgStderr()` when GnuPG exits 0 with empty stderr (`app/src/main/crypto.ts:445-449`, `:640`). For the outer layer, the `DECRYPTION_KEY` status is parsed (`crypto.ts:474`) but never required, and `fetch/queue.ts:657-666` stores the result. So a message or file that was never encrypted (GnuPG `--store` output) is accepted and shown.

Why it isn't a security issue: only the server or sd-proxy can supply such data, and both can already encrypt any content to the public submission key. The maintainer who added the stderr check called this class low risk "because the server handles encryption" (securedrop-client#3161).

Evidence: items stored with status 3 in the finder's lab. The client code from main ran under a Bun-built driver inside the real sd-app, with the real sd-proxy and split-gpg to sd-gpg, not the shipped Electron app (EXP-U58 `live-logs/01-client-sync-hostile-api.log` lines 1025-1026). With GnuPG 2.4.4, `--decrypt` of `--store` output exits 0 with no stderr and no `DECRYPTION_KEY` or `DECRYPTION_OKAY` record (EXP-U58-ver `logs/check-f02-gpg-literal.log`).

What a fix needs: treat empty stderr on the outer layer like unexpected stderr, or require one `DECRYPTION_KEY` record for the submission key, as the inner-layer check already does.

Proposed tag: `[bug:low]`.

## 3. A negative or huge file size from the server breaks the download timeout (securedrop-client app)

What breaks: `size: z.number()` (`app/src/schemas.ts:72, 83`) accepts any number, and `getRealisticTimeout()` (`app/src/main/timeouts.ts:21-29`) turns it into the `timeout` option of `spawn()` (`app/src/main/proxy.ts:216`). A negative size throws `ERR_OUT_OF_RANGE`. A size above about 71.6 GB gives a timeout over 2^31-1 ms, which Node and Bun clamp to 1 ms, so the download is killed at once.

Why it isn't a security issue: only the server sets `size`, and it can refuse to serve the file anyway.

Evidence: item `...209` failed live with `RangeError ... Received -29975000` (EXP-U58 log line 1712). On Node 18.19.1 and Bun 1.4.4, the negative value throws and the huge one is clamped to 1 ms, with the child getting SIGTERM after 9 to 14 ms (EXP-U58-ver `logs/check-f03-spawn-timeout.log`). Electron's bundled Node was not run.

What a fix needs: accept only non-negative integer sizes in the schema, and clamp the computed timeout.

Proposed tag: `[bug:low]`.

## 4. File names with Unicode format characters; gzip header read capped at 1024 bytes (securedrop-client app)

What breaks: `PathBuilder.validate()` rejects control characters (`\p{Cc}`, `app/src/main/storage.ts:44`) but not format characters such as U+202E, so a name like `report\u202efdp.txt` is stored and shown reversed. `readGzipHeaderFilenameFromFile()` reads only the first 1024 bytes (`crypto.ts:828`), so a valid gzip file whose FEXTRA field pushes the name past that limit fails to decrypt.

Why it isn't a security issue: the first only changes how a name is displayed, and the second only makes one item fail. An honest server sends neither, because `save_file_submission()` applies werkzeug's `secure_filename()` and writes with Python's `gzip.GzipFile`, which writes no FEXTRA (securedrop `develop` 69452b5, `store.py:306, 326`).

Evidence: live items `...107` (stored, status 3) and `...10c` (status 7) (EXP-U58 log lines 621, 626).

What a fix needs: reject `\p{Cf}` alongside `\p{Cc}` in file names, and read the gzip header until its name terminator rather than a fixed 1024 bytes.

Proposed tag: `[bug:low]`.

Already covered elsewhere, so not repeated here:

- A size cap on sd-proxy JSON responses and on gunzip output, and case-insensitive `X-Request-ID` validation, are in our tracker patch `patches/verified/expansion/c1-top-community/freedomofpress__securedrop-client.patch` (advisory 55, row 6). That patch still carries a `Co-authored-by: sisyphus-dev-ai` trailer, which current rules forbid.
- A streamed response starting with `{` is buffered and parsed as JSON. Upstream accepted this in securedrop-client#3734 and tracks the fix in open proposal #3660.

## 5. In sd-viewer, `.sd-export` files default to the export tool (securedrop-workstation config)

What breaks: `sd-workstation.top` installs `securedrop-export` in `sd-viewer-debian-13`, the template both sd-viewer and sd-devices-dvm use. The 37-line `workstation-config/mimeapps.list.sd-viewer` has no entry for `application/x-sd-export`, so in sd-viewer disposables that type falls back to `send-to-usb.desktop` (live `xdg-mime query default` in two disposables, EXP-U58 `live-logs/01b-viewer-file-isolation.log`). The finder's run did not show send-to-usb starting when such a file was opened.

Why it isn't a security issue: sd-viewer is the networkless disposable meant for untrusted files, with `devices_denied`, and send-to-usb makes no qrexec calls.

What a fix needs: map `application/x-sd-export` to a harmless handler (or remove the association) in `mimeapps.list.sd-viewer`, leaving sd-devices unchanged. Upstream issue securedrop-workstation#842 (open) covers consistent file-type handling across these qubes.

Proposed tag: `[bug:low]`.
