# Qubes OS 4.3.2 Security Audit, Live Lab & Remediation

Independent, end-to-end source-code audit and live AWS Qubes OS 4.3.2 (`latest + security-testing`) verification across **100% of Qubes-owned `dom0` SRPMs**, **Xen `4.19.6-6`** (including novel microarchitectural gap analysis), **Linux `7.3.5` Xen backends**, **Stubdom QEMU / libvirt / vchan**, **cross-software whole-system interactions**, **Sys-Whonix**, and **15 widely used Qubes Forum VPN NetVM guides (14 with recorded view counts totaling 206,679 views)**.

Every finding below was challenged by skeptical multi-model adversarial reviews (`Claude Fable 5.2`, `Gemini 4 Carbon`, `GPT 6.2 Astra`, and `Gemini 4 Neon`). False positives and patch regressions caught during hostile review are published openly in [`verification/adversarial-review/`](verification/adversarial-review/06-master-adversarial-synthesis.md).

---

## 1. Confirmed Issues Inside the Qubes OS Threat Model (Strict QSB Bar)

Sorted **most critical first** (`01-CRITICAL` -> `07-MEDIUM`):

| Rank & Severity | Plain-English Impact | How It Was Proven | Advisory | Verified Fix |
|---|---|---|---|---|
| **01 — CRITICAL** | `--paranoid-mode` backup restore lets an untrusted backup create hidden, auto-starting PV qubes that keep `backup-restore-mgmt` `dom0` Admin API rights forever (`XSW-01`), AND dead `net.fake-ip` validation in `dom0` lets unvalidated strings inject `nftables` rules into `sys-firewall` (`XSW-02`). | **Live-verified on Qubes OS 4.3.2 `dom0`** (`qvm-features vault net.fake-ip '10.0.0.1 accept; } #'` accepted; live `85-admin-backup-restore.policy:15-18`) + `pytest` (`3/3 PASS`) | [01-CRITICAL](advisories/01-in-qubes-threat-model-qsb/01-CRITICAL-paranoid-backup-restore-and-net-fake-ip-nft-injection.md) | [`qubes-core-admin.patch`](patches/qubes-core-admin.patch), [`qubes-core-admin-client.patch`](patches/qubes-core-admin-client.patch), [`qubes-core-agent-linux.patch`](patches/qubes-core-agent-linux.patch) |
| **02 — HIGH** | "Open in DisposableVM" (`service.app-dispvm.<app>`) silently fails open for every app ID longer than 37 chars because `qubes.StartApp:24` compares `bytes` to `str` (`XSW-05`), AND preloaded DispVMs keep stale unrestricted `sys-firewall` rules & tags after tightening `qvm-firewall` (`XSW-06`). | **Live-verified on Qubes OS 4.3.2 `personal` VM** (`QubesDB.read()` returns `bytes`) + `pytest` (`5/5 PASS`) | [02-HIGH](advisories/01-in-qubes-threat-model-qsb/02-HIGH-startapp-app-dispvm-sandbox-bypass-and-preload-firewall.md) | [`qubes-core-agent-linux.patch`](patches/qubes-core-agent-linux.patch), [`qubes-core-admin.patch`](patches/qubes-core-admin.patch) |
| **03 — HIGH** | Firstboot silently ignores unchecking "Allow USB keyboard" (`DOM0-REM-01`), Whonix+Kicksecure mutually bail out leaving stale/missing `@tag:anon-vm` (`XSW-04`), Global Config U2F grants `sys-usb` `@anyvm` `RegisterArgument` (`XSW-07`), `sys-usb`/`UpdateVM` strings reach `dom0` GTK/Qt markup unescaped (`XSW-08`), parallel `qubesctl` collides on 21-char prefixes (`DOM0-REM-02`), and `qubes-repo-templates` overwrites Tor `.onion` repo URLs (`DOM0-REM-03`). | Live `dom0` RPM/policy inspection + source audit (395 files / 24,609 lines) + behavioral `pytest` (`10/10 PASS`) | [03-HIGH](advisories/01-in-qubes-threat-model-qsb/03-HIGH-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-u2f-policy.md) | [`qubes-anaconda-addon.patch`](patches/qubes-anaconda-addon.patch), [`qubes-core-admin-addon-whonix.patch`](patches/qubes-core-admin-addon-whonix.patch), [`qubes-desktop-linux-manager.patch`](patches/qubes-desktop-linux-manager.patch), [`qubes-mgmt-salt.patch`](patches/qubes-mgmt-salt.patch), [`qubes-repo-templates.patch`](patches/qubes-repo-templates.patch), [`qubes-manager.patch`](patches/qubes-manager.patch) |
| **04 — MEDIUM** | A compromised client qube can crash its Split-GPG backend or poison GPG trust options when Split-GPG is enabled. | Real GnuPG + C ASan/UBSan tests ([traces/02](traces/02-split-gpg-stack-oob-and-trustdb-poisoning.txt)) | [04-MEDIUM](advisories/01-in-qubes-threat-model-qsb/04-MEDIUM-split-gpg-vault-crash-and-trust-poisoning.md) | [`qubes-app-linux-split-gpg.patch`](patches/qubes-app-linux-split-gpg.patch) |
| **05 — MEDIUM** | `gui-daemon` lets a qube replay stale clipboard content after a paste failure without re-copying. | Real C ASan/UBSan harness ([traces/03](traces/03-gui-daemon-stale-clipboard-and-memory-leak.txt)) | [05-MEDIUM](advisories/01-in-qubes-threat-model-qsb/05-MEDIUM-gui-daemon-stale-clipboard-injection.md) | [`qubes-gui-daemon.patch`](patches/qubes-gui-daemon.patch) |
| **06 — MEDIUM** | Stopping or restarting `qubes-firewall` on a NetVM leaks packets past `qvm-firewall` rules in cleartext until reloaded; live IPv6 off->on leaves a stale drop table if not deleted atomically. | **Live-reproduced on Qubes OS 4.3.2 AWS lab** with `tcpdump` leak before / zero leak after ([traces/01](traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt)) + `29/29 PASS` (`git am`-verified standalone patch) | [06-MEDIUM](advisories/01-in-qubes-threat-model-qsb/06-MEDIUM-qubes-firewall-stop-and-restart-ip-leak.md) | [`qubes-core-agent-linux-firewall-leaks.patch`](patches/qubes-core-agent-linux-firewall-leaks.patch) (standalone) / [`qubes-core-agent-linux.patch`](patches/qubes-core-agent-linux.patch) |
| **07 — MEDIUM (DoS)** | Any qube can freeze `qmemman` (`dom0` memory balancing) with a malformed XenStore `meminfo` value, or exhaust `dom0` RAM via unbounded `qubesdb-daemon` writes and watch registrations. | `qmemman` **live-reproduced on Qubes OS 4.3.2 `dom0`** ([traces/04](traces/04-qmemman-310-digit-dom0-freeze.txt)); QubesDB DoS caps + all 4 `buffer_append()` callers & `QDB_MAX_WATCHES 4096` proven under ASan/UBSan (`PASS_QUBESDB_CAPS_ASAN`) | [07-MEDIUM](advisories/01-in-qubes-threat-model-qsb/07-MEDIUM-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md) | [`qubes-core-admin.patch`](patches/qubes-core-admin.patch), [`qubes-core-qubesdb.patch`](patches/qubes-core-qubesdb.patch) |

> **Need protection right now?** Go straight to [**`advisories/WORKAROUNDS.md`**](advisories/WORKAROUNDS.md) for copy-pasteable **"Am I affected?"** self-checks, immediate mitigations, and post-mitigation verification commands.

---

## 2. Community VPN NetVM Guides — Real-World IP/DNS Leaks

Audited **15 widely used Qubes OS Forum NetVM guides** (**14 with recorded view counts totaling 206,679 views**, plus 1 unrecorded) by reading each guide against `qubes-core-agent-linux`. **No leak from any individual guide was captured live**; the general `qubes-firewall` stop/restart leak that affects kill switches was live-captured on Qubes OS 4.3.2 ([`traces/01`](traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt)):

| Rank & Severity | Plain-English Impact | How It Was Proven | Advisory |
|---|---|---|---|
| **01 — HIGH** | Popular WireGuard/OpenVPN NetVM guides without a fail-closed `nftables` kill switch can undo or omit drop rules when `sys-firewall` restarts or a tunnel drops. | **Source-reviewed** against `qubes-core-agent-linux` (no individual guide leak captured live; the separate general `qubes-firewall` stop/restart leak affecting kill switches was live-captured in [`traces/01`](traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt)) | [VPN NetVM Leak Audit](advisories/03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md) |
| **02 — HIGH** | Popularity-ranked audit of 15 Qubes Forum NetVM guides (14 with recorded views totaling 206,679, plus 1 unrecorded) with per-guide risk verdicts and fail-closed drop-in configurations. | Source reading + `nft -c -f -` syntax checks (no individual guide leak captured live) | [Top Forum Guides Ranked by Views](advisories/03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md) |

---

## 3. Complete TCB Audits & Novel Microarchitectural Analysis

100% of Qubes OS 4.3.2 TCB components were audited directly from upstream source and live `dom0` SRPMs:

| Audit Area | Key Findings & Proof | Report |
|---|---|---|
| **Xen `4.19.6-6` Novel Microarchitectural Gaps** | 3 verified novel architectural gaps: (1) Intel Hybrid 12th–15th Gen 4-core shared-L2 E-core cluster bypasses `smt=off` (`xl cpupool` mitigation in `WORKAROUNDS.md`); (2) Intel `DDP_CTRL` (`IA32_SPEC_CTRL[8]`, DMP disable) hidden & `#GP(0)`-blocked (`Patch1203`); (3) AMD Zen 1–5 cross-VM `XINUSE` leak via `CR0.TS`-exempt `XGETBV(ECX=1)` (`Patch1203`). *(Initial Intel `IBPB_ENTRY_HVM` hypothesis was refuted by hostile review via `vmcs.c:1386-1388` and transparently retracted.)* | [`audit/tcb/novel-microarchitectural-flaws-qubes-xen.md`](audit/tcb/novel-microarchitectural-flaws-qubes-xen.md) |
| **Xen `4.19` Hypervisor & Qubes Patches** | Audited all Qubes Xen patches (`0301`, `0602`, `0606`, `1009`, `1017`, `1200`, `1202`, `1203`); fixed `Patch0606` `--fuzz=0` context, UTF-8 safe `Patch1009`, `libxenvchan_close` union confusion & negative `do_send()` underflow (`10/10` C ASan/UBSan PASS). | [`audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md`](audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md) |
| **Linux `7.3.5` Xen Backends, Vchan, Stubdom QEMU, libvirt** | Audited 49,635 lines of C/headers; fixed `xen-pciback` bounds (`LXV-01`), `xen-netback` ctrl-ring stall/wakeup (`LXV-02`), `privcmd.c` `vcpus` 124 KiB OOB & `munmap()` UAF (`LXV-06`), stubdom QEMU `Patch0005` shift/OOB/w1cmask & tracked `qemu/gui-agent-qubes-gui.patch`, and libvirt Relax NG optional `domain`. (`25/25` kernel tests + 1 actual-code C ASan/UBSan test of patched `xen_pt_pci_write_config` + 1 patch-wiring/dry-run check). | [`audit/tcb/linux-xen-vchan-qemu-tcb.md`](audit/tcb/linux-xen-vchan-qemu-tcb.md) |
| **Historical-QSB & Remaining Live-`dom0` BOM (`100%` SRPM Coverage)** | Audited every remaining Qubes-owned SRPM installed in live `dom0` (including all 11 final repos: `qubes-mgmt-salt*`, `qubes-anaconda-addon`, `qubes-repo-templates`, `qubes-core-admin-addon-kicksecure`, `qubes-disk-password-gui`, `xfce4-settings-qubes`). | [`audit/tcb/README.md`](audit/tcb/README.md), [`audit/tcb/historical-qsb-gap-components.md`](audit/tcb/historical-qsb-gap-components.md), [`audit/tcb/dom0-bom-remaining-tcb.md`](audit/tcb/dom0-bom-remaining-tcb.md) |

---

## 4. Defense-in-Depth & Hardening Issues (Outside QSB Threat Model, Still Worth Fixing)

Sorted in [`advisories/02-outside-threat-model-worth-fixing/`](advisories/02-outside-threat-model-worth-fixing/):
- [01 — Xen hypervisor & toolstack hardening](advisories/02-outside-threat-model-worth-fixing/01-MEDIUM-xen-hypervisor-and-toolstack-fixes.md)
- [02 — GUI agent in-qube memory safety](advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-gui-agent-in-qube-memory-safety.md)
- [03 — `dom0` libvirt, Linux Xen backends & stubdom QEMU fixes](advisories/02-outside-threat-model-worth-fixing/03-MEDIUM-dom0-libvirt-kernel-stubdom-stability.md)
- [04 — `dom0` `qubesd` startup & save robustness](advisories/02-outside-threat-model-worth-fixing/04-MEDIUM-dom0-qubesd-startup-and-save-failures.md)
- [05 — Backup restore, `gptfixer` / `qfile-unpacker`, and Salt update error handling](advisories/02-outside-threat-model-worth-fixing/05-LOW-backup-restore-gpt-and-salt-update-error-handling.md)
- [06 — U2F proxy and USB proxy hardening](advisories/02-outside-threat-model-worth-fixing/06-LOW-u2f-proxy-and-usb-proxy.md)
- [07 — Split-GPG2 and GPG-sign filter fixes](advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg2-and-gpg-sign-filter-fixes.md)
- [08 — Whonix wrong-NetVM safety rails & template-switch hardening](advisories/02-outside-threat-model-worth-fixing/08-LOW-whonix-wrong-netvm-safety-rails.md)
- [09 — qrexec policy & daemon robustness](advisories/02-outside-threat-model-worth-fixing/09-LOW-qrexec-policy-and-daemon-robustness.md)
- [10 — QubesDB daemon cleanup & resource caps](advisories/02-outside-threat-model-worth-fixing/10-LOW-qubesdb-daemon-cleanup.md)

---

## 5. Verified Patch Bundle (`27` Patch Files Across `26` Upstream Repositories)

All 27 `.patch` files in [`patches/`](patches/) are exported via `git format-patch` from `fix/security-hardening`, apply cleanly onto their upstream bases, and passed C ASan/UBSan (`-Wall -Wextra -Werror -fsanitize=address,undefined`), `py_compile`, `bash -n`, or behavioral `pytest` suites after multi-model adversarial regression review:

| Patch File | Scope & Verification |
|---|---|
| [`qubes-core-admin.patch`](patches/qubes-core-admin.patch) | `XSW-01` paranoid restore policy denials, `XSW-02` dead `net.fake-*` handlers fixed, `XSW-06` DispVM preload firewall/tags check, `qmemman` DoS guard (`3/3` XSW tests PASS) |
| [`qubes-core-admin-client.patch`](patches/qubes-core-admin-client.patch) | `XSW-01` `finalize_tags()` strips `backup-restore-mgmt`/`storage` + paranoid restore cleanup hardening |
| [`qubes-core-agent-linux.patch`](patches/qubes-core-agent-linux.patch) | `XSW-05` `qubes.StartApp` `bytes == str` fix, `XSW-02` `vif-route-qubes` IPv4 check, `XSW-11` `qvm-connect-tcp` canonical port check, fail-closed firewall & atomic IPv6 transitions (`29/29` + `2/2` PASS) |
| [`qubes-core-agent-linux-firewall-leaks.patch`](patches/qubes-core-agent-linux-firewall-leaks.patch) | Standalone firewall-only patch cleanly rebased onto upstream `573c5c0` (`git am` + `29/29 PASS`) |
| [`qubes-anaconda-addon.patch`](patches/qubes-anaconda-addon.patch) | `DOM0-REM-01` persist `allow_usb_keyboard` & `disp_preload` in Firstboot `apply()` (`1/1` behavioral PASS) |
| [`qubes-core-admin-addon-whonix.patch`](patches/qubes-core-admin-addon-whonix.patch) | `XSW-04` Whonix/Kicksecure mutual bail-out, template-switch clearnet leak, `KeyError('whonix-ws')` fix, deferred running-VM switch (`6/6 PASS`) |
| [`qubes-desktop-linux-manager.patch`](patches/qubes-desktop-linux-manager.patch) | `XSW-07` U2F `deny_all_policy` typo & per-qube `RegisterArgument` scope; `XSW-08` `GLib.markup_escape_text()` across notifications, `qui-devices`, and `device_attachments.py` |
| [`qubes-manager.patch`](patches/qubes-manager.patch) | `DOM0-BOM-03/05/08` HTML-escape untrusted VM strings in restore & template GUIs; `ValueError` on path traversal/NUL (all 20 `.py` compile clean, real `Template.description` & `get_path_from_vm` `3/3 PASS`) |
| [`qubes-mgmt-salt.patch`](patches/qubes-mgmt-salt.patch) | `DOM0-REM-02` unique `secrets.token_hex(4)` suffix per `disp-mgmt-*` DispVM (`1/1` behavioral PASS) |
| [`qubes-repo-templates.patch`](patches/qubes-repo-templates.patch) | `DOM0-REM-03` `%config(noreplace)` on `qubes-templates.repo` to preserve Tor `.onion` mirrors |
| [`qubes-vmm-xen-r4.3.patch`](patches/qubes-vmm-xen-r4.3.patch) | `Patch0301/0602/0606/1009/1017/1200/1203` (`--fuzz=0`, UTF-8 safe `1009`, `DDP_CTRL /*A`, `should_use_eager_fpu() = true`; `10/10` C ASan/UBSan PASS) |
| [`qubes-linux-kernel.patch`](patches/qubes-linux-kernel.patch) | Linux `7.3.5` `xen-pciback`, `xen-netback` wakeup-safe `RING_FINAL_CHECK`, `xen-blkback`, `privcmd.c` `vcpus` OOB & `munmap()` UAF, `evtchn`, `gntalloc` (`--fuzz=0`, `25/25 PASS`) |
| [`qubes-vmm-xen-stubdom-linux.patch`](patches/qubes-vmm-xen-stubdom-linux.patch) | `Patch0005` shift/OOB/w1cmask fix + tracked `qemu/gui-agent-qubes-gui.patch` wired in `Makefile.stubdom` (`--fuzz=0`, 1 actual-code C ASan/UBSan test of patched `xen_pt_pci_write_config` + 1 patch-wiring check, clean submodule) |
| [`qubes-core-qubesdb.patch`](patches/qubes-core-qubesdb.patch) | 16 MiB buffer/DB quotas, `QDB_MAX_WATCHES 4096`, all 4 `buffer_append()` callers & `handle_write()` checked (`PASS_QUBESDB_CAPS_ASAN`) |
| [`qubes-linux-utils.patch`](patches/qubes-linux-utils.patch) | `gptfixer` + `genfs` + `unpack.c` `-rc`/`AT_FDCWD` fix (`26/26` C ASan/UBSan PASS under `-Wall -Wextra -Werror` including `-DNDEBUG`) |
| [`qubes-core-libvirt.patch`](patches/qubes-core-libvirt.patch) | Stubdom emulator validation + optional graphics `domain` Relax NG schema fix |
| [`qubes-app-linux-tor.patch`](patches/qubes-app-linux-tor.patch) | `XSW-12d` add missing `try-restart` verb to `99-qubes-tor-hook.rules` |
| [`qubes-gui-daemon.patch`](patches/qubes-gui-daemon.patch), [`qubes-gui-agent-linux.patch`](patches/qubes-gui-agent-linux.patch), [`qubes-core-qrexec.patch`](patches/qubes-core-qrexec.patch), [`qubes-core-admin-linux.patch`](patches/qubes-core-admin-linux.patch), [`qubes-app-linux-split-gpg.patch`](patches/qubes-app-linux-split-gpg.patch), [`qubes-app-linux-split-gpg2.patch`](patches/qubes-app-linux-split-gpg2.patch), [`qubes-app-linux-gpg-sign.patch`](patches/qubes-app-linux-gpg-sign.patch), [`qubes-app-u2f.patch`](patches/qubes-app-u2f.patch), [`qubes-app-linux-usb-proxy.patch`](patches/qubes-app-linux-usb-proxy.patch), [`qubes-mgmt-salt-dom0-update.patch`](patches/qubes-mgmt-salt-dom0-update.patch) | Core GUI, qrexec, Split-GPG/2, U2F, USB proxy (preserving persisted serial IDs), and Salt update fixes |

---

## 6. Repository Map

| Path | What is there |
|---|---|
| [`advisories/`](advisories/README.md) | All findings sorted by Qubes OS threat-model placement and severity, plus [`advisories/WORKAROUNDS.md`](advisories/WORKAROUNDS.md) |
| [`traces/`](traces/README.md) | Verbatim console traces and asciinema v2 `.cast` replays from the live AWS Qubes OS 4.3.2 lab |
| [`patches/`](patches/) | All 27 verified `.patch` files and test evidence logs |
| [`verification/`](verification/) | Original hostile reviews (`01..03`) and full multi-model adversarial review suite ([`verification/adversarial-review/06-master-adversarial-synthesis.md`](verification/adversarial-review/06-master-adversarial-synthesis.md)) |
| [`audit/`](audit/README.md) | Complete TCB audits (`audit/tcb/`, including novel Xen microarchitectural analysis) and Phase 1/2 notes |
| [`docs/aws-qubes-lab.md`](docs/aws-qubes-lab.md) | Live AWS Qubes OS 4.3.2 test lab architecture and scope boundaries |
| [`scripts/`](scripts/) | Reproducible lab build, `dom0` automation, and static-analysis scripts |
| [`SECURITY.md`](SECURITY.md) | Public disclosure and transparency policy |

---

## 7. What This Repository Does — and Does Not — Prove

- **Live-reproduced on Qubes OS 4.3.2 (`latest + security-testing`):** `qubes-firewall` stop/restart IP leak ([`traces/01`](traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt)), `qmemman` `meminfo` freeze ([`traces/04`](traces/04-qmemman-310-digit-dom0-freeze.txt)), `net.fake-ip` unvalidated `nftables` payload acceptance in `dom0`, `85-admin-backup-restore.policy` unrestricted paranoid-restore permissions, and `qubes.StartApp` `bytes`-vs-`str` return type in `personal`.
- **Source-verified + regression-tested (C ASan/UBSan / `pytest` / `--fuzz=0`):** All 27 patches passed their unit/regression test suites on build hosts; they were not compiled into replacement live `dom0` RPMs on the lab VM.
- **No offensive exploit chains:** This repository publishes reproducible defensive proof-of-concept checks, self-tests, workarounds, and minimal source patches — not weaponized guest-to-`dom0` exploits.
- **Live hypervisor vs upgraded RPM:** The running AWS lab reports `xl info` `xen_version: 4.19.5` while the upgraded `xen-hypervisor-4.19.6-6` RPM is installed on disk; all Xen `4.19.6-6` hypervisor checks come from the `4.19.6-6` source tree and patch build tests.
