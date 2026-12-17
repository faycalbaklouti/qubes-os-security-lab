# Immediate self-checks and tested workarounds for Qubes OS 4.3.2

> **Confidentiality & scope:** This independent audit used third-party AI services ([disclosure guidance](../SECURITY.md)). Every workaround below is paired with a safe read-only **"Am I affected?"** check and a **post-mitigation verification** command. For tested source fixes, use ONLY **[`patches/verified/`](../patches/verified/README.md)** (never apply historical withdrawn bundles listed in [`patches/WITHDRAWN.md`](../patches/WITHDRAWN.md)).

## Summary (most critical & immediately actionable first)

### A. Live-verified zero-rebuild workarounds you can apply today

| Section | Applies to you if | Live-verified zero-rebuild workaround & permanent source fix |
|---|---|---|
| [4. Named disposables losing inherited firewall (`H05A-01`, `#11318`)](#4-named-disposables-losing-inherited-firewall-h05a-01) | You use named disposables (`qvm-create --class DispVM` / GUI "Disposable") created from a firewalled template | **Yes (tested live in [Trace 10](../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt)):** save firewall rules directly onto the named disposable so `firewall.xml` is written (`0` leaked packets). Permanent fix: [`11318` (`main`/`r43`)](../patches/verified/core-python/README.md) ([Trace 28](../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)). |
| [8. VPN qube: test for leaks and add a fail-closed kill switch](#8-vpn-qube-test-for-leaks-and-add-a-fail-closed-kill-switch) | You route qubes through a user-configured VPN qube | **Yes (tested live in Traces [05](../traces/05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt)–[08](../traces/08-live-vpn-guide-19141-strict-command-line-method.txt)):** two-layer `dom0` + `oifgroup 1` `nftables` kill switch (`0` leaked lines in `sys-net`). Also see [`11320`](../patches/verified/core-python/README.md) for ProxyVM uplink forwarding. |
| [21. User-created `sys-dns` qube (`#13749`) & no-template-edit VPN drop-ins](#21-user-created-sys-dns-qube-13749--no-template-edit-vpn-drop-ins-50-sys-dns-fail-closed--50-vpn-fail-closed) | You followed Qubes Forum guide `#13749` (`sys-dns`), `#3354` (OpenVPN GUI firewall), or want `/rw/config/qubes-firewall.d/` drop-ins without editing a template | **Yes (boot-loaded drop-ins & `sys-dns` runtime UDP migration tested live in [Trace 45](../traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt); VPN runtime eviction & invalid-`VPN_IF` guard tested in 250+-phase R4.3 netns model):** install [`50-sys-dns-fail-closed` / `50-vpn-fail-closed`](03-community-vpn-guides-leaks/reference/README.md) and restart the qube (`0` leaked packets). |
| [24. Detached-qube live microphone capture (`#11368`, PR `qubes-gui-daemon#198`)](#24-bare-metal-microphone-detach-check-11368-opt-in-guivm-ask-scope-11367-qubes-core-wg-devuan-6--30-sys-audio-policy-11-december-2026) | You attach `dom0:mic` to untrusted qubes on `qubes-audio-daemon` `<= 4.3.20` | **Yes (bare-metal Qubes OS 4.3.2 [Trace 57](../traces/57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt)):** after `qvm-device mic detach`, check `qubesdb-read -d dom0 /audio-input/<qube>` (`0`); if `1`, restart `pacat-simple-vchan` (`pkill -f "pacat-simple-vchan.* <qube>$" && qvm-start-daemon <qube>`) and mute hardware mic when idle. Permanent fix: PR [`qubes-gui-daemon#198`](https://github.com/QubesOS/qubes-gui-daemon/pull/198) ([`01-qubes-gui-daemon-pacat-mic-detach.diff`](../patches/verified/baremetal-and-community-20261211/01-qubes-gui-daemon-pacat-mic-detach.diff), [`05-HIGH`](01-in-qubes-threat-model-qsb/05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping.md)). |
| [5. Expiring firewall rules (`expire=`) surviving `qubesd` restart (`H05A-02`, `#11319`)](#5-expiring-firewall-rules-expire-surviving-qubesd-restart-h05a-02) | You use temporary firewall access (`expire=` / GUI "Allow full access for X min") | **Yes (tested live in [Trace 11](../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt)):** run `qvm-firewall --reload <vm>` (or re-save rules) after expiry/`qubesd` restart (`100% packet loss`). Permanent fix: [`11319` (`main`/`r43`)](../patches/verified/core-python/README.md) ([Trace 28](../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)). |
| [7. Runtime firewall tightening leaving active flows open (`H12-01`/`02`, `#11321`)](#7-runtime-firewall-tightening-leaving-active-tcpudp-and-icmpgre-flows-open-h12-01-and-h12-02) | You tighten `qvm-firewall` rules on a **running** qube | **Yes (tested live in [Trace 12](../traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt)):** flush `conntrack -D -s <ip>` / `-d <ip>` inside the NetVM after tightening rules. Permanent fix: [`11321` (`main`/`r43`)](../patches/verified/core-python/README.md) ([Trace 28](../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)). |
| [18.2 A qube hiding its name and three sides of its window frame (`P4-01`)](#182-a-qube-hiding-its-name-and-three-sides-of-its-window-frame-p4-01) | Any GUI qube whose `gui-override-redirect` is not `disabled` (the default), with `qubes-gui-daemon` 4.3.18 or 4.3.20 on the default Xfce desktop | **Yes (tested live, lab-assisted, with the installed 4.3.18 in [Trace 42](../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt), run 5, and with the signed 4.3.20 binary in [Trace 43](../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), part B: 0 of 5 faulty in each):** `qvm-features <qube> gui-override-redirect disabled`, then restart the qube (the test restarted only the qube's GUI daemon with `qvm-start-daemon`; a full restart was not tested); its menus and tooltips become ordinary windows. Permanent fix: commit 1/2 of [`p4-gui-x11/`](../patches/verified/post-saturation/p4-gui-x11/README.md) (live before/after in Trace 42, lab-assisted, on 4.3.18 and 4.3.20 builds; upstream [#11351](https://github.com/QubesOS/qubes-issues/issues/11351) / PR [`qubes-gui-daemon#193`](https://github.com/QubesOS/qubes-gui-daemon/pull/193)). [`08-MEDIUM`](01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md). |
| [10. Preloaded disposables keeping old firewall, and `qubes.StartApp`](#10-preloaded-disposables-keeping-old-firewall-and-qubesstartapp-long-app-ids) | You tighten `default-dvm`'s firewall while disposables are preloaded | **Yes (tested live in [Trace 09](../traces/09-live-preloaded-disposables-keep-old-firewall.txt)):** cycle `preload-dispvm-max` to `0` and back (`0/3` leaked requests). Permanent fix (unit-tested; live-tested on stock 4.3.53 (adapted: one `firewall.py` hunk left out, see Advisory 49) in [Trace 41](../traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt)): commit 1 of [`p6-qubesd-net-whonix/qubes-core-admin-main.patch`](../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch) / [`-r43`](../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-r43.patch) (replaces commit 2/4 of the older [`qubes-core-admin.patch`](../patches/qubes-core-admin.patch); Fable + Gemini reviewed, [Advisory 49](02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md)); `qubes.StartApp`: commit 11/12 of [`pass2-unified/qubes-core-agent-linux-main.patch`](../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch) / [`-r43`](../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch). |
| [25.1 `qubesctl` and a restored `disp-mgmt` qube (`#11412`)](#251-qubesctl-and-a-restored-disp-mgmt-qube) | You restored an untrusted backup with `--paranoid-mode` and use `qubesctl` | **Yes (tested live in a nested lab):** remove any `disp-mgmt-*` qube that exists while `qubesctl` isn't running. Fix: PR [`qubes-mgmt-salt#50`](https://github.com/QubesOS/qubes-mgmt-salt/pull/50). |
| [25.2 LVM devices file on upgraded and Btrfs installs (`#11413`)](#252-lvm-devices-file-on-upgraded-and-btrfs-installs) | You upgraded in place from R4.2 with ephemeral volatile volumes or a file pool, or installed on Btrfs and added an LVM pool later | **Yes (tested live in a nested lab):** remove listed qube volumes with `lvmdevices --deldev`, or add your pool's volume with `lvmdevices --adddev`. Fix for upgrades: PR [`qubes-dist-upgrade#26`](https://github.com/QubesOS/qubes-dist-upgrade/pull/26); none yet for new Btrfs installs. |
| [25.3 Changing the net qube of a running HVM (`#6829`)](#253-changing-the-net-qube-of-a-running-hvm) | You run HVM qubes without a Xen PV network driver, such as Windows without the QWT network driver | **Yes (tested live in a nested lab):** shut the qube down before you change its net qube. Fix: PR [`qubes-core-admin#1029`](https://github.com/QubesOS/qubes-core-admin/pull/1029). |
| [25.4 RemoteVM calls sent to another RemoteVM (`#10914`)](#254-remotevm-calls-sent-to-another-remotevm) | You set up RemoteVMs by hand and one relay qube serves several | **Yes (checked live in a nested lab):** explicit `deny` rules for the RemoteVMs a qube must not reach. Fix: PR [`qubes-core-qrexec#263`](https://github.com/QubesOS/qubes-core-qrexec/pull/263). |
| [16. Early-boot `rd.qubes.hide_pci=`, Whonix `40_bisq`, & Qube Settings firewall edits](#16-frontier-self-checks-multiple-rdqubeshide_pci-flags-whonix-40_bisq-and-qubes-manager-firewall-edits) | Multiple `rd.qubes.hide_pci=` flags on `dom0` kernel cmdline, opt-in Whonix `40_bisq`, or Qube Settings `/0` / `icmp` / `expire=` edits | **Yes:** comma-join `rd.qubes.hide_pci=BDF1,BDF2` ([Trace 37](../traces/37-live-dom0-qubes-pciback-multi-hide-pci-and-vmd.txt)), isolate optional `40_bisq` gateways, and verify `qvm-firewall <vm> list` after GUI edits. Permanent fixes: [`patches/verified/frontiers/`](../patches/verified/frontiers/README.md). |
| [17. Saturation checks: PCI `permissive=False` trap, `@dispvm` `domid` limit, `yubikey` PAM, & QWT](#17-saturation-self-checks-pci-permissivefalse-trap-dispvm-domid-limit-qubes-app-yubikey-pam-and-qwt) | Attaching PCI devices in `dom0`, untrusted `@dispvm` callers, opt-in `qubes-yubikey-dom0`, or opt-in Windows QWT | **Yes:** omit `-o permissive=False` (passing `"False"` evaluates truthy!), restrict `* * untrusted @dispvm ask`, verify that `yk-secret-key.hex` holds exactly 40 hex characters (an empty or malformed key unlocks `dom0` without the YubiKey), and set `OpenURL`/`OpenInVM` -> Windows to `deny` (or `ask`) and keep Windows disposables out of `default_dispvm`. |
| [3. Paranoid backup restore hardening & duplicate-IP check (`#11317`)](#3-paranoid-backup-restore-leftover-tags-and-duplicate-ip-h05b-02-and-h05b-01) | You run `qvm-backup-restore --paranoid-mode` or untrusted Admin API callers (non-QSB defense-in-depth) | **Yes:** drop-in `/etc/qubes/policy.d/30-hardened-backup-restore.policy` (`qubes-policy-lint` clean) + read-only tag/IP audit. Permanent fixes: [`11317a`–`11317d` (`main`/`r43`)](../patches/verified/core-python/README.md) ([Trace 31](../traces/31-live-admin-restore-appicons-11317-11324-pre-and-post-fix.txt)). |
| [11–14. Classic Split-GPG, clipboard habits, `qmemman` recovery, & Firstboot USB keyboard](#11-split-gpg-check-who-your-vault-trusts) | Optional classic Split-GPG (`qubes.Gpg`), inter-qube clipboard, `qmemman` recovery, or unused USB keyboard rule | Read-only checks and safe policy/habit mitigations. Source fixes: Split-GPG — commits 1–2 of [`s6 …split-gpg-main.patch`](../patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg-main.patch) (same `git patch-id` as [`qubes-app-linux-split-gpg.patch`](../patches/qubes-app-linux-split-gpg.patch)); clipboard — upstream `qubes-gui-daemon` `4.3.20` (not re-tested here) or [`qubes-gui-daemon.patch`](../patches/qubes-gui-daemon.patch) for `<= 4.3.18`; `qmemman` — commit 1/2 of [`pass2-unified/qubes-core-admin-main.patch`](../patches/verified/post-saturation/pass2-unified/qubes-core-admin-main.patch) / [`-r43`](../patches/verified/post-saturation/pass2-unified/qubes-core-admin-r43.patch); Firstboot — [`qubes-anaconda-addon.patch`](../patches/qubes-anaconda-addon.patch) (no newer verified version). |
| [9. Firewall rules not applied while `qubes-firewall` is stopped or restarting](#9-firewall-rules-not-applied-while-qubes-firewall-is-stopped-or-restarting) | You stop or restart `qubes-firewall` in a net qube and expect its rules to keep blocking, as the documentation says | **Yes (tested live in [Trace 01](../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt)):** `ExecStopPost` `iifgroup 2 drop` drop-in (`0` packets while stopped). Not a security issue: no attacker can trigger it, and whether the service or the documentation should change is the maintainers' call ([#11352](https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7687829732)). Code change for the documented behaviour: [`qubes-core-agent-linux-firewall-leaks.patch`](../patches/qubes-core-agent-linux-firewall-leaks.patch); its stop/start commit is now strict-`git am`-verified on current upstream as commit 10/12 of [`pass2-unified/qubes-core-agent-linux-main.patch`](../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch) / [`-r43`](../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch) (identical `git patch-id`), and its IPv6-off commit is superseded by commit 1/2 of [`p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch`](../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch) / [`-r43`](../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-r43.patch). |

### B. Bugs requiring a package/kernel/Xen build (no zero-rebuild runtime workaround)

| Section | Applies to you if | Status & verified source patch |
|---|---|---|
| [Xen `ioreq` host-page UAF (`#11325`)](01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md) & [`dom0` `xen-blkback` UAF (`#11315`, Section 1)](#1-dom0-kernel-xen-blkback-uaf-h10-01) | Unpatched `xen-hypervisor` `4.19.6-6` **or** `4.19.6-7` (`sys-usb-dm`/`sys-net-dm`; the QSB-126 update adds only XSA-543, not `11325`) or a `dom0` kernel older than the [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt) update (`7.3.7-2`, `6.18.66-2` or `6.12.120-2` in its series; for example `6.18.64` or `6.18.66-1`) | **No runtime `sysctl`/boot flag workaround.** For `#11315`: install the [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt) `dom0` kernel update and restart `dom0`. For `#11325`: requires a booted hypervisor fix: [`11325-xen-419-ioreq-p2m-uaf.patch`](../patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch) ([Trace 33](../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt); reported to `security@xenproject.org`, [`qubes-vmm-xen#227`](https://github.com/QubesOS/qubes-vmm-xen/pull/227) declined: Qubes will apply the official Xen patch when available; duplicate `#228` closed by us) & **XSA-544** / [`11315-linux-xen-blkback-events-uaf.patch`](../patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch) ([Trace 34](../traces/34-live-kernel-11315-blkback-uaf-post-fix.txt), **merged PR [`qubes-linux-kernel#1426`](https://github.com/QubesOS/qubes-linux-kernel/pull/1426)** in `qubes-linux-kernel` `6.18.66-2`, queued for Linux `stable` 10 Dec 2026). |
| [0A. `xen-netback` NetVM panic (`M4-01`, `#11328`)](#0a-xen-netback-ring-0-double-free-infinite-loop--kernel-panic-m4-01-m4-03-m4-04) | Multi-queue `xen-netback` in a NetVM whose kernel is older than the [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt) update (`7.3.7-2`, `6.18.66-2` or `6.12.120-2`) | **Fixed by the [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt) `dom0` kernel update; restart `dom0`.** XSA-547 (`M4-04`) follows Linux `stable`. Until updated: load-time `max_queues=1 hash_cache_size=0` gates `M4-01`/`M4-04` in source (`provides_xdp_headroom=0` does **not** gate `M4-03`). Full Kbuild + live 10,000-round verified fix: [`11328a`–`11328c`](../patches/verified/linux-kernel/README.md) ([Trace 27](../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt); upstream **XSA-546** / **XSA-547**, PGP-signed PR [`qubes-linux-kernel#1427`](https://github.com/QubesOS/qubes-linux-kernel/pull/1427)). |
| [2. GUI colored border skip on `override_redirect` popups (`#11316`)](#2-gui-colored-border-bypass-on-override_redirect-windows-h03-01) | GUI qubes on `qubes-gui-daemon` `4.3.18`–`4.3.19` (upstream fix in `4.3.20`, in `current-testing`/`security-testing` since 5 Dec 2026) | `gui-override-redirect disabled` breaks normal menus/tooltips; live-verified daemon fix for `<= 4.3.18` (`0/1264 -> 1264/1264` red px in [Trace 29](../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt)): [`11316-qubes-gui-daemon-override-redirect-border-{main,r43}.patch`](../patches/verified/userspace-c/README.md), or upstream `4.3.20` once it reaches your repositories (re-checked here live with the signed 4.3.20 binary in [Trace 43](../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), part A; lab-assisted, not installed). |
| [6. Custom VPN ProxyVM uplink forwarding (`#11320`)](#6-upstream-netvm-packet-injection-into-proxyvm-tunnels-h12-04) | User-created ProxyVM tunnels (`sys-vpn`, not default `sys-firewall`/`sys-net`) | Do **not** deploy `iifgroup != 2` (breaks group-0 containers). Live-verified narrow `iifgroup 1` fix: [`11320-qubes-core-agent-linux-nft-uplink-forward-{main,r43}.patch`](../patches/verified/core-python/README.md) ([Trace 28](../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)). |
| [0B–0F & 15. Retracted QSB chains, local `%qubes` notes, & optional CPU boot flags](#0b-retracted-qemu-stubdomain-stage-qstub-01--03) | Historical retracted claims (`0B`–`0E`), hardened non-default `%qubes` setups (`0F`), or optional CPU flags (`15`) | Do **not** change production Xen/GRUB/VM settings for unproven models; standalone `-Werror` source fixes for underlying defects live in [`patches/verified/`](../patches/verified/README.md). (`XEN-419-M5-02` now has an official fix — XSA-543 / QSB-126, Xen `4.19.6-7`; see §0E.) |

### C. Post-saturation & expansion checks — container, KVM, or namespace-verified (**not** live Qubes `dom0`-verified)

None of these workarounds was tested on a live Qubes OS 4.3.2 `dom0`. The column on the right says exactly what each one rests on.

| Section | Applies to you if | Self-check and workaround (with what it rests on) |
|---|---|---|
| [20. Opt-in Qubes ArchLinux TemplateVM shipped `pacman` master secret key (`#11350`)](#20-opt-in-qubes-archlinux-templatevm-shipped-pacman-master-secret-key-self-check--keyring-rotation) | You installed the Qubes community `archlinux` TemplateVM (`4.3.0-202608190001` or `4.2.0-202309141139`), clones, or StandaloneVMs | **HIGH for Arch template users (verified on unpacked & plain-KVM-booted official R4.3 and R4.2 images across reboots and 335-pkg `pacman -Syu`):** bind-mount `/` to check beneath `ramfs`, shred the shipped `.key` file, mark `private-keys-v1.d` `chattr +i`, mount `ramfs`, and re-init `pacman-key` ([Advisory 53](02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md), [#11350](https://github.com/QubesOS/qubes-issues/issues/11350), PR [`qubes-builder-archlinux#83`](https://github.com/QubesOS/qubes-builder-archlinux/pull/83)). |
| [22. Third-party Wyng encrypted-backup plaintext archive swap self-check](#22-third-party-wyng-encrypted-backups-wyng-backup--wyng-util-qubes-plaintext-archive-swap-self-check) | You use third-party `wyng-backup` (`v0.8.1` or Codeberg `09alpha`) / `wyng-util-qubes` for encrypted backups on untrusted storage | **HIGH for Wyng users (verified with real Wyng CLI on loop-mounted Btrfs in private namespaces):** check `/var/lib/wyng/a_*/archive.ini` (`ci != 00`), verify passphrase prompt (never `Un-encrypted archive`), and apply [`c1-top-community/tasket__wyng-backup*.patch`](../patches/verified/expansion/c1-top-community/README.md) ([Advisory 55](02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md)). |
| [19. Whonix 18 & Kicksecure `status-files` directory sticky bit (`setup-wizard-dist`)](#19-whonix-18--kicksecure-intra-qube-status-files-directory-permissions-setup-wizard-dist) | `sys-whonix`, `anon-whonix`, `whonix-gateway-18`, or `whonix-workstation-18` (`setup-wizard-dist 3:13.4-1`) | Set `chmod 1777 /var/cache/setup-dist/status-files` in Whonix templates and persistent AppVMs (verified in Debian 13 + `privleapd` container; [Advisory 51](02-outside-threat-model-worth-fixing/51-MEDIUM-whonix-kicksecure-setup-wizard-tor-control-panel-tb-starter-tb-updater-and-bindp.md)). |
| [18.1 HVM qubes and the Xen IO-APIC crash](#181-hvm-qubes-and-the-xen-io-apic-crash) | You run HVM qubes (by default `sys-net` and `sys-usb`; also Windows and other HVM qubes) | List your HVM qubes. No run-time workaround for PCI or Windows qubes; other Linux HVM qubes can be switched to PVH (by construction). Fix: [Advisory 45](02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md). |
| [18.3 Optional emulated devices of HVM qubes](#183-optional-emulated-devices-of-hvm-qubes) | HVM qubes with `audio-model`, `stubdom-qrexec`, `video-model=cirrus`, or a CD/ISO attached | Keep optional devices off for untrusted HVM qubes (by construction). Fix: [Advisory 46](02-outside-threat-model-worth-fixing/46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md). |
| [18.4 DNS flows after a VPN or DNS change](#184-dns-flows-after-a-vpn-or-dns-change) | You run a VPN qube, or the DNS servers of a NetVM change | Flush the DNS connection-tracking entries after the change (verified in Linux network namespaces only). Do **not** make `qubes-nmhook` react to `down` or `dns-change`. Fix: [Advisory 49](02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md). |
| [18.5 IPv6-off rules inside qubes](#185-ipv6-off-rules-inside-qubes) | Any qube with IPv6 turned off (the default) | Read-only check; no action recommended. |
| [18.6 Preloaded disposables are on by default on new installs](#186-preloaded-disposables-are-on-by-default-on-new-installs) | Fresh R4.3 installs with about 15 GB of RAM or more | Use the live-verified procedure in [section 10](#10-preloaded-disposables-keeping-old-firewall-and-qubesstartapp-long-app-ids). |
| [18.7 USB detach reporting success after a failure](#187-usb-detach-reporting-success-after-a-failure) | Qubes that use `qvm-usb` | Read-only check; after an attach or detach, confirm the result with `qvm-usb list` in dom0. |
| [18.8 Whonix gateway settings](#188-whonix-gateway-settings) | You use `sys-whonix` | Keep the `security-misc` IPv6 settings; enable only the `onion-grater` example profiles you need, and do not share one gateway between workstations that use `40_cwtch`, `40_haveno` or `40_onionshare`. |


Where a command must run is always stated: **dom0**, or the name of a qube.

---

## 0A. `xen-netback` Ring-0 double-free, infinite loop & kernel panic (`M4-01`, `M4-03`, `M4-04`)

**Official fix:** [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt) (11 December 2026) ships XSA-546, the upstream fix for `M4-01`, in the `dom0` kernel packages `7.3.7-2`, `6.18.66-2` or `6.12.120-2`. Qubes use the `dom0`-provided kernel by default, so install the update in `dom0` and restart `dom0`. Check with `rpm -q kernel kernel-latest` in `dom0`, and `uname -r` inside `sys-net` and `sys-firewall` after the restart. Qubes that run their own distribution kernel need that distribution's update. The interim settings below are only for systems that cannot update yet. `#11328` is closed as completed (12 December 2026).

**Observed effect:** A dedicated guest module triggered a **pre-fix NetVM kernel panic** in `xen-netback` (`M4-01`; [Trace 25](../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt)). Other `M4-01` memory-corruption modes and `M4-03`/`04` outcomes are source/model predictions, not additional live results. An earlier fourth-pass post-fix log was retracted; a complete live 2-queue `2 x 10,000`-round post-fix run on rebuilt `xen-netback.ko` ([`11328a`–`11328c`](../patches/verified/linux-kernel/README.md)) is recorded in [Trace 27](../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt). Details: [00d `xen-netback` advisory](01-in-qubes-threat-model-qsb/06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md), [Trace 19](../traces/19-asan-linux-61864-xen-netback-pciback-scsiback.txt), and [WITHDRAWN patch 16 (unsafe, do not apply)](../patches/fourth-pass/16-linux-xen-netback-mcast-xdp-hash-fixes.patch).

### Am I affected?

Run inside **`sys-firewall`** (and `sys-net`):

```bash
uname -r
cat /sys/module/xen_netback/parameters/max_queues     /sys/module/xen_netback/parameters/provides_xdp_headroom     /sys/module/xen_netback/parameters/hash_cache_size
```

These values indicate the *reported code-path prerequisites*, not proof that your machine is exploitable by all three scenarios. Only the `M4-01` pre-fix panic was observed live in a throwaway NetVM.

### Candidate exposure reduction for `M4-01` and `M4-04` ONLY (`provides_xdp_headroom=0` does NOT block `M4-03`)

> **2026-12-02 SOURCE AUDIT CORRECTION:** Earlier versions of this section included `xen_netback.provides_xdp_headroom=0` as a mitigation for `M4-03`. **That claim is FALSE and retracted:** in `drivers/net/xen-netback/xenbus.c`, `provides_xdp_headroom` is read only at line `1075` to advertise `feature-xdp-headroom` in XenStore, whereas `read_xenbus_frontend_xdp()` (`xenbus.c:398-414`, called unconditionally at lines `441` and `981`) **never checks `provides_xdp_headroom`** and still accepts a guest's `xdp-headroom = 4096`. Because `CONFIG_XEN_NETDEV_BACKEND=m` in Qubes (`xen-netback.ko`), `max_queues=1` and `hash_cache_size=0` apply at module-load time only and gate `M4-01` (`xenbus.c:741`) and `M4-04` (`hash.c:90,101,125,455`) in source, **not `M4-03`**, with no completed live post-mitigation test.

On an isolated test setup, take a snapshot and preserve existing `kernelopts` for rollback before changing them; confirm which qubes use the NetVM. In **dom0**, set the two load-time parameters only on the NetVMs you intend to test:

```bash
for vm in sys-firewall sys-net; do
  cur=$(qvm-prefs "$vm" kernelopts 2>/dev/null || true)
  qvm-prefs "$vm" kernelopts "$cur xen_netback.max_queues=1 xen_netback.hash_cache_size=0"
done
```

*(Note: if `sys-firewall` is a named disposable, apply this to its disposable template `default-dvm` or via `/etc/modprobe.d/xen-netback-hardening.conf` in the NetVM template: `options xen_netback max_queues=1 hash_cache_size=0`.)*

### Verify After Mitigation

Inside **`sys-firewall`** after restarting it:

```bash
cat /sys/module/xen_netback/parameters/max_queues     /sys/module/xen_netback/parameters/hash_cache_size
# Expected:
# 1
# 0
```

Those values verify that the load-time options for `M4-01`/`M4-04` took effect; **`M4-03` still requires a kernel patch**. Also check basic VM Internet/DNS/VPN traffic and obtain a complete isolated pre/post regression before asserting the workaround fixes any case. **[Patch 16 was withdrawn and must not be installed](../patches/fourth-pass/16-linux-xen-netback-mcast-xdp-hash-fixes.patch).**

---

## 0B. Retracted QEMU stubdomain stage (`QSTUB-01` / `03`)

**No security impact was demonstrated in a running QEMU 9.0.2 device model.** The stage-one CRITICAL/QSB label and patches 11/12 are [withdrawn](../patches/WITHDRAWN.md). The separate Xen page-alias effect is recorded in [Trace 23](../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt) but it was lab-assisted and does not prove a guest-to-stubdomain chain. Do **not** rebuild a stubdomain with the withdrawn patches or restart critical `sys-net`/`sys-usb` qubes based on the untested `video-model none` configuration idea. Reading `rpm -q xen-hvm-stubdom-linux` identifies a package; it cannot prove a QEMU memory-corruption vulnerability or fix. [Details](../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md).

---

## 0C. Retracted reverse-boundary frontend claims (`W2-6-01`..`05`)

**Trace 20 is invalid before/after evidence:** `-DFIXED=0` selected `#ifdef FIXED` just as `-DFIXED=1` did. No pre-fix model was executed or real AppVM kernel corruption observed. [Patches 18–21 are withdrawn](../patches/WITHDRAWN.md) for missing proof or identified regressions; **do not install patch 20** as previously instructed. Do not treat `uname -r` or `lsmod` as a vulnerability diagnosis. Ordinary isolation of unknown devices in less-trusted qubes is a general practice, **not** a verified mitigation for these retracted claims. [Details and read-only checks](../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md).

---

## 0D. Ring -1 Xen `vcvtps2ph` `#NM` panic on AMD (`XEN-419-W22-04`) & `vcpu_time` 32 B UAF (`XEN-419-W22-01`)

**What happens.** Xen source and standalone tests suggest an AMD lazy-FPU panic path and a 2-vCPU time-area lifetime race. **Neither was triggered live by a guest on a Qubes host** (patched `xen-4.19.6` `xen.gz` booted cleanly in [Trace 32](../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt), while `W22-04`/`W22-01` remain source + ASan verified in [`patches/verified/xen-qemu/`](../patches/verified/xen-qemu/README.md)), so the stated host-panic or 32-byte write impact is not demonstrated end to end. Full details: [00c](retracted/RETRACTED-00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md) and [00f](retracted/RETRACTED-00f-HIGH-xen-ring-minus-1-guest-host-panics.md).

### Am I affected?

Run in **dom0**:

```bash
xl dmesg | grep -E 'EAGER_FPU|Xen settings'
qvm-ls --fields NAME,VCPUS
```

An absent `EAGER_FPU` setting or a VM with `VCPUS >= 2` checks **proposed prerequisites** only. It does not demonstrate that either Xen issue is exploitable on your hardware.

### Workaround status: do not change Xen boot or VM settings on model evidence

**No verified user workaround exists for these unproven host-panic/time-area candidates.** The earlier copy-paste `spec-ctrl=eager-fpu=1` GRUB edit and `qvm-prefs ... vcpus 1` commands have been **removed**: they were based on source/model prerequisites, not a live panic before and zero after, and may affect normal host/VM behavior. Do not boot application-only Xen patches 02–09 as a security update. [Exact evidence tiers and missing tests](../verification/maintainer-triage/11327-bounded-xen-source-notes.md).

---

## 0E. Other Ring -1 Xen hypervisor bugs (`XEN-419-M5-02`, `W2-1-01`, `W2-1-02`, `W22-02`, `M5-03`, `W2-1-03`)

> **Update, 4 December 2026 — `XEN-419-M5-02` has an official fix.** The Xen Project published XSA-543 for the same `replace_grant_p2m_mapping()` read-only/writable check, and the Qubes Security Team published [QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt) ("All supported Qubes OS releases are affected"). This lab never demonstrated the bug; follow QSB-126.
>
> - **Am I affected?** In **dom0**: `rpm -q xen-hypervisor`. Any version before `4.19.6-7` lacks the XSA-543 fix.
> - **Fix:** update `dom0` with the Qubes Update tool (or `sudo qubes-dom0-update`) once Xen `4.19.6-7` reaches your enabled repositories — it is in `security-testing` now (`sudo qubes-dom0-update --enablerepo=qubes-dom0-security-testing`) and moves to `current` after community testing — then **restart `dom0`**. If you use Anti Evil Maid, reseal your secret afterwards (QSB-126).
> - **Verify:** `rpm -q --last xen-hypervisor` shows `4.19.6-7` (or later), and `uptime -s` (last boot) is later than that install time.
> - `4.19.6-7` adds **only** XSA-543 on top of `4.19.6-6`; it does not fix `11325` or the other items in this section.

> **Xen and kernel advisories that Qubes 4.3 does not ship yet (checked 12 December 2026).** Qubes' XSA tracker says "we do not classify mere denial-of-service (DoS) attacks as affecting the security of Qubes OS", so these items get no Qubes security update. That does not mean the crash is unreachable. Qubes R4.3 `xen-hypervisor` 4.19.6-7 carries XSA-543 only. No Qubes kernel branch carries Linux XSA-545 or XSA-547; the fixes are only in mainline (`a05103f55401`).
>
> | Advisory | What breaks | Reachable on default R4.3? | Workaround |
> |---|---|---|---|
> | XSA-542 (Xen `VCVTPS2PH`) | A qube kernel crashes Xen through the instruction emulator | Yes per the advisory, any HVM or PVH qube; not tested here | None |
> | XSA-548 (Xen soft reset) | An HVM qube kernel crashes the host when the toolstack performs a guest-requested soft reset | HVM qubes (`sys-net`, `sys-usb`, Windows). Qubes' `libxl` patches do not block it (see advisory 26). Source reading only, not tested live | None tested |
> | XSA-549 (Xen MMIO straddle, advisory 45) | An HVM qube kernel crashes the host | HVM qubes only; PVH qubes cannot reach it | Keep qubes that don't need PCI devices in PVH mode |
> | XSA-550 (Xen compat `increase_reservation`) | A guest kernel in 32-bit mode hits `BUG()` and crashes the host | Per the advisory any HVM or PVH qube kernel; not tested here | None |
> | XSA-551 (Xen PV emulation) | A PV guest crashes the host | No PV qubes by default. The Linux device-model stubdomains are PV, so an already compromised stubdomain could. `virt_mode=pv` qubes are exposed | Don't use `virt_mode=pv` |
> | XSA-545 (Linux pciback config reads) | A passthrough frontend reads config space of other devices | Only devices outside PCI segment 0 | In dom0, `ls /sys/bus/pci/devices/ \| cut -d: -f1 \| sort -u`; only `0000` means not affected |
> | XSA-547 (Linux netback hash cache) | A qube crashes its netvm's kernel | Yes, a qube using multi-queue with a control ring | The advisory suggests single-queue interfaces (`xen_netback.max_queues=1` in the netvm's kernel options); untested here |
>
> XSA-544 and XSA-546 are fixed by [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt). Mapping to this repository's patches: [Xen re-check](../verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md).

**What happens.** Source/model review proposes that a 1-vCPU PVH/HVM qube might reach `replace_grant_p2m_mapping()` type-safety code (`XEN-419-M5-02`) or a candidate 32-bit compat `XENMEM_increase_reservation` `BUG_ON` (`XEN-419-W2-1-01`); models suggest `shared_info` refcount and `SHUTDOWN_soft_reset` risks in HVM qubes, and possible PV-stubdomain paths to `decode.c:1125` `BUG()` (`XEN-419-W22-02`), `ioreq_send` NULL deref (`XEN-419-M5-03`/`W22-03`), or (for non-PCI HVMs) PoD superpage `BUG_ON` (`XEN-419-W2-1-03`).

**Workaround status (other items):** No **tested** runtime workaround exists for `W2-1-01`, `W2-1-02`, `W22-02`, `M5-03` and `W2-1-03`. Built source fixes are `11327-03` (`W2-1-01`), `11327-04` (`W2-1-02`), `11327-05` (`W22-02`), `11327-07` (`M5-03`) and `11327-08` (`W2-1-03`) in [`patches/verified/xen-qemu/`](../patches/verified/xen-qemu/README.md) (`-Werror`, sanitizer pre-fail/post-pass, booted cleanly in [Trace 32](../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt); no guest-triggered pre/post test except `11327-07` in [Trace 33](../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt)). Patches [`02`](../patches/fourth-pass/02-xen-419-hvm-grant-replace-p2m-type.patch) and [`04`](../patches/fourth-pass/04-xen-419-compat-memory-increase-reservation-xlat.patch)–[`09`](../patches/fourth-pass/09-xen-419-p2m-pod-ioreq-superpage-and-gnttab-ro.patch) only applied to snapshots. Do not change important VM or host configuration to mitigate an unverified model; see the [#11327 scope correction](../verification/maintainer-triage/11327-bounded-xen-source-notes.md).

---

## 0F. Local `qubes`-group hardening (`/usr/bin/qubes-guid` `M2-01` & `/dev/xen/*` `W2-4-01`..`07`)

**What happens.** Setuid-root `/usr/bin/qubes-guid` (`%attr(4750,root,qubes)`) has a 2× heap overflow in `parse_cmdline_prop()` while `EUID == 0` (`M2-01`), and `/dev/xen/{gntalloc,gntdev,evtchn,privcmd}` (`0660 root:qubes`) have seven source-verified local driver bugs (`W2-4-01`..`07`; `W2-4-08` is compiled out because `# CONFIG_XEN_VIRTIO is not set`). **Default-install boundary check (verified live on Qubes OS 4.3.2):** `/etc/sudoers.d/qubes` already grants `%qubes ALL=(ALL) NOPASSWD: ALL` in both default `dom0` and default Fedora AppVMs (`qubes-core-agent-passwordless-root`), so neither surface crosses a privilege boundary on default installs; they matter in opt-in `sys-gui*`, hardened multi-user `dom0`, or VMs with passwordless root removed. Full details: [27 Setuid `qubes-guid`](02-outside-threat-model-worth-fixing/27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md) and [28 Linux dom0 Xen core](02-outside-threat-model-worth-fixing/28-LOW-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md).

### Immediate Workaround

In `dom0` or opt-in `sys-gui*`, verify that only trusted administrative accounts belong to group `qubes` (`getent group qubes`), never run unprivileged untrusted code under group `qubes`, but do **not** apply [withdrawn Linux patch 22](../patches/fourth-pass/22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch). It was never Kbuild-tested and can deadlock under a memory-pressure/pin condition. [GUI parser patch 26](../patches/fourth-pass/26-qubes-gui-daemon-cardinal-overflow.patch) passed a real-source sanitizer regression only; **no setuid exploit or installed-package build** was shown.

---

## 1. dom0 kernel `xen-blkback` UAF (`H10-01`)

**What happens.** Any untrusted guest qube can write `0` to its own XenStore VBD frontend state node while disk I/O is in flight, causing `dom0`'s `xen-blkback` driver to free `struct xenbus_device` while event-channel bindings and deferred `xen_blkif_free()` still hold raw pointers to it. In live testing on Qubes OS 4.3.2 (`kernel-6.18.64-1.qubes.fc41.x86_64`), `dom0` kprobe/ftrace captured `xenbus_dev_release` followed by two matching `__unbind_from_irq` operations referencing the exact freed `xendev` pointer (`RECLAIMS=0`, `POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS=0`; guest-to-dom0 RCE was **not** demonstrated). Details: [dom0 kernel `xen-blkback` UAF advisory](01-in-qubes-threat-model-qsb/01-HIGH-dom0-kernel-xen-blkback-uaf.md), [Trace 17](../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt), and [third-pass ledger](../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md).

### Am I affected?

Run this read-only check in **dom0**:

```bash
uname -r
lsmod | grep xen_blkback
grep CONFIG_DEBUG_KOBJECT /boot/config-$(uname -r)
```

You are affected if `dom0` runs a kernel older than the [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt) update (below `7.3.7-2`, `6.18.66-2` or `6.12.120-2` in its series, such as `6.18.64-1.qubes.fc41.x86_64`), `xen_blkback` is loaded, and `# CONFIG_DEBUG_KOBJECT is not set`. Check the installed packages with `rpm -q kernel kernel-latest`; a fixed package does not help until `dom0` has restarted into it. (Every standard running qube has guest-writable VBD state nodes in XenStore — you can optionally inspect one with `xenstore-ls -p /local/domain/$(xl domid <vm>)/device/vbd/*/state`, which shows `n<domid>,r0`.)

### Immediate Workaround

**Fix: install the [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt) `dom0` kernel update (`7.3.7-2`, `6.18.66-2` or `6.12.120-2`) with the Qubes Update tool, then restart `dom0`.** It is in `security-testing` first and moves to `current` after community testing. If you use Anti Evil Maid, reseal afterwards, as the bulletin explains. `#11315` is closed as completed (10 December 2026); the kernel update is the fix. There is no runtime `sysctl`, Xen boot parameter, or qrexec policy workaround for this bug: every normal qube requires write access to its own XenStore VBD state node during normal boot and disk negotiation.

- **Verified kernel patch:** [`patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch`](../patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch) fixes the `rebind_evtchn_irq()` reference lifetime, builds cleanly under Kbuild `-Werror`, and was booted and verified live in `dom0` (`W2_POINTER_MATCHES count=0` in [Trace 34](../traces/34-live-kernel-11315-blkback-uaf-post-fix.txt); do **not** use the older third-pass `01` draft).
- **Interim risk reduction until patched:** Minimize untrusted guest VBD exposure where possible — do not attach unnecessary block devices to untrusted qubes, shut down untrusted qubes when not actively needed, and avoid running untrusted code in long-lived qubes with heavy storage attachment.

### Verify After Patching

Once a patched `dom0` kernel is installed and booted:

```bash
rpm -q kernel kernel-latest   # installed kernel packages
uname -r                      # running kernel: 7.3.7-2, 6.18.66-2, 6.12.120-2 or newer in its series
```

For developers/maintainers verifying the patch logic before deploying a kernel build, run the standalone ASan/UBSan harness [`test_h10_01_blkback_xendev_uaf.c`](../reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_01_blkback_xendev_uaf.c) with `-DFIX_APPLIED` (documented in [`reproducers/README.md`](../reproducers/README.md) and [Trace 17](../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt)).

---

## 2. GUI colored border bypass on `override_redirect` windows (`H03-01`)

**What was tested.** A source-matched Xvfb model of a `1x1` shared-memory `override_redirect` popup showed no colored border (0/1264 pixels), then 1264/1264 after a model fix ([Trace 16](../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt)). Subsequently verified live on `dom0` `:0` with real `qubes-guid` (`0/1264` -> `1264/1264` red border pixels in [Trace 29](../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt); actual `dom0` dialog social-engineering impersonation was not staged). Full explanation: [GUI border bypass advisory](01-in-qubes-threat-model-qsb/02-HIGH-gui-daemon-override-redirect-border-bypass.md).

### Am I affected?

Run this read-only check in **dom0**:

```bash
rpm -q qubes-gui-dom0 qubes-gui-daemon
qvm-features dom0 gui-default-override-redirect 2>/dev/null || echo "default (allow)"
for vm in $(qvm-ls --raw-list); do
  v=$(qvm-features "$vm" gui-override-redirect 2>/dev/null || true)
  [ -n "$v" ] && echo "$vm: gui-override-redirect=$v"
done
```

A matching package and override-redirect setting only identify a **possible source-level scope**; they do not prove that a guest can hide a border on your running GUI or that a proposed patch is installed.

### Immediate Workaround

- Note that turning off fullscreen (`qvm-features <untrusted-vm> gui-allow-fullscreen ''`) does **not** stop `override_redirect` windows.
- As an interim hardening measure for specific high-risk untrusted qubes — **at the cost of breaking popup menus, tooltips, and dropdowns inside those qubes** — you can disable `override_redirect` in **dom0** (`qvm-start-daemon` writes `override_redirect = "disabled";` into `/var/run/qubes/guid-conf.<xid>` and starts `qubes-guid` with `-C /var/run/qubes/guid-conf.<xid>`, so `/etc/qubes/guid.conf` is not read for qubes started the normal way; `qubes-guid` has no short option for this setting, only `--override-redirect=disabled`):

```bash
# In dom0, disable override_redirect for a specific untrusted qube (restart the qube afterwards):
qvm-features untrusted gui-override-redirect disabled

# To revert later after patching qubes-gui-daemon:
qvm-features -D untrusted gui-override-redirect
```

Because disabling `override_redirect` breaks normal tooltips and application menus, use the split, FC41/FC44 `-Wall -Wextra -Werror` built and live-verified [`11316-qubes-gui-daemon-override-redirect-border-main.patch`](../patches/verified/userspace-c/11316-qubes-gui-daemon-override-redirect-border-main.patch) ([`r43`](../patches/verified/userspace-c/11316-qubes-gui-daemon-override-redirect-border-r43.patch), [Trace 29](../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt)) rather than the older multi-issue third-pass `02` draft.

**Upstream status (5 December 2026):** the Qubes Security Team published [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt) for this bug (fixed in `qubes-gui-daemon` 4.3.20). Upstream merged its own fix (`border-bypass`) into `main` `4d8c2519ec` and released it as `qubes-gui-daemon` `4.3.20` (`release4.3` `0542143e1b`); the RPM is in `current-testing`/`security-testing`, while `current` still has `4.3.18`. The `11316` patch above is for `<= 4.3.18` trees and does not apply to `4.3.20`. Upstream's fix was re-checked in `Xvfb` (`1264/1264` border pixels, [Round-3 cross-signoff](../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md)) and live on the lab `dom0` in [Trace 43](../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), part A: `0/1264` with the installed 4.3.18, `1264/1264` with the `qubes-guid` from the signed 4.3.20 package (lab-assisted; the popup with a `1x1` image only; 4.3.20 run from a temporary directory, not installed). Once `rpm -q qubes-gui-daemon` shows `4.3.20` or later and the qube has been restarted you can revert the per-qube setting with `qvm-features -D <qube> gui-override-redirect` — but keep it for untrusted qubes if you also want protection from [section 18.2](#182-a-qube-hiding-its-name-and-three-sides-of-its-window-frame-p4-01) ([`08-MEDIUM`](01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md)), which `4.3.20` does not fix.

### Verify After Mitigation

In **dom0**:

```bash
qvm-features untrusted gui-override-redirect   # should print: disabled
grep override_redirect "/var/run/qubes/guid-conf.$(qvm-prefs untrusted xid)"
# expected after the qube's GUI daemon has been started again: override_redirect = "disabled";
```

*(Note: [`test_border_invariant.c`](../reproducers/H03-01-to-04-gui-daemon-invariants/test_border_invariant.c) in [Trace 16](../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt) toggles an internal mock flag on a standalone `200x120` Xvfb test window; it does not compile or test a patched `qubes-gui-daemon` binary.)*

---

## 3. Paranoid backup restore leftover tags and duplicate IP (`H05B-02` and `H05B-01`)

> **See also [25.1](#251-qubesctl-and-a-restored-disp-mgmt-qube) (14 December 2026):** a qube named `disp-mgmt-<target>` in a backup restored this way gets root in `<target>` on the next `qubesctl` run.

**Bounded status (2 December 2026):** `RestoreInDisposableVM` (`qubesadmin/backup/dispvm.py:170-176, 321, 368-380`) adds `backup-restore-mgmt` and `tag-created-vm-with` **only to `disp-backup-restore`**, **never** to benign restored VMs, and [Trace 14](../traces/14-live-paranoid-restore-tag-escalation-and-dup-ip.txt) manually staged those privileges on `untrusted` and manually removed `backup-restore-in-progress` in `dom0` ([bounded note](../verification/maintainer-triage/11317-bounded-restore-observation.md)). However, **three narrower upstream defense-in-depth bugs are verified in source**: (1) `85-admin-backup-restore.policy:18,21` + `finalize_tags()` (`dispvm.py:251-268`) do not block or strip `backup-restore-mgmt` / `tag-created-vm-with` if a compromised restore DispVM or crafted archive sets them onto a restored VM; (2) `AdminExtension.on_tag_add()` (`qubes/ext/admin.py:212-220`) stamps `tag-created-vm-with` tokens without checking `PROTECTED_TAG_PREFIXES`; and (3) `NetVMMixin.ip` (`qubes/vm/mix/net.py:133-145, 503-523`) allows duplicate IPs that overwrite `/qubes-firewall/<victim_ip>/` in `sys-firewall` when started. Details: [retracted QSB notice](retracted/RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md) and [non-QSB `net.fake-ip` note](02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md).

### Am I affected?

Run this read-only audit in **dom0**:

```bash
rpm -q qubes-core-dom0 qubes-core-admin-client

# 1. Check whether any qube carries leftover restore tags:
qvm-ls --tags backup-restore-mgmt backup-restore-storage backup-restore-in-progress

# 2. Check every qube for leftover restore tags OR the tag-created-vm-with feature:
for vm in $(qvm-ls --raw-list); do
  tags=$(qvm-tags "$vm" list 2>/dev/null | grep -E 'backup-restore-(mgmt|storage|in-progress)' || true)
  feat=$(qvm-features "$vm" tag-created-vm-with 2>/dev/null || true)
  [ -n "$tags$feat" ] && echo "CHECK $vm: tags=[$tags] tag-created-vm-with=[$feat]"
done

# 3. Check for duplicate IP addresses across all qubes:
for vm in $(qvm-ls --raw-list); do
  ip=$(qvm-prefs "$vm" ip 2>/dev/null || true)
  [ -n "$ip" ] && [ "$ip" != "None" ] && echo "$ip $vm"
done | sort | awk '{ c[$1]++; v[$1]=v[$1]" "$2 } END { for (ip in c) if (c[ip]>1) print "DUP IP", ip, ":", v[ip] }'

# 4. Optional (non-QSB hardening): check if dom0 skips IPv4 validation on net.fake-ip:
grep -n 'feature-pre-set:net.fake-ip' /usr/lib/python3.*/site-packages/qubes/vm/mix/net.py
```

On unpatched Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53`, `qubes-core-admin-client-4.3.36`), `85-admin-backup-restore.policy` allows wildcard `feature.Set *`, `property.Set *`, and `tag.Set *` from `@tag:backup-restore-mgmt`. Any qube printed by checks 1–3 should be inspected and cleaned up immediately. If check 4 matches `@qubes.events.handler("feature-pre-set:net.fake-ip")` (missing the `domain-` prefix), `dom0` skips IPv4 validation on `net.fake-ip`. Source fixes: [`11317c`](../patches/verified/core-python/README.md) (validates `net.fake-ip`) and commit 2/2 of [`pass2-unified/qubes-core-admin-main.patch`](../patches/verified/post-saturation/pass2-unified/qubes-core-admin-main.patch) (the other `net.fake-*` and `ipv6` handlers).

### Immediate Workaround (No RPM Rebuild Required)

1. **Clean up any flagged existing qubes in `dom0`** (replace `<vm>` with each qube flagged above):

```bash
qvm-tags <vm> del backup-restore-mgmt backup-restore-storage
qvm-features -D <vm> tag-created-vm-with
qvm-features -D <vm> set-created-guivm
# If a qube has a colliding duplicate IP, reset it to automatic assignment:
qvm-prefs -D <vm> ip
```

2. **Install `/etc/qubes/policy.d/30-hardened-backup-restore.policy` in `dom0`** (prefix `30-` is evaluated before `85-admin-backup-restore.policy`, matching and extending the advisory's `84-harden-backup-restore.policy` deny list to also cover `internal`, `whonix-*`, `net.fake-*`, `virt_mode`, `kernel`, and `provides_network`):

```text
admin.vm.feature.Set  +preload-dispvm-max         @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +preload-dispvm-delay       @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +tag-created-vm-with        @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +set-created-guivm          @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +internal                   @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +whonix-gw                  @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +whonix-ws                  @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +net.fake-ip                @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +net.fake-gateway           @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +net.fake-netmask           @tag:backup-restore-mgmt @anyvm deny
admin.vm.property.Set +autostart                  @tag:backup-restore-mgmt @anyvm deny
admin.vm.property.Set +installed_by_rpm           @tag:backup-restore-mgmt @anyvm deny
admin.vm.property.Set +ip                         @tag:backup-restore-mgmt @anyvm deny
admin.vm.property.Set +ip6                        @tag:backup-restore-mgmt @anyvm deny
admin.vm.property.Set +virt_mode                  @tag:backup-restore-mgmt @anyvm deny
admin.vm.property.Set +kernel                     @tag:backup-restore-mgmt @anyvm deny
admin.vm.property.Set +provides_network           @tag:backup-restore-mgmt @anyvm deny
admin.vm.tag.Set      +backup-restore-mgmt        @tag:backup-restore-mgmt @anyvm deny
admin.vm.tag.Set      +backup-restore-storage     @tag:backup-restore-mgmt @anyvm deny
admin.vm.tag.Set      +backup-restore-in-progress @tag:backup-restore-mgmt @anyvm deny
admin.vm.tag.Set      +anon-gateway               @tag:backup-restore-mgmt @anyvm deny
admin.vm.tag.Set      +whonix-updatevm            @tag:backup-restore-mgmt @anyvm deny
```

After any restore (normal or paranoid), inspect every restored qube's `tags`, `features`, `autostart`, `template_for_dispvms`, and `ip` before starting it or suspending/rebooting `dom0`. **Verified source patches:** Split [`11317a`, `11317b`, `11317c`, and `11317d` (`main` & `r43`)](../patches/verified/core-python/README.md) replace withdrawn patches `03`/`04` and were verified against real encrypted format-v4 `scrypt` archives, Whonix template/workstation tag preservation, and live `dom0` `qvm-backup-restore --paranoid-mode` ([Trace 31](../traces/31-live-admin-restore-appicons-11317-11324-pre-and-post-fix.txt)).

### Verify After Mitigation

Run in **dom0**:

```bash
qubes-policy-lint /etc/qubes/policy.d/30-hardened-backup-restore.policy

# Confirm zero leftover restore tags, zero tag-created-vm-with features, and zero duplicate IPs:
for vm in $(qvm-ls --raw-list); do
  tags=$(qvm-tags "$vm" list 2>/dev/null | grep -E 'backup-restore-(mgmt|storage|in-progress)' || true)
  feat=$(qvm-features "$vm" tag-created-vm-with 2>/dev/null || true)
  [ -n "$tags$feat" ] && echo "STILL PRESENT $vm: tags=[$tags] tag-created-vm-with=[$feat]"
done
qvm-ls --raw-data --fields NAME,IP | awk -F'|' '$2 != "-" && $2 != "" { c[$2]++; v[$2]=v[$2]" "$1 } END { for (ip in c) if (c[ip]>1) print "DUP IP", ip, ":", v[ip] }'
```

`qubes-policy-lint` must exit `0` with no errors, and the tag/feature and duplicate-IP checks must print nothing.

---

## 4. Named disposables losing inherited firewall (`H05A-01`)

**What happens.** When you create a named disposable qube (`qvm-create --class DispVM` or GUI **Create New Qube -> Disposable**) from a firewalled disposable template, `qubesd` clones the template's firewall rules only in RAM and never writes `/var/lib/qubes/appvms/<name>/firewall.xml` to disk. After the next reboot, routine `qubes-core-dom0` update (`systemctl restart qubesd`), or backup restore, the named disposable silently resets to `0 accept` and gains unrestricted outbound network access ([Trace 10](../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt)). Opening Qube Settings -> Firewall and clicking **OK** without editing a rule does **not** write `firewall.xml`. Full explanation: [named disposable firewall advisory](01-in-qubes-threat-model-qsb/04-HIGH-named-disposable-loses-inherited-firewall.md).

### Am I affected?

Run this read-only check in **dom0** to list all `DispVM` qubes and compare any missing `firewall.xml` against their template:

```bash
rpm -q qubes-core-dom0
qvm-ls --class DispVM
for vm in $(qvm-ls --raw-list --class DispVM); do
  if [ ! -f "/var/lib/qubes/appvms/$vm/firewall.xml" ]; then
    tpl=$(qvm-prefs "$vm" template 2>/dev/null)
    echo "MISSING firewall.xml: $vm (template=$tpl, auto_cleanup=$(qvm-prefs "$vm" auto_cleanup 2>/dev/null))"
    echo "  template ($tpl) rules:"; qvm-firewall "$tpl" list
    echo "  dispvm ($vm) rules:"; qvm-firewall "$vm" list
  fi
done
```

Any named disposable (`auto_cleanup=False`) listed above whose template has restrictive firewall rules will silently reset to `0 accept` on the next `qubesd` restart or reboot.

### Immediate Workaround

In **dom0**, explicitly save the firewall rules directly onto each named disposable so `qubesd` writes `/var/lib/qubes/appvms/<name>/firewall.xml` to disk:

```bash
# Example A: lock down a named disposable to 'drop' (verified across qubesd restart in Trace 10):
qvm-firewall <named-dispvm> reset
qvm-firewall <named-dispvm> add drop
qvm-firewall <named-dispvm> del --rule-no 0

# Example B: if <named-dispvm> already has your desired rules in RAM (before any reboot),
# adding and immediately deleting a dummy rule forces qubesd to write firewall.xml:
qvm-firewall <named-dispvm> add drop
qvm-firewall <named-dispvm> list          # note the index of the dummy rule at the bottom
qvm-firewall <named-dispvm> del --rule-no <dummy-rule-no>

# For a completely offline named disposable, removing its NetVM is stronger still:
qvm-prefs <named-dispvm> netvm ''
```

### Verify After Mitigation

In **dom0**:

```bash
ls -l /var/lib/qubes/appvms/<named-dispvm>/firewall.xml
qvm-firewall <named-dispvm> list
```

`firewall.xml` must now exist on disk and match your intended rules. In [Trace 10](../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt), saving directly on `k2-named` created `firewall.xml`, preserved `0 drop` across `systemctl restart qubesd`, and kept outbound traffic blocked (`HTTP=000`, `0` packets in `sys-net`). **Verified permanent source fix:** See [`patches/verified/core-python/`](../patches/verified/core-python/README.md) (`11318` for named disposables and `11319` for `expire=` rules, both live-verified in [Trace 28](../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt); never apply withdrawn third-pass patch `03`).

---

## 5. Expiring firewall rules (`expire=`) surviving `qubesd` restart (`H05A-02`)

**What happens.** When you grant temporary network access with `expire=` (or Qube Settings -> **Allow full access for X min**), `sys-firewall` receives plain `action=accept` with no expiration timestamp and relies solely on an in-memory timer inside `dom0`'s `qubesd`. If `qubesd` restarts (for example during a `qubes-core-dom0` update) or the host reboots before the deadline, the timer is dropped: `sys-firewall` enforces `0000 = action=accept` indefinitely while `qvm-firewall <vm> list` and Qube Settings hide the expired rule and show only `0 drop` ([Trace 11](../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt)). Full explanation: [expiring firewall rule advisory](01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md).

### Am I affected?

Run this read-only check in **dom0**:

```bash
rpm -q qubes-core-dom0

# 1. Check whether any qube has an expire= rule stored on disk:
grep -rn 'name="expire"' /var/lib/qubes/*/*/firewall.xml 2>/dev/null || echo "No expire rules stored on disk"

# 2. Compare dom0's displayed rules with what sys-firewall actually enforces in QubesDB:
VM=personal
IP=$(qvm-prefs "$VM" ip)
NETVM=$(qvm-prefs "$VM" netvm)
echo "=== dom0 qvm-firewall $VM list ==="
qvm-firewall "$VM" list
echo "=== $NETVM QubesDB /qubes-firewall/$IP/ ==="
qvm-run -p -u root "$NETVM" "qubesdb-multiread /qubes-firewall/$IP/"
```

If `qvm-firewall <vm> list` shows `0 drop` (or your allowlist) while `sys-firewall`'s QubesDB still shows `0000 = action=accept`, a stale expired rule is still active.

### Immediate Workaround

- Avoid relying on `expire=` / GUI **"Allow full access for X min"** across reboots, `qubesd` restarts (including `qubes-core-dom0` updates), or on disposable templates with active disposables.
- Whenever a temporary access window should have expired (or after any `qubesd` restart/reboot), force `qubesd` to resync `sys-firewall` in **dom0**:

```bash
# Option A (verified live in Trace 11 — prunes expired rules from firewall.xml AND updates sys-firewall):
qvm-firewall <vm> add drop
qvm-firewall <vm> list                    # note the index of the newly appended drop rule
qvm-firewall <vm> del --rule-no <index-of-added-drop-rule>

# Option B (immediate QubesDB resync without editing rules; note the --reload flag):
qvm-firewall --reload <vm>
```

If the qube is running and may have open connections from the temporary window, also flush its `conntrack` table in its NetVM (see [section 7](#7-runtime-firewall-tightening-leaving-active-tcpudp-and-icmpgre-flows-open-h12-01-and-h12-02)).

### Verify After Mitigation

In **dom0**:

```bash
VM=<vm>
IP=$(qvm-prefs "$VM" ip)
NETVM=$(qvm-prefs "$VM" netvm)
qvm-run -p -u root "$NETVM" "qubesdb-multiread /qubes-firewall/$IP/"
```

Confirm the stale `action=accept` line is gone and QubesDB matches `qvm-firewall <vm> list`. In [Trace 11](../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt), re-saving updated QubesDB from `0000 = action=accept` to `0000 = action=drop`, and `ping` went from `2 received, 0% packet loss` to `0 received, 100% packet loss` (`Packet filtered`). **Verified permanent source fix:** See [`patches/verified/core-python/`](../patches/verified/core-python/README.md) (`11318` for named disposables and `11319` for `expire=` rules, both live-verified in [Trace 28](../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt); never apply withdrawn third-pass patch `03`).

---

## 6. Upstream NetVM packet injection into ProxyVM tunnels (`H12-04`)

**Outside default QSB scope:** [Bounded user-created VPN report](03-community-vpn-guides-leaks/03-MEDIUM-user-created-vpn-qube-upstream-forwarding.md). **Observed, limited result:** In a test topology, upstream `sys-net` sent three packets through `sys-firewall` into a **dummy** tunnel interface. A temporary `iifgroup != 2 ct state new drop` rule reduced that test counter to zero ([Trace 13](../traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt)). **Do not copy that broad rule into a normal NetVM.** It also drops group-0 container bridges and hotspot forwarding, which upstream intentionally permits. The combined [patch 05 is withdrawn](../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch); the split narrow `iifgroup 1` fix [`11320-qubes-core-agent-linux-nft-uplink-forward-{main,r43}.patch`](../patches/verified/core-python/README.md) was verified in `ip netns` (`14/14`) and live on Qubes OS 4.3.2 ([Trace 28](../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)).

**Am I affected?** These **read-only scope checks** identify the relevant topology but do not prove a VPN leak:

```bash
# Inside your user-created VPN ProxyVM, not in dom0:
nft list chain ip qubes forward
ip -d link show eth0
```

The candidate narrow `iifgroup 1` rule applies only when the **Qubes-managed Xen uplink** was assigned interface group 1 (normally a ProxyVM with an IPv4 uplink). Physical NICs inside `sys-net` and container/hotspot bridges normally have group 0; IPv6-only uplinks without IPv4 setup can stay group 0. No source patch was installed in the live Qubes lab for this report. DNS rules, local resolvers, established traffic, and custom forwarding require separate tests.

**Workaround status:** There is **no safe, universally verified copy-paste workaround for every NetVM/VPN configuration**. If an administrator develops a site-specific rule, first test it in an isolated VPN qube and capture *both* blocked upstream packets and permitted downstream/container/virtual-DNS traffic. Do not flush an existing `custom-forward` chain or overwrite `/rw/config/qubes-firewall-user-script` to copy this lab experiment. [Review-only two-line candidate and real kernel-namespace packet tests](../verification/maintainer-triage/candidates/11320/README.md) are available, pending a live Qubes post-fix packet check and independent Fable review.

---

## 7. Runtime firewall tightening leaving active TCP/UDP and ICMP/GRE flows open (`H12-01` and `H12-02`)

**What happens.** When you tighten `qvm-firewall` rules on a **running** qube — or when a temporary `expire=` rule ends — `qubes-firewall` in `sys-firewall` compares port ranges as ASCII strings instead of integers (`'2000' <= '18080'` is `False`, `'80' <= '443'` is `False`) and skips all portless protocols (ICMP, ICMPv6, GRE, IPIP, 6in4) as well as pre-DNAT virtual DNS flows (`10.139.1.1:53`). In [Trace 12](../traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt), TCP `dport=18080` `conntrack` entries remained unflushed after a port-range drop and an active ICMPv4 `ping` stream kept receiving replies after a `0 drop` lockdown (UDP, ICMPv6, GRE/IPIP/6in4, and pre-DNAT DNS are verified in source and unit tests). Full explanation: [runtime firewall tightening advisory](01-in-qubes-threat-model-qsb/07-MEDIUM-firewall-runtime-tightening-port-and-icmp.md).

### Am I affected?

Run this read-only check inside **`sys-firewall`** (or its TemplateVM):

```bash
rpm -q qubes-core-agent
grep -n 'rule_port_range\[0\] <= con_dport' /usr/lib/python3.*/site-packages/qubesagent/firewall.py
grep -n 'if not dst or not dport' /usr/lib/python3.*/site-packages/qubesagent/firewall.py
```

If both `grep` commands match (comparing string `rule_port_range[0] <= con_dport` without `int(...)`, and skipping entries where `not dport`), your `qubes-core-agent` is affected.

### Immediate Workaround

Whenever you tighten `qvm-firewall` rules on a **running** qube (or after an `expire=` window ends), flush all active `conntrack` entries for that qube's IP inside its NetVM (`sys-firewall`, and `sys-net` if connected directly):

```bash
# Option A: run from dom0:
VM=personal
IP=$(qvm-prefs "$VM" ip)
NETVM=$(qvm-prefs "$VM" netvm)
qvm-run -p -u root "$NETVM" "conntrack -D -s $IP 2>/dev/null || true; conntrack -D -d $IP 2>/dev/null || true"
```

Or run directly inside **`sys-firewall`**:

```bash
sudo conntrack -D -s <qube-ip>
sudo conntrack -D -d <qube-ip>
```

Alternatively, restarting the qube (or detaching and re-attaching its NetVM) causes `vif-route-qubes` to purge all `conntrack` entries for that IP.

### Verify After Mitigation

In **dom0** (or directly inside `sys-firewall`):

```bash
qvm-run -p -u root "$NETVM" "conntrack -L -s $IP 2>/dev/null || true"
```

No disallowed TCP, UDP, ICMP, GRE, or DNS flows for the checked IP should remain active after a successful manual cleanup. **Verified permanent source fix:** [`11321-qubes-core-agent-linux-conntrack-tightening-{main,r43}.patch`](../patches/verified/core-python/README.md) fixes integer port-range comparisons and portless/SCTP/DNS `conntrack` eviction (`delta=0` ping replies and `dport=18080` evicted live in [Trace 28](../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt); never apply withdrawn patch `05`).

---

## 8. VPN qube: test for leaks and add a fail-closed kill switch

> Tested live on 30 November 2026 with guides #19141 and #35168: with this setup, 0 leaked lines in `sys-net` in every tunnel-down test (traces [05](../traces/05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt) to [08](../traces/08-live-vpn-guide-19141-strict-command-line-method.txt)). Also review [section 6](#6-upstream-netvm-packet-injection-into-proxyvm-tunnels-h12-04) for upstream-uplink forwarding considerations inside custom VPN ProxyVMs (note no universal copy-paste rule is verified yet).

**What happens.** Several popular community guides leave gaps: DNS or ping allowed past the tunnel, a kill switch that loads late, or no protection outside the VPN qube. What each guide does and does not do: [guide audit](03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md).

### Step 1: test your VPN qube (three terminals)

Names used here: `sys-vpn` is your VPN qube, and `work` is a qube whose network qube is `sys-vpn`.

**Terminal 1, in `sys-net`** - watch for traffic that should be inside the tunnel:

```bash
sudo tcpdump -n -l -i any 'host 198.51.100.77 or udp port 53 or icmp'
```

Other qubes that use the network directly also produce DNS and ping here. Shut them down for the test, or only count packets to `198.51.100.77`.

**Terminal 2, in `work`** - keep probing:

```bash
python3 -c 'import socket,time; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
while True: s.sendto(b"VPN-TEST",("198.51.100.77",53533)); time.sleep(0.25)' &
while true; do
  printf '%s  ip=%s  dns=%s\n' "$(date +%T)" \
    "$(curl -4s --max-time 3 https://ifconfig.me || echo blocked)" \
    "$(getent hosts example.com | awk '{print $1; exit}' | grep . || echo blocked)"
  sleep 2
done
```

While the VPN is connected, `ip=` shows the VPN's address and Terminal 1 shows nothing for the test address.

**Terminal 3, in `sys-vpn`** - disconnect the VPN the way you normally would, for example `mullvad disconnect`, `sudo wg-quick down wg0`, or `sudo systemctl stop openvpn-client@<name>`.

**How to read the result.** After the disconnect, Terminal 2 must print `ip=blocked`. Terminal 1 is the ground truth: if it shows packets to `198.51.100.77`, DNS queries on port 53, or pings, your setup leaks. A `dns=` answer in Terminal 2 right after the disconnect can come from a cache; trust Terminal 1.

Stop the background sender in `work` with `kill %1` when you are done.

Also check the rules in **dom0**:

```bash
qvm-firewall sys-vpn list
```

It should allow only your VPN server. A line with `dns` or `icmp` in the "SPECIAL TARGET" or "PROTOCOL" column means DNS or ping may leave outside the tunnel.

### Step 2: two layers that fail closed

**Layer 1, in dom0.** Allow the VPN qube to reach only the VPN server. Run it with the VPN qube shut down, because `reset` briefly allows everything.

```bash
VPN_VM=sys-vpn
VPN_SERVER_IP=203.0.113.10     # your VPN server's address
VPN_PORT=51820                 # your VPN server's port
VPN_PROTO=udp                  # udp or tcp

qvm-shutdown --wait "$VPN_VM"
qvm-firewall "$VPN_VM" reset
qvm-firewall "$VPN_VM" del --rule-no 0
qvm-firewall "$VPN_VM" add action=accept dsthost="$VPN_SERVER_IP" proto="$VPN_PROTO" dstports="$VPN_PORT"
qvm-firewall "$VPN_VM" list    # one accept line for your server, no dns, no icmp
qvm-features "$VPN_VM" ipv6 '' # switch IPv6 off unless your VPN carries it
```

Anything not listed is dropped. This layer is enforced in `sys-firewall`, outside the VPN qube, so it holds even if the VPN program crashes. It depends on the firewall service described in [section 9](#9-firewall-rules-not-applied-while-qubes-firewall-is-stopped-or-restarting), so apply its fail-closed drop-in too.

**Layer 2, inside the VPN qube.** A kill switch that is loaded before the qube starts forwarding.

In **`sys-vpn`**, create the rule file. `/rw/config` survives restarts:

```bash
sudo tee /rw/config/vpn-killswitch.nft >/dev/null <<'EOF'
table inet vpn_killswitch {}
delete table inet vpn_killswitch
table inet vpn_killswitch {
    chain forward {
        type filter hook forward priority filter; policy accept;
        meta oifgroup 1 counter drop
    }
}
EOF
sudo nft -c -f /rw/config/vpn-killswitch.nft && echo "rule file is valid"
```

`oifgroup 1` is how Qubes marks the uplink interface, so the rule drops everything forwarded towards the uplink for IPv4 and IPv6. Traffic forwarded into the tunnel is not touched.

In the **template of `sys-vpn`**, create and enable the service that loads the file. A file under `/etc` in an ordinary app qube is lost at shutdown, which is why this goes into the template. If `sys-vpn` is a standalone qube, do this in `sys-vpn` itself.

```bash
sudo tee /etc/systemd/system/vpn-failclosed-killswitch.service >/dev/null <<'EOF'
[Unit]
Description=Drop forwarded clearnet traffic before networking starts
DefaultDependencies=no
ConditionPathExists=/rw/config/vpn-killswitch.nft
RequiresMountsFor=/rw
Before=network-pre.target qubes-network.service
Wants=network-pre.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/sbin/nft -f /rw/config/vpn-killswitch.nft

[Install]
WantedBy=multi-user.target
EOF
sudo systemctl daemon-reload
sudo systemctl enable vpn-failclosed-killswitch.service
```

`ConditionPathExists` means the service does nothing in other qubes based on the same template. `RequiresMountsFor=/rw` makes it wait until `/rw` is mounted. Note the capital `T` in `Type=oneshot`; a lower-case `type=` is silently ignored by systemd.

Shut the template down, then start `sys-vpn`.

### Step 3: check that it worked

In **`sys-vpn`**, after it has started:

```bash
systemctl is-active vpn-failclosed-killswitch.service   # active
sudo nft list table inet vpn_killswitch                 # shows the drop rule and its counter
```

Then repeat Step 1. After the disconnect, Terminal 2 must print `ip=blocked` and Terminal 1 must show nothing for the test address, port 53 or ping.

If you ever load kill-switch rules by hand while traffic is already flowing, also clear existing connections with `sudo conntrack -F` (check that the tool exists with `command -v conntrack`). Connections that were already established can otherwise keep flowing past a rule added later; the lab captured exactly that in [`traces/01`](../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt), lines 110–165.

---

<a name="9-firewall-service-stop-and-restart-leak-qubes-firewall"></a>

## 9. Firewall rules not applied while `qubes-firewall` is stopped or restarting

> **Corrected 14 December 2026:** this section used to call the behaviour a leak. No attacker is involved: only root, or an administrator, in the firewall qube can stop or restart the service. The [firewall documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html#where-are-the-rules) says a stopped service fails closed, and the service doesn't, so either the code or the documentation is wrong; which one is the maintainers' call ([QubesOS/qubes-issues#11352](https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7687829732)). The test steps and results below are unchanged.

**What happens.** When the `qubes-firewall` service inside your firewall qube stops or restarts, your `qvm-firewall` rules don't apply until it runs again, while `dom0` still shows them. Full explanation: [firewall advisory](02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md).

**Am I affected?** The tested version is `qubes-core-agent-networking-4.3.48`. Check yours inside the firewall qube with `rpm -q qubes-core-agent-networking` (Fedora) or `dpkg -l qubes-core-agent-networking` (Debian). The test below tells you for certain.

### Step 1: see what happens when the service stops (three terminals)

Use a spare test qube, because the first commands replace its firewall rules. Here it is called `personal` and sits behind `sys-firewall`.

**dom0** - give the test qube a single rule, "drop everything":

```bash
qvm-firewall personal reset
qvm-firewall personal del --rule-no 0
qvm-firewall personal add action=drop
qvm-firewall personal list        # must show exactly one rule: drop
```

**Terminal 1, in `sys-net`** - watch what really leaves your machine:

```bash
sudo tcpdump -n -l -i any 'host 198.51.100.77 and udp port 53532'
```

`198.51.100.77` is an address reserved for documentation, so nothing real is contacted. The lab used `-i eth0`; on a laptop the outgoing interface of `sys-net` has another name, which is why `any` is used here. With `any`, one packet may be printed twice. If `tcpdump` is missing, install it in the template (`sudo dnf install tcpdump` or `sudo apt install tcpdump`).

**Terminal 2, in `personal`** - send a small test packet every 50 ms:

```bash
python3 -c 'import socket,time; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
while True: s.sendto(b"LEAK-TEST",("198.51.100.77",53532)); time.sleep(0.05)'
```

Terminal 1 should stay silent. The rule works.

**Terminal 3, in `sys-firewall`** - stop the service, then start it again:

```bash
sudo systemctl stop qubes-firewall      # watch Terminal 1: packets appear
sudo systemctl start qubes-firewall     # Terminal 1 goes silent again
sudo systemctl restart qubes-firewall   # a few packets can pass during the restart
```

**What the lab saw:** after `stop`, ping requests, a UDP test packet and a full web request (`HTTP/1.1 200 OK`) left `sys-net`, while `qvm-firewall personal list` still showed only `drop`. During restarts, 9 test packets passed. Capture: [`traces/01`](../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt).

When you are done: press `Ctrl+C` in Terminals 1 and 2, make sure the service is started, and in `dom0` run `qvm-firewall personal reset` to give the test qube its default rule back.

### Step 2: make a stopped service fail closed (optional)

This gives you what the documentation describes and changes nothing while the service runs. Run this in the **template** your firewall qube is based on (for example `fedora-44-xfce`), and in the template of every VPN qube. Then shut the template down and restart the firewall qube.

```bash
# 1) A rule file that drops everything forwarded from downstream qubes:
sudo tee /etc/qubes/qubes-firewall-failclosed.nft >/dev/null <<'EOF'
table inet qubes-firewall-failclosed {}
delete table inet qubes-firewall-failclosed
table inet qubes-firewall-failclosed {
    chain forward {
        type filter hook forward priority filter + 1; policy accept;
        iifgroup 2 drop
    }
}
EOF
sudo nft -c -f /etc/qubes/qubes-firewall-failclosed.nft && echo "rule file is valid"

# 2) Load it whenever qubes-firewall stops; remove it when the service starts:
sudo mkdir -p /etc/systemd/system/qubes-firewall.service.d
sudo tee /etc/systemd/system/qubes-firewall.service.d/fail-closed.conf >/dev/null <<'EOF'
[Service]
ExecStopPost=/usr/sbin/nft -f /etc/qubes/qubes-firewall-failclosed.nft
ExecStartPre=-/usr/sbin/nft delete table inet qubes-firewall-failclosed
EOF
sudo systemctl daemon-reload
```

### Step 3: check that it worked

Repeat Step 1 and run `sudo systemctl stop qubes-firewall` in `sys-firewall`. Terminal 1 must stay silent. In the lab this showed `0 packets captured`.

While the service is stopped you can also see the rule in `sys-firewall`:

```bash
sudo nft list table inet qubes-firewall-failclosed
```

**What this does not cover.** The workaround was tested for the stopped state. It was not tested for the short restart window, and it removes its rule just before the service starts, so a brief gap during a restart may remain. Whatever the maintainers decide, don't stop or restart `qubes-firewall` while qubes that must stay blocked are running behind it. Shut them down first.

**Code change, if the maintainers want the documented behaviour:** commit 10/12 of [`pass2-unified/qubes-core-agent-linux-main.patch`](../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch) / [`-r43`](../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch) keeps forwarding filtered while `qubes-firewall` is stopped and replaces its tables in one step on start (the same change as commit 1/2 of the older [`qubes-core-agent-linux-firewall-leaks.patch`](../patches/qubes-core-agent-linux-firewall-leaks.patch)). The patch offered on #11352 makes this stop and start change. Built as an RPM, it let 0 packets through after a stop and during restarts on bare-metal Qubes OS 4.3.2, against 6 of 6 and 8 with the released package ([proof](../proofs/QubesOS__qubes-issues__11352/README.md)). With it, stopping the service blocks new connections from every qube behind the firewall qube.

---

## 10. Preloaded disposables keeping old firewall, and `qubes.StartApp` long app IDs

> Second review pass: the preloaded-disposable problem was shown live ([Trace 09](../traces/09-live-preloaded-disposables-keep-old-firewall.txt)). Step 2 below is the live-verified corrected procedure: the earlier command (`preload-dispvm-max` on `default-dvm`) did not remove old preloads. Full explanation: [preloaded disposables & `qubes.StartApp` advisory](02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md).

### Am I affected?

Run in any TemplateVM (for `qubes.StartApp`):

```bash
grep -n 'hash-app-dispvm' /etc/qubes-rpc/qubes.StartApp
```

If line 24 reads `== arg:` instead of `== arg.encode():`, a `service.app-dispvm.<app>` rule does not take effect for apps whose `.desktop` ID is longer than 37 characters (possible with long Flatpak-style IDs; no default template ships one): files and links from that app then open in the qube itself instead of a disposable.

For preloaded disposables, check in **dom0**:

```bash
qvm-features dom0 preload-dispvm-max
qvm-features default-dvm preload-dispvm
# templates with their own setting, and their waiting disposables
for vm in $(qvm-ls --raw-list); do
  w=$(qvm-features "$vm" preload-dispvm 2>/dev/null)
  [ -n "$w" ] && echo "$vm: max=$(qvm-features "$vm" preload-dispvm-max 2>/dev/null) waiting: $w"
done
```

### Immediate Workaround

1. Inside each TemplateVM (as `root`, for `qubes.StartApp` long app IDs):

```bash
sed -i 's|qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg:|qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg.encode():|' /etc/qubes-rpc/qubes.StartApp
```

2. If disposables are preloaded, replace them whenever you tighten the firewall rules or tags of their disposable template (for example `default-dvm`). In **dom0** (live-verified in [Trace 09](../traces/09-live-preloaded-disposables-keep-old-firewall.txt): `0` of `3` requests got out):

```bash
qvm-features dom0 preload-dispvm-max          # note this number, for example 2
qvm-features dom0 preload-dispvm-max 0
qvm-features default-dvm preload-dispvm       # repeat until this prints nothing
qvm-features dom0 preload-dispvm-max 2        # put back the number you noted
```

These four commands change the `dom0`-wide value, which governs only the global default disposable template. If a template has its own `preload-dispvm-max` (the loop above prints it), do the same toggle on that template (`qvm-features <template> preload-dispvm-max 0`, wait until `qvm-features <template> preload-dispvm` prints nothing, then restore the value); that form was checked in a unit run, not live. Disposables that are already **in use** keep the rules they were created with: close them after tightening their template.

### Verify After Mitigation

Once new preloads exist, confirm in **dom0** that each preloaded disposable lists the same firewall rules as its template:

```bash
qvm-firewall default-dvm list
for vm in $(qvm-features default-dvm preload-dispvm); do echo "== $vm"; qvm-firewall "$vm" list; done
```

This check works for a tightened template. It cannot show the temporary-rule case: after a temporary (`expire=`) rule has run out, `qvm-firewall` no longer lists it even while `sys-firewall` still applies it to a disposable that copied it ([`05-MEDIUM`](01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md), item 4); replace waiting disposables after such a rule ends as well.

**Source fixes (unit-tested; the preloaded-disposable one was also live-tested on stock 4.3.53 (adapted: one `firewall.py` hunk left out, see Advisory 49) in [Trace 41](../traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt)):** preloaded disposables — commit 1 of [`p6-qubesd-net-whonix/qubes-core-admin-main.patch`](../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch) / [`-r43`](../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-r43.patch) replaces waiting preloads when the template's firewall rules or tags change and when one of their temporary rules expires; use it together with the `11319` fix ([Advisory 49](02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md)); `qubes.StartApp` — commit 11/12 of [`pass2-unified/qubes-core-agent-linux-main.patch`](../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch) / [`-r43`](../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch) compares the QubesDB entry with `arg.encode()`.

---

## 11. Split-GPG: check who your vault trusts

> Second review pass: both problems were moved out of the threat-model folder (ledger rows QSB04-TRUST and QSB04-OOB). The trust change needs the attacker's key to be in the vault's keyring already, and it does not happen on plain signing. Upstream fixed the memory bug in version 2.0.88. Neither problem was shown on a live system at the time. **Corrected 12 Dec:** the trust change has since been shown live on a bare-metal Qubes OS 4.3.2 system with the shipped `qubes-gpg-split` 2.0.87 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md)). The memory bug still wasn't. An earlier version of this section said the `dom0` package gives every qube an `ask` rule; that is true only for old `dom0` releases (Fedora 32 and older), not for Qubes 4.3.

**What happens.** With classic Split-GPG (the `qubes.Gpg` service), a client qube can make the vault treat a key as ultimately trusted, if that key is already in the vault's keyring, and in version 2.0.87 it can corrupt memory in the vault process. Full explanation: [Split-GPG advisory](02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md).

### Am I affected?

**dom0** - which qubes may use classic Split-GPG?

```bash
cat /etc/qubes-rpc/policy/qubes.Gpg 2>/dev/null
grep -rn '^qubes\.Gpg\b' /etc/qubes/policy.d/
```

Qubes 4.3 installs no `qubes.Gpg` rule. The `qubes-gpg-split-dom0` package installs its old rule (`$anyvm $anyvm ask`) only on Fedora 32 and older `dom0` releases (`rpm_spec/gpg-split-dom0.spec.in`, lines 51 to 54), and the lab's Qubes 4.3 `dom0` has no `qubes.Gpg` rule at all. Classic Split-GPG works only after you, or a guide you followed, added a rule. If such a rule says `ask`, the `dom0` prompt cannot show which GnuPG options a request carries, so approving a request from a compromised qube is enough for the attack.

No output from either command means no qube is allowed and you are not exposed. Lines with `allow` or `ask` name the qubes that could attack the vault. Rules for `qubes.Gpg2` are Split-GPG2 and are not affected.

**In the vault qube** - has trust already been planted?

> **Correction (12 December 2026):** the check and the clean-up that this section gave before did not work. On GnuPG 2.4.5, 2.4.7 and 2.4.9 a planted key shows ownertrust `u`, the same as your own keys, so the old `awk` check printed nothing. `gpg --batch --update-trustdb` exits 0 but leaves the planted trust in place. The commands below replace both.

Run this in bash as the user that owns the vault's keyring (it uses `<(...)`, which plain `sh` doesn't have):

```bash
comm -23 \
  <(gpg --batch --with-colons --list-keys 2>/dev/null |
      awk -F: '$1=="pub"{u=($9=="u")} $1=="fpr"&&u{print $10; u=0}' | sort) \
  <(gpg --batch --export-ownertrust 2>/dev/null | awk -F: '$2==6{print $1}' | sort)
```

It prints the fingerprint of every key that GnuPG treats as ultimately trusted although that trust was never set with GnuPG's trust commands. Keys you trusted yourself are listed in `gpg --export-ownertrust` with the value `6`, so they are left out. A planted key is not listed there. No output is the good result. A key you trust on purpose with a `trusted-key` line in `gpg.conf` is printed too; ignore that one.

### Clean up, if the check printed a key

In the **vault qube**, reset the trust of each printed key to "unknown". Replace `FINGERPRINT` with the printed fingerprint:

```bash
echo 'FINGERPRINT:2:' | gpg --batch --import-ownertrust
```

GnuPG answers `gpg: changing ownertrust from 6 to 2`. Then run the check again. It must print nothing, and signatures made with that key are reported as `TRUST_UNDEFINED` again.

**If you use sops with classic Split-GPG** (added 12 Dec): every sops encryption through the stock `qubes-gpg-client-wrapper` passes `--trusted-key` for each recipient key, so after a sops run the vault treats all of that file's recipients as ultimately trusted, exactly as after an attack. The check above lists them too. Reset the ones you didn't mean to trust in the same way; the next sops run plants them again. sops can't avoid this by calling `qubes-gpg-client` directly: that fails on every version with `qubes-gpg-client: unrecognized option '--yes'`, so sops only works through the wrapper. Both were seen live with sops 3.13.3 on 2.0.87 and on upstream 2.0.89 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md)).

Tested on 12 December 2026. The clean-up was run against GnuPG 2.4.5 and 2.4.7 in containers. The check and the clean-up were run end to end with GnuPG 2.4.9 and `qubes-gpg-split` 2.0.87 in throwaway qubes on a bare-metal Qubes OS 4.3 system: the check printed the planted key and nothing after the reset. On all three versions `gpg --batch --update-trustdb` left the planted trust in place, and on 2.4.9 `gpg --batch --check-trustdb` did too. Commands, versions and logs of the bare-metal run: [proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md) (`phase-shipped.log` sections 5 and 6: the old check printed nothing, the new one printed the planted key).

The key can be planted again for as long as a compromised client keeps its access, so also do the next step.

### Workaround

1. Move client qubes to Split-GPG2 (`qubes.Gpg2`) where you can. It is a different program without this code.
2. In `dom0`, narrow the `qubes.Gpg` rules so that only the client qubes that really need the vault are listed, and prefer `ask` over `allow`. The Qubes Split-GPG documentation describes the rule format. Only tighten rules. Do not add new `allow` rules, and do not add rules for all qubes.

There is no safe way to test the memory bug on your own vault. Use the version check instead: in the vault, `rpm -q qubes-gpg-split` or `dpkg -l qubes-gpg-split`. Version 2.0.87 contains the bug; upstream fixed it in 2.0.88.

**Source fix for the trust option (not live-tested):** commits 1–2 of [`s6 …split-gpg-main.patch`](../patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg-main.patch) refuse `--trusted-key` and accept only `always`, `direct` and `auto` as `--trust-model` (the same changes as the older [`qubes-app-linux-split-gpg.patch`](../patches/qubes-app-linux-split-gpg.patch)). **Corrected 12 Dec:** a one-commit version of the `--trusted-key` refusal, rebuilt on upstream 2.0.89, was tested live on bare metal: the vault refused the option, also from an unpatched client, and signing, encryption, `git commit -S` and sops through the wrapper kept working ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md)). The s6 commits themselves were not run live.

---

## 12. Clipboard: copy again before every paste

**What happens.** A qube in which you once pressed `Ctrl+Shift+C` can answer that request much later and put its own text into the Qubes clipboard. Full explanation: [clipboard advisory](02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md).

**Am I affected?** In **dom0**: `rpm -q qubes-gui-dom0 qubes-gui-daemon`. Version `4.3.18` is the one installed on the tested system. Upstream `4.3.20` (in `current-testing`/`security-testing` since 5 December 2026) contains upstream's own clipboard fixes, and the Qubes Security Team published [QSB-127](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt) ("Global clipboard injection") for this kind of attack, naming `qubes-gui-daemon` 4.3.20 as the fix; a source reading by this audit suggests the late-reply path described here is closed there (every reply now clears the pending request, and empty or oversized replies are checked against newer clipboard activity first), but this lab has **not** re-run its clipboard tests against `4.3.20`. Keep the habits below at least until `4.3.20` or later is installed.

**Workaround.** There is no setting for this. Three habits remove what the attack needs:

1. **Copy again right before each paste.** Do not press `Ctrl+Shift+V` twice for one copy. The planted text is only delivered by a paste that has no fresh copy before it.
2. **Avoid `Ctrl+Shift+C` in qubes you do not trust.** The attack needs one earlier copy request in the attacker's qube.
3. **Shut down an untrusted qube after copying from it.** The pending request belongs to that qube's own GUI process in `dom0` and ends with it.

This was shown in a test harness, not on a live desktop, so there is no live test to run here.

---

## 13. dom0 memory manager: check and recover

**What happens.** Any qube can report an absurdly long number as its memory use. `dom0`'s memory manager then fails on every balancing round until that qube is shut down. Full explanation: [dom0 denial-of-service advisory](02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md).

### Am I affected?

**dom0** - this only calls the parser in a separate process. It does not touch the running memory manager.

```bash
python3 -c 'import qubes.qmemman.algo as a; print(a.sanitize_and_parse_meminfo("9"*310))'
```

- A very long number is printed: affected. The value is accepted.
- `None` is printed: fixed. The value is rejected.

To see the actual error on an affected system (also harmless):

```bash
python3 -c 'import qubes.qmemman.algo as a; d=type("D",(),{"domid":"9","mem_used":a.sanitize_and_parse_meminfo("9"*310),"mem_max":2**31})(); a.pref_mem(d)'
# OverflowError: int too large to convert to float
```

The lab ran this on `qubes-core-dom0-4.3.53`: [`traces/04`](../traces/04-qmemman-310-digit-dom0-freeze.txt).

### Recover

There is no tested way to prevent this before the fix. If new qubes stop starting and memory is no longer shared out, shut down your least trusted running qubes one at a time, in **dom0**:

```bash
qvm-shutdown --wait untrusted      # replace "untrusted" with the qube's name
```

Balancing resumes once the offending qube is gone.

The related problem in the same advisory, a qube growing its helper process in `dom0`, has no tested workaround either. Shutting the qube down ends that process.

**Source fixes (not live-tested):** commit 1/2 of [`pass2-unified/qubes-core-admin-main.patch`](../patches/verified/post-saturation/pass2-unified/qubes-core-admin-main.patch) / [`-r43`](../patches/verified/post-saturation/pass2-unified/qubes-core-admin-r43.patch) makes `qmemman` reject reported values longer than 16 digits (the same change as commit 1/4 of the older [`qubes-core-admin.patch`](../patches/qubes-core-admin.patch)). The QubesDB growth fix (commits 7/8–8/8 of [`qubes-core-qubesdb.patch`](../patches/qubes-core-qubesdb.patch)) has **no** verified successor yet: it does not apply on top of the verified `11322` + `s6` QubesDB patches.

---

## 14. Firstboot USB keyboard, and optional E-core isolation

> Second review pass: the U2F policy claim (XSW-07) is retracted, so its check and workaround were removed from this section. The E-core item (MA-02) has no demonstrated security impact. Full explanation: [firstboot USB keyboard advisory](02-outside-threat-model-worth-fixing/03-MEDIUM-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-dom0-fixes.md).

### Am I affected?

Run in **dom0**:

```bash
# 1. Check unintended USB keyboard allow rules left by Firstboot:
grep -rn 'qubes.InputKeyboard' /etc/qubes/policy.d/

# 2. Check Xen CPU/cmdline settings (for optional Intel Hybrid E-core isolation):
xl info | grep -E 'nr_cpus|threads_per_core|xen_commandline'
```

### Immediate Workarounds

- **USB keyboard (`DOM0-REM-01`):** If you do **not** use a USB keyboard for `dom0`, change `qubes.InputKeyboard * sys-usb dom0 allow` in `/etc/qubes/policy.d/50-config-input.policy` to `ask` or `deny`. Verify with `qubes-policy-lint /etc/qubes/policy.d/50-config-input.policy`.
- **Intel Hybrid E-core L2 isolation (`MICROARCH-02`, optional):** Separate P-cores (`Pool-0` for `dom0`/`vault`/`sys-whonix`) from 4-core shared-L2 E-core clusters (`Pool-Ecore` for `untrusted`/`sys-net`) using `xl cpupool-create` and `xl cpupool-cpu-remove`/`add` as documented in [`audit/tcb/novel-microarchitectural-flaws-qubes-xen.md`](../audit/tcb/novel-microarchitectural-flaws-qubes-xen.md).

---

## 15. Optional CPU side-channel hardening (boot options)

> Second review pass: no security impact was shown for the CPU items behind these options (ledger rows MA-02 to MA-08). They remain optional hardening that costs performance.

These come from a source audit of Xen `4.19.6-6`, summarised in [`audit/tcb/README.md`](../audit/tcb/README.md). They were **not tested on real hardware**, and each costs some performance. The option names below were checked against the Xen 4.19.6 command-line parser and documentation.

| Your CPU | Check in dom0 (run soon after boot) | If affected, add this Xen option | After reboot you should see |
|---|---|---|---|
| **AMD Zen 1 to Zen 4** | `xl dmesg \| grep 'Xen settings'` does not contain `IBPB-ctxt` | `spec-ctrl=ibpb=1` | `IBPB-ctxt` in that line |
| **Intel 12th generation or newer** | `xl dmesg \| grep 'Xen settings'` shows `BHB-Seq: SHORT` and no `BHI_DIS_S+` | `spec-ctrl=bhb-seq=long` | `BHB-Seq: LONG` in that line |

What they do:

- **AMD Zen 1 to Zen 4:** by default Xen does not flush the branch predictor when a CPU core switches from `dom0` to a qube, so a qube may be able to learn something about code that `dom0` just ran. `spec-ctrl=ibpb=1` makes Xen flush on every switch between virtual CPUs. Xen's documentation describes leaving `dom0` out as a deliberate performance choice.
- **Intel 12th generation or newer without the `BHI_DIS_S` control:** Xen uses the short version of a branch-history clearing sequence. Intel's longer version is available but only on request. If the line shows `BHI_DIS_S+`, the hardware control is active and you do not need this.

How to set a Xen option, in **dom0**:

```bash
sudo nano /etc/default/grub                    # or any editor: append the option inside GRUB_CMDLINE_XEN_DEFAULT="..."
sudo grub2-mkconfig -o /boot/grub2/grub.cfg
sudo reboot
```

On an older UEFI installation where `/boot/efi/EFI/qubes/grub.cfg` is a full configuration instead of a short stub, regenerate that file as well.

After the reboot, confirm that Xen accepted the option:

```bash
xl info | grep xen_commandline
xl dmesg | grep 'has invalid value'            # must print nothing
```

Two notes on spelling:

- There is **no** `spec-ctrl=ibpb-entry=dom0` option in Xen 4.19.6. After `ibpb-entry=` the parser accepts only `pv` or `hvm`. Anything else is rejected and has no effect.
- Xen's documentation also offers plain `spec-ctrl=ibpb-entry`, which adds a flush on every entry from `dom0` into Xen. That is a heavier alternative to `ibpb=1`.


---

## 16. Frontier self-checks: multiple `rd.qubes.hide_pci=` flags, Whonix `40_bisq`, and `qubes-manager` firewall edits

**What happens.** Three non-QSB configuration edge cases verified during the 3 December 2026 frontier audit have immediate read-only checks and zero-rebuild workarounds:

1. **Multiple `rd.qubes.hide_pci=` kernel parameters (`DOM0-06`, [Advisory 32](02-outside-threat-model-worth-fixing/32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md)):** Passing `rd.qubes.hide_pci=` more than once on `/proc/cmdline` silently drops all but the last parameter ([Trace 37](../traces/37-live-dom0-qubes-pciback-multi-hide-pci-and-vmd.txt)).
   - **Am I affected? (in `dom0`):** `tr ' ' '\n' < /proc/cmdline | grep '^rd\.qubes\.hide_pci='`
   - **Workaround & verify:** If more than one line prints, combine all BDFs into a single comma-separated flag (`rd.qubes.hide_pci=00:14.0,02:00.0`) in `/etc/default/grub`, regenerate GRUB and `dracut -f`, reboot, and verify `lspci -k` shows `Kernel driver in use: pciback` on each hidden BDF. (Permanent fix: [`qubes-core-admin-linux-pciback-{main,r43}.patch`](../patches/verified/frontiers/README.md); upstream [#11359](https://github.com/QubesOS/qubes-issues/issues/11359), PR [`qubes-core-admin-linux#251`](https://github.com/QubesOS/qubes-core-admin-linux/pull/251).)
2. **Optional Whonix `onion-grater` profiles (`OG-01`, [Advisory 34](02-outside-threat-model-worth-fixing/34-MEDIUM-whonix-onion-grater-bisq-sdwdate-and-qubes-whonix.md)):** Default `sys-whonix` is **not** affected. Enabling optional `40_bisq.yml` allows `SETCONF DisableNetwork=1` and broadcasts `HS_DESC` `.onion` events across workstations sharing that gateway; `40_cwtch`, `40_haveno` and `40_onionshare` pass the same `HS_DESC` events to every workstation that uses them ([Advisory 49](02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md)).
   - **Am I affected? (in `sys-whonix`):** `ls -la /etc/onion-grater-merger.d/ /usr/local/etc/onion-grater-merger.d/ 2>/dev/null; grep -nE 'DisableNetwork(=\[01\]|\.\*)' /etc/onion-grater.d/30_autogenerated.yml`
   - **Workaround:** If using optional Bisq/Cwtch/Haveno/OnionShare profiles, assign a dedicated Whonix-Gateway qube per workstation or apply [`frontiers/onion-grater-main.patch`](../patches/verified/frontiers/onion-grater-main.patch) (`40_bisq`) followed by [`p6-qubesd-net-whonix/onion-grater-main.patch`](../patches/verified/post-saturation/p6-qubesd-net-whonix/onion-grater-main.patch) (`40_cwtch`, `40_haveno`, `40_onionshare`).
3. **Qube Settings GUI firewall edits (`qubes-manager`, [Advisory 36](02-outside-threat-model-worth-fixing/36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md)):** Saving any change in Qube Settings → Firewall can silently re-grant an expired temporary full-network-access rule (`accept expire=…`), and editing `0.0.0.0/0`, `::/0`, `icmp`, or temporary `drop` (`expire=`) rules can widen the saved rule into `accept`.
   - **Workaround & verify (in `dom0`):** Do not click links in backup/restore/template error dialogs, check `qvm-firewall <vm> list` after saving in Qube Settings (`expire=` should appear only when requested), and use two `/1` rules (`0.0.0.0/1` + `<public-ip>/1` or `::/1` + `8000::/1`) instead of `/0` (because `qvm-firewall` CLI also widens `/0` via `qubesadmin.firewall`).


---

## 17. Saturation self-checks: PCI `permissive=False` trap, `@dispvm` `domid` limit, `qubes-app-yubikey` PAM, and QWT

**What happens.** Four non-QSB configuration traps uncovered during the 4 December 2026 124-repository saturation audit have immediate zero-rebuild mitigations:

1. **PCI passthrough `-o permissive=False` / `-o no-strict-reset=False` evaluates as `True` ([Advisory 42](02-outside-threat-model-worth-fixing/42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md), [#11357](https://github.com/QubesOS/qubes-issues/issues/11357), PR [`qubes-core-admin#1009`](https://github.com/QubesOS/qubes-core-admin/pull/1009)):**
   - **Self-check (in `dom0`):** `for vm in $(qvm-ls --raw-list); do qvm-pci list "$vm" 2>/dev/null; done`
   - **Workaround:** Never pass `-o permissive=False` or `-o no-strict-reset=False` on unpatched Qubes 4.3.2 — **omit** the option completely when attaching PCI devices (`qvm-pci attach <vm> <bdf>`), then verify `qvm-pci list <vm>` shows no `permissive=` or `no-strict-reset=` option.
2. **Untrusted `@dispvm` `domid` exhaustion -> R4.3 `Patch 1011` `domctl_lock` hang ([Advisory 37](02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md), [#11354](https://github.com/QubesOS/qubes-issues/issues/11354), PR [`qubes-vmm-xen#226`](https://github.com/QubesOS/qubes-vmm-xen/pull/226)):**
   - **Self-check (in `dom0`):** `xl list` (check highest `ID`; R4.3 caps non-reusable `domid`s at `32,751` per boot).
   - **Workaround:** Remove unprompted disposable-spawning rights from untrusted qubes via `qvm-prefs untrusted default_dispvm ""` or `* * untrusted @dispvm ask` in `/etc/qubes/policy.d/30-user.policy` (`qubes-policy-lint /etc/qubes/policy.d/30-user.policy`).
3. **Opt-in `qubes-yubikey-dom0`: an empty or malformed key unlocks `dom0` without the YubiKey ([Advisory 41](02-outside-threat-model-worth-fixing/41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md)):** when the YubiKey PAM file is used by the screen locker or LightDM, an empty, comment-only, malformed, odd-length or CRLF-edited `yk-secret-key.hex` lets anyone at the keyboard unlock without the YubiKey; if a YubiKey login password (`login-pass`) is set, that password is still needed (shown with Fedora 41/44 `pamtester` on the real package, not on a live `dom0`).
   - **Self-check (in `dom0`):** `rpm -q qubes-yubikey-dom0 2>/dev/null && grep -ls yubikey /etc/pam.d/*` lists the PAM files that use it. Then check the key the same way `yk-auth` reads it: `key=$(grep -v '^#' /etc/qubes/yk-keys/yk-secret-key.hex | tr -d ' \n'); printf '%s' "$key" | grep -Eqx '[0-9A-Fa-f]{40}' && echo 'key format OK' || echo 'AFFECTED: key empty or not 40 hex characters'` (this check was tested on sample key files only).
   - **Workaround:** Before enabling `pam_exec.so ... yk-auth` in `/etc/pam.d/`, ensure `yk-secret-key.hex` contains a valid 40-hex-character secret (no Windows line endings) and `chmod 600 /etc/qubes/yk-keys/*`. If the check prints `AFFECTED` while a PAM file includes `yubikey`, remove that `yubikey` line until the key is fixed.
   - **Verify:** the key check prints `key format OK`, and with the YubiKey unplugged a wrong password no longer unlocks the screen locker.
4. **Opt-in Qubes Windows Tools `OpenURL` / `OpenInVM` & local `SYSTEM` pipe ([Advisory 40](02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md), [#11362](https://github.com/QubesOS/qubes-issues/issues/11362)–[#11364](https://github.com/QubesOS/qubes-issues/issues/11364), PRs [`qubes-core-agent-windows#19`](https://github.com/QubesOS/qubes-core-agent-windows/pull/19)–[`#21`](https://github.com/QubesOS/qubes-core-agent-windows/pull/21) & [`qubes-windows-utils#11`](https://github.com/QubesOS/qubes-windows-utils/pull/11)):**
   - **Workaround (in `dom0`):** Treat each Windows qube as a single trust domain and add explicit `deny` rules for both named Windows qubes and any Windows disposable template (`@dispvm:<windows-dvm>`) in `/etc/qubes/policy.d/30-user.policy` until [`qwt-win64-upstream/`](../patches/verified/qwt-win64-upstream/README.md) / [`s7-windows-tools-pvdrivers/`](../patches/verified/saturation/s7-windows-tools-pvdrivers/) is installed (`qubes.OpenURL * @anyvm <windows-vm> deny`, `qubes.OpenURL * @anyvm @dispvm:<windows-dvm> deny`, `qubes.OpenInVM * @anyvm <windows-vm> deny`, `qubes.OpenInVM * @anyvm @dispvm:<windows-dvm> deny`).
   - **Also check (in `dom0`, read-only):** `for vm in $(qvm-ls --raw-list); do printf '%s: %s\n' "$vm" "$(qvm-prefs "$vm" default_dispvm 2>/dev/null)"; done`. The default policy allows `qubes.OpenURL`/`qubes.OpenInVM` to `@dispvm` without a prompt, so until the fix is installed no qube should have a Windows disposable template as its `default_dispvm`.

---

## 18. Post-saturation self-checks (December 2026)

**What this section covers.** Checks and workarounds for the six post-saturation advisories ([45](02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md)–[50](02-outside-threat-model-worth-fixing/50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md)). Since 8 December 2026 section 18.2 belongs to [`08-MEDIUM`](01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md), which moved to the threat-model folder. None of these issues has an official Qubes Security Bulletin. Only the workaround in section 18.2 was tested on a live Qubes system (Trace 42, run 5, on stock 4.3.18); none of the others was. Each subsection says what it rests on. Review record: [post-saturation verification ledger](../verification/verified-patches/post-saturation/README.md).

### 18.1 HVM qubes and the Xen IO-APIC crash

A compromised HVM qube — by default `sys-net` and `sys-usb`, plus Windows and other HVM qubes — can crash the whole computer through a bug in Xen's emulated IO-APIC (shown in an isolated nested Xen 4.19.6 test machine, not on a real Qubes `dom0`; rated HIGH as an upstream Xen denial of service, outside the QSB bar under Qubes' DoS policy; [Advisory 45](02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md)). PVH qubes cannot reach it.

**Am I affected?** (dom0, read-only)

```bash
xl info | grep -E '^xen_(version|major|minor|extra)'
for vm in $(qvm-ls --raw-list | grep -vx dom0); do
  [ "$(qvm-prefs "$vm" virt_mode 2>/dev/null)" = hvm ] && echo "HVM: $vm"
done
```

Every listed qube can reach the bug if its kernel is compromised.

**Workaround.** Qubes with PCI devices (`sys-net`, `sys-usb`) and Windows qubes must stay HVM; there is no run-time workaround for them. A Linux HVM qube without PCI devices that boots a Qubes-provided kernel can be switched to PVH, which has no emulated IO-APIC (by construction, not tested as a mitigation):

```bash
qvm-prefs <qube> virt_mode pvh     # then restart the qube
```

**Verify.** `qvm-prefs <qube> virt_mode` prints `pvh`. For the hypervisor fix itself there is no safe end-user test; check that the installed `xen-hypervisor` version is one that ships the fix (none does yet: the QSB-126 update `4.19.6-7` does not contain patch `0012`).

<a id="182-a-qube-hiding-its-window-title"></a>

### 18.2 A qube hiding its name and three sides of its window frame (`P4-01`)

**What breaks:** A compromised qube can make one of its own windows cover the `[qube-name]` text of its title bar and the coloured frame on its left, right and bottom sides; only a thin band in the qube's colour stays visible at the top of the window. Details: [`08-MEDIUM`](01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md). Shown live and lab-assisted on the default Xfce desktop with `qubes-gui-daemon` 4.3.18 and 4.3.20 ([Trace 42](../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt), 5 of 5 faulty on each stock build; repeated with the 4.3.20 binary in [Trace 43](../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), part B, 5 of 5). `qubes-gui-daemon` 4.3.20 (the QSB-128 update) does not fix it.

**Am I affected?** (dom0, read-only)

```bash
rpm -q qubes-gui-daemon
qvm-features dom0 gui-default-override-redirect || echo 'global default: not set (popups allowed)'
for vm in $(qvm-ls --raw-list | grep -vx dom0); do
  printf '%s: %s\n' "$vm" "$(qvm-features "$vm" gui-override-redirect 2>/dev/null || echo 'not set (follows the global default)')"
done
```

A qube is exposed unless its own line says `disabled`, or its line says "not set" and the global default is `disabled`. Both 4.3.18 and 4.3.20 were affected in the live test; no released `qubes-gui-daemon` has a fix (checked 8 December 2026).

**Workaround** (dom0):

```bash
qvm-features <qube> gui-override-redirect disabled
qvm-shutdown --wait <qube> && qvm-start <qube>
```

It applies from the next start of that qube's GUI daemon. Tested live twice, each time by running `qvm-start-daemon <qube>` on the running qube: with the installed 4.3.18 ([Trace 42](../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt), run 5) and with the `qubes-guid` from the signed 4.3.20 package ([Trace 43](../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), part B). Result: 0 of 5 faulty each time; with the same 4.3.20 binary and no setting, 5 of 5 faulty. A restart of the qube was not tested. The setting makes that qube's menus and tooltips ordinary windows.

How it works: `qvm-start-daemon` writes `override_redirect = "disabled";` into `/var/run/qubes/guid-conf.<xid>` and starts `qubes-guid` with `-C /var/run/qubes/guid-conf.<xid>`. It does not put the setting on the command line. Starting `qubes-guid` by hand with the long option `--override-redirect=disabled` had the same effect ([Trace 43](../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), run B3: 0 of 5); there is no short option.

Both tests were lab-assisted. In Trace 42 the monitor-layout call hung because the qube's GUI agent had been stopped for the test; it was killed by hand after 651 seconds, and the recording shows the pause. In Trace 43 the qube's monitor-layout service was replaced by a stub, so the call returned at once; the 4.3.20 binary was run from a temporary directory and `qvm-start-daemon` was pointed at it. (Sources: [Trace 42](../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt), run 5; [Trace 43](../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), part B.)

To set it for every qube that has no setting of its own: `qvm-features dom0 gui-default-override-redirect disabled`, then restart those qubes. This global form was read from `qvm-start-daemon`'s source (`qubesadmin/tools/qvm_start_daemon.py`: a qube without `gui-override-redirect` uses `gui-default-override-redirect` of its GUI qube, dom0 by default) and was not tested live.

**Verify** (dom0, after the restart):

```bash
qvm-features <qube> gui-override-redirect          # expected: disabled
grep override_redirect "/var/run/qubes/guid-conf.$(qvm-prefs <qube> xid)"
# expected: override_redirect = "disabled";
```

The second line is what Trace 42 shows for run 5 and Trace 43 for run B2. To undo once a `qubes-gui-daemon` release with the `08-MEDIUM` fix is installed (4.3.20 does not have it): `qvm-features --unset <qube> gui-override-redirect` (and `qvm-features --unset dom0 gui-default-override-redirect` if you set the global default).

Permanent fix: commit 1/2 of [`p4-gui-x11/`](../patches/verified/post-saturation/p4-gui-x11/README.md) — live before/after in Trace 42 (lab-assisted) on 4.3.18 and 4.3.20 builds; code review by two models. It needs a rebuilt `qubes-gui-daemon`.

### 18.3 Optional emulated devices of HVM qubes

Each HVM qube's QEMU 9.0.2 runs in its own stubdomain, and no test showed the fixed bugs reaching beyond it ([Advisory 46](02-outside-threat-model-worth-fixing/46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md)); a compromised `sys-net-dm` or `sys-usb-dm` is, however, the starting point for the stubdomain → Xen bugs in [`#11325`](01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md) and [Advisory 37](02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md). The default VGA, IDE controller and USB tablet devices are always present (the `lsi53c895a` SCSI controller is created too, but Linux HVMs unplug it at boot); the ones below are optional.

**Am I affected?** (dom0, read-only)

```bash
rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full
for vm in $(qvm-ls --raw-list | grep -vx dom0); do
  [ "$(qvm-prefs "$vm" virt_mode 2>/dev/null)" = hvm ] || continue
  printf '%s: audio-model=%s stubdom-qrexec=%s video-model=%s\n' "$vm" \
    "$(qvm-features "$vm" audio-model 2>/dev/null)" \
    "$(qvm-features "$vm" stubdom-qrexec 2>/dev/null)" \
    "$(qvm-features "$vm" video-model 2>/dev/null)"
done
```

**Workaround (by construction).** For untrusted HVM qubes: leave `video-model` unset (no `cirrus`), set `audio-model` only where audio is needed (it adds the HDA sound card and the xHCI USB controller), and do not attach CD/ISO images. A device that is not created cannot be attacked.

**Verify.** The loop above prints empty values for the features you removed.

### 18.4 DNS flows after a VPN or DNS change

When a NetVM's DNS servers change, Qubes replaces its DNS redirect rules, but a client that keeps one UDP socket or one TCP connection to port 53 can keep reaching the old resolver ([Advisory 49](02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md)). Clients that open a new socket per query are not affected. Such a client also kept getting answers after Qubes switched the DNS redirect to `drop` because no resolver was left. This was shown in Linux network namespaces with the real Qubes scripts and rules, not on a live Qubes system; a leak past a full-tunnel VPN to an ISP resolver was not demonstrated.

**Am I affected?** (in the NetVM or VPN qube, read-only)

```bash
sudo conntrack -L -p udp --dport 53 2>/dev/null | grep -E 'dst=10\.139\.1\.[12]'
sudo conntrack -L -p tcp --dport 53 2>/dev/null | grep -E 'dst=10\.139\.1\.[12]'
```

Entries whose reply side comes from your old DNS server after the change are stale.

**Workaround** (in the NetVM or VPN qube, right after the VPN connects or disconnects or the DNS servers change):

```bash
sudo /usr/lib/qubes/qubes-setup-dnat-to-ns || true
for ns in 10.139.1.1 10.139.1.2; do
  sudo conntrack -D -f ipv4 -p udp --dport 53 -d "$ns" 2>/dev/null || true
  sudo conntrack -D -f ipv4 -p tcp --dport 53 -d "$ns" 2>/dev/null || true
done
```

**Do not** edit `qubes-nmhook` to also react to the NetworkManager events `down`, `reapply` or `dns-change`: in a namespace replay that change made DNS go to the ISP's resolver when a WireGuard tunnel dropped, where unmodified Qubes gave no answer.

**Verify.** Run the "Am I affected?" commands again: no entry should have the old resolver on its reply side.

### 18.5 IPv6-off rules inside qubes

Because of a stale name check, qubes with IPv6 turned off load the normal IPv6 rules instead of the stricter "IPv6 disabled" set. The effect is small: IPv6 forwarding stays off and downstream qubes' IPv6 packets are dropped anyway ([Advisory 49](02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md)).

**Am I affected?** (in any qube, read-only)

```bash
sudo nft list tables | grep '^table ip6'
```

Only `table ip6 qubes` and no `table ip6 qbs-filter` means the IPv6-off rules are not in use.

**Workaround.** None recommended. Loading the IPv6-off file by hand would also block IPv6 inside a VPN tunnel the qube runs itself, and the proper fix belongs in the package (source fix: commit 1/2 of [`p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch`](../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch); not shipped yet). If you use the IPv6 kill-switch line from a forum VPN guide (`nft add rule ip6 qubes custom-forward …`), keep it: the fixed package keeps that chain.

### 18.6 Preloaded disposables are on by default on new installs

The installer pre-selects disposable preloading on machines with about 15 GB of RAM or more (`preload-dispvm-max` 1, or 2 from 32 GB), and in-place upgrades from 4.2 with `qubes-dist-upgrade` turn it on at stage 5 on machines with at least 15000 MiB. Both were read from the installer, Salt and upgrade sources (the upgrade was not run); the lab's first-boot `dom0` journal and the header of [Trace 41](../traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt) show `dom0` with `preload-dispvm-max` 1 and threshold 1500. While a disposable is waiting, tightening its template's firewall or tags does not reach it ([Advisory 49](02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md)).

**Check** (dom0): `qvm-features dom0 preload-dispvm-max`. **Workaround and verification:** the live-verified procedure in [section 10](#10-preloaded-disposables-keeping-old-firewall-and-qubesstartapp-long-app-ids).

### 18.7 USB detach reporting success after a failure

In `qubes.USBDetach` and `usb-import`, a shell `$?` mistake turns a failed status lookup into exit status `0` ([Advisory 50](02-outside-threat-model-worth-fixing/50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md)). As a result, `usb-import` — which runs in the receiving qube on every `qvm-usb attach` — can report a successful attach when the device never appeared, and the two-argument form of `qubes.USBDetach` can exit `0` without detaching the device. The normal `qvm-usb detach` from dom0 uses the one-argument form in `sys-usb` and is not affected. This was shown with tests of the real scripts, not on a live system; no wider security impact was demonstrated.

**Check** (in a qube that uses USB pass-through, read-only):

```bash
grep -n 'if ! port_status=' /etc/qubes-rpc/qubes.USBDetach /usr/lib/qubes/usb-import 2>/dev/null
```

Any output means the bug is present. **Workaround:** none needed; after an attach or a detach, confirm the result with `qvm-usb list` in dom0 (and, after an attach, with `lsusb` in the receiving qube).

### 18.8 Whonix gateway settings

The Whonix hardening in [Advisory 49](02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md) matters mainly for non-default modes and example profiles.

**Check** (in `sys-whonix`, read-only; expected output `0` for both):

```bash
sysctl net.ipv6.conf.all.accept_ra net.ipv6.conf.all.accept_redirects
```

**Workaround.** Keep these `security-misc` defaults; enable only the `onion-grater` example profiles (`/usr/share/doc/onion-grater-merger/examples/`) that you really need (`ls /etc/onion-grater-merger.d/ /usr/local/etc/onion-grater-merger.d/ 2>/dev/null` lists the enabled ones). If several workstations share one `sys-whonix` and use `40_cwtch`, `40_haveno` or `40_onionshare`, each of them can see the others' `.onion` addresses until the [`onion-grater` fix](../patches/verified/post-saturation/p6-qubesd-net-whonix/onion-grater-main.patch) is installed; give such workstations their own gateway. In the non-default `timesync-fail-closed` mode, do not rely on it to keep local users of `sys-whonix` away from Tor before clock sync until the [`whonix-firewall` fix](../patches/verified/post-saturation/p6-qubesd-net-whonix/whonix-firewall.patch) is installed (both by construction, not tested).

### 18.9 Re-run the repository's standalone `PC` / `RIP` and multi-step chain models

As a **normal (non-root) user**, you can re-run the repository's 31-lane standalone Program Counter (`PC` / `RIP` / `EIP`) and multi-step chain test suite on an x86-64 Linux workstation or disposable development qube (with `gcc`, `clang`, `binutils`, `python3`, `pytest`, `dash`, `libglib2.0-dev`, and `libjcat-dev`). This command verifies the repository's source-bound C/Python models, multi-hop chain checks, and static disassembly — it does not scan a running Qubes `dom0` installation ([Trace 46](../traces/46-pc-register-control-absence-and-boundary-proofs.txt), [Trace 47](../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt), [full proof ledger](../verification/pc-control-proofs/README.md)):

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/run_all_pc_proofs.py
```

**Expected output (`exit 0`):** Both `gcc` and `clang` (native `-O2` and `-fsanitize=address,undefined`) pass the **11-case** hardware `RIP` calibration selftest (`selftest_pc_guard.c`). All `31/31` suites (`failed=0`) report `PC_CONTROLLED = 0` across verified post-fix code paths, covering 17 per-issue suites, 9 multi-step chain suites (`lane-19`–`lane-27`), and 12 obscure mechanisms (`M1`–`M12`). Full guide and tool limits: [`reproducers/pc-control-proofs/README.md`](../reproducers/pc-control-proofs/README.md).

---

## 19. Whonix 18 & Kicksecure intra-qube `status-files` directory permissions (`setup-wizard-dist`)

In `setup-wizard-dist` (`3:13.4-1`, installed by default in `sys-whonix` and `anon-whonix`), `/var/cache/setup-dist/status-files` is created mode `0777` without the sticky bit (`+t`), and `/var/cache/setup-dist` is persisted across reboots by Qubes `bind-dirs` (`40_setup-dist.conf`). Without the sticky bit (`1777`), Linux's `fs.protected_symlinks=1` does not block root (`leaprun setup-dist-done`) from following a symlink planted by `user` inside that directory ([Advisory 51](02-outside-threat-model-worth-fixing/51-MEDIUM-whonix-kicksecure-setup-wizard-tor-control-panel-tb-starter-tb-updater-and-bindp.md); verified in a Debian 13 + `privleapd` container, not tested live in a Qubes VM).

**Am I affected?** (run inside `sys-whonix` and `anon-whonix`, read-only):

```bash
stat -c '%a %U:%G %n' /var/cache/setup-dist/status-files 2>/dev/null
```

`777 root:root` means affected; `1777 root:root` means mitigated.

**Workaround** (run as `root` inside `whonix-gateway-18`, `whonix-workstation-18`, `sys-whonix`, and any persistent Whonix AppVM):

```bash
chown --no-dereference root:root /var/cache/setup-dist/status-files
chmod 1777 /var/cache/setup-dist/status-files
```

**Verify:** Re-run `stat -c '%a %U:%G %n' /var/cache/setup-dist/status-files` — expected output: `1777 root:root /var/cache/setup-dist/status-files`. Permanent fix: [`expansion/e1-whonix-priv-browser/setup-wizard-dist.patch`](../patches/verified/expansion/e1-whonix-priv-browser/setup-wizard-dist.patch) (`postinst` + `tmpfiles.d`).
---

## 20. Opt-in Qubes ArchLinux TemplateVM shipped `pacman` master secret key: self-check & keyring rotation

Official published Qubes community ArchLinux template RPMs (`qubes-template-archlinux-4.3.0-202608190001` in R4.3 `templates-community-testing` and `qubes-template-archlinux-4.2.0-202309141139` in R4.2 `templates-community`) contain the build-time `Pacman Keyring Master Key <pacman@localhost>` secret key on their root disk because `arch-chroot-lite:91` omitted `"$1"` when calling `setup_volatile_secret_key_dir` ([Advisory 53](02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md); verified on the official PGP-signed R4.3 and R4.2 RPMs in an Arch container and booted under plain KVM across reboots and a 335-package `pacman -Syu`, not booted under Qubes). At runtime `/etc/fstab` mounts an empty `ramfs` over `/etc/pacman.d/gnupg/private-keys-v1.d`, which hides the underlying `.key` file from a direct `ls` (and on R4.2 under plain KVM that `ramfs` mount was absent in 8 of 11 boots; using a temporary bind mount of `/` checks the real disk either way).

**Am I affected?** (run as `root` inside your `archlinux` TemplateVM, plus any cloned Arch TemplateVM or StandaloneVM):

```bash
mkdir -p /mnt/root-check
mount --bind / /mnt/root-check
find /mnt/root-check/etc/pacman.d/gnupg/private-keys-v1.d -type f -size +0c ! -name README -ls
umount /mnt/root-check && rmdir /mnt/root-check
pacman-key --finger pacman@localhost
```

If `find` lists a non-empty `*.key` file (~3,789 bytes; on `4.3.0-202608190001`, `88F86644797BFA44B3B740C4E0B2C31590A66331.key` with fingerprint `3FF9 24EE A035 1AFC 5418  560C 1EFE B636 D533 71BA`), the template still trusts the publicly shipped build key.

**Workaround / Keyring Rotation** (run as `root` inside each `archlinux` TemplateVM, clone, and StandaloneVM):

```bash
gpgconf --homedir /etc/pacman.d/gnupg --kill all 2>/dev/null || true
if mountpoint -q /etc/pacman.d/gnupg/private-keys-v1.d; then
    umount /etc/pacman.d/gnupg/private-keys-v1.d
fi
chattr -R -i /etc/pacman.d/gnupg/private-keys-v1.d 2>/dev/null || true
shred -u /etc/pacman.d/gnupg/private-keys-v1.d/*.key 2>/dev/null || true
rm -rf /etc/pacman.d/gnupg

install -d -m 0755 /etc/pacman.d/gnupg
install -d -m 0000 /etc/pacman.d/gnupg/private-keys-v1.d
chattr +i /etc/pacman.d/gnupg/private-keys-v1.d
lsattr -d /etc/pacman.d/gnupg/private-keys-v1.d    # must show an "i" flag on disk
mount /etc/pacman.d/gnupg/private-keys-v1.d        # mounts the ramfs entry from /etc/fstab

pacman-key --init
pacman-key --add /usr/share/pacman/keyrings/qubesos-vm.gpg
pacman-key --populate archlinux qubesos-vm
gpgconf --homedir /etc/pacman.d/gnupg --kill all 2>/dev/null || true
pacman -Syu
```

*(Note: `pacman-key --populate` prints `gpg: error reading key: No public key` once or twice — that is normal. Run `pacman -Syu` before shutting down while the ephemeral master key is still in RAM, then shut down the TemplateVM with `poweroff` or `qvm-shutdown --wait archlinux` from `dom0` and restart any AppVMs based on it so the ephemeral key vanishes from RAM. On later boots, package signature checks work without any secret key; if a future `archlinux-keyring` package update prints `==> ERROR: There is no secret key available to sign with.`, run `mountpoint -q /etc/pacman.d/gnupg/private-keys-v1.d || mount /etc/pacman.d/gnupg/private-keys-v1.d && pacman-key --init && pacman-key --populate archlinux qubesos-vm` in that session before shutting down.)*

**Verify:**

```bash
mkdir -p /mnt/root-check && mount --bind / /mnt/root-check
find /mnt/root-check/etc/pacman.d/gnupg/private-keys-v1.d -type f -size +0c ! -name README | wc -l
umount /mnt/root-check && rmdir /mnt/root-check
pacman-key --list-keys "Qubes OS"
```

Expected: `0` key files on disk and `[  full  ]` trust on `Qubes OS 4.3 Archlinux Packages Signing Key` (`F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0`; or `E5001C1D49BE9129DEEC06284C6270146C463D90` on R4.2). Upstream tracking: [#11350](https://github.com/QubesOS/qubes-issues/issues/11350) and PGP-signed PR [`qubes-builder-archlinux#83`](https://github.com/QubesOS/qubes-builder-archlinux/pull/83); full template-builder patch: [`expansion/e4-qubes-extra/qubes-builder-archlinux.patch`](../patches/verified/expansion/e4-qubes-extra/qubes-builder-archlinux.patch).

---

## 21. User-created `sys-dns` qube (#13749) & no-template-edit VPN drop-ins (`50-sys-dns-fail-closed` & `50-vpn-fail-closed`)

> Tested live on Qubes OS 4.3.2 (`Trace 45` Round-2, [`45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt`](../traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt) ([`.cast`](../traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.cast))) and in 250+ Linux network-namespace model phases (`qubes-core-agent-linux` `v4.3.48`, IPv6 off and IPv6 on). Live: the guides' leaks, both files loaded at qube start (then uplink re-attach, resolver stop, `qubes-firewall` restart), and the `sys-dns` file loaded into a running qube with one open UDP DNS socket. Model only: the VPN file loaded into a running qube with open connections, both files keeping the qube's own and locally answered connections, and an invalid `VPN_IF` at qube start.
>
> **How `50-vpn-fail-closed` relates to `WORKAROUNDS.md` Section 8:** `WORKAROUNDS.md` Section 8 remains the primary two-layer VPN kill-switch procedure (template systemd unit `vpn-failclosed-killswitch.service` + 3-terminal persistent-UDP-socket leak test). [`50-vpn-fail-closed`](03-community-vpn-guides-leaks/reference/50-vpn-fail-closed) is the **no-template-modification variant** for `/rw/config/qubes-firewall.d/` inside an individual VPN AppVM (unless the qube uses `custom-persist`, in which case use `/etc/qubes/qubes-firewall.d/` in the template). Always use Section 8 Step 1's 3-terminal persistent-socket test to verify your setup.

---

### A. User-Created `sys-dns` Qube (`#13749`): Am I Affected, Fail-Closed Fix, and Verification

**What breaks.** Qubes Forum guide [#13749](https://forum.qubes-os.org/t/13749) (*"How to set up a `sys-dns` qube"*, first post) uses Qubes R4.1 `iptables -t nat ... PR-QBS` commands. On Qubes OS 4.2 and 4.3, `PR-QBS` no longer exists, while Qubes's `ip qubes dnat-dns` chain remains active and silently forwards every client DNS query to the upstream (ISP) resolver in cleartext. DNS lookups continue working, so there is no visible error. `nftables` replies that only rewrite `ip qubes dnat-dns` (such as post #119) work at boot, then silently revert to cleartext whenever `sys-dns`'s uplink is re-attached (`sys-net` restart or `netvm` change).

#### 1. Am I affected?

In **`sys-dns`**, run:

```sh
sudo nft list chain ip qubes dnat-dns
sudo nft list tables
```

If `ip qubes dnat-dns` shows `dnat to 10.139.x.x` or your upstream router/ISP IP (and you have no separate `dstnat - 10` redirect table), your `sys-dns` redirect is inactive or was overwritten. Confirm from **`sys-net`** while resolving a test name from a client qube behind `sys-dns`:

```sh
# Terminal 1 (in sys-net, replacing eth0 with your uplink from 'ip route show default'):
sudo tcpdump -nni eth0 port 53

# Terminal 2 (in a client qube behind sys-dns):
getent hosts sysdns-leak-check.example
```

If `sysdns-leak-check.example` appears on `sys-net`'s uplink in cleartext, your `sys-dns` qube is bypassing its local encrypting resolver.

#### 2. Fail-closed workaround (`50-sys-dns-fail-closed`)

1. Keep a firewall qube between `sys-dns` and your app qubes: **`sys-net` <- `sys-dns` <- `sys-firewall` <- app qubes** (the topology from guide #13749's first post). For any qube attached *directly* to `sys-dns`, per-qube `qvm-firewall` rules without a `dns` line will no longer block DNS because redirected queries are answered locally inside `sys-dns` before `forward`; keeping `sys-firewall` downstream preserves per-qube DNS blocking.
2. In **`sys-dns`** (or its DVM template if `sys-dns` is a named DisposableVM; if `custom-persist` is enabled, install in `/etc/qubes/qubes-firewall.d/` of the template instead), remove the old `iptables` / `dnat-dns` lines from `/rw/config/rc.local`, ensure your encrypting resolver listens on `127.0.0.1:53` (e.g. `dnscrypt-proxy` `listen_addresses = ['127.0.0.1:53']`), install [`50-sys-dns-fail-closed`](03-community-vpn-guides-leaks/reference/50-sys-dns-fail-closed) as `/rw/config/qubes-firewall.d/50-sys-dns-fail-closed`, make it executable, and **restart `sys-dns`**:

```sh
sudo install -d -m 0755 /rw/config/qubes-firewall.d
sudo install -m 0755 50-sys-dns-fail-closed /rw/config/qubes-firewall.d/50-sys-dns-fail-closed
```

Then in **`dom0`**, restart `sys-dns` (`qvm-shutdown --wait sys-dns && qvm-start sys-dns`). Restarting loads the rules via `qubes-firewall` *before* `qubes-network` enables IP forwarding (avoiding `/rw/config/rc.local`'s early-boot forwarding window). If you cannot restart immediately, execute `sudo /rw/config/qubes-firewall.d/50-sys-dns-fail-closed` in `sys-dns`: Round-2 `50-sys-dns-fail-closed` then forgets existing forwarded port-53 connections (shown live for one open UDP socket, otherwise in the model) and keeps port-53 connections that `sys-dns`'s local resolver already answers (model).

#### 3. Verify after the fix

In **`sys-dns`**:

```sh
sudo nft list table inet sysdns-failclosed     # must show redirect_dns (dnat ip to 127.0.0.1:53) and drop_forwarded_dns
sudo nft list chain ip qubes custom-input      # must show comment "sysdns-failclosed"
```

Repeat the `tcpdump -nni eth0 port 53` check in `sys-net` while querying from a downstream qube (including a direct query `dig @<public-ip> example.com`, after re-attaching `sys-dns` to `sys-net`, and after stopping `dnscrypt-proxy` to verify lookups fail closed): **`0` cleartext DNS packets** from downstream qubes should leave `sys-net`. (Note: `dnscrypt-proxy` itself may send its own configured bootstrap queries from `sys-dns` at daemon startup if bootstrap resolvers use UDP/53.)

---

### B. No-Template-Edit VPN Kill-Switch Drop-In (`50-vpn-fail-closed`)

Pair **both** layers below (and test with the 3-terminal persistent-socket procedure in `WORKAROUNDS.md` Section 8 Step 1):

1. **Layer 1 (`dom0`, with the VPN qube shut down first because `qvm-firewall reset` briefly allows all traffic):**

```sh
qvm-shutdown --wait <vpn-qube>
qvm-firewall <vpn-qube> reset
qvm-firewall <vpn-qube> add accept dst4=<server-ip>/32 proto=udp dstports=<port>
qvm-firewall <vpn-qube> del --rule-no 0
qvm-firewall <vpn-qube> list     # verify: ONLY your VPN server line; NO 'dns' line and NO 'icmp' line
```

2. **Layer 2 (inside `<vpn-qube>`, no template edit required unless `custom-persist` is enabled):**
   Copy [`50-vpn-fail-closed`](03-community-vpn-guides-leaks/reference/50-vpn-fail-closed) to `/rw/config/qubes-firewall.d/50-vpn-fail-closed` (`chmod 0755`), set `VPN_IF` to the **actual kernel tunnel interface name shown by `ip link`** (`wg0`, `tun0`, `wg*`, etc. — **at most 15 characters**, never the human-readable VPN profile name), and **restart `<vpn-qube>`** (or run `sudo systemctl restart qubes-firewall`; that was run live with new connections only. For connections that are already open at that moment there is a model result only: the file then forgets existing forwarded connections so they cannot keep using Qubes's `qubes-accel` fast path, keeps the VPN client's own connection to its server, and leaves stage-1 `inet vpn-failclosed-guard` blocking all client forwarding if `nft` rejects `VPN_IF`. Forgetting takes about one second per 200 open connections to different hosts, and those connections can still send during that time).

3. **Verify inside `<vpn-qube>` AND in `sys-net`:**

```sh
# Inside <vpn-qube> (proves the in-qube layer loaded; 0 packets in sys-net alone could just be the dom0 rule!):
sudo nft list table inet vpn-failclosed        # must print chain tunnel_only with both iifgroup 2 / oifgroup 2 drop rules
```

Then run `WORKAROUNDS.md` Section 8 Step 1 (keep a continuous UDP socket sending in the client qube while disconnecting the VPN tunnel and watching `tcpdump -nni <uplink>` in `sys-net`): expect **`0` leaked packets**.
---

## 22. Third-party Wyng encrypted backups (`wyng-backup` & `wyng-util-qubes`): plaintext archive swap self-check

If you use the third-party community tool **Wyng** (`codeberg.org/tasket/wyng-backup` `v0.8.1` or `09alpha`, optionally with `wyng-util-qubes` in `dom0`) to store **encrypted** backups on an untrusted remote VM or server, stock Wyng exits `0` if the remote storage replaces your encrypted archive with an unencrypted (`ci = 00`) archive carrying a different UUID — restoring forged data on `receive` and writing your next `send` backup in cleartext without asking for a passphrase, with only a single `Un-encrypted archive` console line ([Advisory 55](02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md); proven with the real Wyng CLI on loop-mounted Btrfs in private namespaces, not run on a live Qubes `dom0`).

**Am I affected / Pre-operation verification (until patched):**
1. Check your installed Wyng local cache headers in `dom0` (read-only):

```bash
head -n 3 /var/lib/wyng/a_*/archive.ini 2>/dev/null
```

Encrypted archives show a non-zero cipher code (such as `ci = 35` or `ci = 32` beneath `[WYNG03]`/`[WYNG04]`), whereas `ci = 00` means unencrypted.
2. Before running `wyng receive`, `wyng send`, or `wyng-util-qubes backup`/`restore` against an untrusted remote destination without [`tasket__wyng-backup.patch`](../patches/verified/expansion/c1-top-community/tasket__wyng-backup.patch) (or [`tasket__wyng-backup-09alpha.patch`](../patches/verified/expansion/c1-top-community/tasket__wyng-backup-09alpha.patch)), run `wyng arch-check --dest=<URL>` or `wyng list --dest=<URL>` interactively and **verify it prompts for your passphrase and never prints `Un-encrypted archive`**, and keep a consistent `--dest=<URL>` spelling across runs.
3. **Permanent fix:** Apply [`tasket__wyng-backup.patch`](../patches/verified/expansion/c1-top-community/tasket__wyng-backup.patch) + [`tasket__wyng-util-qubes.patch`](../patches/verified/expansion/c1-top-community/tasket__wyng-util-qubes.patch) (or the `-09alpha` / `-10alpha` patches for Codeberg's development branches), after which any remote swap to an unencrypted `ci = 00` archive aborts with exit code `3` (`AuthenticationError: Encrypted cache, not present on remote!`).

---

## 23. Opt-in `split-gpg2` RSA Signing-Subkey `PKDECRYPT` Check, Whonix `anon-timezone`, & Mirage OpenBSD-Flip `pf.conf` (10 December 2026)

1. **Opt-in `qubes-app-linux-split-gpg2` RSA `[S]` subkey `PKDECRYPT` signature bypass ([Advisory 58](02-outside-threat-model-worth-fixing/58-HIGH-OPTIN-split-gpg2-rsa-pkdecrypt-signing-subkey-bypass.md), [#11366](https://github.com/QubesOS/qubes-issues/issues/11366), PR [`qubes-app-linux-split-gpg2#43`](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43)):**
   - **Self-check (in your `split-gpg2` vault qube, read-only):** `gpg --list-secret-keys --with-colons | awk -F: '($1=="sec"||$1=="ssb") && ($3==1||$4==1) && $12 ~ /s/ {print "RSA signing key:", $5, $12}'`
   - **Immediate workaround:** Set `pkdecrypt_autoaccept = no` in `qubes-split-gpg2.conf` inside the vault qube and verify the subkey fingerprint before approving decryption prompts until [`qubes-app-linux-split-gpg2#43`](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43) is installed (Ed25519 keys are unaffected).
2. **Whonix `dom0` timezone exposure in `/qubes-timezone` ([#11308](https://github.com/QubesOS/qubes-issues/issues/11308), PR [`qubes-core-admin-addon-whonix#32`](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/32), [Trace 54](../traces/54-live-dom0-11308-whonix-anon-timezone-and-gtk-utils-clipboard.txt)):**
   - **Self-check (in `dom0`):** `qvm-features whonix-workstation-18 anon-timezone && qvm-features whonix-gateway-18 anon-timezone`
   - **Immediate workaround (in `dom0`):** `qvm-features whonix-workstation-18 anon-timezone 1 && qvm-features whonix-gateway-18 anon-timezone 1`, then restart running Whonix qubes and verify `qubesdb-read /qubes-timezone` exits non-zero inside `anon-whonix`.
3. **Mirage Firewall OpenBSD-flip (`AppVMs -> qubes-mirage-firewall <- OpenBSD`, [`docs/mirage-firewall-openbsd-flip-audit.md`](../docs/mirage-firewall-openbsd-flip-audit.md)):**
   - Do not rely on `action=drop dsthost=<domain>` rules on unpatched Mirage in the OpenBSD flip (they fail open until [`07-qubes-mirage-firewall-v2-openbsd-flip-and-dns-fail-closed.diff`](../patches/verified/full-tcb-20261210/07-qubes-mirage-firewall-v2-openbsd-flip-and-dns-fail-closed.diff) is built in), and add `block in quick on $int_if to { ($int_if), ($ext_if), 127.0.0.0/8 }` in OpenBSD's `/etc/pf.conf` so AppVMs cannot reach services listening on OpenBSD itself.

---

## 24. Bare-metal microphone detach check (`#11368`), opt-in GuiVM `ask` scope (`#11367`), `qubes-core-wg`, Devuan 6, & `30-sys-audio.policy` (11 December 2026)

1. Detached-qube live microphone capture ([`05-HIGH`](01-in-qubes-threat-model-qsb/05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping.md), [#11368](https://github.com/QubesOS/qubes-issues/issues/11368), PGP-signed PR [`qubes-gui-daemon#198`](https://github.com/QubesOS/qubes-gui-daemon/pull/198), bare-metal [Trace 57](../traces/57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt)).

   Am I affected? Run this read-only check in `dom0` after detaching `dom0:mic`:

   ```sh
   for vm in $(qvm-ls --running --raw-list); do
     [ "$vm" = "dom0" ] && continue
     printf "%s: config=%s active_stream=%s\n" "$vm" \
       "$(qubesdb-read -d dom0 "/audio-input-config/$vm" 2>/dev/null || echo -)" \
       "$(qubesdb-read -d dom0 "/audio-input/$vm" 2>/dev/null || echo -)"
   done
   ```

   If `config=0` while `active_stream=1`, that qube's `pacat-simple-vchan` still holds an active PipeWire capture stream. Restart that qube's audio daemon in `dom0` and verify `/audio-input/<qube>` returns `0` (or non-existent):

   ```sh
   pkill -f "pacat-simple-vchan.* <qube>$"
   qvm-start-daemon <qube>
   qubesdb-read -d dom0 "/audio-input/<qube>"
   ```

   Keep the hardware microphone muted in `dom0` (`wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 1`) when not speaking, until [`01-qubes-gui-daemon-pacat-mic-detach.diff`](../patches/verified/baremetal-and-community-20261211/01-qubes-gui-daemon-pacat-mic-detach.diff) (PR `#198`) is installed.

2. Opt-in non-`dom0` GuiVM (`sys-gui` / `sys-gui-gpu`) `ask` target scope ([`20-MEDIUM-OPTIN`](02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md), [#11367](https://github.com/QubesOS/qubes-issues/issues/11367), bare-metal [Trace 59](../traces/59-baremetal-track04-gui-mfndump-and-sysgui-h02.txt)). **Not a bug: intended behaviour.** marmarek closed `#11367` on 11 December 2026: the prompt should include every target the policy allows, and you limit it by writing a narrower policy. PR `qubes-core-qrexec#260` was closed.

   Check in `dom0` with `qvm-ls -O NAME,GUIVM | grep -Ev '^(NAME|dom0)\b|\bdom0$'`. If you use a non-`dom0` GuiVM, write `ask` rules whose targets are only the qubes that GuiVM should handle, for example `<service> * @tag:guivm-sys-gui @tag:guivm-sys-gui ask`, instead of `@anyvm @anyvm ask`. You can also add explicit `deny` rules such as `* * @tag:guivm-sys-gui vault deny` in `/etc/qubes/policy.d/30-guivm-protect-vault.policy` for `dom0`-managed high-trust qubes. Do not install the closed PR's diff.

3. Community `qubes-core-wg` WireGuard `.conf` `DNS =` check ([`docs/community-qubes-core-wg-audit.md`](../docs/community-qubes-core-wg-audit.md), [Trace 60](../traces/60-baremetal-qubes-core-wg-v2-pvh-dns-conntrack-injection.txt)).

   Before running `mkvpn.sh`, verify every `.conf` `DNS =` line contains only comma-separated IPv4 literals (no tabs, `;`, or `#`), inspect `nft list chain inet qvpn dns` on any running gateway, and rebuild with [`04-qubes-core-wg-hardening-v2.diff`](../patches/verified/baremetal-and-community-20261211/04-qubes-core-wg-hardening-v2.diff).

4. Community Devuan 6 (`excalibur`) OpenRC TemplateVM hardening ([`docs/community-devuan-template-audit.md`](../docs/community-devuan-template-audit.md), [Trace 62](../traces/62-baremetal-devuan6-openrc-template-audit-and-hardening.txt)).

   Check `passwd -S root user` (must show `L`, not `P`) and `findmnt -no OPTIONS /rw /home` (`/rw` needs `nodev`, `/home` needs `nosuid,nodev`). Run [`07-devuan-harden-existing-template.sh`](../patches/verified/baremetal-and-community-20261211/07-devuan-harden-existing-template.sh) as `root` inside the Devuan TemplateVM, shut down the template, and restart derived qubes.

5. Forum "Audio qube" (`sys-audio`) `qrexec` policy & OpenBSD 7.6 `unbound.conf` ([`docs/community-forum-audio-qube-policy-audit.md`](../docs/community-forum-audio-qube-policy-audit.md), [`docs/mirage-firewall-openbsd-flip-audit.md`](../docs/mirage-firewall-openbsd-flip-audit.md)).

   For `sys-audio`, confirm `qvm-prefs sys-audio netvm ''`, clear `audiovm` on `sys-net`, `sys-firewall`, `sys-whonix`, `sys-usb`, and `vault`, and deploy `/etc/qubes/policy.d/30-sys-audio.policy` (`+` instead of `*` on `@adminvm`, `+domain-spawn` omitted, `GetAll` denied). For OpenBSD 7.6 in the Mirage OpenBSD-flip topology ([Trace 61](../traces/61-baremetal-mirage-v2full-idle-cpu-and-openbsd-flip-239.txt)), add `access-control: <mirage_ip>/32 allow` to `/var/unbound/etc/unbound.conf` so `rdr-to 127.0.0.1` DNS queries from Mirage are not answered `REFUSED`.

## 25. Self-checks for the 14 December findings

Each finding below was tested in a nested Qubes OS 4.3.2 lab under KVM (KSM on at the host) before the fix, with it, and with it removed again, and the workarounds were run there too. The fixes are open pull requests, so until they ship, these checks and workarounds are what you can do. Commands run in **dom0** unless the text names another qube. The findings are summarised in [README section 1c](../README.md#1c-new-security-findings-sent-on-14-december).

### 25.1 qubesctl and a restored disp-mgmt qube

Applies to you if you restored a backup you don't fully trust with `qvm-backup-restore --paranoid-mode` and you use `qubesctl` (Salt) for your qubes. Before the fix, `qubesctl` uses any existing qube named `disp-mgmt-<target>` as the management disposable for `<target>` and gives it root there ([qubes-issues#11412](https://github.com/QubesOS/qubes-issues/issues/11412), PR [qubes-mgmt-salt#50](https://github.com/QubesOS/qubes-mgmt-salt/pull/50), [proof](../proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md)).

Am I affected? `qubesctl` creates its management disposable for one run and removes it afterwards, so no qube with such a name should exist while `qubesctl` isn't running:

```sh
qvm-ls --raw-list | grep '^disp-mgmt-'
```

Workaround: if this prints a name and no `qubesctl` run is in progress, look at that qube and remove it before the next `qubesctl` run:

```sh
qvm-remove <name>
```

Verify: the check prints nothing. With the fix installed, every run creates a disposable named `disp-mgmt-` plus the first 12 characters of the target and 8 random hex digits, and removes it when the run ends; `journalctl -u qubesd | grep disp-mgmt` shows the names it used.

### 25.2 LVM devices file on upgraded and Btrfs installs

Applies to you if your system was upgraded in place from R4.2 with `qubes-dist-upgrade` and uses ephemeral volatile volumes (a pool option that is off by default) or a file-backed pool, or if you installed R4.3 on Btrfs and later added an LVM pool on another disk ([qubes-issues#11413](https://github.com/QubesOS/qubes-issues/issues/11413), PR [qubes-dist-upgrade#26](https://github.com/QubesOS/qubes-dist-upgrade/pull/26), proofs for [upgrades](../proofs/QubesOS__qubes-dist-upgrade__r43-lvm-devices-file/README.md) and [Btrfs installs](../proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/README.md)). R4.3 keeps dom0's LVM away from disks that qubes write with the devices file `/etc/lvm/devices/system.devices`. In both cases the tests showed a compromised qube stopping dom0 from starting or creating qubes in an LVM pool; nothing beyond that denial of service was shown. For file-backed pools on upgraded systems only the upgrade's import code was run, not a whole upgrade.

Am I affected, on a system upgraded from R4.2?

```sh
sudo grep -E "@crypt|IDTYPE=loop_file" /etc/lvm/devices/system.devices
```

No output means that no qube's ephemeral volatile volume and no loop-backed volume is listed. Workaround: remove each listed entry with `lvmdevices --deldev` and the `DEVNAME=` value of its line, for example:

```sh
sudo lvmdevices --deldev /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
```

This was tested with the qube running and with it shut down. Afterwards the qube's volume groups had no effect, and the entry didn't come back when the qube restarted and wrote its header again. Verify: the check above prints nothing.

Am I affected, on a Btrfs install (or any install without LVM) that later got an LVM pool?

```sh
ls -l /etc/lvm/devices/system.devices
sudo pvs
```

If the file doesn't exist and `pvs` lists the physical volume of your added pool, add that volume to a new devices file. This was tested as a repair on a system that already had the pool, and right before and right after `pvcreate` when adding a pool:

```sh
sudo lvmdevices --adddev /dev/mapper/luks-<uuid>
```

Verify: `sudo cat /etc/lvm/devices/system.devices` lists only that volume, and qubes in the pool start again. Don't create the file with `touch`: `lvmdevices --check` then reports `Updates needed for devices file` and returns 5.

### 25.3 Changing the net qube of a running HVM

Applies to you if you run HVM qubes whose OS has no Xen PV network driver, most commonly Windows without the Qubes Windows Tools network driver (PR [qubes-core-admin#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029), user report `qubes-issues#6829`, [proof](../proofs/QubesOS__qubes-core-admin__hvm-stubdom-netvm-change-v2/README.md)). After you change such a running qube's `netvm`, even to none, its traffic keeps going through the old net qube while Qubes shows the new value. The same happens when you change `default_netvm` while such a qube runs on the default net qube.

Workaround: shut the qube down before you change its net qube, and start it again afterwards. In the test, its packets then arrived only in the new net qube:

```sh
qvm-shutdown --wait <qube>
qvm-prefs <qube> netvm <new-net-qube>
qvm-start <qube>
```

Shut such qubes down before you change `default_netvm` too; that order was not run as a separate test. Verify: `qvm-prefs <qube> ip` in dom0 gives the qube's address, and in the old net qube `sudo tcpdump -ni any src host <address>` shows no packets from it after the restart.

### 25.4 RemoteVM calls sent to another RemoteVM

Applies to you only if you set up RemoteVMs by hand and one relay qube serves two or more of them (PR [qubes-core-qrexec#263](https://github.com/QubesOS/qubes-core-qrexec/pull/263), user report `qubes-issues#10914`, [proof](../proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/README.md), [live verdicts](../proofs/advisory-20-remotevm-dispvm-live-verdicts/README.md)). A qube that may reach one RemoteVM through an `ask` prompt or an `allow target=` redirect can name another RemoteVM behind the same relay, and the call goes there.

Am I affected?

```sh
qvm-ls --raw-data --fields NAME,CLASS | grep RemoteVM
```

No output means no RemoteVM exists and nothing here applies.

Workaround (both parts were checked live on the official package): on the calling system, add an explicit `deny` rule for each RemoteVM that a qube must not reach, in a policy file that comes before the stock rules, for example `qubes.Filecopy * work other-remote deny` in `/etc/qubes/policy.d/30-user.policy`. A deny for the target the caller names is honoured. On the receiving system, allow each remote caller only for the qubes it may reach.

Verify: once the fix is installed, the proof folder's `rerun-kit/repro-run.sh` prints `RESULT: PASS`. Run `repro-setup.sh` before it and `repro-cleanup.sh` after it; the kit creates and removes its own `rvtest-*` qubes and policy file.
