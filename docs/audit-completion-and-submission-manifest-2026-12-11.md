# Audit completion and submission manifest, 11 December 2026

This page lists what the 11 December 2026 pass covered, the final verdict on every claim after hostile re-review, and every patch that is ready to go upstream, grouped by repository. Where a re-review revised a patch, only the `v2` is published. Claims the review refuted are listed as refuted, not dropped silently.

Nothing in this pass met the Qubes security bulletin bar beyond what folder `01` already holds. The new reports are [`59`](../advisories/02-outside-threat-model-worth-fixing/59-HIGH-SIBLING-linuxboot-heads-boot-media-eval-cpio-and-restricted-boot.md), [`60`](../advisories/02-outside-threat-model-worth-fixing/60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md), [`61`](../advisories/02-outside-threat-model-worth-fixing/61-MEDIUM-core-qubes-getdate-gntalloc-backup-usb-proxy-qvc-and-aem.md) and [`62`](../advisories/02-outside-threat-model-worth-fixing/62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible.md) in folder `02`, plus bare-metal [Traces 63 to 65](../traces/README.md).

## Evidence tiers used below

| Tier | Meaning |
|---|---|
| Bare metal | Live run on a bare-metal Qubes OS 4.3.2 host (`xen-hypervisor-4.19.6-7.fc41`), with a pre-fix and post-fix half unless noted |
| Harness | Real upstream code built or imported into a test harness (unit tests, ASan/UBSan, Miri, qtest, shim modules) |
| Container | Real tools in a Linux container or network namespace on the lab host |
| Source | Code reading only |

## Final verdicts

### Bare-metal proofs

| Item | Verdict | Tier | Where |
|---|---|---|---|
| `qubes-core-wg` v2: IPv6 frames on the uplink | Closed. All 8 IPv6 frames came from the upstream qube's MAC, 0 from the gateway. | Bare metal, post-fix only | [Trace 63](../traces/63-baremetal-qcwg-v2-raw-mac-ipv6-attribution.txt), [audit](community-qubes-core-wg-audit.md), upstream [`James333666999/qubes-core-wg#1`](https://github.com/James333666999/qubes-core-wg/issues/1) |
| Devuan 6 `sys-firewall` with `qubes-firewall` stopped | 5 of 5 leaked before, 0 of 5 after; `/rw` `nodev` live. The test stopped the daemon; the boot race still did not reproduce. | Bare metal | [Trace 64](../traces/64-baremetal-devuan6-sys-firewall-failopen-and-fix.txt), [audit](community-devuan-template-audit.md) |
| Real OpenBSD 7.6 HVM behind Mirage `v2_full` | 0 of 5 blocked, 3 of 3 allowed, resolvable `dsthost=` | Bare metal, post-fix only | [Trace 65](../traces/65-baremetal-openbsd76-hvm-mirage-v2full-flip.txt), [audit](mirage-firewall-openbsd-flip-audit.md) |

### Firmware and Xen tools

| Item | Verdict | Tier |
|---|---|---|
| Heads: boot config and ISO name reach `eval` and `sed` as root | Confirmed HIGH for Heads users who boot external media | Harness (3 shells, real Heads BusyBox) |
| Heads: BusyBox `cpio` `../` overwrite of Heads scripts | Confirmed | Harness |
| Heads: Restricted Boot boots unsigned ISOs | Confirmed (first pass claimed it was blocked) | Source and harness |
| C `xenstored` `send_event()` stall (about 30 s per commit) | Confirmed MEDIUM, availability | Harness at `-O2` |
| C `xenstored` watch-event and transaction heap growth | Downgraded; bounded by quotas | Harness |
| C `xenstored` recycled-domid permissions, `DOMID_ANY` NULL dereference, `ignore_connection()` | Downgraded; not reachable across a boundary in practice | Harness |
| XSA-514 follow-up: missing `pad` in live-update watch record | Confirmed MEDIUM, upstream 4.22 and `staging` only | Harness |
| `xenconsoled` guest log fills dom0 `/` | Confirmed MEDIUM, availability | Harness plus read-only dom0 config check |
| `oxenstored` history pinned by an open transaction | **Refuted** under the default configuration (upstream `864a269682` trims every 50 ms) | Harness with the real engine |

### Qubes core and dom0 tools

| Item | Verdict | Tier |
|---|---|---|
| `qubes.GetDate` stall exhausts dom0 grant pages | Confirmed MEDIUM, needs a compromised clock qube | Source, unit tests, read-only dom0 |
| dom0 `xen_gntalloc` limit 1024 | Confirmed (hardening for the above) | Live dom0 read-only, `kmod` test |
| QubesDB freed-memory residue | Confirmed as hygiene; no dom0 memory corruption shown | Harness |
| Clipboard harness against upstream `v4.3.20` and `main` | `main` 10 of 15, `v4.3.20` 8 of 13 applicable; one-hour-late reply still accepted | Harness ([`04-MEDIUM`](../advisories/02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md)) |
| `pacat-simple-vchan` older defects on `main` and PR `#198` | Still present (6 of 6 sanitizer modes fail on both) | Harness |
| QEMU stubdomain GUI log flood | Confirmed, contained to the qube's own stubdomain | qtest |
| Backup restore: `tar` errors, verify-only, `scrypt`, `qubes.xml` | Reliability; `scrypt` downgraded to LOW | Harness, full test suite |
| Device-name Pango markup | Cosmetic spoofing | Harness |
| `usb-proxy` attached-backend regression | Functional, `main` only | Harness |
| `CheckWithTemplate*` `+options` | Downgraded, `main` only | Harness |
| `qubes-video-companion` port id and QubesDB parsing | Downgraded | Harness |
| `qubes-builder-rpm` Chrome repo | Functional, no security impact | Container, official image |
| Anti Evil Maid label path traversal | Confirmed MEDIUM; other AEM items downgraded or refuted | Container simulation |
| `qubes-builderv2` buildinfo names | Downgraded to hardening | Container |
| `sys-gui` Salt password | `123456` downgraded to hardening; `rc.local` leak **refuted** | Container |
| `securedrop-workstation` key and USB path | Security claim **refuted**; space-in-label bug confirmed | Container |
| `qubes-core-admin-addon-whonix#32` CI failures | **Refuted** as a PR regression; the same four jobs fail on `main` | CI logs, `pylint` |
| XenStore ACLs and dom0 consumers | No new cross-boundary flaw; 1,143 guest-writable records mapped, 0 world-writable | Live dom0 read-only |

### Sibling and community projects

| Item | Verdict | Tier |
|---|---|---|
| Alpine `git-remote-qubes` qrexec argument removed | Confirmed HIGH | Container |
| Alpine builder `--allow-untrusted` over HTTP | Confirmed HIGH | Container |
| Alpine `qubes-vm-core` OpenRC firewall and proxy | Confirmed MEDIUM (roles unsupported upstream) | Container |
| Alpine input proxy | Downgraded, functional | Container |
| Gentoo builder clearsign bypass | Confirmed | Container with real Gentoo files |
| Gentoo `qubes.eclass` tag check | Confirmed, rollback only | Container with real signed tags |
| `gentoo-minimal` firewall fail-open | **Refuted**; it fails closed | Source |
| Wayland GUI agent clipboard | Bug confirmed, impact downgraded (not shipped) | Harness |
| Legacy Mini-OS stubdomain (R4.1) | Downgraded, end of life | Harness |
| `onion-grater` cross-qube onion control | Confirmed MEDIUM with opt-in profiles; `HS_DESC` still open | Harness |
| Whonix Workstation IPv6 non-TCP | Downgraded to hardening | Network namespaces |
| `privleap` `StreamStdin` | Downgraded to hardening | Harness |
| `qubes-whonix` `replace-ips` | Downgraded | Harness |
| `kloak` environment file | Downgraded | Harness, AppArmor enforce test |
| `open-link-confirmation` option injection | Downgraded; Qubes `qvm-open-in-dvm` claim **refuted** | Container with real browsers |
| `rust-vmm` lazy grant memory safety | Confirmed MEDIUM | Native tests, Miri |
| `vhost`, `rust-vmm-xen` | Clean, hardening | Source |
| `qubes-vhost-frontend` (formerly `xen-vhost-frontend`) "no cross-guest impact" | **Refuted as stated**: re-checked on 12 December 2026, three availability-only bugs (guest MMIO writes panic the guest's own I/O thread; one guest can stop device add and remove for all guests; device event channel unbound after setup). Unreleased preview code; no Qubes OS 4.3 user affected; not sent until the preview is public ([advisory 62](../advisories/02-outside-threat-model-worth-fixing/62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible.md#refuted-and-downgraded-claims)) | Harness |
| `mirage-qubes` frame and clipboard | Downgraded | Shim harness |
| `qubes-mirage-firewall` unseeded RNG | Downgraded to hardening | Source |
| `qubes-miragevpn` fragments | Downgraded, functional | Shim harness |
| `qubes-mirage-dnshole` anti-spoofing | Confirmed MEDIUM, source only; NAT-cache bypass downgraded | Shim harness |
| `qubes-mirage-ssh-agent` key control | **Refuted**; the agent doesn't work on Qubes 4.1 or later | Shim harness |
| quBSD jail to host command execution | Confirmed HIGH | Shell and C harnesses |
| qusal WireGuard `Endpoint` to dom0 firewall | Confirmed HIGH | Harness, network namespace |
| qusal SSH agent | Confirmed MEDIUM | Harness |
| ansible-qubes length fields | Confirmed (memory exhaustion of the control qube) | Harness |

## Ready patches by repository

All files are in [`patches/verified/ecosystem-xenstored-20261211/`](../patches/verified/ecosystem-xenstored-20261211/README.md), checked by its `SHA256SUMS.txt`.

| Upstream repository | Files | How to submit |
|---|---|---|
| `linuxboot/heads` | `01`, `02` | GitHub PR |
| `xen.git` (`xen-devel`) | `03` to `08` (RFC series), `11` | Mail as `[RFC PATCH]` without `Signed-off-by:`, asking a maintainer to take it over. Split `03` first. |
| `QubesOS/qubes-vmm-xen` | `09`, `10` | As Qubes `patch-*` files on `4.19.6-7` |
| `QubesOS/qubes-core-qubesdb` | `12`, PR queue `10` | GitHub PR |
| `QubesOS/qubes-core-admin` | `13`, `18`, PR queue `04`, `05` | GitHub PR |
| `QubesOS/qubes-core-admin-linux` | `14` | GitHub PR |
| `QubesOS/qubes-core-admin-client` | `15`, PR queue `01` | GitHub PR |
| `QubesOS/qubes-desktop-linux-manager` | `16` | GitHub PR (reference the closed `#236`) |
| `QubesOS/qubes-app-linux-usb-proxy` | `17` | GitHub PR |
| `QubesOS/qubes-video-companion` | `19`, `20` | GitHub PR |
| `QubesOS/qubes-builder-rpm` | `21` | GitHub PR |
| `QubesOS/qubes-vmm-xen-stubdom-linux` | `22` | GitHub PR, on top of the R4.3 GUI bounds series |
| `QubesOS/qubes-antievilmaid` | `23` | GitHub PR |
| `QubesOS/qubes-builderv2` | `24` | GitHub PR |
| `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` | `25` | GitHub PR |
| `freedomofpress/securedrop-workstation` | `26` | GitHub PR (functional fix) |
| `QubesOS/rust-vmm` and `rust-vmm/rust-vmm` | `27`, `28` | GitHub PR |
| `QubesOS/qubes-gentoo`, `QubesOS/qubes-builder-gentoo` | `29`, `30` | GitHub PR |
| `QubesOS/qubes-gui-agent-wayland` | `31` | GitHub PR |
| `QubesOS/qubes-vmm-xen-stubdom-legacy` | `32`, `33` | GitHub PR (end-of-life branch; low priority) |
| Whonix `onion-grater`, `anon-gw-anonymizer-config`, `whonix-firewall`, `qubes-whonix`, `kloak` | `34`, `35`, `36`, `43`, `44` | Whonix forum or GitHub PR |
| Kicksecure `privleap`, `open-link-confirmation` | `37`, `45` | GitHub PR |
| `ayakael.net/forge/qports`, `qubes-builder-alpine` | `38` to `42` | Forgejo PR |
| `mirage/mirage-qubes`, `mirage/qubes-mirage-firewall` | `46`, `47` or `48` | GitHub PR |
| `reynir/qubes-mirage-ssh-agent` | `49` | GitHub PR (functional) |
| `palainp/qubes-mirage-dnshole`, `palainp/qubes-miragevpn` | `50`, `51` | GitHub PR |
| `BawdyAnarchist/quBSD` | `52` | GitHub issue and PR |
| `ben-grande/qusal` | `53` | GitHub PR |
| `Rudd-O/ansible-qubes` | `54` | GitHub PR |
| `QubesOS/qubes-gui-daemon` | PR queue `02`, `03` | GitHub PR, PGP-signed |
| `QubesOS/qubes-core-agent-linux` | PR queue `06`, `07` | GitHub PR, PGP-signed |
| `QubesOS/qubes-core-qrexec` | PR queue `08`, `09` | GitHub PR, PGP-signed |
| `QubesOS/qubes-core-vchan-xen` | PR queue `11` | GitHub PR, PGP-signed; needs the Linux ioctl below |

The PR queue is in [`qubes-core-pr-queue/`](../patches/verified/ecosystem-xenstored-20261211/qubes-core-pr-queue/README.md).

## Upstream mail kits prepared (not in this bundle)

Five anonymous `[RFC PATCH]` mail threads were prepared against current upstream on 11 December 2026. They carry no `Signed-off-by:` line and ask a maintainer to take each change over. The underlying fixes are already published elsewhere in this repository.

| List | Thread |
|---|---|
| Linux USB (`usbip`) | `[RFC PATCH 0/4] usbip: fix residual wire length, ISO and flag checks` on `torvalds/linux` `b3b75d4f18c4` |
| Linux Xen (`xen/evtchn`) | `[RFC PATCH 0/2] xen/evtchn: harden BIND_STATIC and add IOCTL_EVTCHN_STATUS` |
| Xen Windows PV drivers (`xenvbd`) | `[RFC PATCH 0/2] xencrsh: harden blkif ring completions and VPD inquiry parsing` (same code as [`09-xenvbd-xencrsh-upstream-df4cd2c5-v2.diff`](../patches/verified/baremetal-and-community-20261211/09-xenvbd-xencrsh-upstream-df4cd2c5-v2.diff)) |
| `xen-devel` | Three single patches: `x86/ioreq` freed-page mapping, `x86/hvm` straddling MMIO, `x86/passthrough` `bind_pt_irq` bounds |
| `qemu-devel` | Three single patches: `xen-usb` port and `SET_ADDRESS`, `hw/i386/xen` subsections, `xen/mapcache` chained entries |

## Open items

- A second independent review of the Mirage, AEM, builderv2, Salt, SecureDrop, GetDate and gntalloc `v2` patches was still open when this page was written; their verdicts come from one hostile re-review each.
- Cross-qube `HS_DESC` observation in `onion-grater` has no fix.
- No item in this page was run in a live Qubes qube except the three bare-metal traces and the read-only dom0 checks.
- Package freshness of the lab's `latest` and `security-testing` repositories was not re-queried for these runs; the traces print installed versions only.

## Submitted upstream (11 December 2026)

### QubesOS/qubes-issues tickets (all filed with the official Bug report template)

| Ticket | Summary |
|---|---|
| [`QubesOS/qubes-issues#11371`](https://github.com/QubesOS/qubes-issues/issues/11371) | DispVM created from template with non-default guivm/audiovm keeps system-default protected tags |
| [`QubesOS/qubes-issues#11372`](https://github.com/QubesOS/qubes-issues/issues/11372) | Preloaded disposables keep stale firewall rules and tags after template changes |
| [`QubesOS/qubes-issues#11373`](https://github.com/QubesOS/qubes-issues/issues/11373) | qubes.GetDate has no lock or timeout and can exhaust dom0's 1024-page xen_gntalloc limit |
| [`QubesOS/qubes-issues#11374`](https://github.com/QubesOS/qubes-issues/issues/11374) | admin.vm.feature.CheckWithTemplate silently ignores unknown +options suffixes |
| [`QubesOS/qubes-issues#11375`](https://github.com/QubesOS/qubes-issues/issues/11375) | qubes-iptables compares against "ip6tables" instead of "ipv6", skipping qubes-ipv6-disabled.nft |
| [`QubesOS/qubes-issues#11376`](https://github.com/QubesOS/qubes-issues/issues/11376) | qubes-setup-dnat-to-ns does not flush active port-53 conntrack flows on DNS change or drop |
| [`QubesOS/qubes-issues#11377`](https://github.com/QubesOS/qubes-issues/issues/11377) | qrexec-daemon and qrexec-agent fail on control-vchan payloads over 4 KiB |
| [`QubesOS/qubes-issues#11378`](https://github.com/QubesOS/qubes-issues/issues/11378) | policy.RegisterArgument skips token validation and creates files under default umask |
| [`QubesOS/qubes-issues#11379`](https://github.com/QubesOS/qubes-issues/issues/11379) | usb-proxy: on_device_list_attached passes frontend VM instead of backend VM to Port, breaking detach |
| [`QubesOS/qubes-issues#11380`](https://github.com/QubesOS/qubes-issues/issues/11380) | qubes-video-companion: webcam.py streams /dev/video0 on unsupported port IDs instead of exiting |
| [`QubesOS/qubes-issues#11381`](https://github.com/QubesOS/qubes-issues/issues/11381) | qubes-video-companion: dom0 extension raises unhandled exceptions on malformed QubesDB parent or format entries |
| [`QubesOS/qubes-issues#11382`](https://github.com/QubesOS/qubes-issues/issues/11382) | qubes-antievilmaid: ext4 label prefix check allows path traversal (aem/../../../...) during seal and unseal |
| [`QubesOS/qubes-issues#11383`](https://github.com/QubesOS/qubes-issues/issues/11383) | qvm-backup-restore: unbounded pre-auth scrypt work, unchunked qubes.xml read, and swallowed inner tar errors |
| [`QubesOS/qubes-issues#11384`](https://github.com/QubesOS/qubes-issues/issues/11384) | qui-devices: USB device names are rendered as Pango markup without escaping |
| [`QubesOS/qubes-issues#11385`](https://github.com/QubesOS/qubes-issues/issues/11385) | qubes-builder-rpm: Fedora templates ship google-chrome.repo over HTTP with repo_gpgcheck=0 and retired signing key |
| [`QubesOS/qubes-issues#11386`](https://github.com/QubesOS/qubes-issues/issues/11386) | qubes-builder-gentoo: raw awk on .DIGESTS after gpg --verify accepts unsigned appended hashes |
| [`QubesOS/qubes-issues#11387`](https://github.com/QubesOS/qubes-issues/issues/11387) | qubes-gentoo: qubes.eclass verifies any tag on the target commit instead of the requested tag |
| [`QubesOS/qubes-issues#11388`](https://github.com/QubesOS/qubes-issues/issues/11388) | qubes-gui-agent-wayland: wl_array_add before non-blocking read leaks uninitialized heap bytes on EAGAIN |
| [`QubesOS/qubes-issues#11389`](https://github.com/QubesOS/qubes-issues/issues/11389) | sys-gui Salt formula breaks YAML pillar on locked dom0 user (!!) and falls back to password 123456 |
| [`QubesOS/qubes-issues#11390`](https://github.com/QubesOS/qubes-issues/issues/11390) | qubes-builderv2: update-rpmbuildinfo hashes arbitrary paths outside the build directory |
| [`QubesOS/qubes-issues#11361` comment](https://github.com/QubesOS/qubes-issues/issues/11361#issuecomment-7633877232) | Added `xencrsh.sys` v2 hardening diff link |

### PGP-signed `QubesOS/*` pull requests (32)

| Pull request | Title |
|---|---|
| [`QubesOS/qubes-core-admin-client#544`](https://github.com/QubesOS/qubes-core-admin-client/pull/544) | qvm-start-daemon: skip stubdom GUI on audio-only spawn |
| [`QubesOS/qubes-gui-daemon#199`](https://github.com/QubesOS/qubes-gui-daemon/pull/199) | shmoverride: keep grant-ref mode active without privcmd |
| [`QubesOS/qubes-gui-daemon#200`](https://github.com/QubesOS/qubes-gui-daemon/pull/200) | pulse: guard post-drain cork and coalesce command floods |
| [`QubesOS/qubes-core-admin#1014`](https://github.com/QubesOS/qubes-core-admin/pull/1014) | ext: sync guivm/audiovm tags when cloning properties |
| [`QubesOS/qubes-core-admin#1015`](https://github.com/QubesOS/qubes-core-admin/pull/1015) | dispvm: refresh preloads on template firewall or tag change |
| [`QubesOS/qubes-core-admin#1016`](https://github.com/QubesOS/qubes-core-admin/pull/1016) | rpc/GetDate, qvm-sync-clock: add lock and timeout |
| [`QubesOS/qubes-core-admin-linux#253`](https://github.com/QubesOS/qubes-core-admin-linux/pull/253) | dom0: raise default xen_gntalloc limit to 65536 pages |
| [`QubesOS/qubes-core-admin#1017`](https://github.com/QubesOS/qubes-core-admin/pull/1017) | api/admin: reject unknown +options on CheckWithTemplate |
| [`QubesOS/qubes-core-agent-linux#710`](https://github.com/QubesOS/qubes-core-agent-linux/pull/710) | network: load qubes-ipv6-disabled.nft when IPv6 is off |
| [`QubesOS/qubes-core-agent-linux#711`](https://github.com/QubesOS/qubes-core-agent-linux/pull/711) | network: flush port-53 conntrack flows on DNS DNAT change |
| [`QubesOS/qubes-core-qrexec#261`](https://github.com/QubesOS/qubes-core-qrexec/pull/261) | daemon, agent: chunk control-vchan payloads over 4 KiB |
| [`QubesOS/qubes-core-qrexec#262`](https://github.com/QubesOS/qubes-core-qrexec/pull/262) | policy.RegisterArgument: validate tokens and set mode 0664 |
| [`QubesOS/qubes-core-qubesdb#88`](https://github.com/QubesOS/qubes-core-qubesdb/pull/88) | daemon: add per-VM dom0 quotas and non-blocking Xen vchan |
| [`QubesOS/qubes-core-qubesdb#89`](https://github.com/QubesOS/qubes-core-qubesdb/pull/89) | daemon: zero freed structs/buffers and clean up init_vchan |
| [`QubesOS/qubes-core-vchan-xen#49`](https://github.com/QubesOS/qubes-core-vchan-xen/pull/49) | vchan: use IOCTL_EVTCHN_STATUS for peer checks in VMs |
| [`QubesOS/qubes-app-linux-usb-proxy#65`](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65) | fix/attached-device-backend-port |
| [`QubesOS/qubes-video-companion#48`](https://github.com/QubesOS/qubes-video-companion/pull/48) | fix/webcam-reject-unsupported-port |
| [`QubesOS/qubes-video-companion#49`](https://github.com/QubesOS/qubes-video-companion/pull/49) | fix/core3ext-qdb-hardening |
| [`QubesOS/qubes-antievilmaid#49`](https://github.com/QubesOS/qubes-antievilmaid/pull/49) | aem: validate label, refuse symlinks, harden mounts |
| [`QubesOS/qubes-core-admin-client#545`](https://github.com/QubesOS/qubes-core-admin-client/pull/545) | backup/restore: bound scrypt and xml, track tar errors |
| [`QubesOS/qubes-desktop-linux-manager#366`](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366) | qui-devices: escape device names before Pango markup |
| [`QubesOS/qubes-builder-rpm#161`](https://github.com/QubesOS/qubes-builder-rpm/pull/161) | template_rpm: use HTTPS, repo_gpgcheck=1, new Chrome key |
| [`QubesOS/qubes-builder-gentoo#15`](https://github.com/QubesOS/qubes-builder-gentoo/pull/15) | prepare-chroot-base: use HTTPS and parse gpg --decrypt |
| [`QubesOS/qubes-gentoo#41`](https://github.com/QubesOS/qubes-gentoo/pull/41) | qubes.eclass: verify requested tag directly and fix netvm |
| [`QubesOS/qubes-gui-agent-wayland#1`](https://github.com/QubesOS/qubes-gui-agent-wayland/pull/1) | clipboard: advance wl_array size only after read succeeds |
| [`QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101`](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/101) | sys-gui: quote password hash in YAML and lock if unset |
| [`QubesOS/qubes-builderv2#272`](https://github.com/QubesOS/qubes-builderv2/pull/272) | sign_rpm: validate filenames in update-rpmbuildinfo |
| [`QubesOS/qubes-vmm-xen#228`](https://github.com/QubesOS/qubes-vmm-xen/pull/228) | x86/ioreq: prevent mapping freed page into guest P2M (`Fixes #11325`) |
| [`QubesOS/qubes-vmm-xen#229`](https://github.com/QubesOS/qubes-vmm-xen/pull/229) | xenstored: fix watch-event CPU stall and XSA-514 LU pad |
| [`QubesOS/qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230) | xenconsoled: bound per-file console log growth (64 MiB) |
| [`QubesOS/qubes-vmm-xen-windows-pvdrivers#9`](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/9) | Apply xenbus grant-revoke loop and xencrsh hardening patches (`Related to #11361`) |
| [`QubesOS/rust-vmm#1`](https://github.com/QubesOS/rust-vmm/pull/1) | vm-memory: fix lazy Xen grant pointer, slice, and array UB (`Related to rust-vmm/rust-vmm#221`) |

### Public GitHub issues on sibling and third-party repositories (18)

| Issue | Summary |
|---|---|
| [`linuxboot/heads#2280`](https://github.com/linuxboot/heads/issues/2280) | Untrusted boot media reaches eval/sed and BusyBox cpio traversal in initrd, and Restricted Boot allows unsigned ISOs |
| [`rust-vmm/rust-vmm#221`](https://github.com/rust-vmm/rust-vmm/issues/221) | vm-memory: lazy Xen grant mappings hit null-pointer arithmetic, OOB array mapping length, and unguarded slice/atomic accesses |
| [`Whonix/onion-grater#15`](https://github.com/Whonix/onion-grater/issues/15) | Top-level | regex rules bypass $ anchor, opt-in profiles allow cross-VM onion control/DisableNetwork, and merger crashes on empty events |
| [`Whonix/anon-gw-anonymizer-config#10`](https://github.com/Whonix/anon-gw-anonymizer-config/issues/10) | Companion onion-grater default/profile hardening for cross-VM isolation |
| [`Whonix/whonix-firewall#21`](https://github.com/Whonix/whonix-firewall/issues/21) | whonix-workstation-firewall: ip protocol != tcp in table inet matches only IPv4, missing IPv6 non-TCP |
| [`Whonix/qubes-whonix#10`](https://github.com/Whonix/qubes-whonix/issues/10) | replace-ips follows user-controlled symlinks under /home as root |
| [`Whonix/kloak#59`](https://github.com/Whonix/kloak/issues/59) | find_wl_compositor writes unvalidated XDG_RUNTIME_DIR and WAYLAND_DISPLAY into root systemd EnvironmentFile |
| [`Kicksecure/privleap#11`](https://github.com/Kicksecure/privleap/issues/11) | PrivleapCommon.parse_config_file does not reset current_stream_stdin between [action:] sections |
| [`Kicksecure/open-link-confirmation#5`](https://github.com/Kicksecure/open-link-confirmation/issues/5) | Arguments starting with '-' are passed as browser command-line options |
| [`mirage/mirage-qubes#83`](https://github.com/mirage/mirage-qubes/issues/83) | Msg_chan, RExec, DB, Flow.read_line, and GUI.decode_CLIPBOARD_DATA framing and bounds bugs |
| [`mirage/qubes-mirage-firewall#240`](https://github.com/mirage/qubes-mirage-firewall/issues/240) | my_nat.ml uses unseeded Stdlib.Random.int for NAT and internal DNS source ports |
| [`palainp/qubes-mirage-dnshole#12`](https://github.com/palainp/qubes-mirage-dnshole/issues/12) | Client ingress lacks source-IP anti-spoofing and NAT-cache hits skip DNS filtering |
| [`robur-coop/qubes-miragevpn#24`](https://github.com/robur-coop/qubes-miragevpn/issues/24) | ingest_public discards Fragments.process reassembled packet and passes raw fragments to Nat.of_ipv4 |
| [`reynir/qubes-mirage-ssh-agent#19`](https://github.com/reynir/qubes-mirage-ssh-agent/issues/19) | Hardcoded "qubes.SshAgent " match rejects Qubes 4.1+ calls, plus unbounded frame length and short-command crash |
| [`BawdyAnarchist/quBSD#13`](https://github.com/BawdyAnarchist/quBSD/issues/13) | Jail-controlled /compat names and master.passwd shell reach host-root eval, plus stuck modifier paste gate in xephyr-xclip |
| [`ben-grande/qusal#147`](https://github.com/ben-grande/qusal/issues/147) | qvm-wireguard feeds unvalidated Endpoint to dom0 qvm-firewall, raw socat SshAgent exposes PKCS#11 opcodes, and missing audiovm events |
| [`Rudd-O/ansible-qubes#22`](https://github.com/Rudd-O/ansible-qubes/issues/22) | connection_plugins/qubes.py checks stdout_len twice instead of stderr_len (unbounded read) and bombshell-client allows 4 GiB frames |
| [`freedomofpress/securedrop-workstation#2070`](https://github.com/freedomofpress/securedrop-workstation/issues/2070) | copy_pub_key_to_usb rejects USB drive labels containing spaces and logs unmount error on success |

### Signed pull requests on sibling and third-party repositories (19)

| Pull request | Linked issue |
|---|---|
| [`James333666999/qubes-core-wg#2`](https://github.com/James333666999/qubes-core-wg/pull/2) | `James333666999/qubes-core-wg#1` |
| [`mirage/qubes-mirage-firewall#242`](https://github.com/mirage/qubes-mirage-firewall/pull/242) | `mirage/qubes-mirage-firewall#238`, `#239` |
| [`mirage/qubes-mirage-firewall#241`](https://github.com/mirage/qubes-mirage-firewall/pull/241) | `mirage/qubes-mirage-firewall#240` (`[low priority]`) |
| [`mirage/shared-memory-ring#46`](https://github.com/mirage/shared-memory-ring/pull/46) | `mirage/shared-memory-ring#45` |
| [`mirage/mirage-qubes#84`](https://github.com/mirage/mirage-qubes/pull/84) | `mirage/mirage-qubes#83` (`[low priority]`) |
| [`palainp/qubes-mirage-dnshole#13`](https://github.com/palainp/qubes-mirage-dnshole/pull/13) | `palainp/qubes-mirage-dnshole#12` |
| [`robur-coop/qubes-miragevpn#25`](https://github.com/robur-coop/qubes-miragevpn/pull/25) | `robur-coop/qubes-miragevpn#24` |
| [`reynir/qubes-mirage-ssh-agent#20`](https://github.com/reynir/qubes-mirage-ssh-agent/pull/20) | `reynir/qubes-mirage-ssh-agent#19` |
| [`BawdyAnarchist/quBSD#14`](https://github.com/BawdyAnarchist/quBSD/pull/14) | `BawdyAnarchist/quBSD#13` (rebased onto `f433e66`) |
| [`ben-grande/qusal#148`](https://github.com/ben-grande/qusal/pull/148) | `ben-grande/qusal#147` |
| [`Rudd-O/ansible-qubes#23`](https://github.com/Rudd-O/ansible-qubes/pull/23) | `Rudd-O/ansible-qubes#22` |
| [`Whonix/onion-grater#16`](https://github.com/Whonix/onion-grater/pull/16) | `Whonix/onion-grater#15` |
| [`Whonix/anon-gw-anonymizer-config#11`](https://github.com/Whonix/anon-gw-anonymizer-config/pull/11) | `Whonix/anon-gw-anonymizer-config#10` (`[low priority]`) |
| [`Whonix/whonix-firewall#22`](https://github.com/Whonix/whonix-firewall/pull/22) | `Whonix/whonix-firewall#21` (`[low priority]`) |
| [`Whonix/qubes-whonix#11`](https://github.com/Whonix/qubes-whonix/pull/11) | `Whonix/qubes-whonix#10` (`[low priority]`) |
| [`Whonix/kloak#60`](https://github.com/Whonix/kloak/pull/60) | `Whonix/kloak#59` (`[low priority]`) |
| [`Kicksecure/privleap#12`](https://github.com/Kicksecure/privleap/pull/12) | `Kicksecure/privleap#11` (`[low priority]`) |
| [`Kicksecure/open-link-confirmation#6`](https://github.com/Kicksecure/open-link-confirmation/pull/6) | `Kicksecure/open-link-confirmation#5` (`[low priority]`) |
| [`freedomofpress/securedrop-workstation#2071`](https://github.com/freedomofpress/securedrop-workstation/pull/2071) | `freedomofpress/securedrop-workstation#2070` (`[low priority]`) |

(`linuxboot/heads#2280` and `rust-vmm/rust-vmm#221` remain public issues with linked verified patches rather than PRs because both enforce real-name DCO `Signed-off-by:` checks.)

### Anonymous `[RFC PATCH]` upstream mailing-list threads (17 threads, 31 emails, no `Signed-off-by:`)

Counts corrected on 12 December 2026. The table listed 14 threads and 23 emails under a heading that said 13 and 22. Four rows were added: the GRUB Multiboot RFC, the usbip v2 series, our reply to the netdev bot in the `kit-08` thread, and the `libxenvchan` RFC that was sent from the performance session. Archive state is from the mail ledger of 12 December 2026.

| Thread | Recipients (`To:`) | Sent Message-IDs |
|---|---|---|
| `kit-01-linux-usbip` | `Valentina Manea <valentina.manea.m@gmail.com>`, `Shuah Khan <shuah@kernel.org>`, `Greg Kroah-Hartman <gregkh@linuxfoundation.org>` | `<179702178325.2144882.12541772547559263173@proton.me>`, `<179702178326.2144882.7624358141648509609@proton.me>`, `<179702178326.2144882.7518484581531716783@proton.me>`, `<179702178326.2144882.2991073342265574680@proton.me>`, `<179702178326.2144882.5048274601340289637@proton.me>` |
| `kit-02-linux-xen-evtchn` | `Juergen Gross <jgross@suse.com>`, `Stefano Stabellini <sstabellini@kernel.org>` | `<179702185684.2145175.6463388890604751600@proton.me>`, `<179702185684.2145175.8736203703555524123@proton.me>`, `<179702185684.2145175.13195335692769596181@proton.me>` |
| `kit-03-xen-win-pv-xencrsh` | `win-pv-devel@lists.xenproject.org` | `<179702190446.2145440.3171886955490879524@proton.me>`, `<179702190446.2145440.14762913767433331982@proton.me>`, `<179702190446.2145440.6541261359790469088@proton.me>` |
| `kit-04-xen-01-ioreq` | `xen-devel@lists.xenproject.org` | `<179702194587.2145632.16535361742872397876@proton.me>` |
| `kit-04-xen-02-hvm-mmio` | `xen-devel@lists.xenproject.org` | `<179702196653.2145731.1021571642061709653@proton.me>` |
| `kit-04-xen-03-pt-irq` | `xen-devel@lists.xenproject.org` | `<179702198104.2145776.11015581065963018861@proton.me>` |
| `kit-06-xenstored-02-ta-mem` | `xen-devel@lists.xenproject.org` | `<179702199546.2145845.9867698282935870140@proton.me>` |
| `kit-06-xenstored-03-watch-stall` | `xen-devel@lists.xenproject.org` | `<179702201014.2145917.10148309666026579964@proton.me>` |
| `kit-06-xenstored-04-stale-perms` | `xen-devel@lists.xenproject.org` | `<179702202398.2145993.3535202037793104587@proton.me>` |
| `kit-06-xenstored-05-domid-any` | `xen-devel@lists.xenproject.org` | `<179702203767.2146074.10639093054612052308@proton.me>` |
| `kit-06-xenstored-06-xsa514-pad` | `xen-devel@lists.xenproject.org` | `<179702205200.2146249.12105238401246341791@proton.me>` |
| `kit-07-xenconsoled-log-cap` | `xen-devel@lists.xenproject.org` | `<179702206591.2146451.14048442832911466255@proton.me>` |
| `kit-08-linux-xen-netback-hardening` | `Wei Liu <wei.liu@kernel.org>`, `Paul Durrant <paul@xen.org>`, `Juergen Gross <jgross@suse.com>` (Cc `xen-devel`, `netdev`) | `<179702565712.2219494.5777281738138446436@proton.me>`, `<179702565712.2219494.13828434294026473802@proton.me>` |
| `kit-03-xen-win-pv-xencrsh-v2` | `win-pv-devel@lists.xenproject.org` | `<179704140820.2454559.17502035548623105154@proton.me>` (`XENVBD_RING_SLOTS 32` MSVC WDK fix) |
| `kit-08` reply (not a new thread) | same as `kit-08` | `<179705559329.2698305.13793904024539925263@proton.me>` (12 Dec 2026 06:06 UTC, answer to the netdev bot's automated question on patch 1/2) |
| GRUB Multiboot ELF (`grub-multiboot-elf`) | `grub-devel@gnu.org`, Cc `Daniel Kiper` | `<179704986062.2642324.8451939378434902331@proton.me>` (12 Dec 2026 04:31 UTC; not in the grub-devel archive yet, probably held for moderation) |
| `linux-usbip` v2 (supersedes `kit-01`) | `Valentina Manea`, `Shuah Khan`, `Greg Kroah-Hartman`; Cc `linux-usb` and earlier usbip contributors | `<179705376184.2692759.3157093445238577862@proton.me>`, `<179705376184.2692759.13853311659728962796@proton.me>`, `<179705376184.2692759.18314132770948104007@proton.me>`, `<179705376184.2692759.1152091524370514308@proton.me>`, `<179705376185.2692759.6061876429070642471@proton.me>` (12 Dec 2026 05:36 UTC; not on lore yet) |
| `libxenvchan` (performance session) | `xen-devel@lists.xenproject.org`, Cc `Anthony PERARD`, `Juergen Gross` | `<179697601127.1478221.11641778781224378619@proton.me>` (11 Dec 2026 08:00 UTC; security-audit counterpart `userspace-c/11327b-xen-419-libxenvchan-init-cleanup.patch`) |

Notes: `QubesOS/qubes-issues#11328` (`11328a`, XSA-546) was already applied upstream in `QubesOS/qubes-linux-kernel` as `xsa546-linux.patch` across `main`, `stable-6.18`, and `stable-6.12`, so no PR was opened there. Non-GitHub forges (`ayakael.net/forge`, Codeberg) have no local credentials configured and remain published here for manual submission. QEMU `kit-05` was not mailed to `qemu-devel` to respect QEMU's `docs/devel/llm-usage.rst` policy requiring human-authored emails and non-anonymous DCO.

## Not sent upstream, and why

This section covers the patch targets from before 11 December 2026 that never had public upstream contact. The list comes from the lane B submission ledger (`repos_with_verified_patches_never_contacted_publicly`, 106 targets, checked 12 December 2026). One row per repository, or per file for the 31 files the ledger could not match to a repository; the number after a repository name is its patch-file count. Items marked "pending decision (completion pass 12 Dec)" are being decided in other lanes. "No reason recorded yet" marks targets where none of the accepted reasons fits and a decision is still needed.

| Target | Status and reason |
|---|---|
| `04-qubes-core-wg-hardening-v2.diff` | Already contacted: [`James333666999/qubes-core-wg#1`](https://github.com/James333666999/qubes-core-wg/issues/1). |
| `08-xenvbd-xencrsh-qubes-pin-db1af4de-v2.diff` | Already contacted: win-pv-devel RFC `<179702190446.2145440.3171886955490879524@proton.me>` and v2. |
| `09-xenvbd-xencrsh-upstream-df4cd2c5-v2.diff` | Already contacted: same win-pv-devel RFC. |
| `27-qubes-rust-vmm-lazy-grant-safety-v2.diff` | Already contacted: [`QubesOS/rust-vmm#1`](https://github.com/QubesOS/rust-vmm/pull/1). |
| `28-rust-vmm-upstream-lazy-grant-safety-v2.diff` | Already contacted: [`rust-vmm/rust-vmm#221`](https://github.com/rust-vmm/rust-vmm/issues/221) (issue only: real-name DCO). |
| `29-qubes-gentoo-release4.2-tag-verify-and-netvm-packaging.diff` | Already contacted: [`QubesOS/qubes-gentoo#41`](https://github.com/QubesOS/qubes-gentoo/pull/41). |
| `30-qubes-builder-gentoo-clearsigned-digests.diff` | Already contacted: [`QubesOS/qubes-builder-gentoo#15`](https://github.com/QubesOS/qubes-builder-gentoo/pull/15). |
| `31-qubes-gui-agent-wayland-clipboard-size.diff` | Already contacted: [`QubesOS/qubes-gui-agent-wayland#1`](https://github.com/QubesOS/qubes-gui-agent-wayland/pull/1). |
| `50-qubes-mirage-dnshole-anti-spoofing.diff` | Already contacted: [`palainp/qubes-mirage-dnshole#13`](https://github.com/palainp/qubes-mirage-dnshole/pull/13). |
| `51-qubes-miragevpn-fragment-reassembly.diff` | Already contacted: [`robur-coop/qubes-miragevpn#25`](https://github.com/robur-coop/qubes-miragevpn/pull/25). |
| `52-quBSD-host-command-and-clipboard-v2.diff` | Already contacted: [`BawdyAnarchist/quBSD#14`](https://github.com/BawdyAnarchist/quBSD/pull/14). |
| `05-gizooyx-qubes-os-helper-tar-and-formula-hardening-v2.diff` | Already contacted: [`Gizooyx/qubes-os-helper#2`](https://github.com/Gizooyx/qubes-os-helper/pull/2). |
| `07-arkenoi-qubes-win-idd-driver-tag-policy-v2.diff` | Already contacted: [`arkenoi/qubes-win-idd-driver#11`](https://github.com/arkenoi/qubes-win-idd-driver/pull/11). |
| `08-arkenoi-qubes-win-idd-driver-windowshot-v2.diff` | Already contacted: same PR. |
| `12-arkenoi-qubes-dispvm-fetch-single-file-mode.diff` | Already contacted: [`arkenoi/qubes-dispvm-fetch#2`](https://github.com/arkenoi/qubes-dispvm-fetch/pull/2). |
| `13-whonix-installer-exe-path-and-quoting-v2.diff` | Already contacted: [`Whonix/Whonix-Installer#5`](https://github.com/Whonix/Whonix-Installer/pull/5). |
| `fwupd-contrib-qubes-2.0.16-3.patch` | Already contacted: [`fwupd/fwupd#11575`](https://github.com/fwupd/fwupd/pull/11575) (merged 11 Dec 2026). |
| `05-devuan-builder-security-hardening.diff` | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. Devuan 6 community template (`waterfish/allinone`); a stopped `qubes-firewall` fails open (Trace 64). |
| `06-devuan-qports-security-hardening.diff` | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. Same Devuan template. |
| `39-alpine-qports-qubes-vm-core-openrc-firewall-proxy-v3.diff` | Not sent: non-GitHub forge (`ayakael.net` Forgejo) and no credentials here. |
| `40-alpine-qports-qubes-input-proxy-v2.diff` | Not sent: non-GitHub forge (`ayakael.net` Forgejo) and no credentials here. |
| `41-alpine-qports-ci-https-mirror.diff` | Not sent: non-GitHub forge (`ayakael.net` Forgejo) and no credentials here. |
| `42-alpine-qubes-builder-alpine-hardening-v2.diff` | Not sent: non-GitHub forge (`ayakael.net` Forgejo) and no credentials here. |
| `03-openqa-tests-qubesos-comment-validation.diff` | Not sent: no user or security impact (recorded 12 Dec 2026). |
| `06-gizooyx-qubes-formulas-mullvad-ipv6-futureproof.diff` | Not sent: the claim was refuted live; future-proofing only (recorded 12 Dec 2026). |
| `09-arkenoi-qubes-win-idd-driver-stage-openurl-v2.diff` | Not sent: copy of the upstream QWT PRs `qubes-core-agent-windows#20` and `#21`, which are already open. |
| `18-trenchboot-landing-zone-pcr18-tag-v2.diff` | Pending decision (completion pass 12 Dec). (lane B i-13; issue [`TrenchBoot/landing-zone#78`](https://github.com/TrenchBoot/landing-zone/issues/78) exists, no PR) |
| `08-mirage-shared-memory-ring-v2-prod-bounds.diff` | Already contacted: issue [`mirage/shared-memory-ring#45`](https://github.com/mirage/shared-memory-ring/issues/45) (10 Dec 2026) and PR [`mirage/shared-memory-ring#46`](https://github.com/mirage/shared-memory-ring/pull/46) (11 Dec 2026), both open. |
| `08-xenproject-xenvif-ring-response-bounds.diff` | Sent privately to `security@xenproject.org` on 10 Dec 2026; public win-pv-devel RFC Pending decision (completion pass 12 Dec). (lane B v-6) |
| `09-xenproject-xeniface-wmi-bounds.diff` | Pending decision (completion pass 12 Dec). (lane B v-6) |
| `fwupd-contrib-qubes-2.0.16-s5b.patch` | Same files as the merged [`fwupd/fwupd#11575`](https://github.com/fwupd/fwupd/pull/11575); any remaining hunks: Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `apparmor-profile-dist` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `bindp` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `Contents` (1) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. Third-party community repository (advisories 54 to 57). |
| `corridor` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `damngpl` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `git-remote-qubes` (2) | Not sent: hardening only (Alpine copy is on a Forgejo instance without credentials). No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. |
| `hardened-kernel` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `initializer-dist` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `kicksecure-meta-packages` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `legacy-dist` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `liteqube` (1) | Not sent: the maintainer's own open PR #20 already fixes the `core-tor` leak (recorded 12 Dec 2026). |
| `live-config-dist` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `msgcollector` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `nixos-qubes` (1) | Pending decision (completion pass 12 Dec). (lane B i-10) |
| `panic_report` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `qcrypt` (1) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. Third-party community repository (advisories 54 to 57). |
| `qubes-anaconda-addon` (1) | Pending decision (completion pass 12 Dec). (lane B i-3) |
| `qubes-ansible` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-ansible-collections` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-app-linux-gpg-sign` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-app-linux-img-converter` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-app-linux-input-proxy` (4) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. (advisory 32) |
| `qubes-app-linux-pdf-converter` (2) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. (advisory 33) |
| `qubes-app-linux-snapd-helper` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-app-linux-split-gpg` (1) | Pending decision (completion pass 12 Dec). (lane B i-4) |
| `qubes-app-linux-split-ssh` (2) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. (advisory 33: one client qube can wipe or lock the shared vault agent's keys) |
| `qubes-app-shutdown-idle` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-app-split-browser` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-app-split-git` (1) | Pending decision (completion pass 12 Dec). (lane B i-11) |
| `qubes-app-u2f` (4) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. (advisory 41: `CTAPHID.CBOR` replies break FIDO2 clients) |
| `qubes-app-yubikey` (1) | Pending decision (completion pass 12 Dec). (lane B i-1) |
| `qubes-builder-debian` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-builderv2-github` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-core-admin-addon-bridge-device` (1) | Pending decision (completion pass 12 Dec). (lane B i-11) |
| `qubes-core-admin-addon-kicksecure` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `qubes-core-libvirt` (2) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-core-vchan-socket` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-desktop-linux-awesome` (2) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-desktop-linux-i3` (2) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-desktop-linux-i3-gaps` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-desktop-linux-i3-settings-qubes` (2) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-desktop-linux-menu` (2) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-desktop-linux-xfce4-xfwm4` (3) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-dist-upgrade` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-grub2` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-gui-agent-xen-hvm-stubdom` (4) | Pending decision (completion pass 12 Dec). (lane B i-14) |
| `qubes-gui-rust` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-infrastructure` (2) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-keepass` (1) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. Third-party community repository (advisories 54 to 57). |
| `qubes-linux-pvgrub2` (1) | GRUB cmdline allocation fix belongs upstream in GNU GRUB: Pending decision (completion pass 12 Dec). (lane B v-4) |
| `qubes-linux-template-builder` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-mgmt-salt` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-mgmt-salt-base` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-mgmt-salt-base-overrides` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-mgmt-salt-base-topd` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-mgmt-salt-dom0-qvm` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-mgmt-salt-dom0-update` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-network-server` (1) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. Third-party community repository (advisories 54 to 57). |
| `qubes-nixos-template` (1) | Pending decision (completion pass 12 Dec). (lane B i-10) |
| `qubes-pass` (1) | Pending decision (completion pass 12 Dec). (lane B i-11) |
| `qubes-pecheck` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-python-hid` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-qmenu` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-qvm-screenshot-tool` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-remote-desktop` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-remote-support` (1) | Not sent: package not shipped for R4.2/R4.3 (`QubesOS/qubes-issues#8140`, magic-wormhole missing in Fedora); the remote helper already gets a full `dom0` shell (lane B i-7, decided 12 Dec 2026). |
| `qubes-repo-templates` (2) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-rpm-oxide` (4) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-salt` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-screenshooter` (1) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. Third-party community repository (advisories 54 to 57). |
| `qubes-shared-folders` (1) | Pending decision (completion pass 12 Dec). (lane B i-11) |
| `qubes-sync` (1) | Pending decision (completion pass 12 Dec). (lane B i-11) |
| `qubes-template-kicksecure` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `qubes-template-whonix` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `qubes-tpm-extra` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-tunnel` (1) | Pending decision (completion pass 12 Dec). (lane B i-11) |
| `qubes-url-redirector` (1) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. Third-party community repository (advisories 54 to 57). |
| `qubes-virtgpu-host` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `Qubes-VM-hardening` (1) | Pending decision (completion pass 12 Dec). (lane B i-10) |
| `qubes-vmm-xen-stubdom-linux` (4) | Pending decision (completion pass 12 Dec). (lane B i-14) |
| `qubes-vpn` (1) | Pending decision (completion pass 12 Dec). (lane B i-10) |
| `Qubes-vpn-support` (1) | Pending decision (completion pass 12 Dec). (lane B i-10) |
| `qubes-wireguard` (1) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. Third-party community repository (advisories 54 to 57). |
| `qubes_ansible` (1) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. Third-party community repository (advisories 54 to 57). |
| `QubesOS-Scripts` (1) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. Third-party community repository (advisories 54 to 57). |
| `ro-mode-init` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `sdwdate` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `sdwdate-gui` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `securedrop-client` (1) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. Third-party community repository (advisories 54 to 57). |
| `securedrop-workstation-keyring` (1) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. Third-party community repository (advisories 54 to 57). |
| `setup-wizard-dist` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `shaker` (1) | Pending decision (completion pass 12 Dec). (lane B i-11) |
| `swap-file-creator` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `tb-starter` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `tb-updater` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `tfc` (1) | No reason recorded yet. Needs a decision: the advisory describes a user-visible effect. Third-party community repository (advisories 54 to 57). |
| `tirdad` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `tor-ctrl` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `trousers` (1) | Pending decision (completion pass 12 Dec). (lane B i-12) |
| `usability-misc` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `vm-config-dist` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `wyng-backup` (2) | Not sent as an issue or PR: Codeberg, no credentials here. The maintainer was e-mailed directly on 10 Dec 2026. |
| `wyng-util-qubes` (2) | Not sent as an issue or PR: Codeberg, no credentials here. The maintainer was e-mailed directly on 10 Dec 2026. |
| `xen.git` (12) | Six `staging` patches went to xen-devel as RFCs on 11 Dec 2026 (see the mail table). The rest: Pending decision (completion pass 12 Dec). (lane B v-1 to v-3) |
| `xen.git/qubes-vmm-xen` (38) | Not sent as `QubesOS/qubes-vmm-xen` PRs: Qubes takes Xen fixes through upstream point releases (marmarek on [`#229`](https://github.com/QubesOS/qubes-vmm-xen/pull/229) and [`#227`](https://github.com/QubesOS/qubes-vmm-xen/pull/227)). Upstream routing (security@ or xen-devel): Pending decision (completion pass 12 Dec). (lane B v-2, v-3) |

## Final completion wave (12 December 2026)

This last wave re-reviewed every open finding from the 11 December pass that still had a first-version patch, and ran six open upstream Qubes PRs live on bare metal. Nothing in it meets the Qubes security bulletin bar. The new reports are [`63`](../advisories/02-outside-threat-model-worth-fixing/63-MEDIUM-qubes-builderv2-iso-template-sigcheck-and-qvm-create-windows-qube.md), [`64`](../advisories/02-outside-threat-model-worth-fixing/64-HIGH-COMMUNITY-qwt-ng-arkenoi-qubes-os-helper-and-liteqube.md) and [`65`](../advisories/02-outside-threat-model-worth-fixing/65-MEDIUM-whonix-installer-kicksecure-remaining-trenchboot-grub-trousers-and-c-qa.md), all in folder `02`. The 24 patches are in [`patches/verified/final-completion-20261212/`](../patches/verified/final-completion-20261212/README.md), checked by its `SHA256SUMS.txt`.

### Final verdicts

| Finding | Verdict | Evidence tier | Patch |
|---|---|---|---|
| `qubes-builderv2` ISO template cache skips RPM signature checks | MEDIUM, first patch revised (Fedora repo keys were trusted) | Container | `01` (v2) |
| `qvm-create-windows-qube` verifies the root commit, installs the tip | MEDIUM hardening; NetVM and `Filecopy` cleanup LOW; first patch revised (trap skipped after Ctrl-C, touched an existing qube) | Harness | `02` (v2) |
| `openqa-tests-qubesos` comment parsing, `qubes-infrastructure-mirrors` redirect crash | No security impact, tracker only | Code review | `03`, `04` |
| `Gizooyx/qubes-os-helper` extracts a qube's whole tar stream into dom0 | HIGH, first patch bypassed 10 of 18 ways | Harness | `05` (v2) |
| `Gizooyx/qubes-formulas` Mullvad DNS rules fail with IPv6 off | Refuted on Qubes OS 4.3.2 (live qube); future-proofing only | Live qube, netns | `06` |
| `arkenoi/liteqube` core-tor leaks non-DNS UDP | HIGH, already fixed by the maintainer's open PR #20 | netns model | none |
| `arkenoi/qubes-win-idd-driver` testbed tag policy and window screenshot | MEDIUM, testbed only, first patches revised | Real `qrexec` parser, Xvfb | `07`, `08` (v2) |
| `arkenoi/qubes-core-agent-windows` `open-url`, `vm-file-editor` | Same as upstream #11363 and #11364; carry upstream PRs #20 and #21 | Harness, mingw build | `09`, `10`, `11` |
| `arkenoi/qubes-dispvm-fetch` extra files in `--file` mode | LOW | Harness | `12` |
| `arkenoi/qubes-gui-agent-windows` keycode >= 256 | No security impact (same as upstream PR #16) | Harness | none |
| `Whonix/Whonix-Installer` elevated `VBoxManage.exe` search | MEDIUM, Windows hosts only; first patch broke the Linux build | Build, unit test | `13` (v2) |
| `Kicksecure/tor-control-panel` validator result ignored | LOW | Harness | `14` (v2) |
| `Kicksecure/systemcheck` stale sudo rules | LOW; first patch broke helper-scripts fallbacks | Container | `15` (v2) |
| `Whonix/derivative-maker` tag/branch ambiguity | Refuted as a security issue | Model | none |
| GRUB Multiboot ELF overflow (TrenchBoot and GNU GRUB) | LOW; first patch missed a 32-bit wrap | Harness, real `xen.gz` | `16`, `16b` (v2) |
| TrouSerS `system.data` SRK overflow | LOW; second sink not reachable from AEM | Harness, Fedora-flags build | `17` (v2) |
| `TrenchBoot/landing-zone` PCR18, `grub-sl-2.12-v16` SLRT log format | LOW | Build, code reading | `18`, `19` (v2) |
| `xenstored` `fdopen`, three `qubes-gui-daemon` error paths | Hygiene, tracker only | Harness | `20` to `23` |

### Bare-metal live check of open PRs

[Trace 66](../traces/66-baremetal-open-prs-live-verify-2026-12-12.txt) and its [screenshots](../traces/screenshots/qui-devices-366/README.md) cover `qubes-desktop-linux-manager#366`, `qubes-core-agent-linux#710` and `#711`, `qubes-core-admin#1016`, `qubes-core-admin-linux#253` and `qubes-core-admin-client#545`. Each stock build showed the problem and each PR fixed it in the paths exercised. #545 was hand-ported to `python3-qubesadmin` 4.3.36, so that run tests the port, not the exact PR head.

### Submitted upstream (12 December 2026)

| Repository | Issue | Pull request |
|---|---|---|
| `QubesOS/qubes-builderv2` | [qubes-issues#11391](https://github.com/QubesOS/qubes-issues/issues/11391) | [#273](https://github.com/QubesOS/qubes-builderv2/pull/273) |
| `QubesOS/qvm-create-windows-qube` | [qubes-issues#11392](https://github.com/QubesOS/qubes-issues/issues/11392) | [#102](https://github.com/QubesOS/qvm-create-windows-qube/pull/102) |
| `Gizooyx/qubes-os-helper` | [#1](https://github.com/Gizooyx/qubes-os-helper/issues/1) | [#2](https://github.com/Gizooyx/qubes-os-helper/pull/2) |
| `arkenoi/qubes-win-idd-driver` | [#10](https://github.com/arkenoi/qubes-win-idd-driver/issues/10) | [#11](https://github.com/arkenoi/qubes-win-idd-driver/pull/11) |
| `arkenoi/qubes-dispvm-fetch` | [#1](https://github.com/arkenoi/qubes-dispvm-fetch/issues/1) | [#2](https://github.com/arkenoi/qubes-dispvm-fetch/pull/2) |
| `Whonix/Whonix-Installer` | [#4](https://github.com/Whonix/Whonix-Installer/issues/4) | [#5](https://github.com/Whonix/Whonix-Installer/pull/5) |
| `Kicksecure/tor-control-panel` | [#6](https://github.com/Kicksecure/tor-control-panel/issues/6) | [#7](https://github.com/Kicksecure/tor-control-panel/pull/7) |
| `Kicksecure/systemcheck` | [#7](https://github.com/Kicksecure/systemcheck/issues/7) | [#8](https://github.com/Kicksecure/systemcheck/pull/8) |
| `TrenchBoot/grub` | [#49](https://github.com/TrenchBoot/grub/issues/49) | none |
| `TrenchBoot/landing-zone` | [#78](https://github.com/TrenchBoot/landing-zone/issues/78) | none |
| GNU GRUB | none | anonymous `[RFC PATCH]` to `grub-devel@gnu.org` without `Signed-off-by:` |

Deliberately not sent: `03`, `04`, `06` and `20` to `23` (no user-visible or security impact, so no minor `QubesOS/*` PRs), the `arkenoi` copies of upstream QWT PRs #20 and #21, a duplicate `liteqube` report, and the optional `derivative-maker` hygiene fix.

## Completion pass (12 December 2026)

This pass looked for what the earlier waves had missed: coverage gaps, findings that were verified but never sent, claims that upstream had since disputed, open PRs with defects or red CI, and new upstream activity. Everything it sent is listed here, newest last.

| Date (UTC) | What | Where | Reference |
|---|---|---|---|
| 12 Dec 07:05 | Accepted Tu Dinh's offer to rewrite xencrsh fix 2 himself; noted that the standalone "v2 1/2" mail only replaced `__CONST_RING_SIZE()` with a literal 32 for MSVC | win-pv-devel | `<179705914649.2751945.9377829837413061700@proton.me>` |
| 12 Dec 07:12 | Told marmarek the evtchn kernel part was already on xen-devel as two separate patches (hardening first, then `IOCTL_EVTCHN_STATUS`) | [`QubesOS/qubes-issues#9717`](https://github.com/QubesOS/qubes-issues/issues/9717#issuecomment-7646967587) | comment |
| 12 Dec 07:12 | Closed our duplicate `qubes-vmm-xen#228`: on `#227` marmarek said Qubes will take the official Xen patch | [`QubesOS/qubes-vmm-xen#228`](https://github.com/QubesOS/qubes-vmm-xen/pull/228#issuecomment-7646967866) | closed with a one-line apology |
| 12 Dec 07:57 | Fixed the link to the retracted page in our closed issue | [`QubesOS/qubes-issues#11323`](https://github.com/QubesOS/qubes-issues/issues/11323) | body edited in place |
| 12 Dec 07:59 | Our issue now says the `slrt.c` item is already fixed on TrenchBoot's maintained `tb-dev` branch (`d1abbef`) | [`TrenchBoot/grub#49`](https://github.com/TrenchBoot/grub/issues/49) | body edited in place |
| 12 Dec 08:00 | Devuan 6 template: `sys-firewall` keeps forwarding when `qubes-firewall` stops ([Trace 64](../traces/64-baremetal-devuan6-sys-firewall-failopen-and-fix.txt)), unlocked passwords, `/rw` mount flags, no update channel; two patches against `R4.3-0.0.7` | e-mail to the address on the project's release-signing key (no Codeberg account) | `<179706232691.2821643.16917241167608985966@proton.me>` and 2 patch replies |
| 12 Dec 08:00 | Alpine port: `git-remote-qubes` ignores the qrexec argument, unsigned HTTP bootstrap in `qubes-builder-alpine`, OpenRC firewall and proxy, input proxy; patches 38 to 42 (39 now `v3`, which adds the file `v2` forgot) | e-mail to the author address on every commit (no Forgejo account) | `<179706235706.2821853.11098308739323581918@proton.me>` and 5 patch replies |
