# FACTS-V-001C-03: revoking PCI MMIO or I/O port permissions does not remove active HVM mappings (`V-001C-03` + merged `X44-0005-01`)

Approved by `XEN-WAVE-TRIAGE-B6-20261222` (`ai-gateway/gemini/gemini-4-neon`, `xhigh`), 22 Dec 2026. Writers use only the checked facts on this sheet. No exploit code or step-by-step attack recipes may be copied into public reports. The names under "Internal notes" never go into a mail or an issue.

Routes:
1. **`xen-security`** (`security@xenproject.org`, patchless bug report, explicit reminder that there is no embargo and the finding will be public): covers both `V-001C-03` (`XEN_DOMCTL_iomem_permission(allow=0)` leaving `p2m_mmio_direct` mappings intact) and its symmetric I/O-port counterpart `X44-0005-01` (`XEN_DOMCTL_ioport_permission(allow=0)` leaving `g2m_ioport_list` intact and `g2m_portio_*` skipping `ioports_access_permitted()`, plus noting the `4.19`/`4.22`-only `ioport_mapping` overlap and implicit re-grant issues already fixed on `staging` by `3845d3854d`, `fa61af950b`, and `d86a8d8276`).
2. **`qubes-issue`** (`QubesOS/qubes-issues`, template: `"Minor bug report (Markdown template)"`, title suffix `[sec:low]`): file after the `xen-security` mail so the issue notes the Xen Security Team has been notified. No `@ben-grande` mention (upstream Xen passthrough/domctl code, not disposables or ben-grande's commits).

## Summary

When dom0 detaches a passed-through PCI device from a running HVM domain, `libxl` revokes the device's BAR permissions with `XEN_DOMCTL_iomem_permission(allow=0)` and `XEN_DOMCTL_ioport_permission(allow=0)` and calls `xc_deassign_device()`. Neither revocation hypercall nor `deassign_device()` removes the active HVM translation mappings (`p2m_mmio_direct` entries in EPT/NPT for MMIO BARs; `d->arch.hvm.g2m_ioport_list` entries for I/O BARs), and HVM MMIO and `g2m_portio_*` accesses do not check `d->iomem_caps` or `d->arch.ioport_caps`. If the device model does not remove those mappings during unplug — either because an unprivileged HVM guest ignores ACPI eject during `xl pci-detach -f` (unmodified stock QEMU) or because a compromised stub domain skips `memory_mapping(add=0)` / `ioport_mapping(add=0)` during normal `qvm-pci detach` — the old HVM domain keeps live hardware read/write access to the detached PCI device even after it is reassigned to dom0 or another domain.

## The code

| What | `r44` (`Xen 4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`) | `r43` (`Xen 4.19.6` + `release4.3` `60777e871b5a`, rel 9) | Upstream `staging` (`779c0514aa`) |
|---|---|---|---|
| `XEN_DOMCTL_iomem_permission(allow=0)` calls `iomem_deny_access()` (`xen/common/domctl.c`) | 399-425 (`iomem_deny_access` at 421) | 391-417 (`iomem_deny_access` at 413) | 406-432 (`iomem_deny_access` at 428) |
| `iomem_deny_access()` only edits `d->iomem_caps` (`xen/include/xen/iocap.h`) | 35-49 | 35-49 | 35-49 |
| `XEN_DOMCTL_memory_mapping` creates/removes `p2m_mmio_direct` (`xen/common/domctl.c`) | 427-488 (`xsm_iomem_mapping` 441, `unmap_mmio_regions` 467, `map_mmio_regions` 479) | 419-477 (`xsm_iomem_mapping` 433, `map_mmio_regions` 456, `unmap_mmio_regions` 468; also checks `iomem_access_permitted(d)` on `add=0` at 448) | 434-495 (`xsm_iomem_mapping` 448, `unmap_mmio_regions` 474, `map_mmio_regions` 486) |
| `deassign_device()` moves IOMMU context only, does not clear p2m or `g2m_ioport_list` (`xen/drivers/passthrough/pci.c`) | 894-958 | 904-968 | 894-958 |
| `XEN_DOMCTL_ioport_permission(allow=0)` calls `ioports_deny_access()` (`xen/arch/x86/domctl.c`) | 234-259 (`ioports_deny_access` at 255) | 222-247 (`ioports_deny_access` at 243) | 234-259 (`ioports_deny_access` at 255) |
| `XEN_DOMCTL_ioport_mapping` manages `d->arch.hvm.g2m_ioport_list` (`xen/arch/x86/domctl.c`) | 685-785 (`xsm_ioport_mapping` 712, exact-`mport` match 729/768, implicit `ioports_permit_access(d)` 751) | 603-703 (`xsm_ioport_mapping` 630, exact-`mport` match 647/686, implicit `ioports_permit_access(d)` 669) | 685-785 (fixed overlap & re-grant in `3845d3854d` + `fa61af950b` + `d86a8d8276`; core `ioport_permission(allow=0)` gap unchanged) |
| `g2m_portio_{accept,read,write}()` run host `in`/`out` without checking `ioports_access_permitted()` (`xen/arch/x86/hvm/io.c`) | 168-249 (registered at `hvm/hvm.c:671`; freed only at `hvm/hvm.c:792`) | 169-250 (`hvm/hvm.c:659`, `:777`) | 168-249 (`hvm/hvm.c:667`, `:786`) |
| `libxl` detach loop revoking BARs and deassigning (`tools/libs/light/libxl_pci.c`) | `pci_remove_detached`: `force` check 2079, `xc_domain_ioport_permission` 2099, `xc_domain_iomem_permission` 2107, `xc_deassign_device` 2172, stubdom detach 2177-2192 | `xc_domain_ioport_permission` 2265, `xc_domain_iomem_permission` 2273, `xc_deassign_device` 2329 | `xc_domain_ioport_permission` 2041, `xc_domain_iomem_permission` 2049, `xc_deassign_device` 2114 |

Qubes patches: none touch the defective hypervisor paths in either `r44` or `r43`. This is upstream code.

## What is wrong

1. **MMIO (`V-001C-03`, all branches including `staging`):** `XEN_DOMCTL_iomem_permission(allow=0)` calls `iomem_deny_access()`, which removes `[mfn, mfn + nr_mfns - 1]` from `d->iomem_caps` without unmapping existing `p2m_mmio_direct` entries in `d`'s p2m. `deassign_device()` reassigns the PCI device in the IOMMU without removing those p2m entries either. Guest MMIO reads and writes traverse EPT/NPT directly without consulting `d->iomem_caps`. Furthermore, once `libxl` revokes the stub domain's `iomem_caps`, the stub domain gets `-EPERM` if it later attempts `XEN_DOMCTL_memory_mapping(add=0)` (on both `4.22` and `4.19`), and on `4.19` (`r43/xen/common/domctl.c:448`) even dom0 gets `-EPERM` once `d->iomem_caps` has been cleared.
2. **I/O ports (`X44-0005-01`, core gap on all branches including `staging`):** `XEN_DOMCTL_ioport_permission(allow=0)` calls `ioports_deny_access()`, which removes `[fp, fp + np - 1]` from `d->arch.ioport_caps` without removing or trimming overlapping entries in `d->arch.hvm.g2m_ioport_list`. `g2m_portio_accept()`, `g2m_portio_read()`, and `g2m_portio_write()` forward guest port I/O directly to host `inb/inw/inl` and `outb/outw/outl` without calling `ioports_access_permitted(current->domain, ...)`. Entries remain live until `hvm_domain_destroy()`.
3. **Additional I/O-port mapping defects in `4.19` and `4.22` (`r43`, `r44`, `stable-4.19`, `stable-4.22`; already fixed on `staging`):**
   - `XEN_DOMCTL_ioport_mapping` matches entries only on exact `g2m_ioport->mport == fmp`, allowing overlapping entries that survive an exact-match `add=0` removal.
   - `XEN_DOMCTL_ioport_mapping(add=1)` checks only `ioports_access_permitted(currd, ...)` and calls `ioports_permit_access(d, ...)`, so during `libxl`'s detach window (after revoking `d` at `libxl_pci.c:2099` and before revoking `stubdom` at `:2190`) the stub domain can re-insert a mapping and restore `d->arch.ioport_caps`.
   - Updating an existing `g2m_ioport` entry (`found == 1`) skips rollback if `ioports_permit_access()` fails (source-verified only; requires hypervisor heap exhaustion).

## Who can reach it, with what values

- **Path A (unprivileged HVM guest, no stub-domain compromise):** Any HVM guest with a passed-through PCI device running under unmodified stock QEMU that does not acknowledge ACPI hot-unplug when the administrator runs `xl pci-detach -f <dom> <bdf>` (`libxl_device_pci_destroy`, documented in `xl.1.pod.in` to remove the device even without guest collaboration). `libxl` times out waiting for QEMU, runs `pci_remove_detached()`, revokes `iomem_caps`/`ioport_caps`, calls `xc_deassign_device()`, and returns success while QEMU never called `memory_mapping(add=0)` or `ioport_mapping(add=0)`.
- **Path B (compromised PV64 stub domain under normal Qubes `qvm-pci detach`):** In Qubes OS, `qvm-pci detach` calls `libvirt` `detachDevice()` -> `libxl_device_pci_remove(..., force=false)` (verified read-only on bare-metal Qubes 4.3.2 `perf3bm`). If the HVM qube's PV64 stub domain (`XSM_DM_PRIV`) is compromised, it can answer QMP `device_del` cleanly while omitting `XEN_DOMCTL_memory_mapping(add=0)` or `XEN_DOMCTL_ioport_mapping(add=0)` (or using an overlapping PIO entry / detach-window re-grant on `4.19`/`4.22`), causing normal `qvm-pci detach` to succeed while leaving the HVM qube's hardware mappings live.

## Effect

After PCI detach completes and `d->iomem_caps` / `d->arch.ioport_caps` are empty, the detached HVM domain continues reading and writing the physical PCI device's MMIO BAR registers (and I/O BAR registers for devices with I/O BARs). Once dom0 rebinds the device to dom0 or attaches it to another qube while the first HVM domain keeps running, the first HVM domain reads and modifies the live hardware registers of a device now owned by dom0 or the second domain. (Whether the old domain could also initiate DMA in the new owner's IOMMU context via those MMIO/PIO writes is inferred from hardware register control and was not demonstrated in the lab.)

## Affected versions

- `V-001C-03` (MMIO) and `X44-0005-01` core revocation gap (PIO): Xen `4.19.x` (including `RELEASE-4.19.6`, `origin/stable-4.19` `f671f965a5`, and Qubes OS 4.3 `xen-hypervisor-4.19.6-9`), Xen `4.22.x` (including `RELEASE-4.22.0`, `RELEASE-4.22.1`, `origin/stable-4.22` `59e7e39179`, and Qubes OS 4.4 `r44` `4.22.0-1`), and `origin/staging` (`779c0514aa`).
- `X44-0005-01` sub-defects (overlapping `g2m_ioport` entries, implicit `ioport_caps` re-grant, `found==1` rollback omission): Xen `4.19.x` (`stable-4.19`, `r43`) and `4.22.x` (`stable-4.22`, `r44`); fixed on `origin/staging` by `3845d3854d`, `fa61af950b`, and `d86a8d8276` (none backported to `stable-4.22` or `stable-4.19`).

## Upstream status

Unfixed on `origin/staging` (`779c0514aa`), `origin/stable-4.22` (`59e7e39179`), and `origin/stable-4.19` (`f671f965a5`) for both `iomem_permission(allow=0)` / `p2m_mmio_direct` and `ioport_permission(allow=0)` / `g2m_portio_*`. Commit `3845d3854d` (22 Jul 2026) removed permission revocation from `ioport_mapping(add=0)` on the assumption that callers invoke `XEN_DOMCTL_ioport_permission(allow=0)`, but did not make `ioport_permission(allow=0)` or `g2m_portio_*` enforce revocation on existing `g2m_ioport_list` entries. No XSA or `xen-devel` patch covers this gap (checked `xsa.json` through `XSA-552` and `xen-devel` 2026-06..2026-12).

## Security grounds

- **Attacker:** An unprivileged HVM guest with a passed-through PCI device (under `xl pci-detach -f` with unmodified stock QEMU), or a compromised PV64 stub domain of an HVM qube with PCI passthrough (under normal `qvm-pci detach` / `xl pci-detach`).
- **Boundary:** Detached HVM domain -> dom0 or another domain that subsequently owns the reassigned physical PCI device.
- **Precondition:** A PCI device passed through to an HVM qube (`sys-net`, `sys-usb`, etc.) is hot-detached while the first HVM qube remains running and reassigned to dom0 or another qube. Under normal Qubes `qvm-pci detach` (`force=false`), triggering requires a compromised stub domain; without a stub-domain compromise it requires manual `xl pci-detach -f`. Every PCI device has MMIO BARs; I/O BARs depend on hardware (present on real Qubes bare-metal `perf3bm` and `amd1bm` Intel I210 NICs).
- **What was shown:** Live cross-domain MMIO read/write of a reassigned PCI device (`XL-044`, 5/5 fresh boots on unmodified `r44` release/debug and `r43` release, KSM off, including unmodified stock QEMU under `xl pci-detach -f`) and live post-revocation host PCI I/O BAR read/write after `I/O Ports { }` (`XL-050`, 3/3 `r44` release and 3/3 `r43` release, KSM off).

- **Qubes grade:** `sec:low` (cross-domain hardware read/write break, lowered to `low` because hot-detaching and reassigning a PCI device from a still-running HVM qube is uncommon and normal `qvm-pci detach` also requires a compromised stub domain).
- **Xen security policy:** `yes` (`XL-044` Case 3 requires only an unprivileged HVM guest with stock QEMU under documented `xl pci-detach -f`; `x86/HVM`, `x86/PCI Device Passthrough` with IOMMU, and `xl` are Supported in `SUPPORT.md`).

## Evidence tier

Reproduced live in nested KVM labs (`aws`, KSM off on host `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, and nested dom0 `ksm/run = 0`) on unmodified Qubes-patched Xen `r44` (`4.22.0`) and `r43` (`4.19.6`) hypervisors:

1. **MMIO (`XL-044`, 5/5 fresh boots with emulated Intel VT-d and QEMU `edu` PCI device `0000:00:05.0`, BAR0 `0xfea00..0xfeaff`):**
   - `xen44` release (`4.22.0`, `debug=n`, `build_id 1732212c...`): 3/3 fresh boots.
   - `xen44` debug (`4.22.0`, `debug=y`, `build_id 55fd4b7a...`): 1/1 fresh boot.
   - `xen43` release (`4.19.6`, `debug=n`, `build_id 01977369...`): 1/1 fresh boot.
   - Normal-use control (Case 1, stock QEMU, guest acknowledges ACPI eject): `memory_map:remove` logged, post-detach BAR0 read returns `0xffffffff`.
   - Skipped-unmap test (Case 2, 35-line `LD_PRELOAD` interposer skipping `add_mapping=0`): after `xl pci-detach` (`exit=0`) and `xl debug-keys q` showing `I/O Memory { }`, detached `g1` read live registers (`0x010000ed`, `0xedcba987`), a PV64 `XSM_DM_PRIV` stub domain with revoked `iomem_caps` received `-1` (`-EPERM`) on delayed `add=0` (and on `r43`, dom0 also got `-1` `EPERM`), and after reattaching `0000:00:05.0` to `g2`, detached `g1` read `g2`'s `0xa5a5edcb` and overwrote it with `0xf4523f21` (observed by `g2`).
   - Unmodified stock QEMU forced-detach test (Case 3, no `LD_PRELOAD`, `g1f` ignores ACPI eject under `xl pci-detach -f`): after `pci_remove_timeout` and `pci_remove_detached`, reattaching `0000:00:05.0` to `g2f` let detached `g1f` read `g2f`'s `0xccbbaa99` and overwrite it with `0x88776655` (observed by `g2f`).
   - Stock XTF `test-hvm64-example` and `test-pv64-example`: 2/2 `SUCCESS` on all 5 boots.
2. **I/O ports (`XL-050`, 6/6 runs on unmodified `xen44` release x3 and `xen43` release x3, KSM off, no IOMMU in `xenlab`, unbound host PCI device `0000:00:1f.3` BAR 4 `0x0700-0x073f`, PV64 `XSM_DM_PRIV` stub domain + HVM64 target):**
   - Case 0 normal control: mapped reads/writes succeeded; exact-match unmap returned `0xff` and ignored writes.
   - Case 1 (core revocation defect): after `xc_domain_ioport_permission(..., 0)` cleared both domains to `I/O Ports { }` (`xl debug-keys q`), `g1` still read fresh dom0 values (`0x37`, `0xc4`, `0xc437`) and wrote host ports `0x705`/`0x706` (`0x6d`/`0xe2`).
   - Case 2 (overlap survival): overlapping `0x8100 -> 0x0701 (nr=0x3f)` survived exact-match removal of `0x8000 -> 0x0700 (nr=0x40)` plus full `ioport_permission(allow=0)` on both domains, continuing to read `0x91` and write `0x2b` to host `0x705`.
   - Case 3 (implicit re-grant): after revoking only `d` (`libxl_pci.c:2099`), the stub domain's `ioport_mapping(add=1)` returned `0` and restored `I/O Ports { 700-73f }` on `d`, persisting after revoking the stub domain (`libxl_pci.c:2190`).
   - Note on scope: `XL-050` verified direct hypercall revocation on a real host PCI I/O BAR rather than full `xl pci-detach -f` + second-domain reassignment (because `xenlab` omits an IOMMU); the `found == 1` OOM rollback omission (`domctl.c:752`) was not triggered and is source-only.

## Exact verification steps (test design and expected result)

1. **MMIO (`V-001C-03`):** Boot Xen `4.22.0` or `4.19.6` with an IOMMU and an assignable PCI device exposing an MMIO BAR. Assign the device to HVM guest A (`g1f`) running stock QEMU, write a value to a BAR register, and detach with `xl pci-detach -f` while guest A ignores ACPI hot-unplug (or run normal `xl pci-detach` with a device model that skips `xc_domain_memory_mapping(..., add=0)`). Confirm `xl debug-keys q` shows `I/O Memory { }` for guest A. Attach the device to HVM guest B, have guest B write a new value, and have detached guest A read and write its old BAR GFN.
   - Expected pre-fix: guest A reads guest B's register value and guest B sees guest A's write.
   - Expected post-fix: guest A's read returns `0xffffffff` (or faults) and guest B's register is unchanged.
2. **I/O ports (`X44-0005-01`):** Map an HVM guest's I/O port range to an unbound host PCI I/O BAR via `XEN_DOMCTL_ioport_mapping(add=1)`, then revoke `[fmp, fmp + np - 1]` on both the HVM guest and its stub domain via `XEN_DOMCTL_ioport_permission(allow=0)`. Confirm `xl debug-keys q` shows `I/O Ports { }` for both domains, then execute `inb`/`outb` from the HVM guest on the old guest port.
   - Expected pre-fix: the guest reads fresh host values and mutates the host I/O ports.
   - Expected post-fix: `inb` returns `0xff` and `outb` does not alter host ports.

## What a fix has to do, in words

- For I/O ports (`X44-0005-01`): `XEN_DOMCTL_ioport_permission(allow=0)` / `ioports_deny_access()` must remove or split/trim any `d->arch.hvm.g2m_ioport_list` entries overlapping `[fp, fp + np - 1]`, and `g2m_portio_{accept,read,write}()` should verify `ioports_access_permitted(current->domain, mport, mport + size - 1)` before issuing host `in`/`out`; on `4.19` and `4.22`, also backport `3845d3854d`, `fa61af950b`, and `d86a8d8276`.
- For MMIO (`V-001C-03`): `XEN_DOMCTL_iomem_permission(allow=0)` / `iomem_deny_access()` (and/or `deassign_device()`) must unmap any `p2m_mmio_direct` mappings in `d`'s p2m referencing the revoked MFNs (with appropriate preemption / MFN tracking so a large p2m cannot stall a pCPU) before returning, rather than relying on the device model to call `XEN_DOMCTL_memory_mapping(add=0)`.

## What the texts must not say

- Do not claim DMA execution in the new owner's IOMMU context was demonstrated (only cross-domain MMIO/PIO register reads and writes were demonstrated).
- Do not claim `qvm-pci detach` invokes `xl pci-detach -f` (Qubes's `qvm-pci detach` uses `libvirt` `libxl_device_pci_remove` with `force=false`, so reaching it via `qvm-pci detach` requires a compromised stub domain).
- Do not claim `XL-050` ran `xl pci-detach -f` or reassigned an I/O BAR to a second guest (`XL-050` tested direct hypercall revocation on an unbound host PCI I/O BAR).
- Do not claim `3845d3854d` / `fa61af950b` are absent from `staging` (they are on `staging`, absent from `stable-4.22`/`stable-4.19`/`r44`/`r43`, and do not fix the core `ioport_permission(allow=0)` gap).
- No exploit recipes or code.

## Suggested titles

- Mail subject (`security@xenproject.org`): `x86/HVM: revoking iomem/ioport permissions leaves active PCI MMIO and PIO mappings in place after detach`
- `QubesOS/qubes-issues` title: `Xen: detached PCI device remains accessible to old HVM qube via stale MMIO/PIO mappings [sec:low]`

## Model record (from session transcripts)

| Step | Models used |
|---|---|
| Finding (`XF44-0005` for `X44-0005-01`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Source verification & variant discovery (`XV-001C` for `X44-0005-01` and `V-001C-03`) | `anthropic/claude-opus-5-5` |
| Lab reproduction of `V-001C-03` (`XL-044`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) and `ai-gateway/gemini/gemini-4-carbon` |
| Lab reproduction of `X44-0005-01` (`XL-050`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| This triage and fact sheet (`XEN-WAVE-TRIAGE-B6-20261222`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |

## Internal notes (never in a mail or issue)

- Lab lanes: `R/XL-044/` (`logs/xen44-release-run{1,2,3}.log`, `xen44-debug-run1.log`, `xen43-release-run1.log`, `scripts/skip_unmap.c`, `scripts/run_v001c03.sh`) and `R/XL-050/` (`logs/r44/run{1,2,3}.log`, `logs/r43/run{1,2,3}.log`, `scripts/run_x44_0005_01.py`).
- Related earlier report: `RECHECK.md` Item 13 (advisory 86, `xenproject__xen__msix-stale-entry-after-forced-detach`, mailed 17 Dec) covers stale MSI-X mask-bit access after `xl pci-detach -f`; this report is distinct (p2m MMIO BARs and `g2m_ioport_list` I/O BARs).
- Second-family review note: this triage ran on `Gemini 4 Neon`; run a Claude or GPT triage review before sending to writer lanes.
