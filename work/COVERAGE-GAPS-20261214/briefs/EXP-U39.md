# EXP-U39: Xen's MSI, MSI-X and IOMMU teardown code for passed-through devices

| Field | Value |
|---|---|
| Rank | 9 |
| Category | `gemini-neon` |
| Hosts | aws3 (nested Xen in its own work directory, emulated VT-d), aws2 (builds) |
| Effort | 7 to 9 hours |
| Depends on | nothing. EXP-U41 reads this lane's results |
| Coverage table rows | 3 |

## Why it matters

sys-net and sys-usb hold PCI devices on every default install. Their kernels, and the stubdomains that model those devices, reach Xen's MSI and interrupt-remapping code. Two records name that code as unread. EXP-U26 (13 Dec): "`arch/x86/msi.c` (MSI-X table handling behind `map_pirq`) was not line-reviewed; it is the largest piece of stubdomain-reachable code left without a record." Ledger s1: for `xen/drivers/passthrough/`, "staging deltas" only, "quarantine/teardown not line-reviewed". Lane H3-xen-boundary holds an MSI-X descriptor patch that was built and never run.

The attacker is a compromised net or USB qube, or its stubdomain. The boundary is a qube with a PCI device to Xen.

## Already covered (read first, don't repeat)

- Ledgers s1 and s1b; `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md`.
- `EXP-U19/covered-clean.md`: `vmsi.c` table read and write bounds, `irq.c` `hvm_inject_msi`.
- `EXP-U26/covered-clean.md` and `reachable-hypercalls.md`: `physdev.c`, the permission paths in `irq.c`, and what a stubdomain may call.
- EXP-U18 (qubesd, libxl and libvirt PCI attach and detach), EXP-U24 (XSA-509 and XSA-510 status), advisory 37, `H3-xen-boundary/` (patch p1/0013), `XK-review-carbon/verdicts.json` (the test plan for the MSI-X patch).
- `runs/sriov-bed-20261212/REPORT.md`: Xen on QEMU's emulated VT-d needed `snoop-control=on` before a guest with a passed-through device booted.

## Scope

Xen 4.19.6 with the `QubesOS/qubes-vmm-xen` `release4.3` patch queue (`9a0e6ec`), and upstream `staging` for drift: `xen/arch/x86/msi.c`; the parts of `xen/arch/x86/hvm/vmsi.c` and `xen/arch/x86/irq.c` that EXP-U19 and EXP-U26 did not list; `xen/drivers/passthrough/pci.c` (assign, deassign, quarantine, release on domain destroy, MSI-X teardown); `xen/drivers/passthrough/vtd/` (`iommu.c`, `intremap.c`, `qinval.c`, `quirks.c`); `xen/drivers/passthrough/amd/` (`iommu_intr.c`, `iommu_map.c`, `pci_amd_iommu.c`, `iommu_cmd.c`); `xen/drivers/passthrough/x86/` (`hvm.c`, `iommu.c`).

## Method

1. An entry-point table first: which guest or stubdomain action reaches each function (physdev operations, MSI-X table writes through QEMU and directly, interrupt delivery, device reset, domain destroy with interrupts pending).
2. Line-by-line review with that table as the guide. Check each candidate against published XSAs and `staging`.
3. Nested Xen on aws3 with emulated VT-d (`intel-iommu,intremap=on,caching-mode=on,snoop-control=on`) and an emulated network card passed to an HVM guest and to a PV guest. Run mask and unmask races, table writes during teardown, destroy under interrupt load, and repeated attach and detach, on a debug and a release build of the hypervisor. Use XTF where a test fits. Run H3's MSI-X patch stock against patched.
4. AMD: source review. If Xen boots under QEMU's software emulation with `amd-iommu` (EXP-U16-ver ran SVM under it), run the same set there and label every result "emulated CPU, not hardware".

## Expected proof

The entry-point table. `covered-clean.md` with line ranges and the guard that holds for each function. For each candidate a stock and a patched run on nested Xen. Nothing is written publicly about an XSA that is still under embargo.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u39-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U39/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
