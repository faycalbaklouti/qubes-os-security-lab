# EXP-U41: SR-IOV virtual functions for qubes

| Field | Value |
|---|---|
| Rank | 11 |
| Category | `architect` |
| Hosts | aws3 (emulated SR-IOV bed, lab `u41`), aws2 (kernel source) |
| Effort | 8 to 10 hours |
| Depends on | nothing for the review and the bed. The EXP-U34 lab if the pull request only applies on main. Reads EXP-U39's results |
| Coverage table rows | 13 |

## Why it matters

The Summit talk on local AI inference describes giving virtual functions (VFs) of an integrated Intel GPU to ordinary work qubes. Upstream, `QubesOS/qubes-core-admin` pull request #1013 (head `b4f3f4ce`, on `release4.3` `16d5a733`) adds `qubes/ext/sriov.py`, which gives each new disposable a free VF. The dom0 kernel is built for it (`qubes-linux-kernel` `config-base`: `CONFIG_PCI_IOV=y`, `CONFIG_DRM_XE=m`).

A VF is hardware shared between qubes and policed by the physical function's driver in dom0. The attacker is a qube that holds a VF. The boundaries are: VF to the `xe` driver in dom0 (messages from a VF to the physical function) and the GPU's firmware; one qube's VF to the next qube that gets it (state left behind, where the device has no per-VF reset); and the qube to Xen's and pciback's VF handling.

None of this was audited. `runs/sriov-design-20261211` (a design and prototype that extends #1013) and `runs/sriov-bed-20261212` (emulated igb VFs in a nested Qubes with emulated VT-d) are feature work. Use them as tools, not as coverage.

## Already covered (read first, don't repeat)

- Nothing as an audit.
- `runs/sriov-design-20261211/design.md`: the sections on reset and reuse ("Linux v7.3 gives dom0 no reliable way to see that the GPU driver has cleaned a VF") and `pr-1013.diff`.
- `runs/sriov-bed-20261212/REPORT.md`, `REPORT-proto.md`, `REPORT-mem.md`: the bed's boot script, what worked, and that hot-attach is refused.
- EXP-U18 (PCI attach and detach in qubesd, libvirt and libxl), EXP-U2 (device API), EXP-U39 (Xen MSI and IOMMU paths, in parallel).

## Scope

1. Pull request #1013 as posted: fetch `refs/pull/1013/head`, check its head again and read the review comments first. `qubes/ext/sriov.py`, the changes to `qubes/vm/dispvm.py` and `qubes/ext/pci.py`, and its tests. Review it as its maintainer would. Our own prototype is not the subject.
2. dom0 kernel, Linux 6.18.66 and 7.3.7 as Qubes builds them: `drivers/pci/iov.c` (VF creation through sysfs); `drivers/xen/xen-pciback/` for VFs (what a guest may write into a VF's configuration space; `permissive`); and the physical-function side of `drivers/gpu/drm/xe/`: `xe_gt_sriov_pf*.c`, `xe_guc_relay.c`, `xe_sriov_pf*.c`, `xe_lmtt.c` (every message a VF can send, what the physical function does with it, and the quotas it enforces).
3. Xen: VF registration (`PHYSDEVOP_pci_device_add` with the virtual-function flag), VF MSI-X and the IOMMU context per VF, from source and from EXP-U39's results.

## Method

1. Review #1013 line by line: the lease logic, a used VF going to another qube, races when disposables are created, failure paths, what happens when the number of VFs changes under running qubes, and what the Admin API exposes (can a management qube assign a physical function or another qube's VF).
2. Rebuild the emulated bed on aws3 from the bed's boot script (an igb 82576 physical function with VFs). Give a VF to qube A, then to qube B, and record what state survives. Test address and VLAN spoofing between sibling VFs and what the physical function's policy stops. Test configuration-space writes through pciback and whether the VF can be reset.
3. The `xe` code can only be read here: there is no machine with a suitable Intel GPU. Say so. The deliverable for it is a message table: message, handler, checks made.

## Expected proof

Review notes for #1013, with a test that fails before and passes after for each real defect. The bed's logs. The message table for `xe`. If the pull request needs changes, the planned text is one considered review comment for the judge queue, not a new pull request.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u41-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U41/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
