# EXP-U41: SR-IOV Virtual Functions for Qubes — Audit Summary

Audited all four targets in scope:
1. `QubesOS/qubes-core-admin#1013` (`b4f3f4ce` on `release4.3@16d5a733` and rebased onto `d092db8b`) — line-by-line review + Fedora 41 container before/after tests + live dom0 `85-admin-backup-restore.policy` check.
2. Emulated Intel 82576 (`igb`) SR-IOV bed in nested Qubes OS 4.3.2 (`u41` on `aws4`, `L0 boot_id=f5499e3c-8777-430a-b19c-e05bdad32330`, `dom0 boot_id=ca97d4f6-0efe-43f5-aac5-15233bcba77d`, `KSM on at L0, off in dom0`, `kernel-6.18.64-1.qubes.fc41`, `xen-hypervisor-4.19.6-7`, `qubes-core-dom0-4.3.53-1`, QEMU `8.2.2`, emulated VT-d with snoop control) — VF reuse across FLR, sibling VF spoofing / PF `RAR[0]` hijack / PF policy, `xen-pciback` config-space writes (`permissive=0` vs `1`, HVM and PV), VF FLR, `sriov_numvfs=0`, and real dom0 policy resolution. Bed stopped and removed cleanly (`STOPPED_AND_REMOVED_U41`).
3. dom0 Linux kernel `6.18.66-qubes` & `7.3.7-qubes` (`drivers/pci/iov.c`, `drivers/xen/xen-pciback/`, `drivers/net/ethernet/intel/igb/`, and `drivers/gpu/drm/xe/` PF message table — `xe` by source reading only; no SR-IOV Intel GPU hardware in lab).
4. Xen `4.19.6-7` (`PHYSDEVOP_pci_device_add` `XEN_PCI_DEV_VIRTFN`, VF MSI-X, per-VF VT-d IOMMU context and quarantine), verified by source reading, live `xl debug-keys Q`, and cross-checked with parallel lane `EXP-U39` (in progress, patches `0001`–`0011`, credited to `EXP-U39`).

## Ranked Findings

| ID | Severity / Kind | Component | Boundary Crossed | Config | Evidence Tier | Result | Routing |
|---|---|---|---|---|---|---|---|
| `EXP-U41-02` | High (Linux SR-IOV) / Low opt-in (Qubes) — `sec` | Linux `igb` PF (`igb_main.c`, `6.18.64`/`6.18.66`/`7.3.7`/mainline) | Guest VF -> host PF RX (`RAR[0]` hijack), sibling VF unicast RX, cross-tenant VF reuse across FLR | Opt-in on Qubes; default Linux `igb` SR-IOV (`trust off`, `spoofchk on`, no admin MAC) | Nested Qubes 4.3.2 (before) + standalone QEMU 8.2.2 Linux `v6.18.66` (before & after + regression; `W=1` build) | Reproduced live: PF `0/3` vs VF0 `3/3`, sibling `3/3`, post-FLR `3/3`; all `0/3` & normal `mv1` `3/3` after patch | Queued in `JUDGE-QUEUE` (`EXP-U41-igb-vf-mac-filter-rfc.json`, anonymous `[RFC PATCH net]`, needs cross-family & 3rd-arm check) |
| `EXP-U41-01` | Medium — `sec` | `QubesOS/qubes-core-admin#1013` (`qubes/ext/sriov.py`) | `@tag:backup-restore-mgmt` / non-dom0 `feature.Set` -> host PCI VF assignment | Opt-in / unmerged PR `#1013` + shipped `85-admin-backup-restore.policy` | Live dom0 `qrexec.policy.parser` + Fedora 41 container `QubesAdminAPI` before/after | Policy `AllowResolution` for `feature.Set+sriov-pool`, `AccessDenied` for `device.pci.*`; `test_01`/`test_10` FAIL -> PASS (`test_09` dom0 OK) | Queued in `JUDGE-QUEUE` (`EXP-U41-pr1013-review-comment.json`, single review comment on `#1013`) |
| `EXP-U41-03` | Low — `bug` (non-security) | `QubesOS/qubes-core-admin#1013` (`sriov.py`, `pci.py`, spec, `dispvm.py`) | None (functional / PF-VF conflict / rebase / CI) | Unmerged PR `#1013` | Fedora 41 container (`u41_pr1013_defects.py`, `u41_sriov_lease_after_failed_start.py`, `check-spec-files.sh`, 90 upstream tests) + GitLab CI logs | 10 defect tests fail/error before -> 11/11 + 90/90 OK after; spec `1 -> 0` unpackaged; `test_013` `ERROR -> OK` | Tracker-only + summarized in single `#1013` review comment |
| `EXP-U41-04` | Medium (source-only) — `bug`/hardening | Linux `xe` PF (`6.18.66`/`7.3.7`) + `xen-pciback` | VF -> dom0 `xe` PF / async FLR race / DoS | Opt-in Intel GPU SR-IOV | Source reading only (no SR-IOV Intel GPU hardware in lab) | Unexecuted; full message table in `xe-message-table.md` | `tracker-only` |
| `EXP-U41-05` | Low — hardening | Xen `4.19.6-7` (`assign_device()`) | None (dom0-only hypercall) | Any Xen SR-IOV setup | Source reading only | Unexecuted; documented in `xen-sriov-audit.md` | `tracker-only` |

## Emulated SR-IOV Bed Key Results (`bed-logs/`)
- **VF reuse (`01-vf-reuse.log`, HVM `u41-a` -> HVM `u41-b`, strict reset):** Primary MAC, MTU (`4000 -> 1500`), VLAN 42 filter (`0/3`), and multicast list all cleared cleanly across `xen-pciback` PCIe FLR + `DomIO:8007` quarantine. Secondary unicast MAC filters (`RAR[1]` `mv1`, `RAR[2]` deleted `mv2`) survived FLR and delivered `3/3` frames each to unconfigured, non-promiscuous `u41-b`.
- **Spoofing & PF policy (`02-spoof-and-policy.log`):** Under default PF policy, HVM `u41-a` intercepted `3/3` unicast frames to PV `u41-b` (`RAR[1]->vf0`) and hijacked dom0 PF `RAR[0]` (`pf=0/3`, `u41-a=3/3`), persisting after `ip link del` until PF link down/up bounce. Under explicit PF policy (`vf 1 mac 02:41:00:00:00:20 vlan 20`), `u41-b` received its forced MAC and `3/3` stripped VLAN 20 frames (caveat: `u41-a` booted PV without `igbvf` binding in Phase 2B; QEMU 8.2.2 also does not emulate 82576 TX source-MAC anti-spoofing `DTXSWC`).
- **`xen-pciback` config space, reset, `sriov_numvfs`, & policy (`03-pciback-config-reset.log`):**
  - `permissive=False` blocked all privileged config writes on both HVM (`xen_pt` stripped `FLReset` and extended config) and PV (direct `xen-pciback` blocked BAR0, MSI-X `MASKALL`, `DEVCTL` CERE/FLR, `0x104`, `0xE0`).
  - `permissive=True` on PV `u41-b` passed MSI-X control, `0xE0`, and `DEVCTL` bit 15 FLR directly to hardware (host VF1 `COMMAND` dropped `0x0406 -> 0x0000`, `MSI-X Enable` `0x8002 -> 0x0002`).
  - `echo 1 > /sys/bus/pci/devices/0000:01:10.0/reset` succeeded (`rc=0`, `pciback: reset done`); `echo 0 > sriov_numvfs` while VF0 was bound to `pciback` failed (`rc=1`, `sriov_numvfs=2`) via `igb`'s `pci_vfs_assigned()` check.
  - Real dom0 `qrexec.policy.parser` confirmed shipped `/etc/qubes/policy.d/85-admin-backup-restore.policy:15,17` allows `admin.vm.feature.Set+sriov-pool` and `property.Set+template_for_dispvms` while denying `admin.vm.device.pci.Assign`/`Attach`.

## Deliverables & Proof Folders for Judge Publication
- `proof-for-publish/QubesOS__qubes-core-admin__1013/` -> publish before posting `planned/pr1013-review-comment.md` (substitute `TRACKER_SHA`).
- `proof-for-publish/linux__igb__vf-mac-filter-hijack-and-flr-leak/` -> publish before sending `planned/igb-vf-mac-filter-rfc.patch` (substitute `TRACKER_SHA`).
- Judge queue items written to `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/`:
  - `EXP-U41-pr1013-review-comment.json` (`kind: comment`, `target: QubesOS/qubes-core-admin#1013`)
  - `EXP-U41-igb-vf-mac-filter-rfc.json` (`kind: mail`, `target: netdev@vger.kernel.org, intel-wired-lan@lists.osuosl.org`)
- Supporting files: `findings.json`, `covered-clean.md`, `xe-message-table.md`, `xen-sriov-audit.md`, `pr1013-review-notes.md`, `finding-01/`..`finding-05/`, `bed-logs/`.

## Model & Verification Provenance
- Primary orchestrator/audit and both patches (`pr1013-audit-fixes.diff` and `igb-fix-vf-mac-filter-hijack-and-reset-leak.patch`) were authored on `anthropic/claude-fable-5-2`; three refusal-fallback turns during the session ran on `ai-gateway/gemini/gemini-4-neon` (early PR #1013 container baseline, mid-run `01-vf-reuse.sh` monitoring/source cross-check, and PV `u41-b` recovery check). Independent cross-family verification and submission council review remain for the judge lane.
