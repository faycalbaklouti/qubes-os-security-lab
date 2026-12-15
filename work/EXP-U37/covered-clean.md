# EXP-U37: what was checked and found clean

Lab: private nested Qubes OS 4.3.2 lab `u37` on aws3 (Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, qubes-core-dom0 4.3.53, qubes-core-qrexec-dom0 4.3.15), dom0 boot_id `1f6c21dd-06de-44a9-ad55-9ae76486add6`, KSM on at L0 (KSM off in dom0). SecureDrop Workstation was installed with the project's documented development target `make dev-all` (run as the dom0 user from a `main` checkout at b7f8edbd55; script `scripts/run-provision.sh`), with a throwaway submission key and throwaway onion values (`aaaa...22.onion`). No real SecureDrop instance was used. Package versions are in `live-logs/00-versions.log`.

Evidence tier for everything below: live nested lab unless stated otherwise.

## Installed qrexec policy (policy matrix)

- `policy-matrix/matrix-u37.json`: EXP-U7's `policy_matrix.py` run on the installed `/etc/qubes/policy.d` with every qube, tag and service present. Totals were 3003 allow, 4883 ask and 474562 deny over 46 sources, simulated active and preloaded sd-viewer disposables included.
- Every allow from a less trusted SecureDrop qube to a more trusted one or to dom0 matches the project's design:
  - `securedrop.Proxy` sd-app -> sd-proxy
  - `qubes.Gpg` / `qubes.GpgImportKey` sd-app -> sd-gpg
  - `securedrop.GetSecretKeys` sd-gpg -> dom0 only
  - `securedrop.Log` -> sd-log from the SecureDrop qubes, templates and viewer disposables
  - `qubes.OpenInVM` sd-app -> sd-devices and sd-printers, and sd-app and sd-devices -> `@dispvm:sd-viewer` (sd-devices is the known #1238)
  - no qrexec allow at all for `qubes.USB` or `qubes.USBAttach` (USB goes through dom0's device API)
  - the stock dom0 services (`qubes.FeaturesRequest`, `qubes.GetRandomizedTime`, `qubes.SyncAppMenus`, `qubes.NotifyUpdates`, `qubes.ReceiveUpdates`, `qubes.Notifications`)

  The two exceptions are finding 01 (19 non-SDW qubes in the lab reach `@dispvm:sd-viewer`, among them sys-net, sys-whonix, personal, work, untrusted, vault and the default templates) and finding 03 (sd-gpg -> sd-log).
- An sd-viewer disposable gets 10 grants, and the only one a stock qube like sys-net lacks is `securedrop.Log` -> sd-log. Viewer disposables can't start further disposables (the fix for #677 holds).

## Attacker position: sd-proxy (root in a throwaway copy, `e2e-u37-proxy-atk`)

28 probes, all as the policy predicts (`live-logs/06-attacker-sd-proxy.log`):

- refused: `securedrop.GetSecretKeys`; `qubes.Gpg`/`Gpg2`/`GpgImportKey` to sd-gpg; `securedrop.Proxy`, VMShell, OpenInVM, Filecopy and StartApp to sd-app; OpenInVM to sd-devices and sd-printers; VMShell to the vaults and sd-admin; USB to sys-usb; every `@dispvm` form
- allowed: only `securedrop.Log` to sd-log and the stock dom0 services listed above

## Attacker position: sd-viewer disposable (root in a throwaway DispVM from sd-viewer, `e2e-u37-viewer-atk`, tagged sd-journalist / sd-workstation / sd-viewer-vm)

Same 28 probes (`live-logs/05-attacker-sd-viewer.log`). Only `securedrop.Log` to sd-log and the stock dom0 services are allowed. `securedrop.GetSecretKeys`, every split-GPG service, `securedrop.Proxy`, all calls into sd-app, the vaults, sd-admin and sys-usb, and every `@dispvm` form (no further disposables, so #677 holds) are refused. vm-config shows only `SD_MIME_HANDLING = sd-viewer`. AppArmor enforces the evince and LibreOffice profiles, and `mimeapps.list` / `.mailcap` point to the sd-viewer defaults under `/opt/sdw`.

## Attacker position: sd-devices (root in a throwaway copy, `e2e-u37-devices-atk`)

Same 28 probes, same result (`live-logs/07-attacker-sd-devices.log`). The real sd-devices may still open files in `@dispvm:sd-viewer` (`OPEN_RC=124`, the call was accepted and timed out waiting for a viewer). That is upstream issue #1238, not re-reported.

## sd-gpg and the vaults (`live-logs/08-sd-gpg-and-vaults.log`, key material redacted)

- Probes from sd-gpg itself: `securedrop.GetSecretKeys` from sd-gpg to dom0 returns the key, as designed. Every other SecureDrop service and every `@dispvm` form are refused. `securedrop.Log` to sd-log is allowed (finding 03).
- Split-GPG from sd-app works for the submission key fingerprint (`qubes-gpg-client --list-keys` returns the throwaway key; policy allows only sd-app -> sd-gpg for `qubes.Gpg` and `qubes.GpgImportKey`, matrix above). The script's further checks (export of secret keys through split-GPG, a decrypt round trip) printed nothing, so no result is claimed for them.
- sd-journalist-vault forwards its syslog to sd-log (by design).
- sd-admin couldn't be started in the lab's remaining memory, so no probes from sd-admin were run.

## vm-config (QubesDB) values per qube

`live-logs/02-vm-config-dump.log`, `live-logs/02b-vm-config-multiread.log`:

- only sd-proxy sees `SD_PROXY_ORIGIN` and `SD_PROXY_ORIGIN_KEY`
- sd-app sees `QUBES_GPG_DOMAIN`, `SD_MIME_HANDLING` and `SD_SUBMISSION_KEY_FPR` (a fingerprint, not a key)
- sd-gpg, sd-log and sd-journalist-vault have no vm-config values
- sd-devices and sd-printers see only `SD_MIME_HANDLING`

AppArmor is enabled and `paxctld` is active in every SecureDrop qube.

## Preloaded sd-viewer disposables

Disposables are used once. In `live-logs/verify-finding-01.log` the preloaded disp8544 served the first `@dispvm` call, and the next call found a different, freshly preloaded disp6740. In `live-logs/05-attacker-sd-viewer.log` the paused preload disp7731 became Running when sd-app opened a file, and qubesd preloaded a new one (disp5223). No disposable was seen serving two callers.

Not shown: the direct two-submission check (open file A, then file B, compare which disposable got which) didn't identify the disposable for file A (`Observed dispA=None`), because disposables left over from the f01 checks were still running. "A viewer never sees a second submission" therefore rests on the single-use observations above, not on that check.

## sd-log logging path

sd-log files every `securedrop.Log` line under the directory of the calling qube as qrexec names it (`QubesIncomingLogs/disp1217/` in `live-logs/03-attacker-non-sdw-dispvm.log`, `QubesIncomingLogs/sd-gpg/` in `live-logs/verify-finding-03.log`), so a sender can't pick another qube's file. From a root shell in the viewer copy (`live-logs/05-attacker-sd-viewer.log`), a forged line `Dec 14 00:00:00 sd-app FORGED_SYSLOG_LINE_U37` was stored as sent, but in `QubesIncomingLogs/e2e-u37-viewer-atk/`, so it can't pass as sd-app's log when read by file. The ESC bytes of an ANSI color sequence were stored as `.`: sd-log's saver neutralises control characters. A 1,200-byte line was stored whole, with no length cap. The log saver keeps one open file per caller (12 seen).

## Export path to USB

The export flow is `qubes.OpenInVM` sd-app -> sd-devices, followed by `securedrop-usb-attach` attaching storage to sd-devices. The composite-device gap is finding 04. `copy_pub_key_to_usb` is already covered by our earlier PR freedomofpress/securedrop-workstation#2071 and issue #2070 (not repeated).

## sdw_updater

The updater reads output from qubes in two places: the `qubes-vm-update` progress stream and the sys-net network check. Both crash on malformed input (finding 05). No other input from a qube reaches it.

## Package repositories and keys

`recon/pkg-repo-audit.log` lists the 250 installed dom0 package files and their modes: all root:root, none world-writable; the policy files are 0664 root:root, so only root can change them, and fetched the repository metadata. `apt.freedom.press/dists/trixie/Release` and `Release.gpg`, and `apt-test.freedom.press/dists/trixie/InRelease`, answered 200. The `yum.securedrop.org` and `yum-test.securedrop.org` f41 `repomd.xml`/`.asc` URLs tried answered 404, so the dom0 repository layout was not checked further. No finding.

## Not completed

See `SUMMARY.md`, section "Not completed".
