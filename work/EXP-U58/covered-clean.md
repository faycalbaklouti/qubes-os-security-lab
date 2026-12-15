# EXP-U58: Areas verified clean

All checks ran in private nested Qubes OS 4.3.2 lab `u58` (`dom0` `boot_id` `0d7a7263-cea7-42e8-817b-716e9a0669dd`, KSM on at L0, KSM off in dom0) provisioned via `make dev-all` from fresh `main` (`securedrop-workstation` `b7f8edbd55`, `securedrop-client` `72630be6f5`).

## 1. Hostile stand-in Journalist API sync (`live-logs/01-client-sync-hostile-api.log`, `live-logs/01b-viewer-file-isolation.log`)

- Schema validation rejects traversal in index keys and source designations: `../../etc/evil` as a source UUID and `../../etc/passwd` as `journalist_designation` failed Zod `IndexSchema` validation before touching SQLite or the filesystem.
- `PathBuilder.validate()` blocks path traversal and control bytes in gzip `FNAME` headers: `../../escape.txt`, `/etc/u58_abs_escape.txt`, `subdir/nested.txt`, `..`, `.`, `\x1b[31mansi.txt`, and double-encrypted `...gpg` (whose `stripGpgExtension` yields `..`) all failed with `Invalid path component` (`FetchStatus.FailedTerminal`), and `ESCAPE_CHECKS` confirmed zero files written outside `~/.config/SecureDrop/files/<src>/<item>/`.
- Malformed blobs fail cleanly without hanging `sd-gpg`: corrupt PGP data (`gpg: no valid OpenPGP data found`), mismatched `ETag` (rejected before GPG), non-gzip encrypted files (`Not a gzipped file (got 504c)`), and symmetric-encrypted outer PGP blobs (`gpg: problem with the agent: Inappropriate ioctl for device; decryption failed: Bad session key`, no pinentry hang) all reached `FetchStatus.FailedTerminal`.
- Many sources scale cleanly: 500 sources and 500 items synced through `sd-proxy` into `sd-app`'s SQLite database in 4.78 s (`sources_count: 500, items_count: 500`).
- `sd-proxy` request size limit holds: a 5.1 MB request over qrexec was rejected by `sd-proxy` (`rc=1`, `stdin is over the max bytes (5000000), aborting`).
- In-place source key pinning holds: after `S1` was stored with key B, syncing `S1` back to key A without deleting `S1` first was blocked by `SQLiteError: sources key material is immutable`. (The delete-then-re-add bypass is tracked upstream in `freedomofpress/securedrop-client#3776`.)
- `sd-viewer` receives only the opened file: opening `safe_a.txt` from `sd-app` while `secret_b.txt` sat in a sibling directory leaked zero bytes of `secret_b.txt` into the disposable (`NO_LEAK_OF_B`).

## 2. Real file export to emulated USB drives (`live-logs/02-usb-export.log`, `live-logs/02b-usb-disk-hashes.log`)

- Unencrypted drives are refused: an unencrypted ext4 USB drive attached to `sd-devices` returned `INVALID_DEVICE_DETECTED` and received no files.
- Locked TCRYPT/VeraCrypt drives are refused as documented: a locked TCRYPT drive returned `INVALID_DEVICE_DETECTED`.
- Wrong LUKS passphrase fails cleanly: `ERROR_UNLOCK_LUKS`, nothing written.
- Supported encrypted formats export cleanly and unmount/lock afterwards:
  - LUKS2 + ext4 (`SDEXPORT`): `DEVICE_LOCKED` -> `SUCCESS_EXPORT` -> unmounted and locked; verified on disk (`sd-export-20261215-060600/export_data/incapable elimination/item1-report.txt`, SHA-256 `dee365da271445ea6c4f152625922913ba474003895b2a067b6818e78c09bb9c`).
  - LUKS2 + FAT32 (`SDVFAT`): `SUCCESS_EXPORT` (`chmod -R ugo+r` succeeded on Debian 13 `vfat`) -> unmounted and locked; verified on disk (`sd-export-20261215-060647/.../item2-vfat.txt`, matching SHA-256).
  - Unlocked TCRYPT/VeraCrypt (`SDTCRYPT`, `IdType: crypto_TCRYPT`): `DEVICE_WRITABLE` -> `SUCCESS_EXPORT` -> unmounted and locked; verified on disk (`sd-export-20261215-060758/.../item3-tcrypt.txt`, matching SHA-256).
- `securedrop_export/directory.py` `safe_extractall` source check: validates `_check_path_traversal` and `relative_filepath` on both member names and symlink/hardlink targets, blocking archive symlink escapes outside `dest_path`.

## 3. Probes from sd-admin, sd-admin-usb, and sd-admin-vault (`live-logs/03-sd-admin-probes.log`)

- All three admin qubes boot `6.18.59-1-grsec-workstation` with AppArmor enabled, `paxctld` active, empty `/vm-config/`, and `custom-persist` mounts (`sd-admin`: `/home`, `/etc/tor`, `/var/lib/tor`; `sd-admin-vault`: `/home/user/Persistent`).
- Across 37 qrexec probes from root in each qube, every unauthorized call to dom0 (`securedrop.GetSecretKeys`, `qubes.GetDate`), every journalist qube (`sd-app`, `sd-gpg`, `sd-proxy`, `sd-log`, `sd-devices`, `sd-printers`, `sd-journalist-vault`), sibling admin qubes, `sys-usb` (`qubes.USB`, `qubes.USBAttach`), `@dispvm`, `@dispvm:sd-viewer`, `@dispvm:sd-admin-usb-dvm`, `@dispvm:default-dvm`, and `work` returned `rc=126 Request refused`.
- The sole non-dom0 policy allow from `sd-admin` (`sd-admin -> sd-admin-vault qubes.ClipboardPaste`, returning `rc=127` on direct RPC call because it is a GUI clipboard policy rule) matches `31-securedrop-admin.policy` by design.

## 4. Two-submission and three-submission preloaded sd-viewer isolation (`live-logs/06-preload-two-submission.log`)

With `preload-dispvm-max = 1` on real `sd-viewer` disposables:

- Initial preloaded `disp2753` (`Paused`) received `subA.txt` (`/tmp/sd-app-2yiJxl/subA.txt`, mode `-r--------`, content `U58_SUBMISSION_A_SECRET_ALPHA`); test markers were planted in `/tmp/u58_marker_a` and `/home/user/u58_marker_a`.
- While `disp2753` remained running, a second preloaded disposable `disp3911` (`Paused`) settled and received `subB.txt` (`/tmp/sd-app-jnuEhy/subB.txt`, mode `-r--------`, content `U58_SUBMISSION_B_SECRET_BRAVO`). `disp3911` contained zero trace of `subA.txt`, `U58_SUBMISSION_A_SECRET_ALPHA`, or `u58_marker_a`.
- After destroying both `disp2753` and `disp3911`, a third preloaded disposable `disp4042` (`Paused`) settled and received `subC.txt` (`/tmp/sd-app-hbjqr7/subC.txt`, mode `-r--------`, content `U58_SUBMISSION_C_SECRET_CHARLIE`). `disp4042` contained zero trace of `subA.txt`, `subB.txt`, or `u58_marker_a`.

## 5. Finding 01 revert arm and must-keep checks (`live-logs/04-finding-01-3arm.log`)

- Confirmed on the real installed SecureDrop Workstation: `BEFORE_BASELINE` allowed `e2e-exp-u58-f01-atk -> @dispvm` (`@dispvm:sd-viewer`, writing to `sd-log` on warm preload `disp780`), `AFTER_PATCHED` denied it at `32-securedrop-journalist.policy:85` (`rc=126`), all SecureDrop must-keep flows stayed allowed (`sd-app -> @dispvm:sd-viewer`, `sd-app -> sd-gpg`, and `sd-devices -> @dispvm:sd-viewer`), the non-SecureDrop user-qube regression (`e2e-exp-u58-f01-atk -> @dispvm qubes.OpenInVM` denied at `32-securedrop-journalist.policy:69`, matching `EXP-U37-ver`) reproduced, `REVERTED_BASELINE` restored `@dispvm:sd-viewer` allow, and `rpm -V` passed cleanly (`rc=0`).
