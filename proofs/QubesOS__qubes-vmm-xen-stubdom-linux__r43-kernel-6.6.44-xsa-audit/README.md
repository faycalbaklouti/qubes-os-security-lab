# Qubes OS 4.3.2 XSA audit of 13 December 2026: every affecting XSA fixed in security-testing, and the stubdomain kernel 6.6.44 behind

Every published Xen Security Advisory (XSA) that Qubes OS rates as affecting R4.3 was fixed on 13 December 2026. The security-testing packages `xen-4.19.6-7.fc41` and `kernel-6.18.66-2.qubes.fc41` had all the fixes, and four were missing from the stable repository. The audit checked all 549 entries of the XSA index, `XSA-1` to `XSA-551`, against the shipped `xen`, `kernel`, `kernel-qubes-vm` and `xen-hvm-stubdom-linux` packages. An independent check compared 148 entries with the patches and commits. The live checks ran on a bare-metal Qubes OS 4.3.2 system, and their logs are in [logs/](logs/).

The audit found two maintenance and hardening gaps in the R4.3 Linux stubdomain package, `xen-hvm-stubdom-linux-4.3.4-1.fc41`, built on 24 March 2025 and still running Linux `6.6.44`. Its kernel misses later stable fixes, among them denial-of-service fixes in its network frontend. The build drops hardening options, leaving the shipped kernel without `CONFIG_STACKPROTECTOR` or `CONFIG_CPU_MITIGATIONS`. No cross-boundary confidentiality or integrity break was demonstrated: no security impact was demonstrated under the Qubes OS threat model.

The eight advisories under embargo on 13 December were published on 15 December. Qubes OS lists two of them, XSA-537 and XSA-538, as affecting default systems, and Xen 4.19.6-8 for R4.3 fixes both ([record of those advisories](../QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/README.md)). The same day Qubes OS replaced its own XSA-544 and XSA-546 kernel patches with upstream kernels that contain the fixes ([record](../QubesOS__qubes-linux-kernel__2026-12-15-xsa-544-547-reverts/README.md)). A later record tested a Linux 6.6.164 build of the stubdomain package ([network and USB path checks](../QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-net-path-audit/README.md)).

## The advisories on R4.3

The table covers all 549 index entries checked on 13 December 2026 UTC ([xsa-table-549.md](xsa-table-549.md), [logs/xsa-spotcheck-148.txt](logs/xsa-spotcheck-148.txt)).

| State on R4.3.2 | Entries |
|---|---|
| fixed in `current` | 480 |
| fixed in `security-testing` (`535, 543, 544, 546`) | 4 |
| in no R4.3 build | 16 |
| not applicable | 29 |
| embargoed until `2026-12-15 12:00 UTC` (placeholders only) | 8 |
| unused or withdrawn | 12 |

The stable repository, `current`, carries `xen-4.19.6-5` and `kernel-6.18.64-1`. `security-testing` carries `xen-4.19.6-7`, for QSB-125/XSA-535 and QSB-126/XSA-543. It also carries the kernels `6.18.66-2`, `6.12.120-2` and `7.3.7-2`, for QSB-129/XSA-544 and XSA-546. `updates-status#7076` and `#7099` track them ([logs/live-yum-and-sec-xsa.txt](logs/live-yum-and-sec-xsa.txt), [logs/xsa-spotcheck-148.txt](logs/xsa-spotcheck-148.txt)).

`sec-xsa.yml` marks all 16 published XSAs that are in no R4.3 build `affected: false` ([logs/xsa-spotcheck-148.txt](logs/xsa-spotcheck-148.txt), [logs/live-baremetal-r43.txt](logs/live-baremetal-r43.txt)):

- 10 are denial of service only: Xen `509, 510, 518, 520, 542, 548, 549, 550, 551` and Linux `547`.
- 5 are excluded by the build of Qubes OS: `511` (no XSM), `512` (C `xenstored`), `516` (`CONFIG_BIGMEM=n`), `517` (patch `1015`, `gnttab-v1` only) and `519` (Arm).
- `545` needs passthrough of a PCI device outside segment 0 to a PV guest.

## Defaults that Qubes OS chose

These settings were confirmed live ([logs/live-baremetal-r43.txt](logs/live-baremetal-r43.txt)):

- `ept=exec-sp` is on the built-in Xen command line. It disables the XSA-304 denial-of-service workaround for performance (commit `81eb611`).
- `xen_privcmd.unrestricted` is on the VM kernel command line, for vchan (commit `97e801b`).
- VM kernels enable `CONFIG_INIT_ON_ALLOC_DEFAULT_ON=y` and `CONFIG_INIT_ON_FREE_DEFAULT_ON=y`, alongside `xen_scrub_pages=0`.

## The stubdomain kernel, Linux 6.6.44

### It misses later stable fixes

The `release4.3` branch of the stubdomain is 28,415 commits behind `Linux 6.6.164`. On `2026-11-19`, `main` moved R4.4 to `6.18.62`. The stubdomain's `xen-netfront` connects to the net qube of the HVM qube. It does so during boot for a Linux HVM with PV drivers, and permanently for an HVM that keeps its emulated network card. It misses the denial-of-service fixes `XSA-522` (`CVE-2026-98375`), `XSA-465` (`CVE-2024-53240`) and `CVE-2026-99057`. `XSA-544` doesn't apply: the kernel has `CONFIG_XEN_BACKEND=n`, and its frontends pass `dev=NULL` ([logs/xsa544-frontend-check.txt](logs/xsa544-frontend-check.txt), [logs/stubdom-6.6.44-build-and-cve-triage.txt](logs/stubdom-6.6.44-build-and-cve-triage.txt)).

The live check of the stubdomain's `vif-0` on bare-metal R4.3.2 ([logs/live-baremetal-r43.txt](logs/live-baremetal-r43.txt)):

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

Building `v6.6.44` with the `v4.3.4` patches and fragments gives 1,040 `.o` files. Of the CVEs fixed in `v6.6.44..v6.6.164`, 19 of 48 Xen-path CVEs and 94 of 138 network-path CVEs touch files that this build compiles ([logs/stubdom-6.6.44-build-and-cve-triage.txt](logs/stubdom-6.6.44-build-and-cve-triage.txt)).

### Its build drops hardening options

`merge_config.sh -n` silently drops Kconfig hardening options that were renamed, among them `CONFIG_CC_STACKPROTECTOR_STRONG`, `CONFIG_RETPOLINE` and `CONFIG_GCC_PLUGIN_*`. That leaves `# CONFIG_STACKPROTECTOR is not set` and `# CONFIG_CPU_MITIGATIONS is not set` in the shipped binaries ([logs/stubdom-6.6.44-build-and-cve-triage.txt](logs/stubdom-6.6.44-build-and-cve-triage.txt), [logs/stubdom-binary-mitigations.txt](logs/stubdom-binary-mitigations.txt)).

The check of the shipped stubdomain binary and its boot mitigations ([logs/stubdom-binary-mitigations.txt](logs/stubdom-binary-mitigations.txt)):

```text
/usr/libexec/xen/boot/qemu-stubdom-linux-kernel: unpacked=13546180 version=Linux version 6.6.44-xen-stubdom | 'Kernel stack is corrupted in' present=False | 'stack-protector' strings=0
/boot/vmlinuz-6.18.66-2.qubes.fc41.x86_64: unpacked=68989548 version=Linux version 6.18.66-2.qubes.fc41.x86_64 | 'Kernel stack is corrupted in' present=True | 'stack-protector' strings=1
-- stubdomain (6.6.44-xen-stubdom, PV):
Spectre V2 : User space: Vulnerable
Speculative Store Bypass: Vulnerable
```

## Environment

- Bare-metal Qubes OS release 4.3.2 (`R4.3`), boot ID `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`. KSM was off (`/sys/kernel/mm/ksm/run = 0`), and none of these checks depends on timing or memory.
- Installed hypervisor: `xen-hypervisor-4.19.6-7.fc41.x86_64` and `xen-runtime-4.19.6-7.fc41.x86_64`, with `virt_caps: pv hvm hvm_directio pv_directio hap iommu_hap_pt_share vmtrace gnttab-v1`.
- Installed dom0 and VM kernels: `kernel-6.18.66-2.qubes.fc41.x86_64` and `kernel-qubes-vm-6.18.66-2.qubes.fc41.x86_64`.
- Installed stubdomain packages: `xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64` and `xen-hvm-stubdom-linux-full-4.3.4-1.fc41.x86_64`, with `Linux version 6.6.44-xen-stubdom`, built `Mon Mar 24 14:22:43 UTC 2025`, and `QEMU 9.0.2`.
- Toolstack packages: `qubes-core-dom0-4.3.53-1.fc41.noarch` and `libvirt-daemon-xen-10.5.0-3.fc41.x86_64`.
- The dom0 repositories of R4.3 were queried live on `2026-12-13T01:42:32Z`: `current` (`rev=1796050105`), `security-testing` (`rev=1796940090`) and `current-testing` (`rev=1797103367`).

## Not covered

- No crash or denial-of-service payload (`XSA-522`, `XSA-465` or a network CVE after `6.6.44`) was sent to a live stubdomain.
- Both `v4.3.4` kernel patches and the config fragments apply and merge cleanly onto `Linux 6.6.164` ([logs/stubdom-6.6.44-build-and-cve-triage.txt](logs/stubdom-6.6.44-build-and-cve-triage.txt)), but this audit built and booted no replacement `xen-hvm-stubdom-linux` RPM in dom0. The later record linked above did.
- The 8 advisories under embargo on 13 December (`XSA-533, 534, 536..541`) were not inspected. They were published on `2026-12-15 12:00 UTC`, and the record of that day covers them.

## Files

| File | What it holds |
|---|---|
| [xsa-table-549.md](xsa-table-549.md) | the class of each of the 549 index entries (`XSA-1`..`XSA-551`) |
| [logs/xsa-spotcheck-148.txt](logs/xsa-spotcheck-148.txt) | the independent check of 148 rows: all 4 pending, all 16 not included, all 13 queue or post-6.18 stable rows, all 15 date-based (T4) rows, all 49 not applicable, unused and embargoed rows, and 51 stratified `INCLUDED-BASE` rows |
| [logs/live-yum-and-sec-xsa.txt](logs/live-yum-and-sec-xsa.txt) | the live repository metadata of `current`, `security-testing` and `current-testing` for R4.3 dom0, compared with `sec-xsa.yml` |
| [logs/live-baremetal-r43.txt](logs/live-baremetal-r43.txt) | package versions, Xen boot settings and the live `vif-0` traces of the HVM stubdomains, on bare-metal R4.3.2 (`KSM=0`) |
| [logs/xsa544-frontend-check.txt](logs/xsa544-frontend-check.txt) | the call-graph check that `XSA-544` affects only interdomain backends and doesn't reach the frontend-only stubdomain kernel |
| [logs/stubdom-6.6.44-build-and-cve-triage.txt](logs/stubdom-6.6.44-build-and-cve-triage.txt) | the 1,040-object `v6.6.44` stubdomain kernel build, the dropped Kconfig symbols, the `6.6.164` check, and the object-level triage of the 48 Xen-path and 138 network-path `6.6.y` CVEs |
| [logs/stubdom-binary-mitigations.txt](logs/stubdom-binary-mitigations.txt) | the string check of the decompressed binaries and the boot-console mitigation lines, shipped stubdomain kernels against Qubes `6.18.66-2` |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
