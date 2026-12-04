# Lane S2 Coverage Ledger (v2) — Qubes OS 4.3 Stubdomain & Compiled QEMU 9.0.2 Device Models

## 1. Audited Scope & Exact Revisions

| Component / Repository | Branch / Tag Audited | Commit SHA | Role in Qubes OS 4.3 |
| :--- | :--- | :--- | :--- |
| `qubes-vmm-xen-stubdom-linux` | `origin/release4.3` (`v4.3.4`) & tag `v4.3.5` | `45b6b86` / `287f0f3` (`diff` is `version` string only) | Builds `qemu-stubdom-linux-rootfs` & `qemu-stubdom-linux-full-rootfs` (`xen-hvm-stubdom-linux` 4.3.4/4.3.5); targeted directly by standalone `02b` |
| `qubes-vmm-xen-stubdom-linux` | `origin/main` (`v4.4.0`) + tracker patch | `main` + `qubes-vmm-xen-stubdom-linux.patch` (`3c5af51`) | Baseline for post-tracker `helpers/vchan-socket-proxy.c` (`02`) |
| `qubes-gui-agent-xen-hvm-stubdom` | R4.3 submodule (`397b35c`) + `11326e` | `9e2ff97` | Compiled into QEMU `ui/gui-agent/` (`-display qubes-gui`) in Qubes OS 4.3 (`01`, paired with `01c` for `ui/console.c`) |
| `qubes-gui-agent-xen-hvm-stubdom` | `origin/main` (`v4.4.0`) + tracker patch | `9c7c030` + `gui-agent-qubes-gui.patch` (`7e56a53`) | Upstream `main` GUI stubdom agent (`01b`) |
| QEMU `9.0.2` (Qubes R4.3 quilt series + `11326a..d`) | `wt-qemu-9.0.2` | `848aea3be` | Exact QEMU 9.0.2 source tree + Qubes R4.3 patches + verified `11326a..d` fixes (`01c`, `03`, `04`, `05`) |

---

## 2. True Qubes 4.3 HVM Device Instantiation Matrix (Verified in `libxl` + `rootfs/init`)

A guest cannot instantiate QEMU devices on its own; compiled-in models that neither `libxl`, `rootfs/init`, nor `qusb.sh` create are **unreachable** in Qubes 4.3:

| Device / Backend | Instantiated in Qubes 4.3? | Source / Condition | Patch Coverage |
| :--- | :--- | :--- | :--- |
| `piix3-ide` + IDE disks | **Yes** (every HVM) | `xenfv` (`pc`) default | `05` (`6c712a86f6`: `WIN_SPECIFY` `nsector == 0 \|\| nsector > 255`) |
| `rtl8139` | **Yes** (every networked HVM) | `libxl_nic.c:66` default NIC | `05` (`59fc7b747d`, `f3a10c1c45`, `4ffa12178c` + net-core `a01344d9d7`/`b1e73b2ddb`) |
| `lsi53c895a` | **Yes** (read-only disks) | Qubes `libxl` patch `1008` | Covered in tracker `11326c` |
| `usb-ehci` + `usb-tablet` | **Yes** (tablet input) | Qubes `libxl` patch `1006` | Audited, no new patch needed |
| `-display qubes-gui` + `ui/console.c` | **Yes** (GUI-enabled HVMs) | `libxl` + `Patch0004` | `01` + `01c` (R4.3 backport of `e859d11`, `766724f`), `01b` (`main`) |
| `vchan-socket-proxy` | **Yes** (every HVM stubdom) | `rootfs/init` (`device/qmp`, consoles) | `02` (`main`+tracker), `02b` (standalone `release4.3`) |
| `nec-usb-xhci` | **Only `-full` stubdom** | `rootfs/init` when `/bin/qrexec-agent` exists (`audio-model` or `stubdom-qrexec`) | `04` (`f91b0544fe`, `cfa70f3a82`, `89e653b773`, `4daeaa2fe0`, `5257259428`, `12d8ee9d53`, `45684127cd`, `cc479aa897`, `054ef33f67`; refuted `S2-04.2` `nec-usb-xhci` rewrite dropped) |
| `usb-host` (`host-libusb.c`) | **Only after `qvm-usb attach`** | `qusb.sh` QMP `device_add usb-host,bus=xhci.0` (`stubdom-qrexec`) | `04` (`59cb510910`, `a86338565c`, `322894eed3` + bounds) |
| `intel-hda` + `hda-duplex` | **Only with `audio-model`** | `libxl` + `rootfs/init` (`audiodev=qemupa`) | `05` (`c257745248` `.memory = 1`; refuted `st->bpl` UAF claim retracted) |
| `xen-pci-passthrough` (`xen_pt*`) | **PCI-assigned HVMs** (`sys-net`, `sys-usb`, IGD) | `libxl` PCI passthrough (+ patch `0604` IGD `gfx_passthru`) | `03` (`xen-host-pci-device`, `xen_pt_msi`, `xen_pt_config_init`, `xen_pt_graphics` with invalid `g_free(bios)` removed per R1) |
| `e1000`, `e1000e`, `virtio-blk`, `virtio-net`, `xen_nic` (`net_checksum_calculate`) | **No** (compiled-in only) | Never passed by Qubes `libxl` / `rootfs/init` | `05` (non-reachable defense-in-depth backports `a01344d9d7`/`b1e73b2ddb`, `434b0d52dc`+`811ec415a6`, `8e4649cac9`, `aeea0c2804`) |
| `usb-uas`, `xen-usb` (`qusb`), `xen-block` (`qdisk`), legacy `vkbd`/`vfb` | **No** (compiled-in only) | `vkb` disabled by `libxl` patch `1010`; Qubes uses `phy` blkback and `qvm-usb` qrexec | `03` (`xen-usb`, `xen-block`, `xen-legacy-backend`), `04` (`dev-uas` partial hardening; note upstream also has `b7520c9a59` & `15700a66ec`) |

---

## 3. De-Duplication Gate — Previously Patched Issues Excluded

Excluded from S2 reporting (already covered by baseline tracker patches):
- `11326a-xen-hvm-physmap-dirty-bitmap.patch` (`b4f911917`)
- `11326b-xen-mapcache-bucket-and-range.patch` (`80dde4751`)
- `11326c-lsi53c895a-unplug-and-msgout.patch` (`dc1888a48`)
- `11326d-xen-pt-msix-cap-libusb.patch` (`848aea3be`)
- `11326e-qubes-gui-stubdom-double-buffer.patch` (`9e2ff97`)
- `qubes-vmm-xen-stubdom-linux.patch` (`267bf6a` / `ad13b5a` + `3c5af51`)
