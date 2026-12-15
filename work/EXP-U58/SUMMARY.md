# EXP-U58: SecureDrop Workstation data paths under a hostile server, submission, or USB device

All seven unfinished items from EXP-U37 ran live on a fresh `make dev-all` SecureDrop Workstation install in private nested Qubes OS 4.3.2 lab `u58` (24 GiB RAM, 8 vCPUs). Five new non-security findings came out, led by a greedy mountpoint regex in `securedrop-export` (`EXP-U58-01`, `[bug:mid]`) that silently misdirects exports to the local disk inside `sd-devices` on USB labels containing ` at ` and still reports `SUCCESS_EXPORT`. This lane also provides 100% independent Gemini 4 Neon cross-family verification on the real shipped `grsec` kernel for EXP-U37 Finding 04 (the security item held by `EXP-U37-ver`). It completes Finding 01's revert arm and `sd-devices` must-keep check, proves preloaded `sd-viewer` isolation across three submissions, exercises `sd-admin` and its vault and USB qubes, and runs `sdw-updater` live on dom0's `:0` desktop.

## Setup

| Item | Value |
|---|---|
| Lab | private nested lab `u58` on `aws4` (KVM, 24 GiB RAM, 8 vCPUs), KSM on at L0, KSM off in dom0 |
| dom0 | Qubes OS 4.3.2, Xen 4.19.6, kernel `6.18.64-1.qubes.fc41.x86_64`, `qubes-core-dom0 4.3.53`, `qubes-core-qrexec-dom0 4.3.15`, `qubes-mgmt-salt-dom0 4.2.4`; `boot_id` `0d7a7263-cea7-42e8-817b-716e9a0669dd` |
| SecureDrop dom0 | `securedrop-workstation-dom0-config`, `securedrop-dom0-manager`, `securedrop-admin-dom0-config` `1.10.0~rc1-1.fc41` (built from fresh `securedrop-workstation` `main` `b7f8edbd553f5f133546ec22c94fc290dfacb87e`), keyrings `0.3.0-1.fc41` |
| SecureDrop templates | `securedrop-*` `1.9.0~alpha.dev20261214061615+trixie` (fresh `securedrop-client` `main` `72630be6f5c6b82df7a14c21273e08b33e7db009`), `udisks2 2.10.1-12.1+deb13u2`, `qubes-core-agent 4.3.48-1+deb13u1`, kernel `6.18.59-1-grsec-workstation` |
| Provisioning | `make dev-all` followed by serial template highstate (`--max-concurrency 1`, `qrexec_timeout=900`) and final `securedrop-manage apply --target all` (`apply_rc=0`, 0 failed states across all templates and 84 dom0 states); `rpm -V` clean before and after |
| Test data | fresh throwaway 4096-bit RSA submission key (`8716C7C602AFA4010A47F328D58ABDAD06F292A9`) and throwaway `.onion` values; no real SecureDrop instance |

Full versions and final RPM verify: `live-logs/00-versions.log`, `live-logs/12-final-rpm-verify.log`, `live-logs/lab-tweaks.log`.

## Scope item results

| # | Scope item | Result | Log / artifact |
|---|---|---|---|
| 1 | Client sync against hostile stand-in Journalist API (`sd-app -> sd-proxy -> mock API -> sd-gpg -> sd-viewer`) | Completed across all 8 scenarios (`data.yaml` fixtures, schema traversal, 12 path/gzip filenames, 9 malformed blobs, 500 sources, 20 MB JSON, `sd-proxy` stdin/header probes, Finding 06 live delete+re-add reply decryption). Found `EXP-U58-02`, `03`, `04`, `05`; confirmed `PathBuilder` blocks traversal and `sd-viewer` leaks nothing of sibling files. | `live-logs/01-client-sync-hostile-api.log`, `live-logs/01b-viewer-file-isolation.log` |
| 2 | Real file export to emulated USB drive through `sd-devices` (`securedrop-export`) | Completed across unencrypted ext4 (rejected), LUKS2+ext4 (`SUCCESS_EXPORT`, SHA-256 verified), LUKS2+FAT32 (`SUCCESS_EXPORT`, SHA-256 verified), TCRYPT/VeraCrypt locked (rejected) and unlocked (`SUCCESS_EXPORT`, SHA-256 verified), plus hostile label `USB at .` (3-arm proof of `EXP-U58-01`) and benign label `Work at Home` (`ERROR_EXPORT`). | `live-logs/02-usb-export.log`, `live-logs/02b-usb-disk-hashes.log` |
| 3 | Probes from `sd-admin` (plus `sd-admin-usb` and `sd-admin-vault`) | Completed (37 qrexec probes each plus kernel/AppArmor/`paxctld`/`custom-persist`/`vm-config` audit). All three boot `6.18.59-1-grsec-workstation` with AppArmor enabled and refuse all unauthorized cross-qube RPCs (`rc=126`). | `live-logs/03-sd-admin-probes.log` |
| 4 | Revert arm of EXP-U37 Finding 01 (and `sd-devices` must-keep) | Completed all three arms (`BEFORE_BASELINE` allowed, `AFTER_PATCHED` denied at `32-securedrop-journalist.policy:85`, must-keep `sd-app`, `sd-gpg`, and `sd-devices` allowed, non-SDW user-qube `OpenInVM` regression confirmed at line 69, `REVERTED_BASELINE` allowed, `rpm -V` clean). | `live-logs/04-finding-01-3arm.log` |
| 5 | Patched arm of EXP-U37 Finding 04 (composite USB storage + HID) | Completed all four arms on real `make dev-all` + `6.18.59-1-grsec-workstation` `sd-devices` (`user NP`, `getty@tty1` active, `usbhid` loaded). Stock delivered `EV_KEY` keycode 30 into `/dev/input/event1`; patched rejected composite (`['Keyboard', 'USB_Storage']`) while preserving plain `USB_Storage`; reverted re-attached; `rpm -V` clean. | `live-logs/05-finding-04-3arm.log` |
| 6 | Two-submission preloaded `sd-viewer` isolation comparison | Completed across three submissions (`subA` -> `disp2753`, concurrent `subB` -> `disp3911`, sequential `subC` -> `disp4042` after closing A and B). Each preloaded disposable held only its own `-r--------` file under `/tmp/sd-app-XXXXXX/` with zero cross-submission files or planted markers. | `live-logs/06-preload-two-submission.log` |
| 7 | `sdw-updater` as a GUI run | Completed on dom0 Xorg `:0`: visually verified full-screen auto-launched preflight dialog, exercised initial/network-fail/complete states with real `sys-net` netcheck (`full`), and confirmed Finding 05 non-UTF-8 netcheck crashes the PyQt6 GUI with `SIGABRT` (`rc=134`). | `live-logs/07-sdw-updater-gui.log`, `screenshots/sdw-updater-autolaunch.png` |

## Findings

| # | What breaks | Kind | Evidence | Fix checked |
|---|---|---|---|---|
| [EXP-U58-01](finding-01/report.md) | `securedrop-export` parses `udisksctl mount` with greedy `"Mounted .* at (.*)"`. On USB label `USB at .`, plaintext submissions are written to `/home/user/sd-export-*` inside `sd-devices`, the USB stays empty, and `SUCCESS_EXPORT` is returned. Label `Work at Home` fails with `ERROR_EXPORT`. | bug, `[bug:mid]` | live 3-arm + container harness | stock / patched / reverted (verified on disk) |
| [EXP-U58-02](finding-02/report.md) | `crypto.ts` skips `isExpectedGpgStderr()` when GPG exits 0 with empty stderr, accepting unencrypted `gpg --store` OpenPGP Literal Data packets as decrypted messages and files. | hardening, `[bug:low]` | live (`sd-app -> sd-proxy -> sd-gpg`) | `PATCH-SPEC.md` |
| [EXP-U58-03](finding-03/report.md) | Negative server-supplied `item.size` yields a negative timeout in `getRealisticTimeout()`, raising `RangeError [ERR_OUT_OF_RANGE]` in `child_process.spawn`. | reliability, `[bug:low]` | live + local Bun check | `PATCH-SPEC.md` |
| [EXP-U58-04](finding-04/report.md) | Unbounded 20 MB JSON response in `sd-proxy`/`sd-app`, unbounded 20 MB gzip decompression in `crypto.ts`, `{`-prefixed HTTP 200 stream JSON confusion in `proxy.ts`, case-sensitive `x-request-id` validation bypass in `sd-proxy`, BiDi `\u202e` filename acceptance, and 1024-byte `FEXTRA` header cap. | hardening/DoS, `[bug:low]` | live (`sd-app -> sd-proxy`) | `PATCH-SPEC.md` |
| [EXP-U58-05](finding-05/report.md) | `sd-viewer` inherits `application/x-sd-export -> send-to-usb.desktop` from `securedrop-export` because `mimeapps.list.sd-viewer` does not override it. | hardening, `[bug:low]` | live (`disp7379`) | `PATCH-SPEC.md` |
| [EXP-U37-04 cross-family](finding-f04-crossfamily/report.md) | Independent Gemini 4 Neon confirmation of `EXP-U37-04` (`securedrop-usb-attach` composite USB Storage+HID -> `sd-devices`) on real `make dev-all` + booted `6.18.59-1-grsec-workstation` with 4-arm patch verification and `EV_KEY` delivery. | security (supports existing held item) | live 4-arm on real `grsec` | stock / patched (composite + plain) / reverted |

Why none of `EXP-U58-01` through `05` is tagged `sec`: in `01`, misdirected plaintext stays inside `sd-devices` (already trusted for export) with no cross-qube exfiltration demonstrated. In `02`, a hostile server already has the public submission key and can encrypt arbitrary submissions. `03` and `04` are DoS-only, display-only, or require code execution in `sd-app` first. `05` stays inside the untrusted, networkless, USB-less `sd-viewer` disposable.

Additional verification of `EXP-U37-06` (Item 1, `live-logs/01-client-sync-hostile-api.log`): confirmed end to end across `sd-app -> sd-proxy -> stand-in API` that deleting source `S1` and re-adding it with attacker key B lets the stand-in server decrypt the journalist's reply (`decrypted_by_key_b: true`, `decrypted_by_key_a: false`), while an in-place key swap is blocked by `sources_key_material_immutable`. Per `EXP-U37-ver`, this duplicates open upstream `freedomofpress/securedrop-client#3776` (labeled "not a security issue" by the maintainer).

Clean areas: `covered-clean.md`. Machine-readable findings: `findings.json`.

## Duplicates, queue items, and writer handoff

- Checked `/srv/qubes-lab/tracker/docs/submissions.md`, `advisories/`, `proofs/`, `JUDGE-QUEUE/{items,claimed,done,held}`, `GITHUB-SNAPSHOT/INDEX.json`, `EXP-U37-ver/SUMMARY.md`, and anonymous GitHub search on `freedomofpress/securedrop-client` and `freedomofpress/securedrop-workstation`. None of `EXP-U58-01` through `04` is reported upstream (`05` relates to `#842`).
- No `JUDGE-QUEUE` item was created and no `proof-for-publish/` README was written: all five new findings are non-security (non-security submissions are stopped), `EXP-U37-04` already has a held judge item (`JUDGE-QUEUE/items/EXP-U37-ver-sdw-usb-composite-keyboard.json`), and this lane ran on Gemini 4 Neon (which does not write submitted patches or user-facing proof READMEs).
- `finding-f04-crossfamily/report.md` and `live-logs/05-finding-04-3arm.log` close the cross-family (`EXP-U37-ver-XFAM`), `grsec`-booted, and patched-arm gaps noted in the held item from `EXP-U37-ver`. Any patch to submit for `EXP-U37-04` or `EXP-U58-01` needs a Claude Fable 5.2 writer and cross-family shape review.

## Style check

Ran `~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue` on `SUMMARY.md`, `covered-clean.md`, and all `finding-*/report.md` files. The tool reports FAIL only on public-post gates (`models-line`, `disclosure`, `model-name`, `internal` lane IDs, lab host names, `JUDGE-QUEUE`, and nested/KSM tags) because these are internal lane notes under `R/EXP-U58/`, not public tracker advisories or proof READMEs. Remaining WARNs are identifier-density notices (`W11`) inherent to citing exact file paths, log names, and error strings in internal audit records.

## Models

Measured from the session transcript (`/root/.omo/agent/sessions/--srv-lanes-EXP-U58--/2026-12-15T02-32-34-225Z_01a2778b-66b1-716f-aa66-629cf92a1670.jsonl`):
- Analysis, test harnesses, live lab runs, verification, `PATCH-SPEC.md` files, and internal lane reports: `ai-gateway/gemini/gemini-4-neon` (xhigh), 295 assistant turns (100% Gemini 4 Neon, 0 refusal fallbacks, 0 Anthropic turns).
- Skills loaded before first repository read: `qubes-code-quality`, `qubes-description-quality`, `clear-human-communication` (`2026-12-15 02:34 UTC`).

## Lab tweaks and teardown

Lab adjustments inside private lab `u58` (`live-logs/lab-tweaks.log`): `sys-net` set to PVH with `ethtool -K eth0 sg off`, `sys-whonix` autostart disabled, `default_qrexec_timeout=900` and `qrexec_timeout=900` on `sd-*` qubes, `sd-*` memory capped (`800/1400` MiB, `sd-app 2048`, `sd-devices 1600`, `sys-firewall 1200`), and `lightdm`/`qvm-start-daemon` managed per test stage to avoid 7-qube software Xorg CPU saturation. Every patched file in `dom0` and `sd-devices` was restored cleanly (`live-logs/12-final-rpm-verify.log`: `RPM_V_RC=0` and baseline policy SHA-256 hashes matched).

Lab `u58` was torn down on `2026-12-15 07:34:46 UTC`: `qubes-u58` QEMU (`PID 2591777`) exited on `SIGTERM`, zero processes referencing `u58` remained, `/srv/e2e/u58` (14 GiB) was deleted on `aws4`, and `lab-capacity.sh 24` on `aws4` returned `CAPACITY OK` (`private_labs=3/5`, `load=3.59/24`, `mem_avail=105G`, `71G` disk free). Scratch clones and temporary build artifacts on `aws2` were deleted after uploading to `aws`.
