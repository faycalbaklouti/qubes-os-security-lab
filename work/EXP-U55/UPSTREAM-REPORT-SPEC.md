# Internal Upstream Bug-Report & Proof Specification (EXP-U55)

**INTERNAL SPEC ONLY (authored by Gemini 4 Neon).** Do NOT post or publish verbatim. Any user-facing proof README (`proof-for-publish/xenproject__xen__msix-desc-lifetime/README.md`) or `xen-devel` / `security@xenproject.org` bug report must be written by a Claude Fable 5.2 (or Opus 5.5) writer lane after independent Claude Opus 5.5 verification (`EXP-U55-ver`), then run through `qubes-submission-council` and `style-check`.

**Xen Project policy (Stefano Stabellini on `xen-devel`, 2026-12-15):** Send plain bug reports **without patches** (no attached, inline, or `[RFC PATCH]` diff). Describe what breaks and for whom, security grounds, how to reproduce, exact files/functions, what a fix must do in words, and a link to the public proof page.

---

## Item 1: `x86/msi`: Non-RCU `msi_free_irq()` races lockless `msixtbl_addr_to_desc()` (EXP-U39-08)

### Security Grounds (Four Grounds)
1. **Attacker & control:** An unprivileged x86 HVM guest with >= 2 vCPUs and a passed-through MSI-X PCI device having >= 2 vectors (e.g., `sys-net` or `sys-usb` in a default Qubes OS R4.3.2 install). No stubdomain compromise and no raw hypercalls are needed.
2. **Boundary crossed:** Unprivileged HVM guest -> Xen hypervisor Ring 0 memory safety (dereference of `LIST_POISON1` / freed `struct msi_desc` in hypervisor context).
3. **Precondition:** Default Qubes OS R4.3.2 configuration (`sys-net` / `sys-usb` HVM with MSI-X PCI passthrough); Xen x86 HVM non-shared PCI passthrough (`SUPPORT.md` "Supported, with caveats").
4. **What was shown:**
   - **Unassisted, unmodified shipped-config release Xen 4.19.6-7 (`debug=n Not tainted`):** Immediate `GENERAL PROTECTION FAULT` host panic in **30s** on 16-vector xHCI (`00:05.0`, pure-read mode) and **110s** on 5-vector `e1000e` (`00:04.0`, mixed mode); plus unassisted `debug=y` panics in **75s** (`xhci`) and **180s** (`e1000e`). Every crash dereferenced `LIST_POISON1` (`0x0100100100100100`, `rax=0x01001001001000f0`) at `msixtbl_addr_to_desc` (`xen/arch/x86/hvm/vmsi.c:217`).
   - **Assisted three-arm proof (`u55_delay_us=50 u55_reader_us=200`):** `assist-stock-dbg` crashed (`GENERAL PROTECTION FAULT` at `vmsi.c:227`, `rbx=0x01001001001000f0`), `assist-h3fixed-dbg` survived 200/200 toggles (12,524 reads), `assist-reverted-dbg` crashed again identically on two CPUs simultaneously.
   - **Unassisted fixed release verification (`h3fixed-rel`, `debug=n`):** Survived full 180s budgets cleanly on both `xhci` (1,750+ toggles, 504,150+ reads) and `e1000e` (5,000+ toggles, 462,561+ reads, 43,565+ writes).
   - **Classification note for verifier/judge:** Under Xen Project's security policy, an unprivileged HVM guest crashing the host on supported PCI passthrough is a security issue (`Cc: security@xenproject.org`, public disclosure). Under Qubes OS's internal audit rules (`EXP-RULES.md`, D4.2), host crash without demonstrated cross-qube data disclosure is DoS-only (`bug:mid` unless heap reuse across domains is demonstrated).

### Affected Versions & Exact Code Locations
- Xen 4.19.6-7 (`9a0e6ec`), Xen 4.22.0 (`d45d5687f144`), and upstream `staging` (`e1b61f9f54f7`, 2026-12-14):
  - Writer: `xen/arch/x86/msi.c:564-565` (`msi_free_irq()` calls non-RCU `list_del(&entry->list); xfree(entry);`), `:646/:920` (4.19), `:646/:901` (4.22), `:645/:900` (staging) (`list_add_tail(&entry->list, &dev->msi_list)`).
  - Reader: `xen/arch/x86/hvm/vmsi.c:216` (`msixtbl_addr_to_desc()` walks `entry->pdev->msi_list` via `list_for_each_entry()` under `rcu_read_lock(&msixtbl_rcu_lock)` only); `msixtbl_write()` (`vmsi.c:509-521` on 4.19, `:467-479` on 4.22/staging) double-reads `msi_desc->irq`, passes it to unbounded `irq_to_desc()`, and asserts `msi_desc == desc->msi_desc`.
  - Guest-only trigger path in QEMU 9.0.2 (`hw/xen/xen_pt_config_init.c:1510-1511` -> `hw/xen/xen_pt_msi.c:386-401` `xen_pt_msix_disable()` -> `:195-230` `msi_msix_disable()`): clearing `PCI_MSIX_FLAGS_ENABLE` unbinds and unmaps vectors one at a time while `msixtbl_entry->refcnt > 0`.

### What a Fix Must Do (in words, no patch in Xen mail)
- Embed an `rcu_head` in `struct msi_desc` (initialized in `alloc_msi_entry()`), publish nodes on `pdev->msi_list` with `list_add_tail_rcu()`, unlink with `list_del_rcu()`, and defer `xfree()` via `call_rcu()` in `msi_free_irq()`.
- Traverse `entry->pdev->msi_list` in `msixtbl_addr_to_desc()` using `list_for_each_entry_rcu()`.
- In `msixtbl_write()`, read `msi_desc->irq` once with `read_atomic()`, check `irq < 0`, and under `desc->lock` bail out if `desc->msi_desc != msi_desc` instead of `ASSERT(msi_desc == desc->msi_desc)`.

---

## Item 2: `x86/vmsi` + `passthrough/pci`: Stale `msixtbl_entry` after `deassign_device()` enables cross-domain MSI-X state read and hardware mask/unmask (EXP-U39-09)

### Security Grounds (Four Grounds)
1. **Attacker & control:** An unprivileged HVM guest (Guest A) from which a passed-through MSI-X PCI device is live force-detached (`xl pci-detach -f` / `libxl` `pci_remove_timeout` path) while Guest A remains running (e.g., Guest A ignores ACPI `_EJ0`), and then assigned to another HVM guest (Guest B). No stubdomain compromise and no raw hypercalls are required.
2. **Boundary crossed:** Detached HVM Guest A -> new PCI device owner HVM Guest B (cross-domain integrity and 1-bit-per-vector state confidentiality break across Xen domain isolation).
3. **Precondition:** Opt-in workflow: live force-detach (`xl pci-detach -f` / `XEN_DOMCTL_deassign_device`) of an MSI-X PCI device from a running HVM domain without prior clean QEMU PIRQ unbind, followed by reassignment to a second HVM domain. (Note: on Qubes OS R4.3.2, shutting down a qube destroys it and runs `hvm_domain_destroy()` -> `msixtbl_pt_cleanup()`, and live HVM `qvm-pci detach` is currently a no-op per EXP-U18; therefore this is opt-in / low priority for Qubes R4.3.2, and directly reachable on upstream Xen `xl`.)
4. **What was shown:**
   - **Five-arm live verification on Xen 4.19.6-7 (`9a0e6ec`) using standard `xl create` and `xl pci-detach -f`:**
     - `stock-dbg` (`ebdb40a7f4b0db99`), `c10reverted-dbg` (`a2497d80fc4f1f53`), and `stock-rel` (`03dfe4ae06c55412`, shipped `debug=n`): after `0000:00:04.0` (`e1000e`) was force-detached from running Guest A (`d1`) and assigned to Guest B (`d2`), detached Guest A read Guest B's live unmasked state (`before=[0x0,0x0,0x0]` instead of Guest A's `[0x1,0x1,0x1]`), wrote `mask=1` to its stale `gtable`, flipped Guest B's live hardware MSI-X vectors to `mask=1/ G/1` (`xl debug-key M`) and `[0x1,0x1,0x1,0x0,0x0]` (Guest B's own MMIO readback), and flipped them back to `mask=1/  /0` / `[0x0,0x0,0x0,0x0,0x0]` via `unmask=0`.
     - `c10fixed-dbg` (`9757bd38ead58ea1`) and `c10fixed-rel` (`c58e83aee703fe7e`): detached Guest A read only its own stale QEMU shadow (`before=[0x1,0x1,0x1]`, zero state leak), and Guest B's `xl debug-key M` (`mask=1/  /0`) and MMIO readback (`[0x0,0x0,0x0,0x0,0x0]`) remained completely untouched.

### Affected Versions & Exact Code Locations
- Xen 4.19.6-7 (`9a0e6ec`), Xen 4.22.0 (`d45d5687f144`), and upstream `staging` (`e1b61f9f54f7`, 2026-12-14):
  - `xen/drivers/passthrough/pci.c:904-969` (4.19), `:894-959` (4.22/staging): `deassign_device()` reassigns `pdev` without removing matching entries from `d->arch.hvm.msixtbl_list`. (`pci_remove_device()` at `:885-895` similarly frees `pdev` via `free_pdev()` without removing `msixtbl_entry`.)
  - `xen/arch/x86/hvm/vmsi.c:187-199` (all three trees): `msixtbl_find_entry()` traverses `d->arch.hvm.msixtbl_list` without `list_for_each_entry_rcu()` and without checking `entry->pdev->domain == d`.

### What a Fix Must Do (in words, no patch in Xen mail)
- Remove any `msixtbl_entry` matching `pdev` from `d->arch.hvm.msixtbl_list` (under `write_lock(&d->event_lock)` via `del_msixtbl_entry()`) when `deassign_device()` reassigns `pdev` (and when `pci_remove_device()` removes `pdev`).
- Traverse `d->arch.hvm.msixtbl_list` in `msixtbl_find_entry()` with `list_for_each_entry_rcu()` and verify `entry->pdev && ACCESS_ONCE(entry->pdev->domain) == d` before returning an entry.
