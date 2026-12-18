# Post-saturation patches and the unified second pass (5 December 2026)

Models from two families reviewed each post-saturation patch series: Xen `4.19.6-7`, Linux `6.18.65`, the QEMU `9.0.2` stubdomains, `qubes-gui-daemon`, the userspace IPC, unpacker, U2F and proxy tools, `qubesd` with Linux networking and Whonix, and the second-pass commits that don't overlap with them. The most important fix stops a compromised HVM qube from crashing Xen (`p1`, now fixed upstream as XSA-549). The `p4` title-bar fix was moved into the threat-model folder and shipped as QSB-132.

## Folders

| Folder | Target, advisory and proof |
|---|---|
| [p1-xen-419](p1-xen-419/README.md)<br>19 files | Xen `4.19.6-7` hypervisor and C `xenstored` (`0001`–`0019`). Advisory: [`45-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md), [Trace 40](../../../traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt) |
| [p2-linux-618](p2-linux-618/README.md)<br>13 files | Linux `6.18.65`: `usbip` / `vhci`, `gntdev`, `pciback` AER, `blkfront` / `netfront`, `mmu_pv` (`0001`–`0013`). Advisory: [`48-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md) |
| [p3-qemu-902](p3-qemu-902/README.md)<br>20 files | QEMU `9.0.2` stubdomain: `std VGA` CVEs, `piix3-ide` with multi-range `TRIM`, `usb-uas`, xHCI, SCSI (`0001`–`0020`). Advisory: [`46-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md) |
| [p4-gui-x11](p4-gui-x11/README.md)<br>6 files | `qubes-gui-daemon` (`main` and `release4.3`; the `v4.3.18` stack, plus `v4.3.20` upstream and stack variants). Advisories and proof: [`08-MEDIUM`](../../../advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md) (commit 1/2), [`47-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/47-MEDIUM-gui-daemon-icccm-titlebar-hide-race-and-workarea-crash.md) (commit 2/2), [live Trace 39](../../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt), [live Trace 42](../../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) (lab-assisted) |
| [p5-ipc-userspace](p5-ipc-userspace/README.md)<br>15 files | `linux-utils`, `core-qrexec`, `app-u2f`, `split-gpg2`, `rpm-oxide`, `input-proxy`, `usb-proxy`. Advisory: [`50-LOW`](../../../advisories/02-outside-threat-model-worth-fixing/50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md) |
| [p6-qubesd-net-whonix](p6-qubesd-net-whonix/README.md)<br>6 files | `core-admin`, `core-agent-linux`, `onion-grater`, `whonix-firewall`. Advisory: [`49-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md) |
| [pass2-unified](pass2-unified/README.md)<br>15 files | Non-overlapping second-pass series: `core-admin`, `core-agent-linux`, `admin-linux`, `addon-whonix`, `libvirt`, `salt-dom0-update`, `gpg-sign`, `qubesdb`. Record: [Post-saturation ledger](../../../verification/verified-patches/post-saturation/README.md) |

## Where they were sent

Status on 18 December 2026 from the advisories' upstream sections. Details in each folder.

| Folder | Upstream |
|---|---|
| p1 | The IO-APIC crash (`0012`) went to the Xen security team and was fixed upstream by XSA-549 on 11 December 2026; no Qubes package carried it when checked on 16 December. Most other patches are pending or held. |
| p2 | `0009`, `0010` and `0013` were mailed as RFCs on 12 December 2026. The USB flag fixes were declined on linux-usb, and `0006` is fixed upstream in 6.18.66. Four patches were not sent. |
| p3 | Not sent: QEMU needs human-written mail and a real-name sign-off, and nothing escapes the qube's own stubdomain |
| p4 | Commit 1/2 is fixed: [qubes-gui-daemon#193](https://github.com/QubesOS/qubes-gui-daemon/pull/193) was merged on 17 December 2026 and ships in `qubes-gui-daemon` 4.3.21 with QSB-132, in the R4.3 testing repositories. Commit 2/2 is [qubes-issues#11356](https://github.com/QubesOS/qubes-issues/issues/11356) with [qubes-gui-daemon#196](https://github.com/QubesOS/qubes-gui-daemon/pull/196), both open. |
| p5 | Not reported upstream |
| p6 | Preloaded disposables, IPv6-off rules, DNS after a server change and the `onion-grater` profiles each have an open issue and pull request |
| pass2 | See the folder page |

## Stacking and duplicate files

Every folder has a `SHA256SUMS.txt` manifest (`sha256sum -c SHA256SUMS.txt`) and exact `git am --whitespace=error` stacking instructions. Full reviews from both model families, including notes on blocked provider runs, are in [`verification/verified-patches/post-saturation/`](../../../verification/verified-patches/post-saturation/README.md).

Three folders need care when stacking across folders:

- In [`p1-xen-419/`](p1-xen-419/README.md): `qubes-vmm-xen` `v4.19.6-7` in R4.3 `security-testing` ([QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt), `XSA-543`) already has `0510-xsa543.patch`, which supersedes [`../xen-qemu/11327-01-xen-419-hvm-grant-replace-p2m-type.patch`](../xen-qemu/11327-01-xen-419-hvm-grant-replace-p2m-type.patch). `0010`, `0017` and `0018` are required companions of [`../xen-qemu/11327-xen-419-xenstored-domain-uaf.patch`](../xen-qemu/11327-xen-419-xenstored-domain-uaf.patch).
- In [`p4-gui-x11/`](p4-gui-x11/README.md): apply **one** matching pair per branch: `<= v4.3.18` in R4.3 `current`, plain `v4.3.20` upstream, or `v4.3.20` plus the 5 remaining verified patches in R4.3 `current-testing` / `security-testing`.
- In [`p5-ipc-userspace/`](p5-ipc-userspace/README.md): `qubes-app-linux-usb-proxy-main.patch` (`68031959...`, rebased onto `v4.3.8` `ae8b6034f7`), `qubes-app-linux-usb-proxy-r43-v438.patch` and their two twins in [`../saturation/s6-ipc-unpacker-usb-auth/`](../saturation/s6-ipc-unpacker-usb-auth/) are byte-identical. Apply them once and keep `-r43.patch` only for `<= v4.3.7`.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
