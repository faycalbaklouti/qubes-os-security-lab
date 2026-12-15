# EXP-U4-lv-e2e: live dom0 check of the libvirt findings from EXP-U4-ver

## Where it ran
EXP-U4-ver's private nested lab on aws4 (`/srv/qubes-lab/runs/completion-20261212/EXP-U4-ver/lab/`,
dom0 boot_id `bf43ddd8-75e0-480d-88da-5f292842cf75`), not `aws4-lab-dom0` (lab1): lab1 has no
emulated VT-d (`virt_caps` lacks `hvm_directio`) and no spare PCI device, so HVM passthrough is
impossible there. The private lab has intel-iommu + 3 e1000e NICs. Same base image, Qubes OS 4.3.2,
Xen 4.19.6-7, qubes-core-dom0 4.3.53. KSM on at L0. dom0 reached with the lab1 mux key added to its
`authorized_keys` (mux config in `mux/`). lab1 was not touched.

Builds on aws2 (`/srv/qubes-lab/runs/EXP-U4-lv-e2e/build/`): qubes-core-libvirt release4.3
`6075db6be6e7` spec, libvirt-10.5.0 tarball; stock, fix (0020), fix05b (0020+0021). Fix build `%check`:
139 OK / 0 fail.

## EXP-U4-01 (libxl failed-detach UAF): confirmed live, but NOT reachable through Qubes tools
| | stock (shipped RPM, .so fc559d92) | patched (.so 02a8c928) |
|---|---|---|
| `virsh detach-device --live` NIC | `libxenlight failed to detach pci device 0000:00:05.0` | same |
| hostdevs in live XML afterwards | 0 (NIC still in qube) | 1 |
| restart qube, 5 cycles | cycles 2-5: `PCI device 0000:00:05.0 is in use by driver xenlight` | 5/5 ok |
| sys-net 3 NICs, failed detach 00:04.0, restart | 3->2 hostdevs, restart fails "in use" | 3->3, restart ok |
| virtxend crash | 2x SIGSEGV earlier same boot (EXP-U4-ver session) in virDomainHostdevDefFree <- virDomainObjRemoveTransientDef <- libxlDomainCleanup; 0 in my 5 scripted stock runs | none |

Correction to EXP-U4-ver: `qvm-pci detach` does NOT reach `libxlDomainDetachHostPCIDevice` on R4.3.2.
`qubes/ext/pci.py` looks up the device with `xl pci-list <vm.xid>`, which is empty for HVM qubes with a
stubdomain (device is listed under `<vm>-dm`), so qubesd logs `Device 00_05.0 already detached`, returns
rc 0 and never calls libvirt (proof `live/12`). Same code on qubes-core-admin `main`. So: no Qubes
security issue, no qubes-issues ticket, no qubes-core-libvirt PR. `[sec:mid]` is not justified for Qubes;
upstream libvirt bug only.

Unconfirmed LEAD for the orchestrator (separate from this lane): on R4.3.2, live `qvm-pci detach` of a
running HVM qube is a silent no-op (rc 0, device stays, qubesd logs "already detached"), because of the
`xl pci-list <vm.xid>` lookup above; and `libxl_device_pci_remove()` also failed for every stubdom HVM in
this nested lab. Needs a bare-metal check before any qubes-issues report.

## EXP-U4-05b (libxlDiskSectorSize): confirmed live
Guest writes its frontend `backend` key -> `virsh domblkstat` rd_bytes 90910208 -> 211735805952 (stock);
patched stays at 512-byte sectors. Stats only; no Qubes caller.

## EXP-U4-05a (virpcivpd): unit ASan/LSan only (EXP-U4-ver logs); no live device with VPD.

## Upstream status
libvirt master `1ee0aa4abda9` (2026-12-12): all three patches (01, 05a, 05b) `git apply --check` clean,
bug code still present.

## Mailing-list rules (changes the plan)
libvirt `docs/hacking.rst`: "Current libvirt project policy is to DECLINE any contributions which are
believed to include or derive from AI generated content", and Signed-off-by "should not be anonymous".
So the queued items are plain `[BUG]` reports without patches and without Signed-off-by, not
`[RFC PATCH]`es.

## Proofs
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ef63175b1de36397bfb4a1e9bef83fb54c72e523/proofs/libvirt__libxl-detach-uaf/README.md
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/45ad383cf34880daddea15a880bfb6c4732fb490/proofs/libvirt__virpcivpd-and-libxl-vbd/README.md

## Queue
- `JUDGE-QUEUE/items/EXP-U4-01-libvirt-rfc.json` -> `planned/mail-01-libxl-detach.txt`
- `JUDGE-QUEUE/items/EXP-U4-05-libvirt-rfcs.json` -> `planned/mail-05b-libxl-sector-size.txt`, `planned/mail-05a-virpcivpd.txt`

## Cleanup
dom0: shipped RPM reinstalled, `rpm -V libvirt-daemon-driver-libxl` clean, no virtxend drop-ins, qubes
`e2e-u4lv-*` removed, sys-net 00:05.0 assignment restored, sys-net running; SWAP.log has SWAP/REVERT lines.
aws2 build tree removed after publishing (see final message). The private lab VM was left as found
(running) for the EXP-U4-ver owner.
