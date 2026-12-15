# EXP-U18: live `qvm-pci detach` on running qubes (HVM stubdomain lead) and PCI/device code audit

Status: done. Resumed 2026-12-12 23:13Z after the OpenCode cut-off, finished 2026-12-13 00:35Z. All work by anthropic/claude-opus-5-5 (no refusals).
Proof (public): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/726722c975db1a12f4fc6b6f802c355a75ac9a6c/proofs/QubesOS__qubes-core-admin__pci-live-detach/README.md
Judge queue: no manifest written. Every finding is non-security and has no user report, so all are `tracker-only` (marmarek msg06016 steer, EXP-RULES).

## Bottom line
- The lead is confirmed live and is wider than reported: on Qubes OS 4.3.2 (qubes-core-dom0 4.3.53, Xen 4.19.6-7, libvirt 10.5.0-3) live PCI detach works for no qube type. Same code on core-admin main d6f47cb4 and release4.3 d092db8b.
- HVM qube (sys-net and sys-usb are HVM by default): `qvm-pci detach` exits 0, prints nothing, the device stays; qubesd logs `ERROR: vm.sys-net: Device 00_06.0 already detached` (live/01, live/06).
- PV qube with two NICs: detaching the second unbinds the FIRST one's driver in the qube (`e1000e 0000:00:00.0 eth0: removed PHC`), then `jinja2.exceptions.UndefinedError: 'options' is undefined` -> client `Got empty response from qubesd`, both NICs stay attached (live/08, live/10).
- Root cause of the empty `xl pci-list <vm.xid>`: upstream Xen commit 83aa53f11094 (Marek, 2019-09-28, Xen 4.13) makes `do_pci_add()` write the xenstore PCI backend only for the stubdomain (`libxl_pci.c:1552`, Xen 4.19.6; same in staging). `backend/pci/<hvm domid>` does not exist, `backend/pci/<stubdom domid>` holds every device (live/01). This holds for every HVM qube with a stubdomain (all of them on R4.1+), on bare metal too; it is not nested-specific and not specific to one stubdomain type.
- Root cause of `libxl_device_pci_remove()` failing for every HVM+stubdom qube: `do_pci_remove()` (`libxl_pci.c` 2004-2020) calls `libxl_device_pci_list()` on the HVM domid, gets NULL, sets `ERROR_FAIL` and finishes via `pci_remove_detached()` without sending QMP `device_del` (live/02, `xl -vvv`: `device_addrm_aocomplete: unable to remove device`, `ao ...: complete, rc=-3`, only `libxl__ev_qmp_dispose` lines). Sending `device_del pci-pt-00_06.0` to the stubdomain QEMU by hand is accepted, but no `DEVICE_DELETED` follows and the guest keeps the NIC (live/16), so HVM live detach needs libxl work plus a working guest eject. Why the eject is not delivered: not determined.
- Not a security issue: the device stays with the qube that already had it; starting another qube with it is refused (`PCI device 0000:00:06.0 is in use by driver xenlight, domain e2e-u18-pv`, live/07); `qvm-pci list` keeps showing it attached.
- Hex-slot regex `^(\d+.\d+)`: not a live bug; the `Vdev` column is libxl's `vdevfn`, always `00.0` on Qubes (PV) or absent (HVM). The fix removes the parsing.
- Fix, tested: qubes-core-admin `09bb4407` (read the in-qube BDF from xen-pciback `vdev-N`, refuse HVM with a clear error, `options={}`), `7467b927` (`<driver name="xen"/>` so libvirt can release a detached device), `b7d4973b` (no logging crash, readable error); qubes-core-agent-linux `5338a895` (`qubes.DetachPciDevice` exits 0 when no driver is bound). Unit tests fail before and pass after each commit; live before/after on 4.3.53 for HVM and PV plus restart regressions (live/11, 12, 14, 18).

## Live before/after (nested Qubes OS 4.3.2 under KVM, emulated VT-d, 4 emulated e1000e NICs, KSM on at L0; dom0 boot_id 2c9cd599)
| Case | Stock 4.3.53 | With the fix |
|---|---|---|
| HVM sys-net: unassign + detach a NIC | rc 0, NIC stays, `already detached` (live/01) | rc 1, `Cannot detach PCI device dom0:00_04.0 from running qube sys-net, restart the qube instead`, nothing changes (live/11) |
| PV, 2 NICs, detach the 2nd (guest 00:01.0) | eth0 driver unbound, `'options' is undefined`, rc 1, 2 hostdevs (live/08) | rc 0, guest `e1000e 0000:00:01.0 eth1: removed PHC`, eth0 keeps its driver, 1 hostdev (live/12, live/14) |
| PV, detach the last NIC | `Got empty response from qubesd`, stays (live/10) | rc 0, 0 hostdevs (live/12, live/14) |
| PV restart after live detaches | n/a | commit 1 only: `in use by driver xenlight` until virtxend restart (live/12-13); commits 1+2: rc 0, both NICs back (live/14, live/18) |
| Device without a driver in the qube | `Got empty response`, `--- Logging error ---` (live/17) | `Failed to detach PCI device dom0:00_06.0: Command 'qubes.DetachPciDevice' returned non-zero exit status 1.` (live/18); rc 0 with the agent change (live/17) |
| Normal starts (sys-net HVM, PV qube) | ok | ok (live/14, live/18) |

## Findings (ranked; all non-security; `findings.json` has the fields EXP-RULES asks for)
| ID | Component | What breaks | Config | Evidence | Patch | Upstream status |
|---|---|---|---|---|---|---|
| U18-01 | core-admin `ext/pci.py` | HVM live detach is a silent no-op (rc 0) | default (all HVM qubes) | live | finding-01 0001 | tracker-only, no user report |
| U18-02 | core-admin `ext/pci.py` | PV, 2+ devices: wrong device unbound in the qube | opt-in (PV + PCI) | live | finding-01 0001 | tracker-only; reachable since PR qubes-core-admin#905 made the service call run |
| U18-03 | core-admin `ext/pci.py` | PV detach crashes: `'options' is undefined` | opt-in | live | finding-01 0001 | duplicate of tracker S5B-CA-02 detach part, never sent upstream (PR qubes-core-admin#1009 carried only the template part) |
| U18-04 | Xen libxl (upstream since 4.13) | `xl pci-list`/`pci-detach`, libvirt detach fail for HVM guests with a stubdomain | all Qubes HVM | live + source | none (design) | tracker-only |
| U18-05 | libvirt libxl driver (10.5.0, master) | successful live detach leaves the device "in use" until virtxend restart | reached after U18-01..03 fix | live | qubesd workaround finding-01 0002 | add to the queued EXP-U4-01 libvirt [BUG] report (its patch keeps `&hostdev`) |
| U18-06 | core-agent-linux `qubes.DetachPciDevice` | fails with no driver bound, aborting the detach | after the fix | live (in-guest copy) | finding-02 0001 | tracker-only |
| U18-07 | core-admin `ext/pci.py` | failed detach breaks logging and shows `Got empty response from qubesd` | after the fix | live | finding-01 0003 | tracker-only |
Priority (not judged here; for the priority judge): all look `[bug:low]`. Live PCI detach has been broken in some form since R4.0/R4.1 with no user report; forum users shut the qube down first (forum t/32676/1).

## User reports searched (qubes-issues open and closed, forum)
qubes-issues: "already detached", "qvm-pci detach", "pci-detach", "unable to remove device", "failed to detach pci", "pci-list", "DetachPciDevice", "device_addrm_aocomplete", "not attached to this domain", "options' is undefined", "UndefinedError"; read #11167, #5843, #2849, #708, #7961, #3263, #8693. Forum: "qvm-pci detach", "already detached", "pci-detach", "pci detach running qube", "qvm-pci detach not working", "detach usb controller sys-usb running", "pci hotplug hvm"; read t/32676 and t/36449. No report of the failure; #11167 (code analysis, fixed by PR #905) is about the unawaited coroutine and is what made U18-02 reachable. Docs say live attach is unsupported and say nothing about live detach; `qvm-device` itself suggests `qvm-pci detach` after an unassign.

## Other things that are not findings
- The re-appearing sys-net assignments seen by the predecessor (live/00, live/04) are a lab artifact: the lab image's openQA stub `/usr/local/lib/python3.13/site-packages/qubesteststub` re-assigns all NICs to sys-net and switches PCI qubes to HVM at `domain-pre-start` (live/05, live/05b). It was disabled for the PV runs and restored.
- `attached_devices()` returns `{}` on Python 3 (`xen.lowlevel.xs` returns `bytes`), but nothing on main uses `PCIDevice.frontend_domain`; dead code. My first patch version had the same `bytes`/`str` mistake; the live after-run caught it (live/11a) and v2 fixed it.
- One PV boot had pcifront up with no devices (live/11 PV part); the next boot was fine. Nested-lab flake, not reproduced.
- Bare-metal check: perf2bm/perf3bm have no sys-net/sys-usb and no PCI passthrough; dom0 owns their only NIC, so no bare-metal run.
- Full line-by-line notes for pci.py, devices.py, device_protocol.py, block.py, core_features.py, DetachPciDevice and libxl: covered-clean.md.

## Files in this lane dir
- `SUMMARY.md`, `STATUS`, `findings.json`, `covered-clean.md`
- `finding-01/` (core-admin: report.md, patch/0001-0003), `finding-02/` (agent: report.md, patch/0001), `finding-03/` (libxl), `finding-04/` (libvirt); each `poc/README.txt` points to `scripts/` and `live/`.
- `live/` 23 logs (each starts with boot_id and package versions), `scripts/` 30 scripts, `fix/` (installed 4.3.53 pci.py, fixed copy, diff), `proof/` (the published folder).
- `qubes-core-admin/`, `qubes-core-agent-linux/`: private clones with branch `fix/security-hardening` holding the commits (author faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, Co-authored-by sisyphus-dev-ai).

## Cleanup
aws3: the u18 nested VM (qemu pid 1573789) is stopped, its 791 MB overlay, ssh key and the copied Xen tarball are deleted, and the aws3 lane dir is removed. Before that the lab dom0 was restored to the shipped `pci.py` (73198b15) and `pci.xml` (90daa976) and the openQA stub entry point; `rpm -V qubes-core-dom0` lists only `/var/run/qubes` and bytecode caches, as before (live/19). AWS: the predecessor's 48 MB Xen tarball and my black venv are removed. No shared host or lock was used; perf2bm/perf3bm were only queried read-only.

## Open
- HVM live detach stays unsupported (now with a clear error). Making it work needs a libxl change (use the stubdomain's backend in `do_pci_remove`/`libxl_device_pci_list`) and finding out why the guest never completes the ACPI eject (live/16).
- U18-05: the libvirt success-path bug should go into the EXP-U4-01 libvirt report; I did not touch that lane's queue item.
- Nothing was posted upstream or on Matrix. The proof push is to our tracker only and is not logged in ACTIONS.md.
