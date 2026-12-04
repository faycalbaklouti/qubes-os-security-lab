# Lane S2 Hostile Review: CVE Provenance, Qubes 4.3 Reachability, Patch Regressions

Reviewer: `verify-opus-s2` (anthropic/claude-opus-5-5), 2026-12-04.
Scope: `S2-01`..`S2-05` and patches `01`, `01b`, `02`..`05` in `/srv/qubes-lab/runs/saturation-20261204/lane-s2/`.
Nothing in `lane-s2/`, `tracker/`, `repos/` or dom0 was modified. All work products are in `verify-opus-s2/`.

## 0. Bottom line

- **All five CVE IDs are real QEMU CVEs.** Three of them (`CVE-2026-17588`, `CVE-2026-127233`, `CVE-2026-128868`) are only *reserved* on CVE.org and missing from NVD. Their QEMU link comes from the Debian security tracker and the upstream commit messages. Cite the upstream commits (section 1), not only the IDs.
- **Most of S2-04 and S2-05 are fixes upstream QEMU already made.** None are credited, and they are presented as original findings. Relabel them as backports.
- **False as stated** (proven on the real binary or source):
  - `S2-04.2` "NEC xHCI has only 1 interrupter, so MSI-X aborts": **REFUTED by execution**. It has 16, and all 16 work.
  - `S2-05.3` intel-hda "`st->bpl` use-after-free": **REFUTED**. Only the test harness frees `st->bpl`; real QEMU never does.
  - `S2-02.1` "`FD_ISSET(-1)` abort": **REFUTED as reachable**. The test passes `input_fd = -1`, which real code never does.
- **Must fix before publishing:**
  - **R1:** patch 03 adds invalid `g_free()` calls that crash QEMU when an Intel iGPU is passed through.
  - **R2:** patch 04 leaves xHCI re-entrancy open through USB attach/completion (upstream `CVE-2026-111819`). Reproduced on the lane's patched binary and closed by backporting upstream `cfa70f3a82`.
  - **R3–R5 (packaging):**
    - Patch 03 needs patch 01 in order to build.
    - Patches 01b and 02 deliver the same change twice, so using both breaks the build.
    - Patch 02 and the tracker patch do not apply to `release4.3`, which Qubes 4.3 ships.
- **Threat model:** I agree with the lane that **none of this is a QSB**. Every effect stays inside the attacking HVM's own stub domain, and many items are unreachable in Qubes 4.3. The lane's "High" ratings overstate this.

Evidence tiers:
- **EXEC**: run on the real QEMU 9.0.2 binary (qtest, `pc` machine).
- **SRC**: read from the shipped source.
- **UP**: matches an upstream commit or advisory.
- **MODEL**: lane harness only.

None of this is a live Qubes/Xen stubdomain run. I did not use dom0, and I did not verify the live lab's package freshness.

Host note: `ssh aws` reaches `<aws-ec2-id>` (m8i.4xlarge, us-west-2). That is not the `<aws-ec2-id>` named in AGENTS.md, and it is not the forbidden instance. All lane data lives there.

## 1. CVE and upstream provenance (Task 1)

| ID | Record status | What it is | Upstream fix |
| :--- | :--- | :--- | :--- |
| `CVE-2026-17588` | CVE.org RESERVED, no NVD; Debian/Ubuntu/ALAS track it | xHCI timers run without re-entrancy guard (UAF) | master `f91b0544fe1f9fbabf582ccaaecc08877b7e19e1`; stable `ed582623e237` (11.1.2), `1622c9abec17` (10.0.14) |
| `CVE-2026-111819` (missed by lane) | named in upstream commit | Same bug class via xHCI attach/detach/wakeup/complete; MSI-X self-targeting | master `cfa70f3a82f581ad758586ecf408fe7f3602850f` |
| `CVE-2026-127233` | CVE.org RESERVED; Debian tracks it | `net_checksum_calculate()` negative IP length → ~64 KiB over-read, possible 2-byte write | master `434b0d52dc8c8515f3129aa1bf1b5b3d8cb8184c`; stable `4fc2fbb1450d` (11.1.4), `20741460ae4c` (10.0.16); IP-options follow-up `811ec415a6` |
| `CVE-2025-12464` | Published (Red Hat) | e1000 stack overflow via short loopback frame | master `a01344d9d78089e9e585faaeb19afccff2050abf` + follow-up `b1e73b2ddb`; stable `467397ea3051` (10.1.3), `134f0c58547b` (10.0.7) |
| `CVE-2026-128868` | CVE.org RESERVED; Debian tracks it | rtl8139 DMA to non-RAM (re-entrancy) | master `4ffa12178cfb6122f86a628ad0031afce8af2f68`; stable `522408e1941f` (11.1.4), `bde11447556c` (10.0.16) |
| `CVE-2026-48914` | Published (Red Hat) | virtio-blk SCSI in-header too small → heap OOB write | master `aeea0c2804c42f24915467a1e4c70e649e39b8e0`; stable `f5e2c6906cad` (11.0.2) |

Why "RESERVED" alone proves nothing: neighbouring IDs (`-127234`, `-128869`) are also RESERVED (block reservations), and `-17589` belongs to Wordfence. The QEMU link for the three reserved IDs comes only from Debian's tracker, the Debian changelog (`qemu 1:11.1.2+ds-1`, `1:11.1.4+ds-1`) and the upstream commit trailers (`CVE: ...` / `Fixes: CVE-...`).

Wording fixes needed:
- `CVE-2026-127233`: upstream's main defect is the negative `ip_len` (the lane lists it separately). The IHL bound is part of the same fix.
- `CVE-2026-128868`: upstream says the only known trigger needs a Q35 machine with ACPI PCI hotplug turned off. Qubes HVMs use `xenfv` (i440FX), so do not claim a Qubes trigger.

Upstream fixes the lane re-derived without credit (all **UP**):
- xHCI `streamid==0` assert → `4daeaa2fe0`; `FIXME()` abort → `5257259428`; interval shift → `12d8ee9d53` (clamps at 18, not 15); iso NAK assert → `45684127cd`; `.memory` on DMA writes → `89e653b773`.
- host-libusb: free request on submit failure → `59cb510910`; delete BHs on unrealize → `a86338565c`; config-descriptor leaks → `322894eed3`.
- intel-hda DMA restricted to RAM → `c257745248` (no CVE, no UAF claimed upstream).
- IDE `WIN_SPECIFY` zero sectors → `6c712a86f6` (+ qtest `0905ef5b6d`).
- e1000e delayed-causes assert → `8e4649cac9`.

## 2. What a Qubes 4.3 HVM stubdomain really runs (Task 2a)

A guest **cannot create QEMU devices**. A device exists only if one of these puts it there:
- libxl, on the QEMU command line (`dm-argv`);
- the stubdom `rootfs/init`, as extra arguments;
- a QMP `device_add` from inside the stubdom (`qusb.sh`).

Compiled-in but never instantiated means unreachable by the guest (**SRC**).

Sources read (`release4.3`):
- core-admin `templates/libvirt/xen.xml` (`16d5a73`): `machine="xenfv"`; the NIC has **no `<model>`**; `-full` stubdom only with feature `audio-model` or `stubdom-qrexec`.
- Xen 4.19 libxl + Qubes patches (`qubes-vmm-xen` `9a0e6ec`):
  - default NIC model **`rtl8139`** (`libxl_nic.c:66`);
  - `1006`: tablet on `usb-ehci`;
  - `1010`: `vkb` off;
  - `1008`: read-only disks emulated as SCSI;
  - sound → `-device intel-hda -device hda-duplex`.
- stubdom-linux `rootfs/init` (`45b6b86` = v4.3.4):
  - adds `-device nec-usb-xhci,id=xhci` only if `/bin/qrexec-agent` exists (`-full`);
  - `hda-duplex` gets `audiodev=qemupa`;
  - mdev runs `qusb.sh`, which sends QMP `device_add usb-host,bus=xhci.0`.
- usb-proxy `core3ext.py`: HVM USB attach runs `qubes.USBAttach` in `<vm>-dm` only with `stubdom-qrexec`.

| Device code | Instantiated in Qubes 4.3? | Consequence for S2 |
| :--- | :--- | :--- |
| `piix3-ide` + IDE disks | Yes, every HVM | S2-05 IDE crash reachable (self-DoS) |
| `rtl8139` | Yes, every networked HVM | rtl8139 hardening relevant; upstream short-frame bugs too (section 6) |
| `lsi53c895a` (read-only disks) | Yes (patch 1008) | not in S2 |
| `usb-ehci` + `usb-tablet` | Yes | not in S2 |
| `intel-hda` + `hda-duplex` | Only with `audio-model` | S2-05 intel-hda path reachable there |
| `nec-usb-xhci` | Only `-full` stubdom | S2-04 xHCI reachable there |
| `usb-host` on xhci | Only after `qvm-usb attach` (needs `stubdom-qrexec`) | S2-04 host-libusb / xHCI transfer paths |
| `xen-pci-passthrough` | PCI-assigned HVMs (sys-net, sys-usb, GPU) | S2-03 `xen_pt*`, IGD VBIOS path (R1) |
| `e1000`, `e1000e`, `virtio-blk`, `virtio-net`, `usb-uas` | **No** | S2-05 e1000/e1000e/virtio-blk and S2-04 UAS unreachable |
| `xen-usb` (qusb), `xen-block` (qdisk), legacy `vkbd`/`vfb` | **No** | S2-03 xen-usb / xen-block / legacy-backend unreachable |
| `net_checksum_calculate()` callers (xen_nic, virtio-net, COLO) | **No** | S2-05 checksum unreachable |

## 3. Does QEMU 9.0.2's re-entrancy guard already block this? (Task 2b)

What the 9.0.2 code does (**SRC**):
- The guard (`mem_reentrancy_guard`) is engaged only while one of that device's own MMIO handlers runs, or inside a BH created with `qemu_bh_new_guarded()`.
- Timers, USB port callbacks, QMP hotplug and MSI delivery run unguarded.
- `MemTxAttrs.memory = 1` (rejected for non-RAM by `flatview_access_allowed()`) only affects DMA calls that pass it. MSI writes never do.

What I ran (**EXEC**, `qtest_s2.py`, log `logs/qtest-s2-results.txt`):

| Test | pre (9.0.2+R4.3+11326a-d) | post (lane 03-05) | fix (post + F1/F2) |
| :--- | :--- | :--- | :--- |
| T3: xHCI MFINDEX-wrap timer writes its event TRB onto its own doorbell | **Re-entered**: 4 doorbell writes from device DMA, NOOP command executed; only the nested write was blocked | Blocked (DMA refused, 0 doorbell writes) | Blocked |
| T3b: USB attach (QMP `device_add usb-kbd,bus=xhci.0`) + MSI-X vector aimed at own doorbell | **Re-entered**: 1 doorbell write, NOOP executed | **Re-entered (unchanged)** | Blocked: "Blocked re-entrant IO on MemoryRegion: doorbell" |

Answers:
- **xHCI:** the 9.0.2 guard does **not** stop timer-originated or attach/MSI-originated DMA into the device's own MMIO. Patch 04 fixes the timer path only (R2).
- **intel-hda:** same mechanism by source. The audio timer (`use-timer` defaults on; Qubes sets `timer-period=1000`) calls `intel_hda_xfer()` unguarded. Not executed here. Upstream `c257745248` describes only register side effects, no memory corruption.
- **rtl8139:** RX DMA from the net backend runs unguarded (**SRC**). Upstream's only known harmful trigger (DMA onto a PCI hot-unplug register) needs Q35 with ACPI hotplug off, which Qubes does not use.

## 4. Verdict per sub-finding

### S2-01: Qubes GUI stubdom agent (patches 01, 01b, + `ui/console.c` hunk in 03)

| Sub-finding | Verdict | Why |
| :--- | :--- | :--- |
| .1 R4.3 never releases old display surfaces (grant leak) | **PASS** (SRC + UP) | R4.3 and tag v4.3.5 pin the gui-agent at `397b35c`, without upstream `e859d11`/`766724f`. R4.3 `console.c` registers no destroy callback. The "≈16 resolution changes at 1080p until abort" figure was **not measured**. Impact: the HVM can crash its own display/QEMU (reliability, not security). |
| .1 protocol bump 1.0 → 1.7 in patch 01 | **PASS** | Same handshake as upstream `main`. R4.3 gui-common defines protocol 1.8 and `QUBES_GUID_MIN_MSG_WINDOW_DUMP_ACK`, and the R4.3 gui-daemon sends `MSG_WINDOW_DUMP_ACK` from 1.7. No double free: R4.3 `qemu_free_displaysurface()` never frees `xen_refs`. |
| .2 `width*height*4` signed overflow | **REFUTE (as reachable)**; harmless hardening | Surfaces come from QEMU's display devices. Std-VGA/VBE caps at 16000×12000, so 7.7e8 < 2^31. The GUI daemon is trusted and more privileged. "46341×46341" exists only in the unit test. |
| .3 uninitialized bytes in `send_wmhints`/`send_wmname`; NULL `wmname` | **PASS as hygiene, no security impact** | The bytes go *to* the more-privileged GuiVM. libxl always passes `-name`, and VM names are ≤31 chars, so the NULL and ≥127-char cases cannot occur. |
| .4 `handle_motion` NULL surface | **REFUTE (as reachable)** | The surface is set when the listener registers. MOTION comes from the trusted daemon. |
| .5 `untrusted_len` sign flip / discard loop | **PASS as hygiene; REFUTE as security** | Only the trusted daemon can send these headers. |

### S2-02: `helpers/vchan-socket-proxy.c` (patch 02)

| Sub-finding | Verdict | Why |
| :--- | :--- | :--- |
| .1 `FD_ISSET(-1)` abort under `_FORTIFY_SOURCE` | **REFUTE (unreachable)** | `main()` enters `data_loop()` only with valid fds: connect/accept failures `break` first. Every place that sets an fd to -1 immediately `break`s or `return`s. The test builds an impossible `.input_fd = -1` state. The guards are harmless. |
| .2 double `close()` of aliased fd | **PASS (no impact)** | Real, but the second close just returns `EBADF` in this single-threaded process. |
| .3 `EAGAIN` busy-spin / `SIGPIPE` | **PASS as robustness**; **REFUTE** "dom0 loses QMP management" | On the stubdom side the socket peer is QEMU itself. `EPIPE` happens only after QEMU has exited. |
| .4 `outbuf` bleed across sessions | **REFUTE (unreachable on stubdom side)** | QEMU's QMP socket closes only when QEMU exits, so there is no "next session". Clearing is harmless. |
| Compatibility with dom0 `m2-04` | **PASS** | Neither patch changes the reconnect-marker byte protocol, and both clear buffers on reconnect. |

### S2-03: Xen passthrough and Xen PV backends (patch 03)

| Sub-finding | Verdict | Why |
| :--- | :--- | :--- |
| .1 MSI-X BIR / table-size check in `xen_pt_msix_init` | **PASS as hardening** | The BIR is a read-only capability field taken from the physical device, so only bad hardware or firmware can trigger it, not the guest. Valid devices still pass. |
| .1 "duplicate MSI/MSI-X capabilities leak `s->msi`/`s->msix`" | **REFUTE (as reachable)**; harmless | `xen_pt_config_init()` calls each capability group's size-init once, for the first match. |
| .1 cyclic capability list | **PASS as hardening** | Hardware-trust only. |
| .2 `xen_host_pci_config_read/write` return 0 on short read | **PASS** | Real defect: garbage became "success". Now a clean `-EIO`. No guest trigger. |
| .2 `xen_pt_graphics`: `pcioffset` truncation, `len == 0`, OpRegion read check | **PASS** | Correct. |
| .2 "VBIOS buffer `bios` leaked" → 4× `g_free(bios)` | **REGRESSION (R1)** | The buffer is not heap memory and is not leaked (section 5). |
| .3 legacy backend gnttab/evtchn/protocol | **PASS as hardening; unreachable** | No legacy backend exists in Qubes stubdoms (`vkb` disabled by libxl patch 1010; no vfb/qusb/9pfs). `xendev->protocol` has no other free, so no double free. |
| .4 `xen-usb` `addr_table` / port 0 | **PASS code; unreachable** | libxl never creates a `qusb` backend in Qubes. |
| .5 `xen-block` sector overflow | **PASS code; unreachable** | Qubes uses `phy` blkback, not QEMU `qdisk`. |

### S2-04: USB controllers (patch 04)

Reachable only in `-full` stubdoms (`audio-model` or `stubdom-qrexec`); transfer paths also need a `qvm-usb`-attached device.

| Sub-finding | Verdict | Why |
| :--- | :--- | :--- |
| .1 xHCI timer re-entrancy (`CVE-2026-17588`) | **PASS but INCOMPLETE (R2)** | T3: re-entry on pre, blocked on post. T3b: attach/MSI re-entry still works on post. |
| .2 NEC `numintrs = 1` → MSI-X abort | **REFUTE (EXEC T1)** | QOM applies defaults before `instance_init` (`qom/object.c:568` vs `:571`). Real pre binary: MaxIntrs 16, MSI-X 16, all 16 IMAN.IE writes OK. Upstream keeps `instance_init`. |
| .3 `streamid==0` assert, `FIXME()` abort | **PASS** | Equals upstream `4daeaa2fe0`, `5257259428`. |
| .3 interval shift UB | **PASS** | Upstream `12d8ee9d53` clamps at 18, lane at 15. Align. |
| .3 iso NAK assert | **PASS, unreachable** | Upstream `45684127cd` keeps the transfer pending; lane errors it. No NAK-ing USB device sits on xHCI in Qubes. |
| .3 `usb_xhci_pci_exit` link leak | **PASS, unreachable** | xHCI is never unplugged. |
| .4 dev-uas | **Unreachable; incomplete** | `usb-uas` is never created. Lane misses upstream `b7520c9a59` (heap OOB) and `15700a66ec`. |
| .5 host-libusb submit-failure / `bh_nodev` UAF, conf leaks | **PASS** | Equal to upstream `59cb510910`, `a86338565c`, `322894eed3`. |
| .5 `speed_map` / port / `clen` bounds | **PASS as hardening** | Not compared upstream. |

### S2-05: network, audio, IDE, virtio-blk (patch 05)

| Sub-finding | Verdict | Why |
| :--- | :--- | :--- |
| .1 `net_checksum_calculate` (`CVE-2026-127233`) | **PASS code; unreachable in Qubes** | Superset of upstream `434b0d52dc` + `811ec415a6`, plus a DVLAN length check upstream lacks. Fix the CVE wording (section 1). Not differentially fuzzed. |
| .2 e1000 short loopback frame (`CVE-2025-12464`) | **PASS for e1000; unreachable** | e1000 is never instantiated (Qubes NIC is rtl8139). Upstream pads in net core (`a01344d9d7` + `b1e73b2ddb`), which also covers rtl8139 loopback. Prefer that backport. |
| .3 rtl8139 `.memory` (`CVE-2026-128868`) | **PASS** | Same change as upstream `4ffa12178c`. No Qubes trigger shown (upstream trigger needs Q35). |
| .3 intel-hda `.memory` | **PASS** | Same as upstream `c257745248` (no CVE). |
| .3 intel-hda "`st->bpl` UAF / NULL deref" | **REFUTE** | Only the harness frees `st->bpl` (`hda_mmio_self_reset()`). Real `intel_hda_reset()` never frees it. `intel_hda_parse_bdl()` reallocates and resets `be/bp/lpib`, and `intel_hda_xfer()` re-reads `st->bpl` after every DMA. |
| .4 e1000e delayed-causes assert | **PASS; unreachable** | Upstream `8e4649cac9` delivers pending causes; lane drops them. |
| .5 IDE `WIN_SPECIFY` nsector=0 → SIGFPE | **PASS (EXEC T2)** | Pre: QEMU killed by SIGFPE. Post: command aborted, CHS read OK. Reachable in every HVM (self-DoS). Upstream `6c712a86f6` also rejects >255. |
| .6 virtio-blk (`CVE-2026-48914`) | **PASS; unreachable** | Upstream `aeea0c2804` uses `!=` and no `virtio_error()`. |

Upstream qtest suites (EXEC, `logs/qtest-device-suites.log`) pass on pre, post and fix: xHCI 3/3, IDE 13/13, rtl8139 2/2, intel-hda 3/3, qos e1000/e1000e/virtio-blk/virtio-net 22/22.

## 5. Regressions and missing pieces, with surgical fixes

### R1: patch 03 frees memory it does not own (crash on Intel iGPU passthrough)

- **What breaks:** patch 03 adds `g_free(bios)` on four paths in `xen_pt_setup_vga()`, including the success path.
- **Why it is wrong (SRC):**
  - In R4.3, `bios` comes from `get_sysfs_vgabios()` → `pci_assign_dev_load_option_rom()` (`hw/xen/xen_pt_load_rom.c:67-90`).
  - That returns `memory_region_get_ram_ptr(&dev->rom)`, the RAM of the device's ROM BAR. It is mmap or Xen-mapcache memory owned by the `MemoryRegion`, not a `g_malloc()` buffer.
  - Freeing it is an invalid free, so glibc aborts or the heap is corrupted. Nothing was leaking: the ROM region lives as long as the device.
- **Who is hit:** every HVM with an Intel iGPU assigned whose sysfs ROM is readable (for example a sys-gui-gpu setup). Qubes libxl patch `0604` turns on `gfx_passthru` automatically for IGD, so this path runs at device start.
- **Evidence tier:** SRC (exact call chain). I could not run it, because qtest has no Xen passthrough.
- **Fix:** delete the four `g_free(bios)` lines and keep the rest of patch 03 (`fixes/0002-...patch`):

```diff
diff --git a/hw/xen/xen_pt_graphics.c b/hw/xen/xen_pt_graphics.c
index 4afd50373..dbd37e852 100644
--- a/hw/xen/xen_pt_graphics.c
+++ b/hw/xen/xen_pt_graphics.c
@@ -228,7 +228,6 @@ void xen_pt_setup_vga(XenPCIPassthroughState *s, XenHostPCIDevice *dev,
 
     if (bios_size < sizeof(struct rom_header)) {
         error_setg(errp, "VGA: VBIOS image corrupt (too small)");
-        g_free(bios);
         return;
     }
 
@@ -237,7 +236,6 @@ void xen_pt_setup_vga(XenPCIPassthroughState *s, XenHostPCIDevice *dev,
 
     if (rom->pcioffset + sizeof(struct pci_data) > bios_size) {
         error_setg(errp, "VGA: VBIOS image corrupt (bad pcioffset field)");
-        g_free(bios);
         return;
     }
 
@@ -250,7 +248,6 @@ void xen_pt_setup_vga(XenPCIPassthroughState *s, XenHostPCIDevice *dev,
         len = rom->size * 512;
         if (len == 0 || len > bios_size) {
             error_setg(errp, "VGA: VBIOS image corrupt (bad size field)");
-            g_free(bios);
             return;
         }
 
@@ -267,7 +264,6 @@ void xen_pt_setup_vga(XenPCIPassthroughState *s, XenHostPCIDevice *dev,
 
     /* Currently we fixed this address as a primary for legacy BIOS. */
     cpu_physical_memory_write(0xc0000, bios, bios_size);
-    g_free(bios);
     XEN_PT_LOG(&s->dev, "Legacy VBIOS registered\n");
 }
 
```

### R2: patch 04 leaves the xHCI re-entrancy class open (`CVE-2026-111819`)

- **What breaks:** patch 04 guards only `xhci_mfwrap_timer()` and `xhci_ep_kick_timer()`. These USB port/bus callbacks still run unguarded:
  - `xhci_attach()`, `xhci_detach()`, `xhci_wakeup()`
  - `xhci_complete()`, `xhci_wakeup_endpoint()`
- **The attack:** the guest points its MSI-X vector at the xHCI doorbell. MSI writes do not carry `.memory`, so patch 04's attribute changes do not stop them.
- **Why it matters in Qubes:** `xhci_complete()` runs from usb-host's asynchronous completions, which is exactly the `qvm-usb` path. Upstream turns that into a use-after-free with a planted `DISABLE_SLOT` command.
- **Reproducer (EXEC, T3b):** `python3 qtest_s2.py t3b pre,post,fix`.
- **Observed on the lane's post binary:**
  - `usb_xhci_doorbell_write off 0x0000, val 0x00000000` happens during QMP `device_add`;
  - then `usb_xhci_fetch_trb ... CR_NOOP`;
  - so a guest-planted command ran inside `xhci_attach()`.
- **With the fix:** "Blocked re-entrant IO on MemoryRegion: doorbell at addr: 0x0", and no command runs.
- **Limit:** this shows re-entry, not the UAF itself. The UAF via `xhci_complete()` is upstream's documented consequence and was not reproduced here.
- **Fix:** cherry-pick upstream `cfa70f3a82` unchanged. It applies cleanly on top of patch 04, builds with `--enable-werror`, and passes the xHCI qtests. File: `fixes/0001-...patch`.

```diff
diff --git a/hw/usb/hcd-xhci.c b/hw/usb/hcd-xhci.c
index b98386c24..4cf7dbb42 100644
--- a/hw/usb/hcd-xhci.c
+++ b/hw/usb/hcd-xhci.c
@@ -3248,49 +3248,73 @@ static const MemoryRegionOps xhci_doorbell_ops = {
     .endianness = DEVICE_LITTLE_ENDIAN,
 };
 
+static bool xhci_engage_reentrancy_guard(XHCIState *xhci)
+{
+    bool prev_engaged = xhci->parent.mem_reentrancy_guard.engaged_in_io;
+
+    xhci->parent.mem_reentrancy_guard.engaged_in_io = true;
+    return prev_engaged;
+}
+
+static void xhci_restore_reentrancy_guard(XHCIState *xhci, bool engaged)
+{
+    xhci->parent.mem_reentrancy_guard.engaged_in_io = engaged;
+}
+
 static void xhci_attach(USBPort *usbport)
 {
     XHCIState *xhci = usbport->opaque;
     XHCIPort *port = xhci_lookup_port(xhci, usbport);
+    bool prev_engaged = xhci_engage_reentrancy_guard(xhci);
 
     xhci_port_update(port, 0);
+    xhci_restore_reentrancy_guard(xhci, prev_engaged);
 }
 
 static void xhci_detach(USBPort *usbport)
 {
     XHCIState *xhci = usbport->opaque;
     XHCIPort *port = xhci_lookup_port(xhci, usbport);
+    bool prev_engaged = xhci_engage_reentrancy_guard(xhci);
 
     xhci_detach_slot(xhci, usbport);
     xhci_port_update(port, 1);
+    xhci_restore_reentrancy_guard(xhci, prev_engaged);
 }
 
 static void xhci_wakeup(USBPort *usbport)
 {
     XHCIState *xhci = usbport->opaque;
     XHCIPort *port = xhci_lookup_port(xhci, usbport);
+    bool prev_engaged;
 
     assert(port);
     if (get_field(port->portsc, PORTSC_PLS) != PLS_U3) {
         return;
     }
+    prev_engaged = xhci_engage_reentrancy_guard(xhci);
     set_field(&port->portsc, PLS_RESUME, PORTSC_PLS);
     xhci_port_notify(port, PORTSC_PLC);
+    xhci_restore_reentrancy_guard(xhci, prev_engaged);
 }
 
 static void xhci_complete(USBPort *port, USBPacket *packet)
 {
     XHCITransfer *xfer = container_of(packet, XHCITransfer, packet);
+    XHCIState *xhci = xfer->epctx->xhci;
+    bool prev_engaged;
 
     if (packet->status == USB_RET_REMOVE_FROM_QUEUE) {
         xhci_ep_nuke_one_xfer(xfer, 0);
         return;
     }
+    prev_engaged = xhci_engage_reentrancy_guard(xhci);
     xhci_try_complete_packet(xfer);
     xhci_kick_epctx(xfer->epctx, xfer->streamid);
     if (xfer->complete) {
         xhci_ep_free_xfer(xfer);
     }
+    xhci_restore_reentrancy_guard(xhci, prev_engaged);
 }
 
 static void xhci_child_detach(USBPort *uport, USBDevice *child)
@@ -3342,6 +3366,7 @@ static void xhci_wakeup_endpoint(USBBus *bus, USBEndpoint *ep,
 {
     XHCIState *xhci = container_of(bus, XHCIState, bus);
     int slotid;
+    bool prev_engaged;
 
     DPRINTF("%s\n", __func__);
     slotid = ep->dev->addr;
@@ -3350,7 +3375,9 @@ static void xhci_wakeup_endpoint(USBBus *bus, USBEndpoint *ep,
         DPRINTF("%s: oops, no slot for dev %d\n", __func__, ep->dev->addr);
         return;
     }
+    prev_engaged = xhci_engage_reentrancy_guard(xhci);
     xhci_kick_ep(xhci, slotid, xhci_find_epid(ep), stream);
+    xhci_restore_reentrancy_guard(xhci, prev_engaged);
 }
 
 static USBBusOps xhci_bus_ops = {
```

### R3: patch 03 cannot build without patch 01 (cross-repo dependency)

- Patch 03's `ui/console.c` hunk calls `qubesgui_free_image_data()`. That function exists only after patch 01 (gui-agent repo).
- Applying 03 alone for its Xen fixes gives an undeclared or undefined symbol under `--enable-werror`.
- **Fix:** move the `ui/console.c` hunk out of 03 and ship it in the same delivery unit as 01. For R4.3 that means a refreshed stubdom-linux `qemu/patches/0004-QubesGUI-display-options.patch` (or a new numbered patch).

### R4: 01b and 02 are the same change, delivered twice

- 02's embedded `qemu/gui-agent-qubes-gui.patch`, applied to the `main` submodule pin `766724f`, gives a `qubes-gui.c` **byte-identical** to 01b's result.
- Applying both fails (`git apply --check` errors). The stubdom Makefile runs that file with `patch --fuzz=0 --batch --forward`, so the build breaks.
- **Fix:** pick one route. Either keep 02's embedded patch, or upstream 01b to the gui-agent repo and drop the embedded update.

### R5: R4.3 has no applicable patch

- `helpers/vchan-socket-proxy.c` and `rootfs/init` are byte-identical in `release4.3` and `main`.
- But the tracker patch fails on `release4.3` at its second commit, and 02 depends on it, so 02 fails too.
- R4.3's `Makefile.stubdom` copies `qemu/gui-agent` with **no patch step**. Patch 01 needs a gui-agent submodule bump (that repo has no `release4.3` branch) or a new patch step.
- **Fix:** rebase the helper hunk of 02 onto `release4.3` on its own, and add an R4.3 gui-agent delivery route.

### Minor divergences from upstream (no regression found; prefer upstream form)

- IDE: also reject `nsector > 255` (upstream `6c712a86f6`).
- xHCI interval clamp: 15 vs upstream 18.
- iso NAK: upstream keeps the transfer pending.
- NEC realize rewrite: drop it. Its premise is false (T1), and it newly honours `intrs=`/`slots=`, which changes behaviour.
- Timer guard: lane does an early `return` where upstream does `assert(!engaged)`.
- virtio-blk: upstream uses `!=` without `virtio_error()`.
- e1000e: upstream delivers pending causes; lane drops them.
- e1000: prefer the net-core padding.

## 6. Upstream fixes relevant to Qubes that the lane missed

Not executed here (SRC + UP):
- **rtl8139, the default Qubes NIC:**
  - `59fc7b747d`: a guest can make QEMU read ≥4 bytes past a short VLAN-tagged frame through loopback; the bytes land in the guest's own RX buffer.
  - `f3a10c1c45`: VLAN loopback truncation.
  - In 9.0.2, `qemu_receive_packet()` does not pad loopback frames. Upstream `a01344d9d7` + `b1e73b2ddb` fix that for every NIC, rtl8139 included. Patch 05 pads only in e1000.
- **dev-uas:** `b7520c9a59` (heap OOB through a guest tag) and `15700a66ec` (undersized status abort). Unreachable in Qubes, but they contradict the lane's "audited 100%".

## 7. Stacking and provenance checks (Task 3, all reproduced in `stack/`)

- **QEMU base:**
  - `qemu-9.0.2.tar.xz` has a good GPG signature (Michael Roth key pinned in stubdom `keys/qemu`).
  - Applying the R4.3 `qemu/patches/series` with quilt's fuzz reproduces the lane base `eb2166f21` byte-for-byte, apart from prebuilt `pc-bios` blobs.
- **Tracker 11326a–d:** hashes match `SHA256SUMS.txt`. Applied on `eb2166f21`, they equal the lane's `848aea3be`.
- **Patches 03 → 04 → 05:** `git am` cleanly. The result equals the lane's `7cd3af6c8`.
- **Patch 01:** applies on gui-agent `397b35c` + `11326e-qubes-stubdom-double-buffer.patch`, equal to the lane's `528a5a1`.
- **Patch 01b:** applies on `9c7c030` + tracker gui change, equal to the lane's `d0dcf79`.
- **Tracker stubdom patch + patch 02:** apply on `main`, equal to the lane's `3c5af51` / `e85daa1`. Both **fail on `release4.3`** (R5).
- **Lane build claims:** the fixed build (lane 03–05 + F1 + F2) also builds with `--enable-werror` and the same configure line (`logs/fix-build.log`).

## 8. How to reproduce

```sh
cd /srv/qubes-lab/runs/saturation-20261204/verify-opus-s2
python3 qtest_s2.py t1,t1-intrs4,t2,t3,t3b pre,post,fix   # logs/qtest-s2-results.txt
# upstream device suites, built in build-fix/, run against each binary:
QTEST_QEMU_BINARY=$PWD/run/w-post/qemu-system-i386 build-fix/tests/qtest/usb-hcd-xhci-test --tap -k
```

Artifacts:
- `qtest_s2.py`: the executable checks.
- `fixes/0001-*.patch` (R2) and `fixes/0002-*.patch` (R1): the fix diffs.
- `upstream-fixes/*.patch`: the exact upstream commits.
- `logs/`: build logs, qtest results, trace excerpts.
- `build-fix/qemu-system-i386`: the fixed binary.
- `stack/`: stacking clones.
