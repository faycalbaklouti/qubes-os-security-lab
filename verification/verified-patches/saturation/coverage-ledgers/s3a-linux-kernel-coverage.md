# Saturation Lane S3 — Coverage Ledger

Date: 2026-12-04 · Lane: `/srv/qubes-lab/runs/saturation-20261204/lane-s3/` · Findings: `findings.md`

## 1. Baselines and provenance

| Item | Value | How verified |
|---|---|---|
| Linux source | `linux-6.18.65.tar.xz` sha256 `c92606f9…801d` | matches kernel.org `sha256sums.asc` |
| Qubes base | `/srv/qubes-lab/tcb/linux-6.18` commit `ba4fc73ae` ("Linux 6.18.65 with Qubes stable-6.18 patches") | cloned with `--shared` into `src/` (tcb untouched); rebuilt independently from the tarball + all 18 `stable-6.18` patches in `kernel.spec.in` order (`patch -F0`): 91,264 files byte-identical, only `Documentation/.renames.txt` is absent from the git base (`logs/verify-qubes-base.log`) |
| 14 verified patches | `tracker/patches/verified/linux-kernel/*.patch` | `sha256sum -c SHA256SUMS.txt` OK; applied with `git am --whitespace=error` → branch `s3-baseline` = `5307543fb` |
| Note on tcb branch | tcb `fix/security-hardening` (`91a87215b`) carries **older** 11328a/11331c (patch-id mismatch, gntdev differs by 120 lines) | `git patch-id` comparison; lane uses the tracker versions |
| Lane fix branch | `fix/security-hardening` = `s3-baseline` + K1 `69a30ad7` + K2 `9f18d48d` + K3 `1e27e109` (after the Gemini-review follow-up; `logs/git-am-check.log` reproduces both trees with `git am --whitespace=error`) | `git log` |
| Kernel config | official `/boot/config-6.18.65-1.qubes.fc41.x86_64` from `kernel-6.18.65-1.qubes.fc41.x86_64.rpm` (current-testing, RSA key `1c3d9b627f3fada4`, digests OK) | equals the config generated from `stable-6.18` `config-base`+`config-qubes`+`config-rust` for every `XEN*/USBIP*/PCI*/USB_*` symbol; host lacks GCC plugins/Rust (dropped by olddefconfig, irrelevant to these drivers) |
| Module.symvers | from signed `kernel-devel-6.18.65-1.qubes.fc41` | used for modpost of strict module builds |
| Shipped modules | `kernel-modules-6.18.65-1.qubes.fc41` contains `updates/u2mfn.ko`, `updates/module/dummy_psu.ko`, `updates/module/dummy_backlight.ko`, `updates/v4l2loopback.ko`, `usbip-*.ko`, `xen-pciback.ko`, `xen-scsiback.ko` | `rpm -qlp`; u2mfn `srcversion 9784A0D7AEAE382794C3459` = lane build; dummy_psu uses `strncpy` ⇒ gitlink 49475d8 |
| Upstream freshness (2026-12-04 `git ls-remote`) | qubes-linux-kernel `main` 3510738 (7.3.6), `stable-6.18` c809a72 (6.18.65); dummy-backlight 25761cb; dummy-psu 4602afb; zfs b6b27b0 (2.4.5); zfs-dkms 5df69e7 (2.4.5) — all equal to the local clones | OpenZFS latest release = 2.4.5 (2026-12-03) |
| Upstream Linux reference | mainline `v7.4-rc5-288-g007722b8211` (2026-12-03), longterm 6.18.66 (2026-11-30) | `mainline/` partial clone, `stable/patch-6.18.65-66` |
| Live lab | **not touched** (no dom0 access in this lane). Inventory file lists lab dom0 kernel 6.18.64; 6.18.65 is in `current-testing`. | no live claims made |
| Strict build | `KCFLAGS="-Wall -Wextra -Wno-unused-parameter -Werror"`, `make M=<tree dir> MO=<out>` against the prepared tree | `logs/kbuild-pre-s3-baseline.log`, `logs/kbuild-post-K1-K3.log`, `logs/kbuild-{dummy-psu,u2mfn}-<commit>.log`, `logs/kbuild-{dummy-psu,u2mfn}-head.log`, `logs/kbuild-dummy-psu-49475d8+D0-D6.log` (all exit 0 except the original dummy_psu, which fails `-Werror` and is fixed by D0) |

Review depth legend: **L** = read line by line · **T** = targeted review of every guest/peer-facing
path in the file · **D** = upstream delta only (all mainline commits since v6.18 and 6.18.66 checked
for presence; not read line by line in this lane) · **N** = not applicable to Qubes (config off / unused).

## 2. Assigned repositories

| Repository @ commit | Content | Depth | Status |
|---|---|---|---|
| `qubes-linux-kernel` `stable-6.18` c809a72 (R4.3 `linux-kernel`) | spec, 18 patch files, configs, 4 submodules | L (patches, spec build/install of OOT modules, config-qubes) | patches: see §3 (1 defect S3-05); OOT modules: S3-03 (fix: `patches/qubes-linux-kernel/qubes-linux-kernel-stable-6.18-drop-u2mfn.patch`, backport of `main` 95a93083), S3-04; `v4l2loopback` (a7e4a4de, third-party) **not audited in this lane** |
| `qubes-linux-kernel` `main` 3510738 (R4.3 `linux-kernel-latest`, 7.3.6) | spec, 13 patch files, configs, 3 submodules (no `linux-utils`) | L (diff vs stable-6.18) | `xen-pciback-pm-suspend.patch` identical ⇒ S3-05 also applies; otherwise clean |
| `qubes-dummy-backlight` 25761cb (kernel gitlink 3342093, `module/` identical) | `dummy_backlight.c`, dom0 `qubes.SetBrightness`, udev rules | L | clean (SetBrightness validates `^[0-9]+$` and ≤ 100; leading-zero values fail bash arithmetic harmlessly) |
| `qubes-dummy-psu` 4602afb (kernel gitlink 49475d8) | `module/dummy_psu.c`, receiver `qubes-psu-client.c`, sender `qubes.PowerSupply` | L | **S3-04** (D0–D6; D6 `.owner` from the Gemini review; all apply/build on 4602afb and 49475d8); receiver robustness note (informational) |
| `qubes-linux-utils` 97271bab `kernel-modules/u2mfn` (gitlink of stable-6.18) | `u2mfn.c` | L | **S3-03** (U1 = `free_page` + `__GFP_ZERO` + 0600; two defects only fixed by removing the module → drop patch) |
| `qubes-zfs` b6b27b0 | `zfs.spec.in`, `.qubesbuilder`, `zfs-key.asc` | L | clean; tarball verified with Tony Hutter key `4F3BA9AB…D4598027` |
| `qubes-zfs-dkms` 5df69e7 | `zfs-dkms.spec.in`, key | L | clean; ArchZFS `META` Linux-Maximum override is inactive for 2.4.5 (informational) |

## 3. Qubes out-of-tree kernel patches

`stable-6.18` applies all 18 files through `kernel.spec.in` (`Patch1`–`Patch63`); `main` applies 13.

| Patch | stable-6.18 | main | Depth | Status |
|---|---|---|---|---|
| `0002-mce-hide-EBUSY-initialization-error-on-Xen.patch` | ✓ | ✓ | L | clean (dead code: `CONFIG_XEN_MCE_LOG` unset) |
| `0003-Log-error-code-of-EVTCHNOP_bind_pirq-failure.patch` | ✓ | ✓ | L | clean |
| `0006-block-add-no_part_scan-module-parameter.patch` | ✓ | ✓ | L | clean (`GENHD_FL_NO_PART` also blocks `LO_FLAGS_PARTSCAN`/BLKRRPART) |
| `0013-xen-pcifront-pciback-Update-pciif.h-with-err-and-res.patch` | ✓ | ✓ | L | clean (early returns still use errno values; harmless) |
| `0001-sound-Disable-SG-buffer.patch` | ✓ | ✓ | L | clean |
| `0001-amdgpu-timeout.patch` | ✓ | ✓ | L | clean |
| `0004-pvops-respect-removable-xenstore-flag-for-block-devi.patch` | ✓ | ✓ | L | clean (backend-written flag only marks media removable) |
| `0001-PCI-add-a-reset-quirk-for-Intel-I219LM-ethernet-adap.patch` | ✓ | ✓ (adds I219-V rev10) | L | clean |
| `0001-Revert-e1000e-change-k1-configuration-on-MTP-and-lat.patch` | ✓ | – | T | clean (pure revert) |
| `0001-xenbus-add-xenbus_device-parameter-to-xenbus_read_dr.patch` | ✓ | upstream | L | clean (= mainline 82169dace4) |
| `0002-xen-xenbus-better-handle-backend-crash.patch` | ✓ | upstream | L | clean (= mainline e2dcf90655) |
| `0001-xen-xenbus-log-more-information-when-device-state-go.patch` | ✓ | upstream | L | clean (= b143433180) |
| `0001-xen-xenbus-check-otherend_id-only-after-it-has-been-.patch` | ✓ | upstream | L | clean (= c76cbf348c) |
| `0001-rust-fixup.patch` | ✓ | ✓ | L | clean (build flags) |
| `0001-asus-wmi-without-pci-hotplug.patch` | ✓ | ✓ | L | clean |
| `xen-events-Add-wakeup-support-to-xen-pirq.patch` | ✓ | ✓ | L | clean |
| `xen-pm-use-suspend.patch` | ✓ | ✓ (thaw/restore API) | L | clean (opt-in `qubes_exp_pm_use_suspend`) |
| `xen-pciback-pm-suspend.patch` | ✓ | ✓ (identical) | L | **S3-05**; also unlocked bit-field writes (`pm_suspend*`) — same pattern as upstream `permissive`, root-only |

## 4. Linux 6.18.65 driver files (with the 14 verified patches applied)

| File | Depth | Status |
|---|---|---|
| `drivers/xen/xen-pciback/conf_space.c` | L | **S3-02** |
| `drivers/xen/xen-pciback/conf_space.h` | L | clean |
| `drivers/xen/xen-pciback/conf_space_header.c` | L | clean (BAR/ROM sizing-only writes, command bits, BIST) |
| `drivers/xen/xen-pciback/conf_space_capability.c` | L | clean (note: guest-driven VPD reads bypass the PCI core's VPD quirk list; device-errata risk is a known passthrough limitation) |
| `drivers/xen/xen-pciback/conf_space_quirks.c` / `.h` | L | informational: duplicate quirk field leaked (root-only) |
| `drivers/xen/xen-pciback/pciback_ops.c` | L | clean (11331f applied) |
| `drivers/xen/xen-pciback/xenbus.c` | L | clean (11331f applied) |
| `drivers/xen/xen-pciback/vpci.c` | T | clean |
| `drivers/xen/xen-pciback/passthrough.c` | T | clean |
| `drivers/xen/xen-pciback/pci_stub.c` | T (init/seize/late-init/release/Qubes PM hook and sysfs) | **S3-05** (Qubes hunk) |
| `drivers/xen/xen-pciback/pciback.h` | L | clean |
| `drivers/usb/usbip/stub_rx.c` | L | **S3-01**; informational: SG-split ISO overflow (unreachable on x86 HCDs), `err_urb` double free on allocation failure |
| `drivers/usb/usbip/stub_tx.c` | T | part of S3-01 |
| `drivers/usb/usbip/stub_main.c` | T | part of S3-01 |
| `drivers/usb/usbip/stub.h` | L | clean |
| `drivers/usb/usbip/stub_dev.c` | D | no missing upstream fix (root-only sysfs) |
| `drivers/usb/usbip/usbip_common.c` | T (`usbip_recv_iso`, `usbip_pad_iso`, `usbip_recv_xbuff`, `usbip_pack_ret_submit`) | clean (11329c + upstream 2ab833a16a present) |
| `drivers/usb/usbip/usbip_common.h`, `usbip_event.c` | D | clean |
| `drivers/usb/usbip/vhci_rx.c` | L | clean (11329c/d applied) |
| `drivers/usb/usbip/vhci_hcd.c`, `vhci_tx.c`, `vhci_sysfs.c`, `vhci.h` | D | clean per delta (11329d applied) |
| `drivers/usb/usbip/vudc_*.c`, `vudc.h` | N | unused by Qubes; upstream `12b2057f6e` (leak) missing |
| `drivers/block/xen-blkback/blkback.c` | T (`dispatch_rw_block_io`, `xen_blkbk_parse_indirect`, `dispatch_discard_io`, persistent grants) | clean |
| `drivers/block/xen-blkback/xenbus.c`, `common.h` | T/D | clean (XSA-528 `rings_lock` present; 11315 applied) |
| `drivers/net/xen-netback/netback.c` | T (`xenvif_tx_build_gops`) / D | clean |
| `drivers/net/xen-netback/xenbus.c` | T (connect error path) / D | clean (XSA-526 present) |
| `drivers/net/xen-netback/rx.c`, `hash.c`, `interface.c`, `common.h` | D | clean per delta (11328a–c applied) |
| `drivers/xen/xen-scsiback.c` | D | clean per delta (11331g applied; pvscsi not used by the Qubes toolstack) |
| `drivers/xen/gntdev.c` | T (`gntdev_ioctl_map_grant_ref`, `gntdev_add_map`) / D | **S3-06** (upstream deadlock fix in 6.18.66; 11331c rebase conflict) |
| `drivers/xen/gntdev-dmabuf.c`, `gntdev-dmabuf.h`, `gntdev-common.h` | T/D | clean (6f165abe2b present) |
| `drivers/xen/gntalloc.c` | D | clean per delta (11331b applied) |
| `drivers/xen/evtchn.c` | D | clean per delta (11331d applied) |
| `drivers/xen/privcmd.c`, `privcmd-buf.c` | D | clean per delta (11331e applied; irqfd code compiled out) |
| `drivers/xen/events/events_base.c` | T (Qubes hunks) / D | clean (11315/11331d applied) |
| `drivers/xen/events/events_2l.c`, `events_fifo.c`, `events_internal.h` | D | clean |
| `drivers/xen/xenbus/xenbus_probe.c`, `xenbus_client.c`, `xenbus_probe_frontend.c` | T (Qubes hunks) / D | clean |
| `drivers/xen/xenbus/xenbus_probe_backend.c`, `xenbus_xs.c`, `xenbus_comms.c`, `xenbus_dev_frontend.c`, `xenbus_dev_backend.c`, `xenbus.h` | D | clean per delta (`cbbef43bdc` missing; xenstored trusted) |
| `drivers/xen/grant-table.c` | D | 6.18.66 changes listed in S3-06 |

## 5. Honest gaps

- Files marked **D** were not read line by line in this lane. Their status means "no missing upstream
  fix and no new defect found in the parts reviewed by earlier waves", not "proven clean".
- `v4l2loopback` (third-party module shipped in `kernel-modules`) is outside this lane's repo list and was not audited.
- No live reproduction, no adversarial reviewer pass (Fable/Gemini) from this lane.
