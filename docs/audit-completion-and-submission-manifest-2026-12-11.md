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
| `xen-vhost-frontend` "no cross-guest impact" | **Refuted as stated** (shared mutex); stays a non-shipped proof of concept | Source |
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
