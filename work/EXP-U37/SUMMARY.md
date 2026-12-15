# EXP-U37: SecureDrop Workstation, installed and checked as a whole

SecureDrop Workstation was installed in a private nested Qubes OS 4.3.2 lab and checked from the inside: the installed qrexec policy as a whole, live calls from throwaway copies of sd-proxy, sd-devices and an sd-viewer disposable, the vm-config values each qube sees, preloaded viewer disposables, the USB attach daemon, the logging path, the Salt staging of secrets, the dom0 updater, and the SecureDrop Inbox database. No finding meets the security claim bar. Six hardening and reliability findings came out, each with a prototype patch. Five patches were checked before and after in the lab (finding 06 inside sd-app on a scratch database); the USB one (04) only partly.

## Setup

| Item | Value |
|---|---|
| Lab | private nested lab `u37` on aws3 (KVM, 20 GiB, 6 vCPU), KSM on at L0, KSM off in dom0 |
| dom0 | Qubes OS 4.3.2, Xen 4.19.6, kernel 6.18.64-1.qubes.fc41, qubes-core-dom0 4.3.53, qubes-core-qrexec-dom0 4.3.15, qubes-mgmt-salt-dom0 4.2.4; boot_id `1f6c21dd-06de-44a9-ad55-9ae76486add6` |
| SecureDrop dom0 | securedrop-workstation-dom0-config, securedrop-dom0-manager and the admin config 1.10.0~rc1-0.20261214061347.fc41 (built from securedrop-workstation `main` b7f8edbd55), keyring 0.3.0 (d842b5b2f1) |
| SecureDrop templates | securedrop-* 1.9.0~alpha.dev20261214061615+trixie (securedrop-client `main` 72630be6f5), securedrop-admin 2.17.0~rc1.dev20261214072205, kernel 6.18.59-1-grsec-workstation |
| Install method | the project's documented `make dev-all` target, run as the dom0 user (`scripts/run-provision.sh`) |
| Test data | throwaway submission key and throwaway onion values (`aaaa...22.onion`); no real SecureDrop instance |

Full version dump: `live-logs/00-versions.log`.

## Findings

| # | What breaks | Kind | Evidence | Patch checked |
|---|---|---|---|---|
| [01](finding-01/report.md) | Any non-SecureDrop qube (sys-net, user qubes) can start an sd-viewer disposable through `@dispvm`, run commands in it and write into sd-log. The `32-securedrop-*` deny rules don't match `@dispvm` targets. | hardening, `[bug:low]` | live | before / patched (revert arm not reached) |
| [02](finding-02/report.md) | The Journalist Interface onion address and client-auth key sit in `/srv/salt/securedrop_salt/config.json`, so every Salt run copies them into each target's management disposable (sys-usb, sd-log, templates). Same class upstream fixed for the submission key in #2026. | hardening, `[bug:low]` | live, dom0 function level | before / patched / reverted |
| [03](finding-03/report.md) | dom0 policy allows sd-gpg to write to sd-log, although sd-gpg turns its log forwarding off. | hardening, `[bug:low]` | live | before / patched / reverted |
| [04](finding-04/report.md) | `securedrop-usb-attach` passes a composite USB device (storage + HID) to sd-devices when one interface is storage. | hardening, `[bug:low]` | live, partial | not verified |
| [05](finding-05/report.md) | `sdw-updater` crashes on `inf`/`nan` progress, a progress line for an unknown qube, and non-UTF-8 netcheck output. | reliability, `[bug:low]` | live, dom0 function level | before / patched / reverted |
| [06](finding-06/report.md) | SecureDrop Inbox's pin on a source's key (#3563) only blocks `UPDATE`; a server or sd-proxy can delete the source, re-add it with a new key, and the next reply goes to that key. | hardening bypass, `[bug:low]` | live in sd-app (installed migrations, scratch DB) + harness | stock / patched / reverted |

Why none is tagged `sec`: in 01 the disposable gains nothing a malicious document in sd-viewer doesn't already have (no submissions, keys or network), only writes into sd-log. In 02 the attacker would also have to compromise a management disposable, which wasn't shown, and the key only opens the login page. 03 needs code execution in sd-gpg first. 04 shows no keystroke reaching sd-devices. For 06, the maintainer judged in securedrop-client#2955 that a compromised server "has other methods of reading plaintext".

Machine-readable list: `findings.json`. Clean areas: `covered-clean.md`.

## Policy matrix

The installed policy was evaluated with EXP-U7's `policy_matrix.py` for every service, source and target, simulated active and preloaded sd-viewer disposables included: 3003 allow, 4883 ask and 474562 deny (`policy-matrix/matrix-u37.json`, `policy-matrix/01-policy-matrix.log`). Every allow from a less trusted SecureDrop qube to a more trusted one or to dom0 matches the project's design, except findings 01 and 03 (`covered-clean.md`).

## Attacker positions

| Position | Calls tried | Result | Log |
|---|---|---|---|
| sd-proxy (root in a copy) | 28 | only `securedrop.Log` and the stock dom0 services allowed | `live-logs/06-attacker-sd-proxy.log` |
| sd-devices (root in a copy) | 28 | same; real sd-devices may still open in `@dispvm:sd-viewer` (known #1238) | `live-logs/07-attacker-sd-devices.log` |
| sd-viewer disposable (root in a copy) | 28 | only `securedrop.Log` and the stock dom0 services allowed; no further disposables; forged log lines land in its own log file, control characters neutralised | `live-logs/05-attacker-sd-viewer.log` |
| non-SecureDrop qube | 2 | direct sd-log refused, `@dispvm` pivot allowed (finding 01) | `live-logs/03-attacker-non-sdw-dispvm.log` |
| sd-gpg (root in the real qube) and its callers | 28 + split-GPG + vault logging | from sd-gpg only `GetSecretKeys` (by design), `securedrop.Log` (finding 03) and stock dom0 services allowed; sd-app split-GPG lists the key; secret-key export and decrypt checks printed no result | `live-logs/08-sd-gpg-and-vaults.log` |

## Duplicates and reporting

- Checked our own submissions (`tracker/docs/submissions.md`: only freedomofpress/securedrop-workstation#2071 and #2070, about `copy_pub_key_to_usb`), the JUDGE-QUEUE, and GitHub search on securedrop-workstation and securedrop-client. None of the six findings is reported anywhere. Related upstream items: #1238, #677, #680, #1084, #2026, #2057, #1325 (workstation) and #2955, #3563 (client).
- SecureDrop's `SECURITY.md`: "If you have found a vulnerability, please DO NOT file a public issue", report to security@freedom.press. None of these meets the security bar, and non-security submissions are stopped (14 Dec), so all six stay tracker-only. No judge item was queued and no `proof-for-publish/` folder was made. If the orchestrator wants to send anything, 01 and 06 go privately to security@freedom.press (06 bypasses a control that came from a Bugcrowd report). 02 fits a small public PR in the style of #2026 if non-security submissions reopen.
- Publishing these notes in the public tracker before the project has seen 01 and 06 would go against its `SECURITY.md`. The orchestrator should decide that.

## Models

The transcript (`/srv/lanes/EXP-U37/out.jsonl` on aws2) has 614 assistant messages from Gemini 4 Neon, 455 from Gemini 4 Carbon and 610 from Claude Opus 5.5 (refusal fallback). Findings, live tests and the prototype patches came from the Gemini models and Claude Opus 5.5 together; the F06 harness, the duplicate checks and these notes were written by Claude Opus 5.5. No patch was written by Fable, so any patch needs a Fable rewrite, and any text a Fable or Opus writer, plus a cross-family review, before submission.

## Not completed

The nested lab (L2 Qubes inside KVM on a shared host at load 17-22) was slow: qube boots took 5-20 minutes and some never finished. These parts were not completed, so nothing is claimed for them:

| Item | Why | What stands in |
|---|---|---|
| Client sync against a stand-in server (sd-app -> sd-proxy -> mock server) | twice stalled at the split-GPG public-key export from sd-app; the last run logged `Export pubkey from sd-gpg via sd-app: rc=124 bytes=0` (`live-logs/11-e2e-lifecycle.log`) | sd-proxy probed as an attacker position; the sync data path is covered by finding 06 at harness tier |
| Export of a real file to a USB drive | not run; sd-devices did not boot reliably in the lab | export policy in the matrix; composite-device attach in finding 04 |
| Probes from sd-admin | sd-admin couldn't start in the lab's remaining memory | admin policy rows in the matrix |
| Finding 01 revert arm, sd-devices must-keep check | sd-devices didn't boot within 900 s | the before arm on the same stock files, and `rpm -V` clean after the restore |
| Finding 04 patched arm | the emulated gadget didn't enumerate in the verify run | earlier daemon journal showing the attach attempt |
| Two-submission preload comparison | the check couldn't tell which disposable got the first file (`dispA=None`) | single-use observations in `covered-clean.md` |
| sdw-updater as a GUI run | tested at function level against the installed module only | finding 05 three-arm run |

Lab adjustments for capacity (all in the private lab, logged in `live-logs/lab-tweaks.log` and the runner scripts under `scripts/`): SecureDrop qubes' memory and maxmem capped, `qrexec_timeout` 1800, `preload-dispvm-max` toggled per stage and set back to 1, network qubes shut down between stages, sd-admin's memory set unstartable for one stage and restored to 1200/1600. Each verify step backs up the files it changes and restores them in a `finally` block. A final `rpm -V` of all five installed SecureDrop packages was clean (`live-logs/12-final-rpm-verify.log`).

## Lab teardown

The private lab `u37` was removed on 15 Dec at 00:35 UTC: its qemu process on aws3 exited on SIGTERM, no process referencing the lab dir remained, and `/srv/e2e/u37` (13 GB: disk image, sockets, audit kit) was deleted. aws3's capacity check afterwards reported `CAPACITY OK`. No other lab, host or shared qube was touched; the throwaway qubes (`e2e-u37-*`) lived only inside u37. Scratch clones and RPM builds on aws2 were removed after the upload.
