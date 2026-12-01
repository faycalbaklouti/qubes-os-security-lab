# Third-pass deep hunt: raw hunter reports, opposite-family verdicts, and assessments

Date: 1 December 2026.

This directory contains all **23** unmodified JSON artifacts produced during the third-pass deep security hunt against clean upstream `origin/HEAD` snapshots of Qubes OS (29 core repositories in `manifest.json` + 8 additional Salt/Whonix/libvirt/XFCE repositories + Xen 4.19.6 + Linux 6.18.63/64 + `libvirt-libxl`) and verified against the live AWS Qubes OS 4.3.2 (`latest + security-testing`) lab.

The consolidated decision table, counts, cross-links, and explicit retractions are in the master ledger: [`../08-third-pass-deep-hunt-ledger.md`](../08-third-pass-deep-hunt-ledger.md).

## 1. Hunter reports (13 files across 12 scoped domains; `h05` split into `h05a` + `h05b`)

Each hunter ran a structured 6-phase audit (architecture & threat-model scoping, SAST pre-scan with `bandit`/`cppcheck`/`flawfinder`/`semgrep`, source audit, invariant fuzzing & deterministic sanitizer/unit harnesses, self-falsification, and read-only live 4.3.2 parity checks).

| File | Lane | Surface audited | Candidates filed | Non-QSB / rejected leads recorded |
|---|---|---|---|---|
| [`h01-qrexec-c-result.json`](h01-qrexec-c-result.json) | `h01-qrexec-c` | `qubes-core-qrexec` C components (`qrexec-daemon`, `qrexec-agent`, `qrexec-client*`, `libqrexec`) | 0 QSB | 4 verified non-QSB defects (`L1`–`L4`) + 6 dismissed leads (`L5`–`L10`) |
| [`h02-qrexec-policy-result.json`](h02-qrexec-policy-result.json) | `h02-qrexec-policy` | `qubes-core-qrexec` Python policy engine, `qrexec-policy-{daemon,exec,agent}`, default `/etc/qubes/policy.d/*` | 5 (`H02-01`..`H02-05`) | 5 dismissed leads |
| [`h03-gui-daemon-result.json`](h03-gui-daemon-result.json) | `h03-gui-daemon` | `qubes-gui-daemon` (`xside.c`, `shmoverride`, `pacat-simple-vchan`, `mic.py`), `qubes-gui-common`, `qubes-gui-agent-linux` | 4 (`H03-01`..`H03-04`) | 10 dismissed leads |
| [`h04-rpc-filecopy-result.json`](h04-rpc-filecopy-result.json) | `h04-rpc-filecopy` | `qubes-linux-utils` (`qrexec-lib`), `qubes-core-agent-linux` (`qubes-rpc`, `qfile-unpacker`), `qubes-core-admin-linux` (`file-copy-vm`, `dom0-updates`) | 2 outside-threat-model (`H04-OTM-01`, `H04-OTM-02`) | 18 dismissed leads |
| [`h05a-admin-fw-api-result.json`](h05a-admin-fw-api-result.json) | `h05a-admin-fw-api` | `qubes-core-admin` Admin API, DispVM firewall persistence, expiring firewall rules, device ACLs, tag/feature guards | 5 (`H05A-01`..`H05A-05`) | 7 dismissed leads |
| [`h05b-backup-restore-result.json`](h05b-backup-restore-result.json) | `h05b-backup-restore` | Backup & restore (`qubes-core-admin`, `qubes-core-admin-client`, `85-admin-backup-restore.policy`, `qubes-desktop-linux-common`, `qfile-dom0-unpacker`) | 4 (`H05B-01`..`H05B-04`) | 5 dismissed leads (`R-01`..`R-05`) |
| [`h06-proxies-input-usb-result.json`](h06-proxies-input-usb-result.json) | `h06-proxies-input-usb` | `qubes-app-linux-input-proxy`, `qubes-app-linux-usb-proxy`, `qubes-app-linux-pdf-converter`, `qubes-app-linux-img-converter` | 4 non-security/robustness (`H06-NQ-01`..`H06-NQ-04`) | 17 dismissed leads |
| [`h07-gpg2-u2f-result.json`](h07-gpg2-u2f-result.json) | `h07-gpg2-u2f` | `qubes-app-linux-split-gpg2` (v1.1.16, post-QSB-124) & `qubes-app-u2f` (v2.0.8, post-QSB-120) | 4 non-QSB (`H07-CAND-01`..`H07-CAND-04`) | 9 dismissed leads |
| [`h08-dom0-desktop-upd-result.json`](h08-dom0-desktop-upd-result.json) | `h08-dom0-desktop-upd` | `dom0` desktop, appmenus, menu, manager, notification proxy, `qubes-rpm-oxide`, `qubes-fwupd`, `qvm-template`, `qubes-dom0-update` | 1 (`H08-01`) | 10 dismissed leads (`R01`..`R10`) |
| [`h09-stubdom-vchan-qdb-result.json`](h09-stubdom-vchan-qdb-result.json) | `h09-stubdom-vchan-qdb` | `qubes-core-qubesdb`, `qubes-core-vchan-xen`/`libxenvchan`, `qubes-vmm-xen-stubdom-linux`, `qubes-gui-agent-xen-hvm-stubdom` | 1 (`H09-01`) | 7 dismissed/non-QSB leads (incl. ASan-confirmed `double-buffer.c`) |
| [`h10-xen-kernel-tcb-result.json`](h10-xen-kernel-tcb-result.json) | `h10-xen-kernel-tcb` | Linux 6.18.63/64 `dom0` kernel (`xen-blkback`, `xen-netback`, `events_base`, `xenbus`, `gntdev`, etc.), Xen 4.19.6 hypervisor, `libvirt-libxl` | 2 (`H10-01`, `H10-02`) | 8 dismissed leads (`R01`..`R08`) |
| [`h11-notif-salt-dom0-result.json`](h11-notif-salt-dom0-result.json) | `h11-notif-salt-dom0` | `qubes-notification-dom0`/`proxy`, `qubes-mgmt-salt*`, `qubes-core-libvirt` patches, `xfce4-settings-qubes-dom0` | 3 non-QSB (`H11-SALT-01`, `H11-LIBVIRT-01`, `H11-XFCE-01`) | 11 dismissed leads |
| [`h12-net-fw-whonix-result.json`](h12-net-fw-whonix-result.json) | `h12-net-fw-whonix` | `qubes-core-agent-linux` networking & `nftables` (`firewall.py`, `qubes-ipv4/6.nft`, `qubes-setup-dnat-to-ns`), `qubes-core-admin-addon-{whonix,kicksecure}`, `whonix-firewall` | 6 (`H12-01`..`H12-06`) | 7 dismissed leads |

## 2. Opposite-family adversarial verifier verdicts (8 files)

Every hunter lane that produced an in-threat-model QSB candidate was independently challenged by a skeptical, disprove-first verifier from the opposite model family (Claude <-> Gemini) checking real upstream code, live Qubes OS 4.3.2 (`latest + security-testing`) packages/configs, and reproducing or refuting each claim.

| File | Verifier lane | Reviewed hunter | Verdicts summary |
|---|---|---|---|
| [`v02-qrexec-policy-verdict.json`](v02-qrexec-policy-verdict.json) | `v02-qrexec-policy` | `h02-qrexec-policy` | `H02-01`..`H02-04`: `CONFIRMED_NON_QSB`; **`H02-05`: `REFUTED`** (live `dom0` disproof: `BackupRestoreExtension` blocks mid-restore preload start) |
| [`v03-gui-daemon-verdict.json`](v03-gui-daemon-verdict.json) | `v03-gui-daemon` | `h03-gui-daemon` | **`H03-01`: `CONFIRMED_QSB` (HIGH)**; `H03-02`..`H03-04`: `DOWNGRADED` (non-QSB) |
| [`v05a-admin-fw-api-verdict.json`](v05a-admin-fw-api-verdict.json) | `v05a-admin-fw-api` | `h05a-admin-fw-api` | **`H05A-01`: `CONFIRMED_QSB` (HIGH)**, **`H05A-02`: `CONFIRMED_QSB` (MEDIUM)**; `H05A-03`..`H05A-05`: `CONFIRMED_NON_QSB` |
| [`v05b-backup-restore-verdict.json`](v05b-backup-restore-verdict.json) | `v05b-backup-restore` | `h05b-backup-restore` | **`H05B-01`: `CONFIRMED_QSB` (HIGH)** *(mid-restore 30s sub-claim refuted; post-restore/normal-restore + dup-IP confirmed)*, **`H05B-02`: `CONFIRMED_QSB` (HIGH, live-proven)**; `H05B-03`: `CONFIRMED_NON_QSB` (MEDIUM, live-proven) |
| [`v08-qvm-template-verdict.json`](v08-qvm-template-verdict.json) | `v08-qvm-template` | `h08-dom0-desktop-upd` | `H08-01`: `DOWNGRADED` to `LOW` (non-QSB defense-in-depth) |
| [`v09-qubesdb-leak-verdict.json`](v09-qubesdb-leak-verdict.json) | `v09-qubesdb-leak` | `h09-stubdom-vchan-qdb` | `H09-01`: `CONFIRMED_NON_QSB` (MEDIUM, live-proven before/after) |
| [`v10-xen-kernel-tcb-verdict.json`](v10-xen-kernel-tcb-verdict.json) | `v10-xen-kernel-tcb` | `h10-xen-kernel-tcb` | **`H10-01`: `CONFIRMED_QSB` (HIGH)**; `H10-02`: `CONFIRMED_NON_QSB` (MEDIUM) |
| [`v12-net-fw-whonix-verdict.json`](v12-net-fw-whonix-verdict.json) | `v12-net-fw-whonix` | `h12-net-fw-whonix` | **`H12-01`: `CONFIRMED_QSB` (MEDIUM)**, **`H12-02`: `CONFIRMED_QSB` (MEDIUM)**, **`H12-04`: `CONFIRMED_QSB` (MEDIUM)**; `H12-03`: `CONFIRMED_NON_QSB` (opt-in IPv6); `H12-05`: `DOWNGRADED` (LOW, folded into `DOM0-BOM-01`) |

## 3. Specialized defensive risk assessment & live-chain telemetry (2 files)

| File | Role | Summary |
|---|---|---|
| [`assess-h10-01-rce-assessment.json`](assess-h10-01-rce-assessment.json) | Defensive exploitability & mitigation matrix for `H10-01` | Evaluates live `kernel-6.18.64-1.qubes.fc41` SLUB/mitigation posture (`CONFIG_RANDOM_KMALLOC_CACHES=y` 16 buckets, `sizeof(xenbus_device)=984`, `events=964`, `event_channels=960`), refines `W3` (`xen_irq_lateeoi_locked` not post-free reachable), confirms no synergy with `H09-01` (userspace ASLR only), and bounds `H10-01` at **HIGH** QSB (bounded memory corruption / DoS-integrity risk; RCE NOT demonstrated). |
| [`h09h10-chain-result.json`](h09h10-chain-result.json) | Decisive live AWS Qubes OS 4.3.2 (`h10-lab`) combined demonstrator result | Records `H09-01` live leak (`29/48` non-zero tail bytes, userspace pointers only) and `H10-01` live `dom0` kprobe/ftrace proof (`1` `xenbus_dev_release`, `2` matching post-free `__unbind_from_irq` calls on exact freed `xendev` with `dom0_local_ports: [582, 583]` vs `guest_remote_ports: [23, 25]`, `0` post-free late-EOI acks on target IRQs, `0` reclaims, `guest_to_dom0_rce: false`). See [`reproducers/H09-01-H10-01-live-chain/CORRECTIONS.md`](../../../reproducers/H09-01-H10-01-live-chain/CORRECTIONS.md). |
