# Reproducers: minimal test harnesses for the audit findings

These small programs, scripts and live-lab helpers reproduce each advisory finding before its fix and check it after. Most run offline without Qubes OS. They don't attempt privilege escalation, arbitrary code execution or persistence.

## Safety

One reproducer is built to crash a kernel. The [live reproducer for the `xen-netback` multicast race](fourth-pass/linux-xen-backends/m401-live/README.md) panics a throwaway NetVM, so never run it in dom0, `sys-net`, `sys-firewall`, `sys-whonix`, on a production system or on any qube you need. Its original [Trace 25](../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt) shows the **pre-fix** crash. [Trace 27](../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt) later verified `2 x 10,000` clean 2-queue rounds (`rc=0`) on a rebuilt `xen-netback.ko` ([`patches/verified/linux-kernel/`](../patches/verified/linux-kernel/README.md)).

Run the live-lab helpers in [`H09-01-H10-01-live-chain/`](H09-01-H10-01-live-chain/) and [`H09-01-qubesdb-dom0-stack-leak/`](H09-01-qubesdb-dom0-stack-leak/) **only** on an isolated test machine, against a throwaway test qube and a throwaway read-only virtual disk. Never run them on a production system or against a qube's root or private volumes.

Read both the [README](H09-01-H10-01-live-chain/README.md) and the [corrections](H09-01-H10-01-live-chain/CORRECTIONS.md) of `H09-01-H10-01-live-chain/` before you quote or run anything from that folder. It shows two real bugs separately on a live Qubes OS 4.3.2 lab. `H09-01` is a dom0 userspace QubesDB header tail leak, with no kernel KASLR or heap leak. `H10-01` is a bounded use-after-free of a `struct xenbus_device` in `xen-blkback`, in the dom0 kernel. The folder records **`RECLAIMS_OF_FREED_ADDRESS count=0` (`RECLAIMS=0`), `POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS count=0`, no controlled write, and no code-execution primitive**. Both bugs are fixed.

---

## Ranked summary (most critical first)

Folders are ordered by third-pass verified severity and Qubes threat-model placement. For each folder, the fold below the table links the advisory under [`../advisories/`](../advisories/), the recorded console trace under [`../traces/`](../traces/) and the historical third-pass patch slots under [`../patches/third-pass/`](../patches/third-pass/). **For every active patch, built with `-Werror` and verified live, use [`../patches/verified/README.md`](../patches/verified/README.md) instead.** Full adversarial review verdicts: [`../verification/adversarial-review/third-pass/`](../verification/adversarial-review/third-pass/).

| Rank | Folder and findings |
|---:|---|
| 1 | [`H10-01-H10-02-xen-blkback-uaf-and-physmap/`](H10-01-H10-02-xen-blkback-uaf-and-physmap/)<br>**`H10-01`** (HIGH, QSB-bar): guest triggers dom0 `xen-blkback` / `events_base.c` `struct xenbus_device` heap UAF via `XenbusStateUnknown` with I/O in flight.<br>**`H10-02`** (MEDIUM, non-QSB): Xen 4.19.6 `guest_physmap_add_page()` missing-reference race corrupts another PV domain's M2P entry. |
| 2 | [`H09-01-H10-01-live-chain/`](H09-01-H10-01-live-chain/)<br>**`H10-01`** (HIGH, QSB-bar) + **`H09-01`** (MEDIUM, non-QSB): live Qubes OS 4.3.2 lab demonstrator only (**no RCE**, `RECLAIMS=0`, `POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS=0`). See [`README.md`](H09-01-H10-01-live-chain/README.md) and [`CORRECTIONS.md`](H09-01-H10-01-live-chain/CORRECTIONS.md). |
| 3 | [`H03-01-to-04-gui-daemon-invariants/`](H03-01-to-04-gui-daemon-invariants/)<br>**`H03-01`** (HIGH, QSB-bar): untrusted qube hides the 2 px colored border on `override_redirect` popups.<br>**`H03-02`** to **`H03-04`** (LOW to MEDIUM, non-QSB): stale `_NET_FRAME_EXTENTS` panel overlap, 4-byte uninitialized `transient_for` in `MSG_MAP`, and `mic.py` trusting AudioVM `untrusted_qdb` on `audiovm` switch; plus UTF-8/metadata parser fuzzer. |
| 4 | [`H05A-01-to-05-core-admin-firewall-and-devices/`](H05A-01-to-05-core-admin-firewall-and-devices/)<br>**`H05A-01`** (HIGH, QSB-bar): DispVM firewall rules live only in RAM, never saved to `firewall.xml`, so named/running disposables reset to `accept` after `qubesd` restart/reboot and omit `firewall.xml` from backups.<br>**`H05A-02`** (MEDIUM, QSB-bar): `expire=` rules never expire in `sys-firewall` after `qubesd` restart while `qvm-firewall` hides them.<br>**`H05A-03`/`04` RETRACTED** as working as intended by upstream [#11323](https://github.com/QubesOS/qubes-issues/issues/11323); `H05A-05` is the separate `tag-created-vm-with` bug discussed under #11317. |
| 5 | [`H05B-01-to-03-paranoid-restore-and-appicons/`](H05B-01-to-03-paranoid-restore-and-appicons/)<br>**`H05B-01`/`H05B-02` assisted lab + 3 narrower source bugs:** tags/IP were staged manually and dom0 removed a start-blocking tag before firewall overwrite; [bounded correction](../verification/maintainer-triage/11317-bounded-restore-observation.md).<br>**`H05B-03`** (MEDIUM, non-QSB): `menu-items` path traversal in `appicons_create()`.<br>**`H05B-04`** (non-QSB): duplicate `.enc` chunk unlinks verified chunk. |
| 6 | [`H12-01-to-04-firewall-nftables/`](H12-01-to-04-firewall-nftables/)<br>**`H12-01`**, **`H12-02`** (MEDIUM, QSB-bar): ASCII string `dstports` range comparison in `is_blocked()`, portless protocols (ICMP/GRE/6in4) & pre-DNAT DNS skipped by `conntrack_get_connections()`.<br>**`H12-04`** (MEDIUM, non-QSB custom VPN ProxyVM scope): missing `iifgroup 1` drop in `qubes-ipv4/6.nft` `forward`.<br>**`H12-03`** (MEDIUM, non-QSB): IPv6 `ip6 nexthdr` extension-header bypass.<br>**`H12-05`** (LOW, non-QSB): Whonix template-switch & feature-set gaps. |
| 7 | [`H09-01-qubesdb-dom0-stack-leak/`](H09-01-qubesdb-dom0-stack-leak/)<br>**`H09-01`** (MEDIUM, non-QSB): `qubes-core-qubesdb` client leaves 45 to 56 bytes of uninitialized dom0 stack & struct padding in 72-byte `struct qdb_hdr`, forwarded verbatim over vchan to untrusted VMs on `WRITE`/`RM`. |
| 8 | [`H02-01-to-04-qrexec-policy/`](H02-01-to-04-qrexec-policy/)<br>**`H02-01` to `H02-04`** (MEDIUM / opt-in RemoteVM or multi-GuiVM HIGH, non-QSB): RemoteVM `AllowResolution` target substitution & missing `policy_source`, multi-GuiVM `AgentAskResolution` delegation & VM-inventory leak, `@dispvm:<template>` source tokens failing open, and `collect_targets_for_ask` / `@dispvm:uuid:` deny bypasses. *(Note: `H02-05` during-restore airgap escape was **REFUTED** live; see section 8.)* |
| 9 | [`H07-H08-u2f-splitgpg2-qvm-template/`](H07-H08-u2f-splitgpg2-qvm-template/)<br>**`H07-CAND-01` to `04`** (LOW to MEDIUM, non-QSB): `qubes-app-u2f` `ClientPIN` `SET_PIN`/`CHANGE_PIN` forwarding & CBOR key 7/8 vs 9/10 mismatch, `_modify_info` `_raw_ok` bypass & `KeyError`, `elif` disable-file bug; `split-gpg2` minor parser/usability bugs & QSB-120/124 regression checks.<br>**`H08-01`** (LOW, non-QSB): `qvm-template` trusts GPG keys of disabled repos on spoofed `reponame`. |

<details><summary>Advisory, trace, patch and execution mode by folder</summary>

1. [`H10-01-H10-02-xen-blkback-uaf-and-physmap/`](H10-01-H10-02-xen-blkback-uaf-and-physmap/)

- Advisory: [`01-in-qubes-threat-model-qsb/`](../advisories/01-in-qubes-threat-model-qsb/01-HIGH-dom0-kernel-xen-blkback-uaf.md) (`H10-01`); [`22-MEDIUM-xen-419-guest-physmap-add-page-m2p-race.md`](../advisories/02-outside-threat-model-worth-fixing/22-MEDIUM-xen-419-guest-physmap-add-page-m2p-race.md) (`H10-02`; verdict: [`v10`](../verification/adversarial-review/third-pass/v10-xen-kernel-tcb-verdict.json))
- Trace: [`17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt`](../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt)
- Patch: [`01-linux-xen-blkback-and-events-uaf.patch`](../patches/third-pass/01-linux-xen-blkback-and-events-uaf.patch); [`09-xen-4.19-physmap-add-page-m2p-race.patch`](../patches/third-pass/09-xen-4.19-physmap-add-page-m2p-race.patch); verified replacements: [`11315`](../patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch), [`h10-02`](../patches/verified/xen-qemu/h10-02-xen-419-physmap-m2p-race.patch)
- Execution mode: Standalone C (ASan/UBSan; pre-fix & `-DFIX_APPLIED`)

2. [`H09-01-H10-01-live-chain/`](H09-01-H10-01-live-chain/)

- Advisory: [`01-in-qubes-threat-model-qsb/`](../advisories/01-in-qubes-threat-model-qsb/01-HIGH-dom0-kernel-xen-blkback-uaf.md) (`H10-01`); [`18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md`](../advisories/02-outside-threat-model-worth-fixing/18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md) (`H09-01`; verdicts: [`v10`](../verification/adversarial-review/third-pass/v10-xen-kernel-tcb-verdict.json), [`v09`](../verification/adversarial-review/third-pass/v09-qubesdb-leak-verdict.json))
- Trace: [`15-live-qubesdb-dom0-stack-aslr-leak.txt`](../traces/15-live-qubesdb-dom0-stack-aslr-leak.txt), [`17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt`](../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt)
- Patch: [`01-linux-xen-blkback-and-events-uaf.patch`](../patches/third-pass/01-linux-xen-blkback-and-events-uaf.patch); [`06-qubes-core-qubesdb-zero-init-qdb-hdr.patch`](../patches/third-pass/06-qubes-core-qubesdb-zero-init-qdb-hdr.patch); verified replacements: [`11315`](../patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch), [`11322`](../patches/verified/userspace-c/README.md)
- Execution mode: Live Qubes dom0 + guest (`kprobe`/`ftrace` + disposable delayed VBD)

3. [`H03-01-to-04-gui-daemon-invariants/`](H03-01-to-04-gui-daemon-invariants/)

- Advisory: [`02-HIGH-gui-daemon-override-redirect-border-bypass.md`](../advisories/01-in-qubes-threat-model-qsb/02-HIGH-gui-daemon-override-redirect-border-bypass.md) (`H03-01`); [`23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md`](../advisories/02-outside-threat-model-worth-fixing/23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md) (`H03-02`–`H03-04`; verdict: [`v03`](../verification/adversarial-review/third-pass/v03-gui-daemon-verdict.json))
- Trace: [`16-gui-daemon-override-redirect-border-bypass-and-invariants.txt`](../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt)
- Patch: [`02-qubes-gui-daemon-override-redirect-border-and-invariants.patch`](../patches/third-pass/02-qubes-gui-daemon-override-redirect-border-and-invariants.patch); verified replacements: [`11316` + `h03`](../patches/verified/userspace-c/README.md) (`11316` only for `<= v4.3.18`; upstream fixed `#11316` itself in `v4.3.20`)
- Execution mode: Xvfb + ASan/UBSan, Standalone C MSan, libFuzzer, Python unit harness

4. [`H05A-01-to-05-core-admin-firewall-and-devices/`](H05A-01-to-05-core-admin-firewall-and-devices/)

- Advisory: [`04-HIGH-named-disposable-loses-inherited-firewall.md`](../advisories/01-in-qubes-threat-model-qsb/04-HIGH-named-disposable-loses-inherited-firewall.md) (`H05A-01`), [`05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md`](../advisories/01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md) (`H05A-02`); [`RETRACTED-19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md`](../advisories/retracted/RETRACTED-19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md) (`H05A-03`–`05`; verdict: [`v05a`](../verification/adversarial-review/third-pass/v05a-admin-fw-api-verdict.json))
- Trace: [`10-live-named-disposable-firewall-after-qubesd-restart.txt`](../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt), [`11-live-expiring-firewall-rule-survives-qubesd-restart.txt`](../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt)
- Patch: [WITHDRAWN combined patch 03](../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch); [review-only 11318 candidate](../verification/maintainer-triage/candidates/11318/README.md); verified replacements: [`11318`/`11319`](../patches/verified/core-python/README.md)
- Execution mode: Python unit & invariant harness

5. [`H05B-01-to-03-paranoid-restore-and-appicons/`](H05B-01-to-03-paranoid-restore-and-appicons/)

- Advisory: [`RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md`](../advisories/retracted/RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md) (`H05B-01`, `H05B-02`); [`21-LOW-dom0-appicons-path-traversal.md`](../advisories/02-outside-threat-model-worth-fixing/21-LOW-dom0-appicons-path-traversal.md) (`H05B-03`), [`25-LOW-qvm-template-u2f-and-defense-in-depth.md`](../advisories/02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md) (`H05B-04`), [`02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md`](../advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md) (verdict: [`v05b`](../verification/adversarial-review/third-pass/v05b-backup-restore-verdict.json))
- Trace: [`14-live-paranoid-restore-tag-escalation-and-dup-ip.txt`](../traces/14-live-paranoid-restore-tag-escalation-and-dup-ip.txt)
- Patch: [WITHDRAWN combined patch 03](../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch); [WITHDRAWN combined patch 04](../patches/third-pass/04-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch); [WITHDRAWN old patch 08](../patches/third-pass/08-qubes-desktop-linux-common-appicons-traversal.patch); [review-only 11324 candidate](../verification/maintainer-triage/candidates/11324/README.md); verified replacements: [`11317a`–`11317d`, `11324`](../patches/verified/core-python/README.md)
- Execution mode: Python unit & invariant harness

6. [`H12-01-to-04-firewall-nftables/`](H12-01-to-04-firewall-nftables/)

- Advisory: [`03-MEDIUM-user-created-vpn-qube-upstream-forwarding.md`](../advisories/03-community-vpn-guides-leaks/03-MEDIUM-user-created-vpn-qube-upstream-forwarding.md) (`H12-04`), [`07-MEDIUM-firewall-runtime-tightening-port-and-icmp.md`](../advisories/01-in-qubes-threat-model-qsb/07-MEDIUM-firewall-runtime-tightening-port-and-icmp.md) (`H12-01`, `H12-02`); [`24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md`](../advisories/02-outside-threat-model-worth-fixing/24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md) (`H12-03`), [`25-LOW-qvm-template-u2f-and-defense-in-depth.md`](../advisories/02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md) & [`15-LOW-whonix-wrong-netvm-safety-rails.md`](../advisories/02-outside-threat-model-worth-fixing/15-LOW-whonix-wrong-netvm-safety-rails.md) (`H12-05`; verdict: [`v12`](../verification/adversarial-review/third-pass/v12-net-fw-whonix-verdict.json))
- Trace: [`12-live-firewall-runtime-tightening-port-string-and-icmp.txt`](../traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt), [`13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt`](../traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt)
- Patch: [WITHDRAWN combined patch 05](../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch); [review-only 11320 candidate](../verification/maintainer-triage/candidates/11320/README.md); [`qubes-core-admin-addon-whonix.patch`](../patches/qubes-core-admin-addon-whonix.patch) (`H12-05`; the same 4 commits, strict-`git am`-verified on `main`/`release4.3`: [`pass2-unified/…-main`](../patches/verified/post-saturation/pass2-unified/qubes-core-admin-addon-whonix-main.patch), [`-r43`](../patches/verified/post-saturation/pass2-unified/qubes-core-admin-addon-whonix-r43.patch)); verified replacements: [`11320`/`11321`/`h12-04`](../patches/verified/core-python/README.md)
- Execution mode: Python unit & invariant harness + Linux `ip netns` nftables harness

7. [`H09-01-qubesdb-dom0-stack-leak/`](H09-01-qubesdb-dom0-stack-leak/)

- Advisory: [`18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md`](../advisories/02-outside-threat-model-worth-fixing/18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md) (see also [`17-INFO-qubesdb-daemon-cleanup.md`](../advisories/02-outside-threat-model-worth-fixing/17-INFO-qubesdb-daemon-cleanup.md); verdict: [`v09`](../verification/adversarial-review/third-pass/v09-qubesdb-leak-verdict.json))
- Trace: [`15-live-qubesdb-dom0-stack-aslr-leak.txt`](../traces/15-live-qubesdb-dom0-stack-aslr-leak.txt)
- Patch: [`06-qubes-core-qubesdb-zero-init-qdb-hdr.patch`](../patches/third-pass/06-qubes-core-qubesdb-zero-init-qdb-hdr.patch); verified replacement: [`11322`](../patches/verified/userspace-c/README.md)
- Execution mode: Standalone C (GCC `-O2` + Clang MSan against real `qubes-core-qubesdb`), `LD_PRELOAD` dom0 tap, Live guest vchan tap

8. [`H02-01-to-04-qrexec-policy/`](H02-01-to-04-qrexec-policy/)

- Advisory: [`20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md`](../advisories/02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md) (see also [`16-LOW-qrexec-policy-and-daemon-robustness.md`](../advisories/02-outside-threat-model-worth-fixing/16-LOW-qrexec-policy-and-daemon-robustness.md); verdict: [`v02`](../verification/adversarial-review/third-pass/v02-qrexec-policy-verdict.json))
- Trace: None (deterministic `pytest` + 936-triple policy fuzzer)
- Patch: [`07-qubes-core-qrexec-policy-fixes.patch`](../patches/third-pass/07-qubes-core-qrexec-policy-fixes.patch); verified replacement: [`h02`](../patches/verified/core-python/README.md)
- Execution mode: Python unit & invariant harness (`pytest` + invariant fuzzer)

9. [`H07-H08-u2f-splitgpg2-qvm-template/`](H07-H08-u2f-splitgpg2-qvm-template/)

- Advisory: [`25-LOW-qvm-template-u2f-and-defense-in-depth.md`](../advisories/02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md) (see also [`13-LOW-u2f-proxy-and-usb-proxy.md`](../advisories/02-outside-threat-model-worth-fixing/13-LOW-u2f-proxy-and-usb-proxy.md), [`14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md`](../advisories/02-outside-threat-model-worth-fixing/14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md); verdicts: [`h07`](../verification/adversarial-review/third-pass/h07-gpg2-u2f-result.json), [`v08`](../verification/adversarial-review/third-pass/v08-qvm-template-verdict.json))
- Trace: None (Python `unittest` + OpenSSL CMS checks)
- Patch: [`10-qubes-app-u2f-ctap-validation.patch`](../patches/third-pass/10-qubes-app-u2f-ctap-validation.patch); [WITHDRAWN combined patch 04](../patches/third-pass/04-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch) (`H08-01`); [`qubes-app-linux-split-gpg2.patch`](../patches/qubes-app-linux-split-gpg2.patch) (`H07-CAND-04`; rebased successor = commit 1/2 of [`s6 …split-gpg2-main.patch`](../patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch), then [`p5 …split-gpg2-main.patch`](../patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-split-gpg2-main.patch)); verified replacements: [`h07`/`h08-01`](../patches/verified/core-python/README.md)
- Execution mode: Python unit & invariant harness (pre-fix + post-fix check for `H08-01`)

</details>

---

## Before you run these reproducers

1. Compile outside the repo. All C commands below write binaries to `/tmp/...`, leaving no executables or object files in `reproducers/`.
2.  Prefix Python runs with `PYTHONDONTWRITEBYTECODE=1` and pass `-p no:cacheprovider` to `pytest` so neither `__pycache__` nor `.pytest_cache` is written into `reproducers/`.
3.  Several Python invariant scripts hard-code the paths of the audit's upstream snapshots on the lab host, in `sys.path.insert(0, ...)` and `tempfile.TemporaryDirectory(dir=...)`. On another host, edit the `UPSTREAM` / `SRC_DIR` / `SCRATCH_DIR` constants at the top of the script to point at your local upstream Qubes OS checkouts and `/tmp`.
4. Install these tools:
   - C harnesses: `clang` (with ASan/UBSan/MSan/libFuzzer support), `gcc`, `xvfb-run` + `libx11-dev` (for `H03-01` and `H03-02`).
   - Python harnesses: Python 3.10+, `pytest`, `lxml`, `Pillow`, `openssl` (for `verify_all.py`), `fido2` (`python-fido2`, for `H07-H08-u2f-splitgpg2-qvm-template/test_invariants.py`), and `nft` + `ip` with `sudo` (only for `H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py`).

---

## 1. `H10-01-H10-02-xen-blkback-uaf-and-physmap/`

Standalone C lifetime/concurrency models reproducing `H10-01` (dom0 `xen-blkback` + `events_base.c` `struct xenbus_device` UAF) and `H10-02` (Xen 4.19.6 `guest_physmap_add_page()` M2P overwrite race). Both files toggle their verified fix with **`-DFIX_APPLIED`** (not `-DTEST_FIXED=1`).

### 1a. `test_h10_01_blkback_xendev_uaf.c` (`H10-01`)

Accepts an optional CLI argument `irq` to test the post-free event-channel IRQ write (`handle_irq_for_port` -> `dev->events`) in addition to the default deferred unbind write (`unbind_from_irqhandler` -> `dev->event_channels`).

```bash
# Pre-fix (default unbind UAF, then optional irq mode):
clang -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined \
  reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_01_blkback_xendev_uaf.c \
  -o /tmp/h10_01_pre
/tmp/h10_01_pre
/tmp/h10_01_pre irq

# Post-fix (-DFIX_APPLIED):
clang -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -DFIX_APPLIED \
  reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_01_blkback_xendev_uaf.c \
  -o /tmp/h10_01_post
/tmp/h10_01_post
/tmp/h10_01_post irq
rm -f /tmp/h10_01_pre /tmp/h10_01_post
```

Expected output:
- Pre-fix (default): AddressSanitizer aborts with `ERROR: AddressSanitizer: heap-use-after-free` (`WRITE of size 4` in `unbind_from_irqhandler` -> `xen_blkif_disconnect` -> `xen_blkif_free` -> `xen_blkif_put`, freed earlier in `frontend_changed` -> `device_unregister` -> `put_device`).
- Pre-fix (`irq`): AddressSanitizer aborts with `ERROR: AddressSanitizer: heap-use-after-free` (`WRITE of size 4` in `handle_irq_for_port`).
- Post-fix (`-DFIX_APPLIED`, both modes): Exits `0` with:
  ```text
  PASS: FIX_APPLIED prevented all UAFs in both online=1 and online=0 paths.
  ```

### 1b. `test_h10_02_xen_physmap_m2p_race.c` (`H10-02`)

Links `-pthread` and synchronizes two threads with barriers to reproduce the missing `get_page()`/`put_page()` window in `guest_physmap_add_page()`.

```bash
# Pre-fix (exits 1 when M2P corruption occurs):
clang -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -pthread \
  reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_02_xen_physmap_m2p_race.c \
  -o /tmp/h10_02_pre
/tmp/h10_02_pre ; echo "exit=$?"

# Post-fix (-DFIX_APPLIED, exits 0):
clang -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -DFIX_APPLIED -pthread \
  reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_02_xen_physmap_m2p_race.c \
  -o /tmp/h10_02_post
/tmp/h10_02_post ; echo "exit=$?"
rm -f /tmp/h10_02_pre /tmp/h10_02_post
```

Expected observable output:
- Pre-fix (exit `1`):
  ```text
  UNPATCHED: guest_physmap_add_page rc=0, dom0 page owner=0, corrupted M2P[17]=0xfffffffffffffffe (expected 5), dom0 linux_pte=0x62 (PRESENT=0, non-zero swap-like flags=0x62)
  ```
- Post-fix (exit `0`):
  ```text
  PASS: FIX_APPLIED rejected freed/reallocated page (rc=-22), preserved dom0 M2P=5 and PTE=0x5063.
  ```

---

## 2. `H09-01-H10-01-live-chain/`

> **Read first:** [`H09-01-H10-01-live-chain/README.md`](H09-01-H10-01-live-chain/README.md) and [`H09-01-H10-01-live-chain/CORRECTIONS.md`](H09-01-H10-01-live-chain/CORRECTIONS.md).
>
> This directory is a live-lab **bug demonstrator**, **not** a guest-to-dom0 RCE exploit. In the decisive run on the Qubes OS 4.3.2 lab (`kernel-6.18.64-1.qubes.fc41.x86_64`, dedicated `h10-lab` AppVM):
> - `H09-01` leaked dom0 **userspace** residual bytes (`postNUL+pad_nonzero=29/48`), **not** kernel KASLR, kernel heap, direct-map, or SLUB data.
> - `H10-01` confirmed `xenbus_dev_release` (`1`) followed by `W2_POINTER_MATCHES count=2` (two `__unbind_from_irq` calls referencing the exact freed `xendev=0xffff888105cb1c00`, dom0 local ports `582` and `583`), with **`RECLAIMS_OF_FREED_ADDRESS count=0` (`RECLAIMS=0`)**, **`POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS count=0`**, **no controlled write**, **no controlled PC**, and **no RCE primitive**.

### Files

- `dom0_live_test.sh`: the dom0 runner. It creates a temporary 256 MiB sparse image behind a 750 ms `dm-delay` read-only target, attaches it read-only to `h10-lab` as `/dev/xvdi` (`VDEV=51840`), installs read-only `kprobe` tracepoints (`xenbus_dev_release`, `__unbind_from_irq`, `lateeoi_ack_dynirq`, `__kmalloc_noprof`), runs `guest_trigger` inside `h10-lab`, analyzes the trace, shuts down `h10-lab`, and removes the temporary loop/dm devices and kprobes on exit.
- `guest_trigger.c`: guest-side trigger compiled with `gcc -O2 -Wall -Wextra -Werror -pthread`; usage: `guest_trigger TARGET_VBD TARGET_VDEV AUX_VDEV [SPRAY_VBD ...]` (`AUX_VDEV` is `none` by default; `SPRAY_VBD` devices are opened `O_RDONLY | O_DIRECT` only). Never point `TARGET_VBD` at a root or private disk.
- `analyze_trace.py`: offline kprobe log analyzer (`python3 analyze_trace.py <trace_file> [bind_trace_file]`) that computes `xendev = dev - 0x50` and counts matching unbinds, dom0 local ports, post-free late-EOI ACKs, and reclaims.
- `layout/`: compile-time kernel header offset helpers (`Makefile`, `layout.c`, `irq_layout.c`) used to verify `offsetof(struct xenbus_device, dev) == 0x50`, `offsetof(struct irq_info, evtchn) == 100`, and `offsetof(struct irq_info, u.interdomain) == 128`.
- Key outputs: `result.json`, `h09-leak-key-lines.txt`, `h10-decisive-key-lines.txt`, `h10-decisive-raw.txt`, `h10-decisive-summary.txt`.

### How to run (isolated Qubes OS 4.3.2 test lab only)

```bash
# 1. Stage dom0_live_test.sh as /root/h09h10-test.sh, guest_trigger.c as /root/h09h10-trigger.c,
#    and analyze_trace.py as /root/h09h10-analyze.py in dom0 of an isolated test system with
#    a dedicated disposable AppVM named h10-lab, then run in dom0:
qvm-start --skip-if-running h10-lab
bash /root/h09h10-test.sh

# 2. Or re-run the offline trace analyzer on a captured trace:
PYTHONDONTWRITEBYTECODE=1 python3 reproducers/H09-01-H10-01-live-chain/analyze_trace.py \
  /tmp/h09h10.trace /tmp/h09h10-bind.trace
```

Expected key output (pre-fix live dom0, from `h10-decisive-key-lines.txt`):
```text
TARGET_RELEASE ts=95031.229386 cpu=004 dev=0xffff888105cb1c50 xendev=0xffff888105cb1c00
DOM0_LOCAL_PORTS_FROM_UNBIND count=2
W2_POINTER_MATCHES count=2
POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS count=0
RECLAIMS_OF_FREED_ADDRESS count=0
POST_FREE_SAME_CPU_1K_ALLOCS count=332
```
With [`01-linux-xen-blkback-and-events-uaf.patch`](../patches/third-pass/01-linux-xen-blkback-and-events-uaf.patch) applied to dom0's kernel, `frontend_changed(XenbusStateUnknown)` ignores `online=1` devices and `events_base.c` / `xen-blkback` hold `struct device` references until IRQ unbind and `xen_blkif_free()` complete, so `W2_POINTER_MATCHES` drops to `0`.

---

## 3. `H03-01-to-04-gui-daemon-invariants/`

Covers `H03-01` (QSB-bar), `H03-02` to `H03-04` (non-QSB), and a standalone libFuzzer parser harness.

### 3a. `test_border_invariant.c` (`H03-01`: `override_redirect` colored border bypass)

Tests pre-fix (`fixed=0`) and post-fix (`fixed=1`) behavior against a real X11 server (`xvfb-run`).

```bash
clang -O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined \
  reproducers/H03-01-to-04-gui-daemon-invariants/test_border_invariant.c \
  -lX11 -o /tmp/test_border
xvfb-run -a /tmp/test_border
rm -f /tmp/test_border
```

Expected observable output (exit `0`):
```text
[PRE-FIX ] red_border_pixels = 0 / 1264
[POST-FIX] red_border_pixels = 1264 / 1264
```

### 3b. `test_frame_extents_invariant.c` (`H03-02`: stale `_NET_FRAME_EXTENTS` panel overlap)

Tests **both** pre-fix and post-fix window geometry against a real X11 server (`xvfb-run`).

```bash
clang -O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined \
  reproducers/H03-01-to-04-gui-daemon-invariants/test_frame_extents_invariant.c \
  -lX11 -o /tmp/test_frame_extents
xvfb-run -a /tmp/test_frame_extents
rm -f /tmp/test_frame_extents
```

Expected observable output (exit `0`):
```text
[PRE-FIX ] actual X11 position = (-2, 0) (workarea starts at (0, 28))
[POST-FIX] actual X11 position = (0, 28) (workarea starts at (0, 28))
```

### 3c. `test_mapnotify_uninit.c` (`H03-03`: uninitialized `transient_for` in `MSG_MAP`)

Pass no arguments for **pre-fix**, or `fixed` as `argv[1]` for **post-fix**. Works both under standard `-O2` (observing residual `0xdeadbeef` on the wire) and under Clang MemorySanitizer (`-fsanitize=memory`).

```bash
# Standard -O2 build (shows residual stack bytes pre-fix vs zeroed post-fix):
clang -O2 -g -Wall -Wextra -Werror \
  reproducers/H03-01-to-04-gui-daemon-invariants/test_mapnotify_uninit.c \
  -o /tmp/test_mapnotify
/tmp/test_mapnotify
/tmp/test_mapnotify fixed

# Clang MemorySanitizer build (proves uninitialized byte read in write() syscall):
clang -O1 -g -Wall -Wextra -Werror -fsanitize=memory -fsanitize-memory-track-origins=2 \
  reproducers/H03-01-to-04-gui-daemon-invariants/test_mapnotify_uninit.c \
  -o /tmp/test_mapnotify_msan
/tmp/test_mapnotify_msan        # trips MSan pre-fix
/tmp/test_mapnotify_msan fixed  # passes cleanly post-fix
rm -f /tmp/test_mapnotify /tmp/test_mapnotify_msan
```

Expected observable output:
- Standard `-O2`:
  ```text
  [PRE-FIX ] wire transient_for = 0xdeadbeef, override_redirect = 0x00000000
  [POST-FIX] wire transient_for = 0x00000000, override_redirect = 0x00000000
  ```
- MSan pre-fix: aborts with `MemorySanitizer: use-of-uninitialized-value` at `mock_real_write_message` (origin: `map_info` in `mapnotify_send_unpatched`).
- MSan `fixed`: exits `0` with `[POST-FIX] wire transient_for = 0x00000000, override_redirect = 0x00000000`.

### 3d. `test_mic_untrusted_qdb.py` (`H03-04`: `MicDeviceExtension` trusts AudioVM `untrusted_qdb`)

Tests unpatched `qubesguidaemon.mic.MicDeviceExtension` and the minimal `FixedMicDeviceExtension` in a single run.

```bash
PYTHONDONTWRITEBYTECODE=1 python3 \
  reproducers/H03-01-to-04-gui-daemon-invariants/test_mic_untrusted_qdb.py
```

Expected observable output (exit `0`):
```text
[PRE-FIX ] forged device-list-attached:mic count = 1
[PRE-FIX ] dom0 QubesDB /audio-input-config/work after switch = b1
[POST-FIX] forged device-list-attached:mic count = 0
[POST-FIX] dom0 QubesDB /audio-input-config/work after unattached switch = b0
[POST-FIX] dom0 QubesDB /audio-input-config/work after authorized attach + switch = b1
```

### 3e. `fuzz_parsers.c` (UTF-8 sanitization & metadata parser fuzz harness)

libFuzzer harness checking `sanitize_string_from_vm()` / `validate_utf8_char()` and metadata line parsing under ASan/UBSan.

```bash
clang -O2 -g -Wall -Wextra -Werror -fsanitize=fuzzer,address,undefined \
  reproducers/H03-01-to-04-gui-daemon-invariants/fuzz_parsers.c \
  -o /tmp/fuzz_parsers
/tmp/fuzz_parsers -runs=2000
rm -f /tmp/fuzz_parsers
```

Expected observable output: completes `2000` runs in `< 1s` with `0` crashes (`Done 2000 runs`, exit `0`).

---

## 4. `H05A-01-to-05-core-admin-firewall-and-devices/`

### `test_invariants.py` (`H05A-01` through `H05A-05`)

Runs 5 deterministic `unittest` tests directly against upstream `qubes-core-admin` (offline `qubes.xml` instance in a temporary directory):
- `test_1_dispvm_firewall_persistence_backup_and_preload` (`H05A-01`): named & unnamed DispVMs have no `firewall.xml`, are omitted from backups, and silently revert to `action=accept` after `qubes.Qubes()` reload.
- `test_2_firewall_expire_timer_dropped_on_load_and_clone` (`H05A-02`): sleeps 3.2 s past a 2-second `expire=` rule after reload; `_expire_rules()` never fires `firewall-changed`, while `admin.vm.firewall.Get` hides the expired rule and displays `action=drop\n`.
- `test_3_device_api_missing_backend_auth_and_vm_leak` (`H05A-04`, **NOT a security regression; #11323 retracted**): `admin.vm.device.usb.Assign` succeeds even when `policy_allows` returns `False`, and leaks hidden VM existence via `KeyError`.
- `test_4_devices_denied_bypass_via_attach_mode_and_auto_attach` (`H05A-03`, **intentional UI guard; #11323 retracted**): `devices_denied = "u03****"` blocks manual `Attach`, but is bypassed by `mode=auto-attach` in `Attach` and by port auto-attach.
- `test_5_tag_created_vm_with_forges_protected_tags` (`H05A-05`): `admin.vm.feature.Set+tag-created-vm-with` is allowed and causes newly created VMs to receive `created-by-dom0`, `guivm-dom0`, and `backup-restore-mgmt`.

```bash
PYTHONDONTWRITEBYTECODE=1 python3 \
  reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py
```

Expected observable output (against unpatched upstream `qubes-core-admin`, ~3.5 s, exit `0`):
```text
test_1_dispvm_firewall_persistence_backup_and_preload ... ok
test_2_firewall_expire_timer_dropped_on_load_and_clone ... ok
test_3_device_api_missing_backend_auth_and_vm_leak ... ok
test_4_devices_denied_bypass_via_attach_mode_and_auto_attach ... ok
test_5_tag_created_vm_with_forges_protected_tags ... ok

Ran 5 tests in 3.5s
OK
```
**Post-fix expectation:** On patched `qubes-core-admin`, all 5 pre-fix bug assertions fail because `firewall.xml` is persisted (`has_firewall() == True` and reloaded DispVMs keep `action=drop`), `_expire_rules()` emits `firewall-changed`, unauthorized backend device calls raise `PermissionDenied`, `devices_denied` rejects `mode=auto-attach` and auto-attach, and `tag-created-vm-with` is denied in `PROHIBITED_FEATURES`.

---

## 5. `H05B-01-to-03-paranoid-restore-and-appicons/`

**H05B-03 scope correction:** The direct icon function test is NOT a complete live backup-restore/feature-set chain. The old patch 08 is withdrawn for valid-name and release compatibility regressions; [separate main/r43/PR#81 source tests](../verification/maintainer-triage/candidates/11324/README.md) are review-only, not a live installed fix.

### `run_invariant_tests.py` (`H05B-01` through `H05B-04` + negative controls)

Runs 5 deterministic `unittest` tests directly against upstream `qubes-core-admin`, `qubes-core-admin-client`, and `qubes-desktop-linux-common`:
- `test_01_tag_created_vm_with_bypasses_protected_tags_and_re_enables_restore_tag` (`H05B-02`): confirms `RestoreInDisposableVM.finalize_tags()` leaves `backup-restore-mgmt` intact while `tag-created-vm-with` mints `backup-restore-in-progress`, `guivm-sys-gui`, `audiovm-sys-audio`, `created-by-dom0`, and `anon-gateway` on child VMs.
- `test_02_preload_dispvm_property_change_schedules_delayed_start_and_ip_clone` (`H05B-01`): confirms `NetVMMixin.ip.clone` is `True` and `on_dvmtemplate_property_changed` schedules `refresh_outdated_preload(delay=30)`.
- `test_03_appmenus_icon_whitelist_path_traversal` (`H05B-03`): confirms `menu-items = "../../sibling-vm/apps.icons/term.desktop"` causes `Appmenus.appicons_create()` to overwrite `sibling-vm`'s PNG icon with a red-tinted copy.
- `test_04_restore_verify_and_decrypt_unlinks_existing_fulloutput` (`H05B-04`): confirms a failing duplicate `.enc` chunk unlinks an already-verified chunk file.
- `test_05_lxml_default_rejects_xxe_and_header_rejects_null_hmac` (negative control): confirms default `lxml.etree.parse` rejects XXE and `BackupHeader` rejects `hmac-algorithm=null`.

```bash
PYTHONDONTWRITEBYTECODE=1 python3 \
  reproducers/H05B-01-to-03-paranoid-restore-and-appicons/run_invariant_tests.py
```

Expected observable output (against unpatched upstream trees, exit `0`):
```text
test_01_tag_created_vm_with_bypasses_protected_tags_and_re_enables_restore_tag ... ok
test_02_preload_dispvm_property_change_schedules_delayed_start_and_ip_clone ... ok
test_03_appmenus_icon_whitelist_path_traversal ... ok
test_04_restore_verify_and_decrypt_unlinks_existing_fulloutput ... ok
test_05_lxml_default_rejects_xxe_and_header_rejects_null_hmac ... ok

Ran 5 tests in 0.02s
OK
```
**Post-fix expectation:** `test_01` to `test_04` fail their pre-fix bug assertions (protected tags and features are blocked, `finalize_tags()` strips `backup-restore-mgmt`, `ip` is not cloned/colliding, `menu-items` traversal is rejected, and verified chunks are not unlinked), while `test_05` continues to pass.

---

## 6. `H12-01-to-04-firewall-nftables/`

Contains two Python unit/invariant scripts and one isolated Linux network-namespace (`ip netns`) nftables verification harness.

### 6a. `test_firewall_bugs.py` (`H12-01`, `H12-02`, `update_dns_info` crash, `H12-03`)

Tests `qubesagent.firewall.NftablesWorker` directly against a stub QubesDB enforcing real QubesDB path (`64` B) and value (`3072` B) limits.

```bash
PYTHONDONTWRITEBYTECODE=1 python3 \
  reproducers/H12-01-to-04-firewall-nftables/test_firewall_bugs.py
```

Expected observable output (unpatched `qubes-core-agent-linux`, exit `0`):
```text
=== TEST A: is_blocked() lexicographical port-range bug ===
  blocklist drop 80-443 + accept | port=80 -> is_blocked=False (EXPECTED True)
  ...
=== TEST B: conntrack_get_connections() ignores ICMP and generic IP protocols ===
  conntrack_get_connections returned: {(tcp, <public-ip>, 443)}
=== TEST C: update_dns_info() crashes handle_addr on >=3072B DNS value or 64B path, skipping conntrack_drop ===
  160 A records -> UNCAUGHT QubesDBError: (0, Error), conntrack_drop called=False
  64-byte path -> UNCAUGHT QubesDBError: (0, Error), conntrack_drop called=False
=== TEST D: prepare_rules() emits ip6 nexthdr instead of meta l4proto ===
  ... ip6 nexthdr tcp tcp dport 443 reject with icmpv6 type admin-prohibited ...
ALL UNIT TESTS CONFIRMED!
```

### 6b. `test_c2_and_c4.py` (`H12-01`, `H12-02`, `H12-05`)

Verifies `FirewallWorker.is_blocked()` ASCII string port comparison (`1-1024`, `80-443`, `1024-65535`), `conntrack_get_connections()` skipping ICMP/GRE/6in4 and pre-DNAT DNS `10.139.1.1:53`, and `QubesWhonixExtension` template-switch / StandaloneVM `whonix-ws=1` handling.

```bash
PYTHONDONTWRITEBYTECODE=1 python3 \
  reproducers/H12-01-to-04-firewall-nftables/test_c2_and_c4.py
```

Expected observable output (unpatched `qubes-core-agent-linux` + `qubes-core-admin-addon-whonix`, exit `0`):
```text
=== TEST C2A: FirewallWorker.is_blocked() dstports string comparison ===
drop 1-1024 + accept, port=22: is_blocked=False (expected True)
...
=== TEST C2B: conntrack_get_connections() skips ICMP/ICMPv6/GRE/6in4 ===
conntrack_get_connections on ICMP+GRE+6in4: set()

=== TEST C2C: conntrack_get_connections() + is_blocked() DNAT DNS mismatch ===
con=(udp, 10.139.1.1, 53), dns_addresses=[<public-ip>, <public-ip>], drop specialtarget=dns -> is_blocked=False (expected True)

=== TEST C4: QubesWhonixExtension template switch & feature-set ===
After template switch to whonix-workstation-18: tags={anon-vm, sdwdate-gui-client}, netvm=sys-firewall, default_dispvm=default-dvm
After StandaloneVM whonix-ws=1: tags=set(), netvm=sys-whonix, default_dispvm=whonix-workstation-18-dvm
ALL PYTHON INVARIANT ASSERTIONS CONFIRMED
```

### 6c. `verify_netfilter_invariants.py` (`H12-03`, `H12-04`, `H12-02`: real kernel `ip netns` + `nft`)

Creates temporary `qsr_*` network namespaces via `sudo ip netns`, loads the actual upstream `qubes-antispoof.nft`, `qubes-ipv4.nft`, and `qubes-ipv6.nft` rulesets, sends test packets, and tears down all namespaces in `finally` blocks. Tests `[UNPATCHED]` and `[PATCHED]` rulesets for `H12-03` (`C1`) and `H12-04` (`C3`), plus live ICMP conntrack persistence for `H12-02` (`C2B`).

```bash
PYTHONDONTWRITEBYTECODE=1 python3 \
  reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py
```

Expected observable output (exit `0`):
```text
=== NETNS VERIFICATION C1: IPv6 nexthdr vs meta l4proto ===
[UNPATCHED (ip6 nexthdr)]
  after plain UDP: packets 0 bytes 0
  after IPV6_DSTOPTS UDP: packets 1 bytes 63
  after IPV6_DSTOPTS TCP:80: packets 1 bytes 88
[PATCHED (meta l4proto)]
  after plain UDP: packets 0 bytes 0
  after IPV6_DSTOPTS UDP: packets 0 bytes 0
  after IPV6_DSTOPTS TCP:80: packets 0 bytes 0

=== NETNS VERIFICATION C3: Upstream eth0 -> VPN/LAN Forward & Masquerade ===
[UNPATCHED]
  upstream->VPN masqueraded: packets 1 bytes 33
  upstream->dnat-dns->VPN masqueraded: packets 1 bytes 36
  legitimate downstream AppVM->VPN ping rc: 0
[PATCHED]
  upstream->VPN masqueraded: packets 0 bytes 0
  upstream->dnat-dns->VPN masqueraded: packets 0 bytes 0
  legitimate downstream AppVM->VPN ping rc: 0

=== NETNS VERIFICATION C2B: Established ICMP flow survives qvm-firewall drop-all reload ===
  before lockdown: ECHO_REPLY_OK
  after drop-all lockdown (new ICMP id): rc=1 (blocked)
  after drop-all lockdown (existing ICMP id=0x4242): ECHO_REPLY_OK
```

---

## 7. `H09-01-qubesdb-dom0-stack-leak/`

Contains an offline end-to-end C harness against real `qubes-core-qubesdb` sources, a dom0 `LD_PRELOAD` observer, and a guest-side raw vchan tap.

### 7a. `qdb_leak_e2e.c` (offline C harness linked against real `qubes-core-qubesdb`)

Links real `client/qdb-client.c`, `daemon/db-cmds.c`, `daemon/db-core.c`, and `daemon/buffer.c` with an in-process vchan stub. Set `QDB` to a checkout of `qubes-core-qubesdb` (unpatched for pre-fix, or patched with [`06-qubes-core-qubesdb-zero-init-qdb-hdr.patch`](../patches/third-pass/06-qubes-core-qubesdb-zero-init-qdb-hdr.patch) for post-fix).

```bash
QDB=/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src/qubes-core-qubesdb
mkdir -p /tmp/vchan_inc
cat > /tmp/vchan_inc/libvchan.h << HDR
#ifndef LIBVCHAN_STUB_H
#define LIBVCHAN_STUB_H
#include <stddef.h>
typedef struct libvchan libvchan_t;
int libvchan_write(libvchan_t *c, const void *d, size_t n);
int libvchan_send(libvchan_t *c, const void *d, size_t n);
int libvchan_buffer_space(libvchan_t *c);
int libvchan_data_ready(libvchan_t *c);
int libvchan_recv(libvchan_t *c, void *d, size_t n);
int libvchan_read(libvchan_t *c, void *d, size_t n);
void libvchan_close(libvchan_t *c);
#endif
HDR

# 1. GCC -O2 marker check (pre-dirtied stack marker 0xA5):
gcc -O2 -g -I"$QDB/include" -I"$QDB/daemon" -I/tmp/vchan_inc \
  reproducers/H09-01-qubesdb-dom0-stack-leak/qdb_leak_e2e.c \
  "$QDB/client/qdb-client.c" "$QDB/daemon/db-cmds.c" \
  "$QDB/daemon/db-core.c" "$QDB/daemon/buffer.c" \
  -pthread -o /tmp/qdb_leak_e2e
/tmp/qdb_leak_e2e

# 2. Clang MemorySanitizer check (detects uninitialized bytes written at qdb-client.c:233):
clang -O1 -g -fsanitize=memory -fsanitize-memory-track-origins=2 \
  -I"$QDB/include" -I"$QDB/daemon" -I/tmp/vchan_inc \
  reproducers/H09-01-qubesdb-dom0-stack-leak/qdb_leak_e2e.c \
  "$QDB/client/qdb-client.c" "$QDB/daemon/db-cmds.c" \
  "$QDB/daemon/db-core.c" "$QDB/daemon/buffer.c" \
  -pthread -o /tmp/qdb_leak_msan
/tmp/qdb_leak_msan
rm -rf /tmp/vchan_inc /tmp/qdb_leak_e2e /tmp/qdb_leak_msan
```

Expected observable output:
- Pre-fix (GCC `-O2`, historical supplemental flags): The corrected harness now **exits `1`** on the nonzero tail, rather than printing it and falsely exiting `0`. [Full before/after record and strict-build failure](../verification/maintainer-triage/qubesdb-source-test-blocked-2026-12-02.txt). The example uses fewer warnings than the required `-Wall -Wextra -Werror` C gate; on Ubuntu GCC 13 that strict build fails on pre-existing `daemon/db-cmds.c` warnings in both source trees. Do not claim the strict build passed.

  ```text
  dom0 daemon sent 154 bytes to the VM vchan
  WRITE  type=1 path="/qubes-ip" bytes-after-NUL+padding=57, carrying client-stack marker 0xA5: 56
  RM     type=4 path="/qubes-ip" bytes-after-NUL+padding=57, carrying client-stack marker 0xA5: 56
  ```
- Pre-fix (Clang MSan): aborts (exit `1`) with `MemorySanitizer: use-of-uninitialized-value` in `send_command_to_daemon` (`client/qdb-client.c:233`), origin `hdr` in `qdb_write` (`client/qdb-client.c:668`).
- Post-fix (with `06-qubes-core-qubesdb-zero-init-qdb-hdr.patch`): The supplemental GCC `-O2` run reports `nonzero=0` for both `WRITE` and `RM`, prints `PASS_ZERO_UNINIT_LEAK`, and exits `0`; separately recorded Clang MSan under historical build flags exits `0`. **No required strict-build pass or live patched-package capture has been recorded.**

### 7b. `tap.c` (dom0 `LD_PRELOAD` wire observer) and `vmtap.py` (guest raw vchan tap)

Run only on an isolated test Qubes OS system against a disposable test qube:

```bash
# Build tap.c as an LD_PRELOAD observer for dom0 QubesDB clients:
gcc -O2 -Wall -Wextra -Werror -shared -fPIC \
  reproducers/H09-01-qubesdb-dom0-stack-leak/tap.c -ldl -o /tmp/libtap.so

# In an isolated test dom0, observe the raw 72-byte header written by qubesdb-write:
LD_PRELOAD=/tmp/libtap.so qubesdb-write -d <test-vm> /qubesdb-leak-poc testval
```

To observe the replicated bytes arriving inside the isolated test qube itself (root inside `<test-vm>`, while temporarily stopping `qubes-db` and restarting it immediately afterwards):

```bash
# Inside isolated <test-vm> (as root):
systemctl stop qubes-db
python3 vmtap.py &
# Then trigger a write from dom0: qubesdb-write -d <test-vm> /qubesdb-leak-poc chain01
# When finished, restore qubes-db:
systemctl start qubes-db
```

Expected observable output:
- Pre-fix: `vmtap.py` prints `[VMTAP] hdr type=1 path=b/qubesdb-leak-poc dlen=7 postNUL+pad_nonzero=29/48 rawtail=...` followed by `[VMTAP] GOT_REPLICATION_FRAME`.
- Post-fix: `postNUL+pad_nonzero=0/48` (all bytes after the NUL terminator and all 3 struct-padding bytes are `00`).

---

## 8. `H02-01-to-04-qrexec-policy/`

Deterministic `pytest` checks and a 936-triple invariant fuzzer against upstream `qubes-core-qrexec`.

> **`test_h02_05` (`H02-05`):** The 7th test in `test_h02_findings.py` checks only that `85-admin-backup-restore.policy` allows `admin.vm.feature.Set+preload-dispvm-max` and `admin.vm.tag.Set+backup-restore-mgmt` while a VM is being restored. The originally claimed **during-restore airgap escape (`H02-05`) was REFUTED** in live Qubes OS 4.3.2 testing because the existing restore quarantine prevents starting VMs during restore (see [`v02-qrexec-policy-verdict.json`](../verification/adversarial-review/third-pass/v02-qrexec-policy-verdict.json)). The live-confirmed post-restore bugs are tracked separately as `H05B-01` and `H05B-02` (section 5).

### 8a. `test_h02_findings.py` (`H02-01` to `H02-04`)

```bash
PYTHONDONTWRITEBYTECODE=1 pytest -p no:cacheprovider -v \
  reproducers/H02-01-to-04-qrexec-policy/test_h02_findings.py
```

Expected observable output (against unpatched `qubes-core-qrexec`, exit `0`):
```text
test_h02_01a_remotevm_ask_user_selection_overridden_by_caller_target PASSED
test_h02_01b_remotevm_policy_target_redirect_bypass PASSED
test_h02_01c_remotevm_to_dom0_missing_policy_source PASSED
test_h02_02_guivm_unilateral_ask_approval_into_dom0_vault_and_vm_leak PASSED
test_h02_03_dispvm_source_tokens_silently_fail_open PASSED
test_h02_04_collect_targets_for_ask_and_dispvm_uuid_deny_bypasses PASSED
test_h02_05_paranoid_backup_restore_policy_allows_preload_dispvm_max_and_mgmt_tag PASSED
============================== 7 passed in 0.04s ===============================
```

### 8b. `fuzz_policy_invariants.py` (systematic deny-rule bypass fuzzer)

Evaluates all `12 × 6 × 13 = 936` `(deny_target, fallback_rule, caller_target)` triples against `qrexec.policy.parser.StringPolicy`.

```bash
PYTHONDONTWRITEBYTECODE=1 python3 \
  reproducers/H02-01-to-04-qrexec-policy/fuzz_policy_invariants.py
```

Expected observable output (unpatched `qubes-core-qrexec`, exit `0`):
```text
Total evaluated triples: 936
Semantic deny-bypass anomalies found: 163
  ('ASK_TARGET', '@adminvm', 'svc * @anyvm * ask', 'vault', 'dom0')
  ('DIRECT_ALLOW', '@dispvm', 'svc * @anyvm * allow', '@dispvm:default-dvm', '@dispvm:default-dvm')
  ...
```
**Post-fix expectation:** After fixing `qubes-core-qrexec`, `test_h02_01a` through `test_h02_04` fail their pre-fix bug assertions (RemoteVM uses `self.target` and sets `policy_source`, GuiVM delegation filters targets/icons, `@dispvm:<template>` source tokens match disposables, and deny rules suppress overlapping targets) and semantic deny-bypass anomalies in `fuzz_policy_invariants.py` drop to `0`.

---

## 9. `H07-H08-u2f-splitgpg2-qvm-template/`

Non-QSB defense-in-depth and regression harnesses for `qubes-app-u2f`, `qubes-app-linux-split-gpg2`, and `qvm-template`.

### 9a. `test_invariants.py` (`H07-CAND-01` to `04` + QSB-120/QSB-124 regression & fuzz checks)

Any Python environment with `python-fido2` (`fido2`) works. The example uses the lab host's virtual environment.

```bash
# On the AWS lab host (or any Python environment with fido2 installed):
PYTHONDONTWRITEBYTECODE=1 /srv/qubes-lab/.venv/bin/python3 \
  reproducers/H07-H08-u2f-splitgpg2-qvm-template/test_invariants.py -v
```

Expected observable output (against unpatched upstream snapshots, exit `0`):
```text
...
Ran 15 tests in 0.08s

OK
```
Covers 7 `TestSplitGpg2Invariants` tests (including 500-iteration `inquire_command_D_CIPHERTEXT` fuzzing, QSB-124 check, `OPTION` filtering, `estream_unescape` hex nibble bug, `allow_keygen` `nocomp` curve bypass, and `setkeydesc` overlong-UID `AssertionError`) and 8 `TestQubesCtapInvariants` tests (CBOR duplicate keys, indefinite-length/trailing bytes, QSB-120 cross-service enforcement, `ClientPIN` `SET_PIN`/`CHANGE_PIN` & CBOR key 7/8 vs 9/10 mismatch, `_modify_info` `_raw_ok` bypass & `KeyError`, and CTAP1/CTAP2 `elif` disable-file bug).

### 9b. `verify_all.py` (`H08-01` pre-fix reproduction + negative fuzz/CMS checks)

Reproduces `H08-01` (`qvm-template` verifying an RPM with a disabled repository's GPG key when the UpdateVM spoofs `reponame`), runs 5,000 fuzz cases on `qubesappmenus.receive`, verifies `qubesadmin.utils.get_drive_assignment`, and checks `openssl cms -verify` behavior.

```bash
PYTHONDONTWRITEBYTECODE=1 python3 \
  reproducers/H07-H08-u2f-splitgpg2-qvm-template/verify_all.py
```

Expected observable output (exit `0`):
```text
Downloading qubes-template-fedora-41-xfce-0:4.3.0-20261101...
[PASS] qvm-template disabled-repo GPG key bypass reproduced deterministically: [...]
[PASS] Fuzzing qubesappmenus.receive (5000 cases): 0 escapes or injections
[PASS] qubesadmin.utils.get_drive_assignment keeps backend_domain pinned to fileVM on colon/dash paths
[PASS] OpenSSL CMS edge cases verified: embedded+detached rejected; trailing PEM bytes accepted by openssl cms -verify
```

### 9c. `verify_qvm_template_fix.py` (`H08-01` post-fix verification)

Checks `get_enabled_repo_keys_fixed()` against `enabled = 0`, `--enablerepo`, `--disablerepo`, `--repoid`, and `${releasever}`.

```bash
PYTHONDONTWRITEBYTECODE=1 python3 \
  reproducers/H07-H08-u2f-splitgpg2-qvm-template/verify_qvm_template_fix.py
```

Expected observable output (exit `0`):
```text
[PASS] Fixed get_enabled_repo_keys_fixed enforces enabled=0, --enablerepo, --disablerepo, --repoid, and ${releasever}
```

## Fourth-Pass Defensive Regression Harnesses (`fourth-pass/`)

All fourth-pass Ring -1 Xen, QEMU stubdomain, Ring-0 Linux (`xen-netback`, `xen-netfront`, `xen-blkfront`, USB/IP `vhci_hcd`, `gntalloc`, `gntdev`, `evtchn`, `events_base`, `privcmd`), and userspace C (`xenstored`, `qubes-guid`, `pacat-simple-vchan`, `libxenvchan`, `vchan-socket-proxy`) ASan/UBSan/TSan regression harnesses are in `fourth-pass/`:

- [`fourth-pass/xen-419-ring-minus-1/`](fourth-pass/xen-419-ring-minus-1/): `verify_xen_fixes.c` (three cases), `test_01..04*.c` (four cases), `model_01..04*.c` (`W22-01`..`04`), `test_real_xen_emul.c` ([Trace 18](../traces/18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt) & live [Trace 23](../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt)).
- [`fourth-pass/qemu-stubdom/`](fourth-pass/qemu-stubdom/): `test_defensive_bounds.c` (`QSTUB-01`..`07`, [Trace 22](../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt)). **QSTUB-05 failed to link in Trace 22**; no real QEMU 9.0.2 before/after is claimed.
- [`fourth-pass/linux-xen-backends/`](fourth-pass/linux-xen-backends/): `test_m4_01..05*.c` user-space models ([Trace 19](../traces/19-asan-linux-61864-xen-netback-pciback-scsiback.txt)); [isolated-lab live crash source for the multicast race](fourth-pass/linux-xen-backends/m401-live/README.md) and the **pre-fix** NetVM kernel panic ([Trace 25](../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt)). **These fourth-pass harnesses have no complete post-fix kernel trace;** the later live post-fix run (`2 x 10,000` two-queue rounds on `xen-netback.ko` rebuilt from the split [`11328a` to `11328c`](../patches/verified/linux-kernel/README.md) patches) is [Trace 27](../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt).
- [`fourth-pass/linux-reverse-frontends-usbip/`](fourth-pass/linux-reverse-frontends-usbip/): `test_usbip_iso_and_xbuff.c`, `test_vhci_tx_rx_dequeue_uaf.c`, `test_xen_netfront_double_fetch_xdp.c`, `test_xen_blkfront_free_ring_uaf.c` (seven cases, [Trace 20](../traces/20-asan-linux-61864-reverse-netfront-blkfront-usbip.txt)). **INVALID pre-fix run:** both `-DFIXED=0` and `-DFIXED=1` select `#ifdef FIXED`; [correction](../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md). Do not treat these models as pre/post tests.
- [`fourth-pass/linux-dom0-xen-core/`](fourth-pass/linux-dom0-xen-core/): `test_w2_4_01..08*.c` (eight cases, [Trace 21](../traces/21-asan-linux-61864-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.txt)).
- [`fourth-pass/userspace-xenstored-guid-pacat/`](fourth-pass/userspace-xenstored-guid-pacat/): `test_xenstored_uaf.c`, `test_pacat_real_main.c`, `test_m2_01..04.c` ([Trace 22](../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt)). `test_m2_01.c` requires generated `.inc` files, **not included snapshots**: use [`verify_m2_01_real_source.py`](fourth-pass/userspace-xenstored-guid-pacat/verify_m2_01_real_source.py) to extract the real upstream parser and apply patch 26, then compile with ASan/UBSan; see [Trace 24](../traces/24-real-source-setuid-gui-cardinal-overflow.txt).

## Post-saturation (December 2026) reproducers

### [`trace42-gui-p401/`](trace42-gui-p401/README.md)

Published live Qubes OS 4.3.2 harness ([`08-MEDIUM`](../advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md), `P4-01`): `t42_guest_icccm.c`, `t42_dom0_measure.py`, and `run_trace_42.sh`, the lab-assisted guest and dom0 test harness (offline throwaway AppVM only; root inside the test qube replaces `qubes-gui-agent`, and dom0 starts the `qubes-guid` binary under test) that recorded [Trace 42](../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) and its [20 screenshots](../traces/42-shots/) on stock 4.3.18 and 4.3.20 (5 of 5 faulty before, 0 of 5 with commit 1/2 of [`p4-gui-x11/`](../patches/verified/post-saturation/p4-gui-x11/README.md) and with the `qvm-features` workaround on 4.3.18).
### [`trace43/`](trace43/README.md)

Published live Qubes OS 4.3.2 harness ([`02-HIGH`](../advisories/01-in-qubes-threat-model-qsb/02-HIGH-gui-daemon-override-redirect-border-bypass.md), [`08-MEDIUM`](../advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md), [`47-MEDIUM`](../advisories/02-outside-threat-model-worth-fixing/47-MEDIUM-gui-daemon-icccm-titlebar-hide-race-and-workarea-crash.md)): `t43_guest_popup_and_p402.c`, `t42_guest_icccm.c`, `t43_dom0_suite.py`, `run_trace_43.sh`, and `record_trace_43_dom0.py`, the lab-assisted harness that recorded [Trace 43](../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt) and its [10 screenshots](../traces/43-shots/) on stock `4.3.18` and unpacked signed `4.3.20`.
### [`trace44/`](trace44/README.md)

Published live Qubes OS 4.3.2 harness ([`18-MEDIUM`](../advisories/02-outside-threat-model-worth-fixing/18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md), `qubes-core-qubesdb` `v4.3.4` `s6` + `Pass-2`): `t44_guest_qdb_vchan.py`, `t44_dom0_qdb_tests.py`, `t44_argv_spy.c`, `t44_s6_wire_probe.c`, `run_trace_44.sh`, and `record_trace_44_dom0.py`, the lab-assisted harness that recorded [Trace 44](../traces/44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.txt).

### [`pc-control-proofs/`](pc-control-proofs/README.md)

Cross-boundary & obscure-mechanism Program Counter (`PC` / `RIP` / `EIP`) proof suite ([Trace 46](../traces/46-pc-register-control-absence-and-boundary-proofs.txt) and [Trace 47](../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt), [ledger](../verification/pc-control-proofs/README.md)): `run_all_pc_proofs.py`, `common/{pc_guard.h,elf_cfg_check.py,py_ast_boundary_check.py,selftest_pc_guard.c}`, and 31 self-contained C/Python verification lanes (including 9 multi-step chain suites) (`lane-01`..`lane-16` covering every open `qubes-issues` report and all 75 advisories + `lane-17-obscure-*` covering obscure mechanisms `M1` to `M12`). Verified `31/31 PASS` both against the full compiled lab binaries/repos (`--require-lab`) and standalone in a mount-isolated clean clone (`PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/run_all_pc_proofs.py`).
### [`trace48-xen-vtd-bind-pt-irq/`](trace48-xen-vtd-bind-pt-irq/README.md)

Booted `xen.git` `staging` Intel VT-d `XEN_DOMCTL_bind_pt_irq` harness ([`37-MEDIUM`](../advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md), [Trace 48](../traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt)): `init.c`, `guest_dm.c`, `guest_hvm.c`, and `guest.lds` reproducing the unprivileged `XSM_DM_PRIV` `bind_pt_irq(127, 3)` Ring -1 `#GP` crash pre-fix and `-EINVAL` survival post-fix ([`staging-03-passthrough-pt-irq-bounds.diff`](../patches/verified/xen-upstream-staging/staging-03-passthrough-pt-irq-bounds.diff)) under QEMU `q35` + Intel VT-d.
### [`trace49-qwt-wine10/`](trace49-qwt-wine10/README.md)

Qubes Windows Tools Win64 (`mingw-w64`) + Wine 10.0 harness ([`40-MEDIUM-OPTIN`](../advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md), [Trace 49](../traces/49-wine10-win64-qwt-openurl-openinvm-pipe-and-gui.txt)): `Containerfile`, `build-qwt.sh`, and Wine 10.0 test scripts building and running real Win64 `open-url.exe`, `vm-file-editor.exe`, `qrexec-client-vm.exe`, `windows-utils.dll`, and `qrexec-agent`/`gui-agent-windows` drivers before and after [`qwt-win64-upstream/`](../patches/verified/qwt-win64-upstream/README.md).
### [`trace50-qemu-master-xen/`](trace50-qemu-master-xen/README.md)

QEMU `master` (`7223ad1c9ba3`) compiled-object ASan/UBSan harness ([`38-MEDIUM`](../advisories/02-outside-threat-model-worth-fixing/38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md), [Trace 50](../traces/50-qemu-master-xen-usb-hvm-mapcache-asan-ubsan.txt)): `test-xen-usb.c`, `test-xen-hvm-dirty.c`, `test-xen-mapcache.c`, `build-harness.sh`, and `run-all.sh` linking directly against real QEMU `master` `.o` objects (`8/8` pre-fix FAIL -> `8/8` post-fix PASS with [`qemu-upstream-master/`](../patches/verified/qemu-upstream-master/README.md)).

Advisories 46, 47 and 50 and the post-saturation patch READMEs ([`p3-qemu-902`](../patches/verified/post-saturation/p3-qemu-902/README.md), [`p4-gui-x11`](../patches/verified/post-saturation/p4-gui-x11/README.md), [`p5-ipc-userspace`](../patches/verified/post-saturation/p5-ipc-userspace/README.md), [`pass2-unified`](../patches/verified/post-saturation/pass2-unified/README.md)) name lab test scripts (for example `p4-gui-x11/tests/s03_map_unmap_or_race.py`, `verify-opus-p4/tests/vop4_race.py`, `verify-carbon-p4/tests/icccm_map_sequence_test.py`, `verify-carbon-p3/run_full_qa_matrix.py`, `verify-opus-p3/tests/ide_regress.py`, `verify-fable-p5/tests/`, `verify-carbon-p5/suite*`, `scripts/tests/qr/p503_policy.py`, `scripts/tests/u2f/u2f_checks.py`, `scripts/tests/qdb/qdb_repro.c`). These scripts are **only on the lab host**. Until they are published here, the advisory results remain lab records that cannot be reproduced from a clone. Published live console output: [Trace 39](../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt), [Trace 42](../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) ([20 screenshots](../traces/42-shots/), harness [`trace42-gui-p401/`](trace42-gui-p401/README.md)), [Trace 43](../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt) ([10 screenshots](../traces/43-shots/), harness [`trace43/`](trace43/README.md)), [Trace 44](../traces/44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.txt) (QubesDB `v4.3.4`, harness [`trace44/`](trace44/README.md)), [Trace 45](../traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt) (Forum `#13749`/`#3354` & [`reference/`](../advisories/03-community-vpn-guides-leaks/reference/README.md) drop-ins), and [Trace 40](../traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt) (nested Xen).

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
