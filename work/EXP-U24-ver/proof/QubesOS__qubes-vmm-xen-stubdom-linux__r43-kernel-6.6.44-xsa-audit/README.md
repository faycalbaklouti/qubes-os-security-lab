# Qubes OS 4.3.2 XSA Backport Completeness and Stubdomain Kernel 6.6.44 Audit

All 549 entries in the Xen Security Advisory index (`XSA-1` through `XSA-551`, checked on 13 December 2026 UTC) were audited against the shipped Qubes OS 4.3.2 `xen`, `kernel`, `kernel-qubes-vm`, and `xen-hvm-stubdom-linux` packages, with an independent 148-row patch and commit verification pass plus live checks on a bare-metal Qubes OS 4.3.2 system (`KSM=0`).

Every published XSA that Qubes rates `affected` is patched in the current `security-testing` packages (`xen-4.19.6-7.fc41` and `kernel-6.18.66-2.qubes.fc41`), while two maintenance and hardening gaps exist in the R4.3 Linux stubdomain package (`xen-hvm-stubdom-linux-4.3.4-1.fc41`, built 24 March 2025, still running Linux `6.6.44`). No cross-boundary confidentiality or integrity break was demonstrated (no security impact demonstrated under the Qubes OS threat model).

## Environment Verified

- Bare-metal Qubes OS release 4.3.2 (`R4.3`), KSM disabled (`/sys/kernel/mm/ksm/run = 0`), boot ID `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`
- Installed hypervisor: `xen-hypervisor-4.19.6-7.fc41.x86_64`, `xen-runtime-4.19.6-7.fc41.x86_64` (`virt_caps: pv hvm hvm_directio pv_directio hap iommu_hap_pt_share vmtrace gnttab-v1`)
- Installed dom0 and VM kernels: `kernel-6.18.66-2.qubes.fc41.x86_64`, `kernel-qubes-vm-6.18.66-2.qubes.fc41.x86_64`
- Installed stubdomain packages: `xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64`, `xen-hvm-stubdom-linux-full-4.3.4-1.fc41.x86_64` (`Linux version 6.6.44-xen-stubdom`, built `Mon Mar 24 14:22:43 UTC 2025`, `QEMU 9.0.2`)
- Toolstack packages: `qubes-core-dom0-4.3.53-1.fc41.noarch`, `libvirt-daemon-xen-10.5.0-3.fc41.x86_64`
- Live Qubes R4.3 dom0 repositories queried on `2026-12-13T01:42:32Z`: `current` (`rev=1796050105`), `security-testing` (`rev=1796940090`), `current-testing` (`rev=1797103367`)

## Summary of Results

| Area Checked | Observed State on R4.3.2 | Verification Evidence |
|---|---|---|
| 549-entry XSA index (`XSA-1`..`XSA-551`) | 480 fixed in `current`, 4 fixed in `security-testing` (`535, 543, 544, 546`), 16 in no R4.3 build, 29 not applicable, 8 embargoed until `2026-12-15 12:00 UTC` (placeholders only), 12 unused/withdrawn | `xsa-table-549.md`, `logs/xsa-spotcheck-148.txt` |
| Stable (`current`) vs `security-testing` | `current` carries `xen-4.19.6-5` and `kernel-6.18.64-1`; `security-testing` carries `xen-4.19.6-7` (QSB-125/XSA-535, QSB-126/XSA-543) and `kernel-6.18.66-2` / `6.12.120-2` / `7.3.7-2` (QSB-129/XSA-544, XSA-546), tracked in `updates-status#7076` and `#7099` | `logs/live-yum-and-sec-xsa.txt`, `logs/xsa-spotcheck-148.txt` |
| 16 published XSAs in no R4.3 build | 10 are DoS-only (`Xen 509, 510, 518, 520, 542, 548, 549, 550, 551`; `Linux 547`), 5 are excluded by Qubes' build (`511` no XSM, `512` C `xenstored`, `516` `CONFIG_BIGMEM=n`, `517` patch `1015` `gnttab-v1` only, `519` Arm), and `545` needs non-segment-0 PCI passthrough to a PV guest (`sec-xsa.yml` marks all 16 `affected: false`) | `logs/xsa-spotcheck-148.txt`, `logs/live-baremetal-r43.txt` |
| Deliberate default settings | `ept=exec-sp` (built-in Xen cmdline, disables XSA-304 DoS workaround for performance, commit `81eb611`) and `xen_privcmd.unrestricted` (VM kernel cmdline for vchan, commit `97e801b`) confirmed live; VM kernels enable `CONFIG_INIT_ON_ALLOC_DEFAULT_ON=y` and `CONFIG_INIT_ON_FREE_DEFAULT_ON=y` alongside `xen_scrub_pages=0` | `logs/live-baremetal-r43.txt` |
| R4.3 stubdomain kernel (`Linux 6.6.44`) | `release4.3` is 28,415 commits behind `Linux 6.6.164` (`main` moved R4.4 to `6.18.62` on `2026-11-19`); `xen-netfront` connects to the HVM qube's net qube during boot for PV-driver Linux HVMs and permanently for emulated-NIC HVMs, missing DoS fixes `XSA-522` (`CVE-2026-98375`), `XSA-465` (`CVE-2024-53240`), and `CVE-2026-99057`; `XSA-544` does not apply (`CONFIG_XEN_BACKEND=n`, frontends pass `dev=NULL`) | `logs/live-baremetal-r43.txt`, `logs/xsa544-frontend-check.txt`, `logs/stubdom-6.6.44-build-and-cve-triage.txt` |
| Stubdomain 1,040-object build triage and Kconfig hardening | Building `v6.6.44` with the `v4.3.4` patches and fragments produces 1,040 `.o` files: 19 of 48 Xen-path CVEs and 94 of 138 network-path CVEs in `v6.6.44..v6.6.164` touch compiled files; `merge_config.sh -n` also silently drops renamed Kconfig hardening options (`CONFIG_CC_STACKPROTECTOR_STRONG`, `CONFIG_RETPOLINE`, `CONFIG_GCC_PLUGIN_*`), leaving `# CONFIG_STACKPROTECTOR is not set` and `# CONFIG_CPU_MITIGATIONS is not set` in the shipped binaries | `logs/stubdom-6.6.44-build-and-cve-triage.txt`, `logs/stubdom-binary-mitigations.txt` |

## Key Live Verification Commands and Output

Live HVM stubdomain `vif-0` check on bare-metal R4.3.2 (`logs/live-baremetal-r43.txt`):

```text
== Case A: Linux HVM with PV drivers (e2e-u24ver-hvm-lin) ==
Detected stubdom vif-0 state=4 at poll 3 (stubdom domid=403)
0   401 00:16:3e:5e:6c:00     0     4     -1   524/525         /local/domain/401/backend/vif/403/0
-- Post-boot xl network-list e2e-u24ver-hvm-lin-dm (after Linux guest PV NIC unplug) --
0   401 00:16:3e:5e:6c:00     0    -1     -1    -1/-1          /local/domain/401/backend/vif/403/0

== Case B: HVM keeping emulated NIC (kernel='', e2e-u24ver-hvm-emu) ==
stubdom domid=405 (after 10s steady state without PV unplug)
0   401 00:16:3e:5e:6c:00     0     4     -1   523/524         /local/domain/401/backend/vif/405/0
```

Shipped stubdomain binary and boot-mitigation check (`logs/stubdom-binary-mitigations.txt`):

```text
/usr/libexec/xen/boot/qemu-stubdom-linux-kernel: unpacked=13546180 version=Linux version 6.6.44-xen-stubdom | 'Kernel stack is corrupted in' present=False | 'stack-protector' strings=0
/boot/vmlinuz-6.18.66-2.qubes.fc41.x86_64: unpacked=68989548 version=Linux version 6.18.66-2.qubes.fc41.x86_64 | 'Kernel stack is corrupted in' present=True | 'stack-protector' strings=1
-- stubdomain (6.6.44-xen-stubdom, PV):
Spectre V2 : User space: Vulnerable
Speculative Store Bypass: Vulnerable
```

## Untested Scope

- No crash or denial-of-service payload (`XSA-522`, `XSA-465`, or post-`6.6.44` network CVEs) was injected against a live stubdomain.
- Both `v4.3.4` kernel patches and the config fragments apply and merge cleanly onto `Linux 6.6.164` (`logs/stubdom-6.6.44-build-and-cve-triage.txt`), but no replacement `xen-hvm-stubdom-linux` RPM was built or booted in dom0.
- The 8 embargoed advisories (`XSA-533, 534, 536..541`) were not inspected and carry public placeholders until `2026-12-15 12:00 UTC`.

## Files in This Folder

- `xsa-table-549.md`: per-XSA classification across all 549 index entries (`XSA-1`..`XSA-551`).
- `logs/xsa-spotcheck-148.txt`: independent verification of 148 rows (all 4 pending, all 16 not-included, all 13 queue/post-6.18 stable, all 15 T4 date-based, all 49 N/A+unused+embargoed, and 51 stratified `INCLUDED-BASE` rows).
- `logs/live-yum-and-sec-xsa.txt`: live R4.3 `current`, `security-testing`, and `current-testing` dom0 repo metadata plus `sec-xsa.yml` comparison.
- `logs/live-baremetal-r43.txt`: bare-metal R4.3.2 (`KSM=0`) package versions, Xen boot settings, and live HVM stubdomain `vif-0` lifecycle traces.
- `logs/xsa544-frontend-check.txt`: call-graph verification that `XSA-544` affects interdomain backends only and does not reach the frontend-only stubdomain kernel.
- `logs/stubdom-6.6.44-build-and-cve-triage.txt`: exact 1,040-object `v6.6.44` stubdomain kernel build, dropped Kconfig symbols, `6.6.164` compatibility check, and object-level triage of the 48 Xen-path and 138 network-path `6.6.y` CVEs.
- `logs/stubdom-binary-mitigations.txt`: decompressed binary string check and boot console mitigation lines for the shipped stubdomain kernels vs Qubes `6.18.66-2`.
