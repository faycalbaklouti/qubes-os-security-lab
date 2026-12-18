# Bare-metal Xen 4.19.6 and community hardening patches (11 December 2026)

This folder has eight diff files and one hardening script for templates. The script passes `sh -n`. They were added on 11 December 2026, during the verification on bare-metal Qubes OS 4.3.2 with `xen-hypervisor-4.19.6-7.fc41` and the audit of community projects. They cover the GUI daemon audio path, the qrexec policy prompt of GUI qubes, a community WireGuard tool, a community Devuan template and the Windows PV storage driver.

A separate folder for `.diff` and `.sh` files keeps the pinned `.patch` manifests unchanged. Check the files with `sha256sum -c SHA256SUMS.txt` in this folder.

## The files

### 01: microphone detach in `pacat-simple-vchan`

[`01-qubes-gui-daemon-pacat-mic-detach.diff`](01-qubes-gui-daemon-pacat-mic-detach.diff), for `QubesOS/qubes-gui-daemon` `main` (`4d8c2519ec`) & `release4.3` (`v4.3.20` `0542143e1b`).

[#11368](https://github.com/QubesOS/qubes-issues/issues/11368), PGP-signed PR [`qubes-gui-daemon#198`](https://github.com/QubesOS/qubes-gui-daemon/pull/198) (`be749abed847`), [`05-HIGH`](../../../advisories/01-in-qubes-threat-model-qsb/05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping.md). Bare-metal Qubes OS 4.3.2 pre/post verification (`881,856 B` / `881,852 B` post-detach `0x5A` PCM -> `0 B` in `80.6 ms` / `78.1 ms`, [Trace 57](../../../traces/57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt)) + Fedora 41/44/45 GCC/Clang `-Wall -Wextra -Werror` + PipeWire `1.2.8` ASan/UBSan/LSan `10/10` suite.

State on 18 December 2026: [#11368](https://github.com/QubesOS/qubes-issues/issues/11368) and [qubes-gui-daemon#198](https://github.com/QubesOS/qubes-gui-daemon/pull/198) are open.

### 02: all `pacat-simple-vchan` fixes

[`02-qubes-gui-daemon-pacat-all-fixes.diff`](02-qubes-gui-daemon-pacat-all-fixes.diff), for `QubesOS/qubes-gui-daemon` `main` (`4d8c2519ec`) & `release4.3` (`v4.3.20` `0542143e1b`).

Adds port-`4714` command-flood cork/QubesDB coalescing (`+1.07 GiB -> +60 kB` RSS on 2M `UNCORK` commands), `pa_operation_unref()` cleanup, and stale-stream drain guards on top of `01`. Bare-metal Qubes OS 4.3.2 verification (`0 B` post-detach `0x5A` PCM in `83.7 ms` / `79.8 ms`, [Trace 57](../../../traces/57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt)) + ASan/UBSan/LSan `10/10` suite.

State on 18 December 2026: the `pa_operation_unref()` cleanup was later sent, with a fix for cork commands without a stream, as [qubes-gui-daemon#200](https://github.com/QubesOS/qubes-gui-daemon/pull/200), which is open.

### 03: scope of GUI qube `ask` prompts (do not apply)

[`03-qubes-core-qrexec-guivm-ask-scope.diff`](03-qubes-core-qrexec-guivm-ask-scope.diff), for `QubesOS/qubes-core-qrexec` `main` (`af105736`).

**Do not apply: the behaviour it changes is intended.** [#11367](https://github.com/QubesOS/qubes-issues/issues/11367) was closed by marmarek as not planned on 11 December 2026, and PGP-signed PR [`qubes-core-qrexec#260`](https://github.com/QubesOS/qubes-core-qrexec/pull/260) (`2f4115a62182`) was closed. Kept as a record. [`20-MEDIUM-OPTIN`](../../../advisories/02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md). Bare-metal Qubes OS 4.3.2 `sys-gui` & `sys-gui-gpu` pre/post verification ([Trace 59](../../../traces/59-baremetal-track04-gui-mfndump-and-sysgui-h02.txt)), `422` `pytest` tests (`pylint 10.00/10`, `black` clean), and zero merge conflicts with open PRs `#250`..`#259`.

### 04: `qubes-core-wg` hardening, v2

[`04-qubes-core-wg-hardening-v2.diff`](04-qubes-core-wg-hardening-v2.diff), for `James333666999/qubes-core-wg` (`bbcbd6f`).

[`docs/community-qubes-core-wg-audit.md`](../../../docs/community-qubes-core-wg-audit.md). Validates `.conf` fields before loading `nft`, flushes `conntrack` on `qvpn use`, hardens `qmode=nat` and config tar ingestion, pins `rootfs64.gz`, and fixes `qvif` XenStore state handling ([Trace 60](../../../traces/60-baremetal-qubes-core-wg-v2-pvh-dns-conntrack-injection.txt), 48/48 upstream tests, GCC/Clang ASan/UBSan).

State on 18 December 2026: [James333666999/qubes-core-wg#2](https://github.com/James333666999/qubes-core-wg/pull/2), which hardens the `.conf` validation, the `conntrack` flush and the tar checks, is merged, and the issue [#1](https://github.com/James333666999/qubes-core-wg/issues/1) is closed as completed.

### 05: Devuan template builder hardening

[`05-devuan-builder-security-hardening.diff`](05-devuan-builder-security-hardening.diff), for `waterfish/allinone` `R4.3-0.0.7` (`builder-devuan`).

[`docs/community-devuan-template-audit.md`](../../../docs/community-devuan-template-audit.md). Locks `root` and `user` passwords, adds `nodev` to `/dev/xvdb /rw` and `nosuid,nodev` to `/rw/home` in `/etc/fstab`, adds the `-updates` suite on the release's own mirror, adds `sudo`/`cron`/`initscripts`, and clears `/etc/machine-id` and random seed. **Replaced 12 Dec with v2** (a `git format-patch`; apply from the `allinone` release root): the first version used `https://deb.devuan.org/merged`, which no mirror serves over HTTPS. v2 built into a template and run on bare-metal Qubes OS 4.3.2 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/waterfish__allinone__mail-series/README.md)).

The template author was mailed the builder patch on 12 December 2026 as patch 1 of 2 ([end-to-end test of the mailed series](../../../proofs/waterfish__allinone__mail-series/README.md)).

### 06: Devuan qports hardening

[`06-devuan-qports-security-hardening.diff`](06-devuan-qports-security-hardening.diff), for `waterfish/allinone` `R4.3-0.0.7` (`devuan-qports`).

[`docs/community-devuan-template-audit.md`](../../../docs/community-devuan-template-audit.md). Fixes OpenRC `qubes-sysinit` ordering, `iifgroup 1 counter drop` in `qubes-ipv4/6.nft`, `qubes-setup-dnat-to-ns` missing comma, `qubes-updates-proxy` `/run/tinyproxy-updates` and port-8082 guard, `vif-route-qubes` `sysctl`, `bind-dirs.sh` ordering, `pipewireset.sh` UID check, and `qopen-in-vm`/`firewall.py` backports (all 7 source packages rebuilt with `dpkg-buildpackage` in `devuan:excalibur`).

### 07: hardening script for an installed Devuan template

[`07-devuan-harden-existing-template.sh`](07-devuan-harden-existing-template.sh), for Installed `devuan6-minimal` TemplateVM.

[`docs/community-devuan-template-audit.md`](../../../docs/community-devuan-template-audit.md). In-place hardening script (`sh -n` clean) applying password locks, HTTPS `-security`/`-updates` APT repos on `mirrors.dotsrc.org` (**corrected 12 Dec**: the earlier `https://deb.devuan.org` made `apt-get update` fail with exit 100; v2 exits 0 on bare-metal Qubes OS 4.3.2, [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/waterfish__allinone__mail-series/README.md)), `/dev/xvdb /rw` `nodev` + `/rw/home` `nosuid,nodev` `fstab` flags, OpenRC dependencies, and init/RPC fixes ([Trace 62](../../../traces/62-baremetal-devuan6-openrc-template-audit-and-hardening.txt); `/dev/xvdb` `nodev` line added after Trace 62).

### 08: `xenvbd` `xencrsh` for the Qubes pin, v2

[`08-xenvbd-xencrsh-qubes-pin-db1af4de-v2.diff`](08-xenvbd-xencrsh-qubes-pin-db1af4de-v2.diff), for `xenbits` `xenvbd` `db1af4de` (Qubes R4.3 submodule pin).

[`docs/baremetal-xen-419-verification-2026-12-11.md`](../../../docs/baremetal-xen-419-verification-2026-12-11.md) item 9 ([`40-MEDIUM-OPTIN`](../../../advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md), [#11361](https://github.com/QubesOS/qubes-issues/issues/11361), closed by marmarek on 11 Dec 2026: "Batch hypercall series is in process of upstreaming, we'll update once it's fully there"; PR [`qubes-vmm-xen-windows-pvdrivers#9`](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/9) closed). Replaces raw ring `id` pointer cast in `xencrsh` with generation-tagged slot table, bounds `rsp_prod <= req_prod_pvt`, clears `InflightSrb` on abort, and hardens VPD Base64 parsing (GCC ASan/UBSan + `x86_64-w64-mingw32-gcc -Wall -Wextra -Werror`).

### 09: `xenvbd` `xencrsh` for upstream master, v2

[`09-xenvbd-xencrsh-upstream-df4cd2c5-v2.diff`](09-xenvbd-xencrsh-upstream-df4cd2c5-v2.diff), for `xenbits` `xenvbd` `df4cd2c5` (upstream `master`).

Upstream `master` twin of `08-xenvbd-xencrsh-qubes-pin-db1af4de-v2.diff` (`git apply --check`, GCC ASan/UBSan 100,010-SRB stress test, and `x86_64-w64-mingw32-gcc -Wall -Wextra -Werror`; not WDK-built or booted in a Windows HVM).

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
