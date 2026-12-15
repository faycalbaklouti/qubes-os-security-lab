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
| [`robur-coop/qubes-miragevpn#24`](https://github.com/robur-coop/qubes-miragevpn/issues/24) | ingest_public discards Fragments.process reassembled packet and passes raw fragments to Nat.of_ipv4 (**Corrected 12 Dec:** fragmented replies are dropped, 0/6 on `main` and 6/6 with #25 on bare metal; that lone non-first fragments are forwarded is not supported, [record](../proofs/robur-coop__qubes-miragevpn__25/README.md)) |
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

### Anonymous `[RFC PATCH]` upstream mailing-list threads (19 threads, 41 emails, no `Signed-off-by:`)

Counts corrected on 12 December 2026. The table listed 14 threads and 23 emails under a heading that said 13 and 22. Four rows were added: the GRUB Multiboot RFC, the usbip v2 series, our reply to the netdev bot in the `kit-08` thread, and the `libxenvchan` RFC that was sent from the performance session. Archive state is from the mail ledger of 12 December 2026.

| Thread | Recipients (`To:`) | Sent Message-IDs |
|---|---|---|
| `kit-01-linux-usbip` | `Valentina Manea <valentina.manea.m@gmail.com>`, `Shuah Khan <shuah@kernel.org>`, `Greg Kroah-Hartman <gregkh@linuxfoundation.org>` | `<179702178325.2144882.12541772547559263173@proton.me>`, `<179702178326.2144882.7624358141648509609@proton.me>`, `<179702178326.2144882.7518484581531716783@proton.me>`, `<179702178326.2144882.2991073342265574680@proton.me>`, `<179702178326.2144882.5048274601340289637@proton.me>` |
| `kit-02-linux-xen-evtchn` | `Juergen Gross <jgross@suse.com>`, `Stefano Stabellini <sstabellini@kernel.org>` | `<179702185684.2145175.6463388890604751600@proton.me>`, `<179702185684.2145175.8736203703555524123@proton.me>`, `<179702185684.2145175.13195335692769596181@proton.me>` |
| `kit-03-xen-win-pv-xencrsh` | `win-pv-devel@lists.xenproject.org` | `<179702190446.2145440.3171886955490879524@proton.me>`, `<179702190446.2145440.14762913767433331982@proton.me>`, `<179702190446.2145440.6541261359790469088@proton.me>` |
| `kit-04-xen-01-ioreq` | `xen-devel@lists.xenproject.org` | `<179702194587.2145632.16535361742872397876@proton.me>` |
| `kit-04-xen-02-hvm-mmio` | `xen-devel@lists.xenproject.org` | `<179702196653.2145731.1021571642061709653@proton.me>` (superseded by XSA-549; see the 12 Dec reply below) |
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
| GRUB Multiboot ELF (`grub-multiboot-elf`) | `grub-devel@gnu.org`, Cc `Daniel Kiper` | `<179704986062.2642324.8451939378434902331@proton.me>` (12 Dec 2026 04:31 UTC; this old list no longer takes patches, so it was re-sent to the new list, see below) |
| `linux-usbip` v2 (supersedes `kit-01`) | `Valentina Manea`, `Shuah Khan`, `Greg Kroah-Hartman`; Cc `linux-usb` and earlier usbip contributors | `<179705376184.2692759.3157093445238577862@proton.me>`, `<179705376184.2692759.13853311659728962796@proton.me>`, `<179705376184.2692759.18314132770948104007@proton.me>`, `<179705376184.2692759.1152091524370514308@proton.me>`, `<179705376185.2692759.6061876429070642471@proton.me>` (12 Dec 2026 05:36 UTC; not on lore yet) |
| `libxenvchan` (performance session) | `xen-devel@lists.xenproject.org`, Cc `Anthony PERARD`, `Juergen Gross` | `<179697601127.1478221.11641778781224378619@proton.me>` (11 Dec 2026 08:00 UTC; security-audit counterpart `userspace-c/11327b-xen-419-libxenvchan-init-cleanup.patch`) |
| win-pv-devel reply (not a new thread) | `win-pv-devel`, To Tu Dinh, Cc Owen Smith | `<179705914649.2751945.9377829837413061700@proton.me>` (12 Dec 2026 07:05 UTC; accepts Tu Dinh's offer to rewrite xencrsh fix 2) |
| `xenstored` release/stubdomain use-after-free (`[RFC PATCH 0/2]`, splits bundle `03`) | `xen-devel@lists.xenproject.org`, Cc Juergen Gross, Julien Grall, Anthony PERARD, `security@xenproject.org` | `<179706346248.2832069.3370258683460011985@proton.me>` and 2 patches (12 Dec 2026 08:17 UTC) |
| `kit-06-xenstored-03-watch-stall` reply (not a new thread) | same thread, adds `security@xenproject.org` in Cc | `<179706349954.2832371.18017839594614428137@proton.me>` (12 Dec 2026 08:18 UTC; any unprivileged guest can stall `xenstored` for about 30 s per transaction) |
| `kit-06-xenstored-06-xsa514-pad` reply (not a new thread) | same thread, adds `security@xenproject.org` in Cc | `<179706350778.2832444.2870362529386535794@proton.me>` (12 Dec 2026 08:18 UTC; the `pad` bug breaks the next C `xenstored` live update in `staging` and 4.22.1) |
| `kit-04-xen-02-hvm-mmio` reply (not a new thread) | same thread | `<179706351617.2832488.1531453003000128130@proton.me>` (12 Dec 2026 08:18 UTC; superseded by XSA-549 `0822fd6794ae`, please disregard) |
| GRUB loader fixes (`[RFC PATCH 0/2]`) | `grub-devel@lists.freedesktop.org`, Cc Leo Sandoval, Marta Lewandowska, Alex Burmashev, Vladimir Serbinenko, Aaron Rainbolt | `<179706402945.2837119.16591537542667985791@proton.me>` and 2 patches (12 Dec 2026 08:27 UTC; Multiboot ELF `p_filesz`/`p_memsz` and 32-bit wrap; Xen cmdline allocation checks; GRUB `master` `3f18b9a49`; asks a maintainer to carry them) |

Notes: `QubesOS/qubes-issues#11328` (`11328a`, XSA-546) was already applied upstream in `QubesOS/qubes-linux-kernel` as `xsa546-linux.patch` across `main`, `stable-6.18`, and `stable-6.12`, so no PR was opened there. Non-GitHub forges (`ayakael.net/forge`, Codeberg) have no local credentials configured and remain published here for manual submission. QEMU `kit-05` was not mailed to `qemu-devel` to respect QEMU's `docs/devel/llm-usage.rst` policy requiring human-authored emails and non-anonymous DCO.

## Not sent upstream, and why

This section covers the patch targets from before 11 December 2026 that never had public upstream contact. The list comes from the submission ledger (106 targets, checked 12 December 2026). One row per repository, or per file for the 31 files the ledger could not match to a repository; the number after a repository name is its patch-file count. "Pending" means nothing has been posted yet: the fix waits for an end-to-end run with the patched package (the rule since 12 December 2026), or the target is still being decided. "No reason recorded yet" marks targets where none of the accepted reasons fits and a decision is still needed.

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
| `05-devuan-builder-security-hardening.diff` | Sent by e-mail on 12 Dec 2026 to the address on the project's release-signing key (no Codeberg account here): `<179706232691.2821643.16917241167608985966@proton.me>`. |
| `06-devuan-qports-security-hardening.diff` | Sent in the same e-mail as `05` on 12 Dec 2026. |
| `39-alpine-qports-qubes-vm-core-openrc-firewall-proxy-v3.diff` | Sent by e-mail to the author on 12 Dec 2026 (no Forgejo account here): `<179706235706.2821853.11098308739323581918@proton.me>`. |
| `40-alpine-qports-qubes-input-proxy-v2.diff` | Sent in the same e-mail on 12 Dec 2026. |
| `41-alpine-qports-ci-https-mirror.diff` | Sent in the same e-mail on 12 Dec 2026. |
| `42-alpine-qubes-builder-alpine-hardening-v2.diff` | Sent in the same e-mail on 12 Dec 2026. |
| `03-openqa-tests-qubesos-comment-validation.diff` | Not sent: no user or security impact (recorded 12 Dec 2026). |
| `06-gizooyx-qubes-formulas-mullvad-ipv6-futureproof.diff` | Not sent: the claim was refuted live; future-proofing only (recorded 12 Dec 2026). |
| `09-arkenoi-qubes-win-idd-driver-stage-openurl-v2.diff` | Not sent: copy of the upstream QWT PRs `qubes-core-agent-windows#20` and `#21`, which are already open. |
| `18-trenchboot-landing-zone-pcr18-tag-v2.diff` | Not sent as a PR: every commit in the project carries a real-name sign-off, and it has been unmaintained since 2021. Issue [`TrenchBoot/landing-zone#78`](https://github.com/TrenchBoot/landing-zone/issues/78) already carries the fix. |
| `08-mirage-shared-memory-ring-v2-prod-bounds.diff` | Already contacted: issue [`mirage/shared-memory-ring#45`](https://github.com/mirage/shared-memory-ring/issues/45) (10 Dec 2026) and PR [`mirage/shared-memory-ring#46`](https://github.com/mirage/shared-memory-ring/pull/46) (11 Dec 2026), both open. |
| `08-xenproject-xenvif-ring-response-bounds.diff` | Sent privately to `security@xenproject.org` on 10 Dec 2026. Not sent publicly: superseded by Tu Dinh's v2 xenvif series on win-pv-devel (patches 01, 02, 03 and 07). The xenbus patches of the same set are covered too: 1/2 is upstream as `b1ca5ca`, 2/2 by Rafał Wojdyła's v3 1/2. |
| `09-xenproject-xeniface-wmi-bounds.diff` | Not sent: superseded hunk by hunk by Mounah's xeniface series, merged as `9a029c7`..`e2ae4b0` on 11 Dec 2026. |
| `fwupd-contrib-qubes-2.0.16-s5b.patch` | Same files as the merged [`fwupd/fwupd#11575`](https://github.com/fwupd/fwupd/pull/11575); any remaining hunks: Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `apparmor-profile-dist` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `bindp` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `Contents` (1) | Not sent: the repository has been read-only since August 2023; its content moved to the Qubes forum. |
| `corridor` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `damngpl` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `git-remote-qubes` (2) | Not sent: the `assert`-based allow-list only weakens under `python -O`, which no shipped configuration uses. The Alpine copy (patch `38`) went to its author by e-mail on 12 Dec 2026. |
| `hardened-kernel` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `initializer-dist` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `kicksecure-meta-packages` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `legacy-dist` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `liteqube` (1) | Not sent: the maintainer's own open PR #20 already fixes the `core-tor` leak (recorded 12 Dec 2026). |
| `live-config-dist` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `msgcollector` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `nixos-qubes` (1) | Not sent: the project requires a commit trailer that names the AI model used, which our rules don't allow. Small functional bug (`qubes.GetDate` argument handling) on an experimental NixOS dom0. |
| `panic_report` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `qcrypt` (1) | Not sent: dom0-local key-backup file mode and a spaces-in-mount-point corner case; no user or security impact. |
| `qubes-anaconda-addon` (1) | Corrected 12 Dec: not sent yet. Initial setup ignores unticking "Automatically accept USB keyboard" (still on `main`); only unit tests exist. Worth an issue and PR after a nested-VM installer run shows the `sys-usb` keyboard policy before and after ([status](not-sent-accounting-2026-12-12.md#3-e-qubes-anaconda-addon)). |
| `qubes-ansible` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-ansible-collections` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-app-linux-gpg-sign` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-app-linux-img-converter` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-app-linux-input-proxy` (4) | Not sent: no gain beyond the documented design (the kernel drops the out-of-range codes), and it overlaps `qubes-app-linux-input-proxy#43`. |
| `qubes-app-linux-pdf-converter` (2) | Older patches not sent: no impact beyond the documented design. Sent on 12 Dec 2026 after end-to-end runs: [`QubesOS/qubes-issues#11393`](https://github.com/QubesOS/qubes-issues/issues/11393) with PR [`qubes-app-linux-pdf-converter#67`](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/67) (archive failure for files on another filesystem), and issues [`qubes-issues#11394`](https://github.com/QubesOS/qubes-issues/issues/11394) (`Pages:` title) and [`qubes-issues#11397`](https://github.com/QubesOS/qubes-issues/issues/11397) (`--password` needs `qpdf`), all `[low priority]`. |
| `qubes-app-linux-snapd-helper` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-app-linux-split-gpg` (1) | Corrected 12 Dec: sent on 12 Dec 2026 after an end-to-end run on bare metal, as issue [`QubesOS/qubes-issues#11398`](https://github.com/QubesOS/qubes-issues/issues/11398) with the patch linked (no PR). The planted trust is cleared by resetting the key's ownertrust, not by `gpg --update-trustdb` (advisory 07, WORKAROUNDS section 11). |
| `qubes-app-linux-split-ssh` (2) | Older patches not sent: forcing `ssh-agent -P ""` breaks PKCS#11 users, and the rest is same-qube. Sent on 12 Dec 2026: a comment on [`QubesOS/qubes-issues#1962`](https://github.com/QubesOS/qubes-issues/issues/1962) ([comment 7649654888](https://github.com/QubesOS/qubes-issues/issues/1962#issuecomment-7649654888)) with the tested agent filter (hardening; split-ssh makes no isolation promise between clients of one agent), and a separate bug, [`qubes-issues#11396`](https://github.com/QubesOS/qubes-issues/issues/11396) with PR [`qubes-app-linux-split-ssh#3`](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3) (key options dropped on Fedora vaults under SELinux). |
| `qubes-app-shutdown-idle` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-app-split-browser` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-app-split-git` (1) | Not sent: fetch has not worked since 2018, so nobody uses the affected path, and the package is not built for R4.3. |
| `qubes-app-u2f` (4) | Not sent: duplicates `QubesOS/qubes-issues#10981` and `#11131` and `qubes-app-u2f#42` and `#44`, and affects only the same qube. The newer multi-key sign-in bug in `qubes-ctap` 2.0.8 is known upstream: someone else reported it with a fix on `qubes-app-u2f#43` (25 Nov), and the maintainer acknowledged it. |
| `qubes-app-yubikey` (1) | Corrected 12 Dec: sent on 12 Dec 2026 after an end-to-end run on bare metal, as [`QubesOS/qubes-app-yubikey#25`](https://github.com/QubesOS/qubes-app-yubikey/pull/25) (no qubes-issues ticket). |
| `qubes-builder-debian` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-builderv2-github` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-core-admin-addon-bridge-device` (1) | Not sent: the maintainer's PR #3 already fixes the busy loop, the async calls and `device_protocol`; the agent patch was withdrawn as cosmetic. |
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
| `qubes-gui-agent-xen-hvm-stubdom` (4) | Corrected 12 Dec: not sent. Contained to the qube's own stubdomain; the surface release was fixed on `main` by Qubes (`e859d11`, `766724f`); the legacy-branch file (`33`) is end of life. Only the viewer-disconnect fix (full-tcb `17`) would justify a PR, after a bare-metal run shows the HVM qube dying on stock ([status](not-sent-accounting-2026-12-12.md#3-c-qubes-stubdomain-repositories)). |
| `qubes-gui-rust` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-infrastructure` (2) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-keepass` (1) | Corrected 12 Dec: sent on 12 Dec 2026 after the whole tool was run end to end on bare-metal Xfce, as [`codewhitesec/qubes-keepass#14`](https://github.com/codewhitesec/qubes-keepass/pull/14) (fixes #10). |
| `qubes-linux-pvgrub2` (1) | The GRUB `kern/xen/cmdline` allocation fix went upstream instead: patch 2 of the RFC mailed to `grub-devel@lists.freedesktop.org` on 12 Dec 2026 (`<179706402945.2837119.16591537542667985791@proton.me>`). No Qubes PR. |
| `qubes-linux-template-builder` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-mgmt-salt` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-mgmt-salt-base` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-mgmt-salt-base-overrides` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-mgmt-salt-base-topd` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-mgmt-salt-dom0-qvm` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-mgmt-salt-dom0-update` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-network-server` (1) | Not sent: tidying with no observable effect (the shutdown typo path returns early anyway). |
| `qubes-nixos-template` (1) | Not sent: `services.qubes.sshd` listens on the network, but this is hardening only; no login is possible with the defaults (PAM has no `nullok`, `PermitEmptyPasswords no`). |
| `qubes-pass` (1) | Sent on 12 Dec 2026 after an end-to-end run: [`Rudd-O/qubes-pass#16`](https://github.com/Rudd-O/qubes-pass/pull/16) (`[low priority]`, `PassRead` exits 0 when `pass` fails). |
| `qubes-pecheck` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-python-hid` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-qmenu` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-qvm-screenshot-tool` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-remote-desktop` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-remote-support` (1) | Not sent: package not shipped for R4.2/R4.3 (`QubesOS/qubes-issues#8140`, magic-wormhole missing in Fedora); the remote helper already gets a full `dom0` shell. |
| `qubes-repo-templates` (2) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-rpm-oxide` (4) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-salt` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-screenshooter` (1) | Corrected 12 Dec: sent on 12 Dec 2026 after an end-to-end run on bare metal, as [`nil0x42/qubes-screenshooter#4`](https://github.com/nil0x42/qubes-screenshooter/pull/4) (refs #3). |
| `qubes-shared-folders` (1) | Sent on 12 Dec 2026 after an end-to-end run: [`Rudd-O/qubes-shared-folders#29`](https://github.com/Rudd-O/qubes-shared-folders/pull/29) (a subfolder request follows a symlink out of the share). The new 9-line patch also closes the "two overlapping grants" case that the older published patch left open. |
| `qubes-sync` (1) | Not sent: no impact. The Qubes input firewall drops port 873, the `chmod 777` advice is same-qube only, and the project is dormant. |
| `qubes-template-kicksecure` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `qubes-template-whonix` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `qubes-tpm-extra` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `qubes-tunnel` (1) | Not sent: it fails closed. The nftables breakage is known upstream (`tasket/Qubes-vpn-support` #72, PRs #71 and #76), and the fix is a port. |
| `qubes-url-redirector` (1) | Not sent: one-hop allow-list skip on Google redirect URLs; later requests are still filtered; no impact shown. |
| `qubes-virtgpu-host` (1) | Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230)). |
| `Qubes-VM-hardening` (1) | Not sent: the repository is archived and read-only. |
| `qubes-vmm-xen-stubdom-linux` (4) | Corrected 12 Dec: not sent. `vchan-socket-proxy` and `init` read only dom0's trusted QMP socket and `dm-argv`; the log rate limit (`22`) stays in the stubdomain. Only the `Patch0005` config write-back fix would justify a PR, after a passthrough run shows a wrong value written on stock ([status](not-sent-accounting-2026-12-12.md#3-c-qubes-stubdomain-repositories)). |
| `qubes-vpn` (1) | Not sent: no commit since November 2017 and issues go unanswered, so a report reaches nobody; IPv6 is off by default. The finding, patch and workaround stay here (advisory 54). |
| `Qubes-vpn-support` (1) | Not sent: the boot window is a symptom of the known breakage in issue #72, already fixed by the open community PR #71. |
| `qubes-wireguard` (1) | Not sent: rule hygiene only; 0 leaked packets before the change. |
| `qubes_ansible` (1) | Not sent: superseded by `QubesOS/qubes-ansible`, which handles the same `put_file` case (advisory 42). |
| `QubesOS-Scripts` (1) | Not sent: `curl --fail` robustness only; all 39 download URLs returned 200 on 12 Dec 2026. |
| `ro-mode-init` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `sdwdate` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `sdwdate-gui` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `securedrop-client` (1) | Not sent: hardening bundle without demonstrated impact. |
| `securedrop-workstation-keyring` (1) | Not sent: developer-only CI and Makefile issues in a fork; FPF tracks the branch-name bug (#52) and is moving CI (#54). |
| `setup-wizard-dist` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `shaker` (1) | Sent on 12 Dec 2026 after end-to-end runs: [`unman/shaker#36`](https://github.com/unman/shaker/pull/36) (`sys-git` ignores the qrexec argument) and [`unman/shaker#37`](https://github.com/unman/shaker/pull/37) (expired GitHub CLI signing key). Corrected 12 Dec: also [`unman/shaker#38`](https://github.com/unman/shaker/pull/38) (Fedora clients hang because `git-qrexec`'s logging line reads git's stdin). |
| `swap-file-creator` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `tb-starter` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `tb-updater` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `tfc` (1) | Not sent: a Networked Computer-side denial of service, which TFC's threat model lists as out of scope. |
| `tirdad` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `tor-ctrl` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `trousers` (1) | Not sent: no activity since 2020 and a silent list; the effect is a crash equal to deleting the file. |
| `usability-misc` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `vm-config-dist` (1) | Intra-qube hardening with no cross-qube impact shown. Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62). |
| `wyng-backup` (2) | Not sent as an issue or PR: Codeberg, no credentials here. The maintainer was e-mailed directly on 10 Dec 2026. Corrected 12 Dec: he answered on 11 Dec and opened [`tasket/wyng-backup#311`](https://codeberg.org/tasket/wyng-backup/issues/311) with a mitigation. |
| `wyng-util-qubes` (2) | Not sent as an issue or PR: Codeberg, no credentials here. The maintainer was e-mailed directly on 10 Dec 2026. |
| `xen.git` (12) | Six `staging` patches went to xen-devel as RFCs on 11 Dec 2026 (see the mail table); the straddling-MMIO one is superseded by XSA-549. The C `xenstored` bundle `03` was split and its two fixes went as an RFC on 12 Dec 2026 (`<179706346248.2832069.3370258683460011985@proton.me>`). Boot and hypervisor hardening: the MTRR save fix (`p1/0016`, a real bug since 4.12) is pending; `s1/0003` (one half), `s1/0004`, `p1/0015`, the libxl QMP fix and a libxl `EAGAIN` fix are pending as low priority; `s1/0001`, `s1/0002`, the other half of `s1/0003`, `p1/0002` and `p1/0004` are held (impact not established); `s1/0007`, `p1/0006` to `0009` and `0019` are held until the decompressor series is synced with Linux (`b822ad8d702d`, `d4dba3b9c03a`, `69919be2b93e`); `s1/0005`, `0008`, `0009`, `0011`, `0013`, `0014`, `0015` and `p1/0011` are dropped (dom0-trusted input, dead paths, or impossible hardware cases); `s1/0010` is fixed upstream (`38492dc098`). RFCs for the vPIC poll race, the vCPU time area race, the MSI-X descriptor race and the grant-table `-EPERM` case are prepared and not mailed yet ([Xen re-check](../verification/xen-recheck-2026-12-12/README.md)). |
| `xen.git/qubes-vmm-xen` (38) | Not sent as `QubesOS/qubes-vmm-xen` PRs: Qubes takes Xen fixes through upstream point releases (marmarek on [`#229`](https://github.com/QubesOS/qubes-vmm-xen/pull/229) and [`#227`](https://github.com/QubesOS/qubes-vmm-xen/pull/227)). Three are now covered upstream by XSA-549, XSA-550 and XSA-551; the rest follow the `xen.git` row. |
| Linux Xen drivers (`linux-kernel/11331b`, `c`, `e`, `f`, `g`; `p2-linux-618/0006`–`0013`; `s3/S3-05-K3`) | Corrected 12 Dec: `11331e`, `p2/0009`, `p2/0010` and `p2/0013` are in end-to-end tests on bare metal and go out only if those runs confirm them. The rest is not sent: same-domain only (`11331b`, `11331c`), not used by Qubes (`11331g`), needs a compromised stubdomain or a real AER event (`11331f`, `p2/0007`, `p2/0008`), dropped by review (`p2/0011`, `p2/0012`), fixed upstream (`p2/0006`), or a Qubes-only suspend patch with no reproducer (`S3-05-K3`). Roger Pau Monné declined on 11 Dec to carry our anonymous blkback RFC under his name ([status](not-sent-accounting-2026-12-12.md#3-a-linux-kernel-xen-drivers)). |
| QEMU (`p3-qemu-902/0001`–`0020`, `s2-qemu-stubdom/01c`, `03`, `04`) | Corrected 12 Dec: not sent, for the same reason as `kit-05`: QEMU's `docs/devel/llm-usage.rst` requires human-written mail and a real-name DCO. Most files backport fixes upstream QEMU already has to the QEMU 9.0.2 of R4.3 stubdomains; `01c` is already fixed on Qubes `main`; `p3/0004` is Qubes-only and follows the stubdomain rows ([status](not-sent-accounting-2026-12-12.md#3-b-qemu)). |
| Xen `h10-02`, `m2-04`, `11327b` | Corrected 12 Dec: `h10-02` not sent, no impact demonstrated (advisory 22). `11327b` is covered by the `libxenvchan` RFC of 11 Dec. `m2-04` not sent: the `EAGAIN` path reads libxl's own socket in dom0, and the reconnect-marker part is Qubes patch `0607`, where the stubdomain is already the QMP peer ([status](not-sent-accounting-2026-12-12.md#3-d-xen)). |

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

The `qubes-core-admin-linux#253` udev rule was also run in the nested lab dom0 (kernel 6.18.64, systemd 256.17): on `add` it raised the limit from 1024 to 65536, kept a custom value of 2048, and ignored `change` events. The rule was removed and the limit restored afterwards.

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
| GNU GRUB | none | anonymous `[RFC PATCH 0/2]` without `Signed-off-by:` to `grub-devel@lists.freedesktop.org` (`<179706402945.2837119.16591537542667985791@proton.me>`); a first copy went to the old `grub-devel@gnu.org` list, which no longer takes patches |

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
| 12 Dec 08:04 | Restored 9 docstring lines that the `release4.3` cherry-pick of our #1008 (`a1bc31ab`) dropped; the file is byte-identical to `16d5a733` again | [`QubesOS/qubes-core-admin#1018`](https://github.com/QubesOS/qubes-core-admin/pull/1018) | signed PR against `release4.3` |
| 12 Dec 08:06 | Our PR now also names #544 and #545 as red for the same pylint 4.2 reason | [`QubesOS/qubes-core-admin-client#542`](https://github.com/QubesOS/qubes-core-admin-client/pull/542) | body edited in place |
| 12 Dec 08:16 | Revised commit `5d329b7` after review: dropped the SshAgent filter, fixed the invalid `:` in the `audiovm` policy arguments, removed a no-op `0.0.0.0` check; title and body updated; three review replies | [`ben-grande/qusal#148`](https://github.com/ben-grande/qusal/pull/148) | [reply 1](https://github.com/ben-grande/qusal/pull/148#discussion_r4897693633), [reply 2](https://github.com/ben-grande/qusal/pull/148#discussion_r4897693727), [reply 3](https://github.com/ben-grande/qusal/pull/148#discussion_r4897693808) |
| 12 Dec 08:17 | `[RFC PATCH 0/2] tools/xenstored: fix use-after-free after XS_RELEASE with a stubdomain` (the two guest-reachable parts of bundle `03`) | xen-devel, Cc the `xenstored` maintainers and `security@xenproject.org` | `<179706346248.2832069.3370258683460011985@proton.me>` and 2 patches |
| 12 Dec 08:18 | Added `security@xenproject.org` to two earlier threads: any guest can stall `xenstored` about 30 s per transaction, and the XSA-514 follow-up `pad` bug breaks the next C `xenstored` live update | xen-devel | `<179706349954.2832371.18017839594614428137@proton.me>`, `<179706350778.2832444.2870362529386535794@proton.me>` |
| 12 Dec 08:18 | Told the list our straddling-MMIO RFC is superseded by XSA-549 | xen-devel | `<179706351617.2832488.1531453003000128130@proton.me>` |
| 12 Dec ~08:20 | Signed follow-up commit `86d7cc8` closes the `.Xresources` symlink race in our own fix (the file is now read inside the jail); description updated | [`BawdyAnarchist/quBSD#14`](https://github.com/BawdyAnarchist/quBSD/pull/14) | PR head `86d7cc8` |
| 12 Dec 08:24 | Our issue now matches #148: event names use `_`, the SshAgent filter is left to upstream, the endpoint claim is narrowed | [`ben-grande/qusal#147`](https://github.com/ben-grande/qusal/issues/147) | body edited in place |
| 12 Dec 08:27 | `[RFC PATCH 0/2]` with the GRUB Multiboot ELF fix and the Xen cmdline allocation checks, asking a maintainer to carry them (GRUB takes merge requests on its GitLab, where we have no account) | `grub-devel@lists.freedesktop.org`, Cc the four GRUB maintainers and the `cmdline.c` author | `<179706402945.2837119.16591537542667985791@proton.me>` and 2 patches |
| 12 Dec ~09:20 | Revised both PRs: #242 now enforces `specialtarget=dns` together with `proto=` and no longer skips unresolved drop rules (3 signed commits); #241 got a corrected commit message. Both were drafts until an end-to-end run on bare metal passed, then marked ready with the results in their bodies, which link the [published records](../proofs/mirage__qubes-mirage-firewall__241-242/) | [`mirage/qubes-mirage-firewall#241`](https://github.com/mirage/qubes-mirage-firewall/pull/241), [`#242`](https://github.com/mirage/qubes-mirage-firewall/pull/242) | heads `15dbfed1` and `e76dc9a2` |
| 12 Dec 10:27 | `[RFC PATCH 0/4] usbip: fix use-after-free and cleanup bugs in stub and vhci` (two `stub_rx` use-after-frees, URB array cleanup, unsent vhci unlinks; [proof](../proofs/linux__usbip__stub-rx-vhci-four-fixes/README.md)) | linux-usb; To Valentina Manea, Shuah Khan, Greg Kroah-Hartman | `<179707125195.2941208.7396187423049414477@proton.me>` and 4 patches |
| 12 Dec 11:00 | End-to-end follow-up to the `xenstored` release/stubdomain RFC ([proof](../proofs/xen__xenstored__release-stubdom-uaf/README.md)) | xen-devel, same Cc | `<179707316281.3086952.18110411252814334992@proton.me>` |
| 12 Dec 11:31 | Converted to draft: the live Xen 4.19.6 grant run passed, but the QEMU vhost-user grant frontend it fixes is not shipped in Qubes 4.3.2 | [`QubesOS/rust-vmm#1`](https://github.com/QubesOS/rust-vmm/pull/1) | draft |
| 12 Dec 12:14 | Correction to the Devuan mail: the firewall numbers compared different stop methods, patch 2/2 fixes only the `qubes-network-restart` case, and `deb.devuan.org` in patch 1/2 has no HTTPS certificate | e-mail, same thread | `<179707757559.3247860.1183095056139485143@proton.me>` |
| 12 Dec 12:14 | Follow-up to the Alpine mail after the end-to-end runs: 1/4 and the builder fix confirmed, 2/4 withdrawn, 3/4 reason corrected (v2 attached), 4/4 not run | e-mail, same thread | `<179707759743.3248091.18259957295434899743@proton.me>` |
| 12 Dec 12:20 | Clamp `bytesused` of queued output buffers ([proof](../proofs/v4l2loopback__v4l2loopback__qbuf-bytesused/README.md)) | [`v4l2loopback/v4l2loopback#685`](https://github.com/v4l2loopback/v4l2loopback/pull/685) | PR |
| 12 Dec 12:22 | End-to-end follow-up to the GRUB RFC ([proof](../proofs/gnu-grub__grub__multiboot-xen-cmdline/README.md)); held for list moderation because the sender is not subscribed | `grub-devel@lists.freedesktop.org`, same Cc | `<179707812793.3310668.7475098066016758014@proton.me>` |
| 12 Dec 13:28 | `git-qrexec` logging line reads git's stdin, so Fedora clients hang ([proof](../proofs/unman__shaker__git-qrexec-stdin/README.md)) | [`unman/shaker#38`](https://github.com/unman/shaker/pull/38) | PR |
| 12 Dec 13:37 | `yk-auth` accepts logins when the key file is empty or invalid ([proof](../proofs/QubesOS__qubes-app-yubikey__empty-key-login/README.md)) | [`QubesOS/qubes-app-yubikey#25`](https://github.com/QubesOS/qubes-app-yubikey/pull/25) | PR |
| 12 Dec 13:37 | A Split GPG client can make the backend trust any key in its keyring, for all clients ([proof](../proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md)) | [`QubesOS/qubes-issues#11398`](https://github.com/QubesOS/qubes-issues/issues/11398) | issue, Minor bug template, patch linked |
| 12 Dec 13:38 | Screenshots sent unstripped when `xwininfo` or ImageMagick is missing ([proof](../proofs/nil0x42__qubes-screenshooter__unstripped-send/README.md)); the dom0 script does nothing on Xfce ([proof](../proofs/codewhitesec__qubes-keepass__xfce-window-id/README.md)) | [`nil0x42/qubes-screenshooter#4`](https://github.com/nil0x42/qubes-screenshooter/pull/4), [`codewhitesec/qubes-keepass#14`](https://github.com/codewhitesec/qubes-keepass/pull/14) | PRs |
| 12 Dec 13:40 | Split `#11331` as HW42 asked: the policy-handler hang is now its own issue; `qubes-core-qrexec#256` now fixes both | [`QubesOS/qubes-issues#11399`](https://github.com/QubesOS/qubes-issues/issues/11399), [`#11331`](https://github.com/QubesOS/qubes-issues/issues/11331#issuecomment-7652595005) | new issue, body edit and reply |
| 12 Dec 13:46 | `qubesd` on `main` rejects an empty firewall rule list and empty notes ([proof](../proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md)); marmarek replied that he hit it himself | [`QubesOS/qubes-issues#11400`](https://github.com/QubesOS/qubes-issues/issues/11400), [`QubesOS/qubes-core-admin#1019`](https://github.com/QubesOS/qubes-core-admin/pull/1019) | issue and PR |

Corrected 12 Dec: the last 13 rows were added by a completeness sweep; these actions had been sent but were not listed here yet.

## Late 12 December to 14 December 2026

Every issue and pull request the audit opened, with its current state, is now on the generated [submissions page](submissions.md). This section lists what that page doesn't: patches sent to mailing lists, and comments, reviews and test results on existing threads. Proof records published in this period are indexed in [`proofs/README.md`](../proofs/README.md).

### Patches mailed to mailing lists

All are anonymous `[RFC PATCH]` mails without `Signed-off-by:` that ask a maintainer to take the patch over, like the earlier ones in this file.

| Date (UTC) | Patch | To and Cc | Message-ID |
|---|---|---|---|
| 12 Dec 21:06 | `xen/privcmd: forbid relocating privcmd VMAs with mremap()` | Juergen Gross, Stefano Stabellini; Cc Oleksandr Tyshchenko, Jan Beulich, `security@xenproject.org`, xen-devel, LKML | `<179710951130.3730541.16511326580612760178@proton.me>` |
| 12 Dec 21:07 | `xen/privcmd: validate the VMA in privcmd_ioctl_mmap_resource()` | the same | `<179710958040.3731173.1329525945302665159@proton.me>` |
| 12 Dec 21:10 | `x86/viridian: prevent overflow and zero interval in start_stimer()` | xen-devel; Cc Paul Durrant, Jan Beulich, Andrew Cooper, Roger Pau Monné, Teddy Astie, `security@xenproject.org` | `<179710976338.3732406.5946460840315570186@proton.me>` |
| 12 Dec 21:12 | `[net] xen-netback: check the control ring producer index` | Wei Liu, Paul Durrant, the netdev maintainers; Cc `security@xenproject.org`, Juergen Gross, xen-devel, netdev | `<179710989817.3733247.18008165618947494723@proton.me>` |
| 12 Dec 21:13 | `[net] xen-netfront: do not read RX responses twice` | Juergen Gross, Stefano Stabellini, the netdev maintainers; Cc `security@xenproject.org`, Oleksandr Tyshchenko, Jan Beulich, xen-devel, netdev | `<179710996930.3733725.12311529091625463099@proton.me>` |
| 12 Dec 21:15 | `xenvif: Validate GSO packet headers and length before segmenting` | win-pv-devel; Cc Owen Smith, Tu Dinh, Cesaire Mounah | `<179711007295.3734553.2199098032049235609@proton.me>` |
| 12 Dec 21:18 | `[0/2] VT-d: walk all fault registers and stop RMRR scope walks at the end`, and patch 1/2 | xen-devel; Cc Jan Beulich, Andrew Cooper, Roger Pau Monné, Teddy Astie | `<179711021235.3735659.5086459426218107048@proton.me>`, `<179711021235.3735659.13639715847617383918@proton.me>`. Patch 2/2 was refused by the mail provider's sending limit and had not been sent by 14 December. |
| 13 Dec 15:37 | `x86/vhpet: handle concurrent re-arming of level-triggered timers` ([proof](../proofs/xenproject__xen__hpet-isr-race/README.md)) | xen-devel; Cc Jan Beulich, Andrew Cooper, Roger Pau Monné, Teddy Astie | `<179717625169.142450.15517976683774617437@proton.me>` |
| 13 Dec 15:38 | `x86/PoD: restrict MAX_ORDER bypass to control domain and coalesce chunks` ([proof](../proofs/xenproject__xen__pod-order-and-chunk/README.md)) | xen-devel; Cc Jan Beulich, Andrew Cooper, Roger Pau Monné, Teddy Astie, Anthony PERARD, Michal Orzel, Julien Grall, Stefano Stabellini | `<179717629095.143140.6931142555598883112@proton.me>` |

### Comments, reviews and test results

| Date (UTC) | What | Where |
|---|---|---|
| 12 Dec 23:55 | Answered a reviewer's question on our PR: the parentheses stay because `black` re-wraps the long line | [`QubesOS/qubes-anaconda-addon#30`](https://github.com/QubesOS/qubes-anaconda-addon/pull/30#discussion_r4901337759) |
| 12 Dec 23:55 | Answered ben-grande's invitation: PRs for user reports (`qubes-core-admin#1024`, `#1025`, `#1026`) and diagnoses on `#10558` and `#8867` | [`QubesOS/qubes-issues#11402`](https://github.com/QubesOS/qubes-issues/issues/11402#issuecomment-7662363461) |
| 13 Dec 02:12 to 02:38 | Replaced the test sections of eight of our PRs with live before and after traces from Qubes-Whonix 18 (and, for `qubes-core-admin-addon-whonix#32`, from Qubes OS 4.3.2 with the built RPMs) | `Whonix/anon-gw-anonymizer-config#11`, `Kicksecure/open-link-confirmation#6`, `Kicksecure/privleap#12`, `QubesOS/qubes-core-admin-addon-whonix#32`, `Whonix/qubes-whonix#11`, `Kicksecure/systemcheck#8`, `Kicksecure/tor-control-panel#7`, `Whonix/whonix-firewall#22` |
| 13 Dec 02:31 | Confirmed that the issue affects 4.3, with a live loop-device reproduction | [`QubesOS/qubes-issues#3437`](https://github.com/QubesOS/qubes-issues/issues/3437#issuecomment-7664436710) |
| 13 Dec 15:23 to 15:25 | Split our PR into four commits and moved its design questions to a new issue; pushed a smaller revision of our ssh-agent PR and asked whether its length check belongs in `ocaml-ssh-agent` | [`mirage/mirage-qubes#84`](https://github.com/mirage/mirage-qubes/pull/84#issuecomment-7674964247), [`#85`](https://github.com/mirage/mirage-qubes/issues/85), [`reynir/qubes-mirage-ssh-agent#20`](https://github.com/reynir/qubes-mirage-ssh-agent/pull/20#issuecomment-7674977406) |
| 13 Dec 15:34 | Diagnosis comment | [`QubesOS/qubes-issues#11050`](https://github.com/QubesOS/qubes-issues/issues/11050#issuecomment-7675106112) |
| 13 Dec 16:55 | Test results for palainp's fixes, as palainp asked: bare-metal Qubes OS 4.3.2, before and after ([proof](../proofs/mirage__qubes-mirage-firewall__243-244/README.md), [proof](../proofs/palainp__qubes-mirage-dnshole__14/README.md)) | [`mirage/qubes-mirage-firewall#243`](https://github.com/mirage/qubes-mirage-firewall/pull/243#issuecomment-7676363623), [`#244`](https://github.com/mirage/qubes-mirage-firewall/pull/244#issuecomment-7676366459), [`palainp/qubes-mirage-dnshole#14`](https://github.com/palainp/qubes-mirage-dnshole/pull/14#issuecomment-7676368626) |
| 13 Dec 16:56 | Closed our PRs in favour of those fixes | [`mirage/qubes-mirage-firewall#242`](https://github.com/mirage/qubes-mirage-firewall/pull/242#issuecomment-7676372402), [`palainp/qubes-mirage-dnshole#13`](https://github.com/palainp/qubes-mirage-dnshole/pull/13#issuecomment-7676373326) |
| 14 Dec 03:57 | Review of crass's draft for `qubes-issues#7000`: test results and one inline suggestion ([proof](../proofs/QubesOS__qubes-core-admin-linux__7000-stale-loop-export/README.md)) | [`QubesOS/qubes-core-admin-linux#246`](https://github.com/QubesOS/qubes-core-admin-linux/pull/246#pullrequestreview-6324499544) |
| 14 Dec 04:23 to 04:37 | The first paragraph of 17 open security items now says on what grounds each is a security issue (edited in place) | issues `#11318`, `#11319`, `#11321`, `#11325`, `#11351`, `#11408`, `#11412`, `#11413`; PRs `qubes-core-admin#999`, `#1000`, `#1029`, `qubes-core-agent-linux#704`, `qubes-gui-daemon#193`, `qubes-anaconda-addon#30`, `qubes-core-qrexec#263`, `qubes-mgmt-salt#50`, `Gizooyx/qubes-os-helper#2` |
| 14 Dec 04:41 | Renamed our issue: "static-IP" became "manually set IP", as unman asked on 11 Dec | `QubesOS/qubes-issues#11365` |
| 14 Dec 04:41 | Replied to the reporter: no attacker is involved, the leak framing is conceded, and documentation versus a patch is left to the maintainers | [`QubesOS/qubes-issues#11352`](https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7687829732) |
| 14 Dec 04:42 | Replied to marmarek: agreed that the restore summary should say why, and that the command line tool should stop early as ben suggested | [`QubesOS/qubes-issues#10558`](https://github.com/QubesOS/qubes-issues/issues/10558#issuecomment-7687833015) |
| 14 Dec 04:42 | Explained the red CI on our approved PR: a Windows builder timeout before this component was built | [`QubesOS/qubes-gui-agent-windows#16`](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16#issuecomment-7687836398) |
| 14 Dec 04:42 | Closed our PR unmerged: a Kicksecure developer already has the same change on their own branch | [`Kicksecure/privleap#12`](https://github.com/Kicksecure/privleap/pull/12#issuecomment-7687840078) |
| 14 Dec 05:13 | Explained to the reporter that the issue was opened with a capture from an early lead in our repository that we never submitted, and told ryrona2 that we are checking the start-up ordering | [`QubesOS/qubes-issues#11352`](https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7688371138) |
