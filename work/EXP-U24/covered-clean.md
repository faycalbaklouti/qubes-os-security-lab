# EXP-U24: what was checked and held up

Paths are relative to this lane directory. "Tree" means the exact source Qubes builds: the upstream tag plus the Qubes patch queue, applied in spec order with `patch -p1 --fuzz=0`.

## Xen 4.19.6 (package `xen` 4.19.6-5 in the stable repo, 4.19.6-7 in `security-testing`)

| Surface | Result | Check |
|---|---|---|
| Source identity | `.qubesbuilder` takes the source from xenbits tag `RELEASE-4.19.6` (commit `54ee7c511a`, 29 July 2026). All 76 patches of `v4.19.6-5` and all 80 of `v4.19.6-7` apply with no fuzz. | `evidence/aws2/logs/trees.log`, `repo-facts.log` |
| Binary identity | The RPM changelog of the installed `xen-hypervisor-4.19.6-7` names the same commits as tag `v4.19.6-7` (`9a0e6ec`, `99881cb`, `e6c3642`). Signed by key `1c3d9b627f3fada4`. | `evidence/perf3bm/dom0-facts.log` |
| XSA-455 to XSA-508 | Every one with a patch for 4.19 is in the 4.19.6 base. 34 patch sets reverse-apply on the tree. For 455, 462, 467, 469, 471 and 492 the patch subjects are commits in the 4.19.6 history (1, 1, 1, 7, 16 and 19 subjects, all found). | `evidence/aws2/logs/x3.log`, `x5.log` |
| All other Xen XSAs up to XSA-508 | 351 have a commit tagged with the XSA number in the 4.19.6 history or an identical patch-id; 13 match by subject; 9 from 2011 to 2015 rest on their date. 16 are not applicable to 4.19 by the advisory's own version range or have no patch. | `xsa-table.md`, `evidence/aws2/logs/x1.log`, `x4.log`, `x6.log` |
| Qubes XSA patches 0500 to 0510 | Each has the same patch-id as the upstream `stable-4.19` commit and the xenbits patch file. 0503 (XSA-524) differs in form, but base plus upstream commits `db213afe22` and `392c0df218` gives byte-identical files. | `evidence/aws2/logs/x4.log`, `x5.log` |
| XSA-515, 523, 524, 525 | Present in the 4.19.6-5 tree, so in the stable repo. | `evidence/aws2/logs/x3.log` |
| XSA-535, 543 | Present in the 4.19.6-7 tree. Absent in 4.19.6-5. | `evidence/aws2/logs/x3.log` |
| XSA-517, 501, 486 (grant table v2) | Not reachable: Qubes patch 1015 sets the maximum grant table version to 1, libxl then picks 1 for every domain, and the live hypervisor reports `gnttab-v1` only. | `repo-facts.log` ("patch 1015", "libxl: default max grant version"), `evidence/perf3bm/dom0-facts.log` (`virt_caps`) |
| XSA-512, 483 (oxenstored) | Not built: the spec sets `build_ocaml 0`. The live host runs `/usr/sbin/xenstored` and has no `oxenstored`. | `repo-facts.log`, `evidence/perf3bm/dom0-facts.log` |
| XSA-497, 508 (pygrub, libfsimage) | Fix is in the base. pygrub is also not built (`--disable-pygrub`). | `repo-facts.log`, `x3.log` |
| XSA-511 | Only matters for `xsm=silo scrub-domheap` with PV guests. Qubes builds without XSM. | `evidence/aws2/xsa/adv/advisory-511.txt`, `evidence/perf3bm/dom0-facts.log` (config) |
| XSA-516 | Needs RAM above 5 TiB and a 64-bit PV guest. | `evidence/aws2/xsa/adv/advisory-516.txt` |
| XSA-519, 493, 473 | Arm only. | advisories |
| Build switches | Off in the shipped hypervisor: `PV32`, `PV_LINEAR_PT`, `SHADOW_PAGING`, `HVM_FEP`, `MEM_PAGING`, `MEM_SHARING`, `XSM`, `ARGO`, `KEXEC`, `LIVEPATCH`, `TRACEBUFFER`. On: all four `SPECULATIVE_HARDEN_*`, `INDIRECT_THUNK`, `RETURN_THUNK`, `XEN_SHSTK`, `XEN_IBT`. | `evidence/perf3bm/dom0-facts.log` (`/boot/xen-4.19.6.config`) |

## Linux 6.18 (package `kernel` 6.18.64-1 in the stable repo, 6.18.66-2 in `security-testing`)

| Surface | Result | Check |
|---|---|---|
| Source identity | Upstream 6.18.64 plus 18 patches and 6.18.66 plus 21 patches, all applying with no fuzz. | `evidence/aws2/logs/lx1.log` |
| Linux XSAs up to XSA-466 | In the 6.18 base. 35 by mainline commit ancestry, 1 by patch content, 6 by date. | `evidence/aws2/logs/lx4.log`, `lx2.log` |
| XSA-482, 485, 487, 522, 526, 527, 528, 531, 532 | Fixed in 6.18.20 to 6.18.63, so in the stable kernel. Confirmed by patch content on the 6.18.64-1 tree for 485, 487, 522, 527, 531, 532 and by stable commit subject for 482, 526, 528. | `evidence/aws2/logs/lx2.log` |
| XSA-544, 546 | Qubes patches in 6.18.66-2, 6.12.120-2 and 7.3.7-2, with the same patch-id as the xenbits files in all three. | `repo-facts.log` ("kernel XSA patches vs xenbits"), `lx2.log` |
| Kernel CVE database, Xen paths | 71 CVEs. 60 are fixed in the stable kernel (29 before the 6.18 base, 31 in 6.18.1 to 6.18.64). 6 more are fixed in the testing kernel. The other 5 belong to XSA-544 to 547. | `evidence/aws2/logs/lx3.log`, `cve-old-three-and-tag-dates.log` |
| Upstream 6.18.y after the shipped version | 6.18.67 has no Xen-path commit. | `evidence/aws2/logs/lx4.log` |
| Mainline fixes missing from 6.18.y | Besides XSA-544 to 547, three non-XSA fixes in frontend or boot code. One apparent miss (scsifront) is backported under a different subject. | `evidence/aws2/logs/lx4.log` |
| CPU mitigation config | `CONFIG_CPU_MITIGATIONS=y` and all 24 `CONFIG_MITIGATION_*` options in `config-base` are on. | `repo-facts.log` ("kernel mitigation config") |
| Backends built | `XEN_BLKDEV_BACKEND`, `XEN_NETDEV_BACKEND`, `XEN_PCIDEV_BACKEND`, `XEN_SCSI_BACKEND` as modules. `XEN_PVCALLS_BACKEND` and `XEN_PVCALLS_FRONTEND` are off. | `evidence/perf3bm/dom0-facts.log` |

## Stubdomain (package `xen-hvm-stubdom-linux` 4.3.4-1)

| Surface | Result | Check |
|---|---|---|
| XSA-544 | Does not apply. Frontends bind event channels with `dev = NULL`; only backends store a xenbus device, and the stubdomain kernel builds no backend. | `finding-01/poc/xsa544-frontend-check.out` |
| XSA-526, 527, 528, 531, 532, 545, 546, 547 | Backend bugs. No backend in the stubdomain kernel config. | `repo-facts.log` ("stubdom kernel config fragments") |
| QEMU XSAs | The newest QEMU advisory is XSA-335 (August 2020). The stubdomain has QEMU 9.0.2. Date only, not matched by content. | `xsa-table.md` |

The stubdomain kernel version itself did not hold up. See `finding-01/report.md`.

## Default configuration

| Surface | Result | Check |
|---|---|---|
| Installer default Xen command line | `console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`. Nothing that turns a mitigation off. | `evidence/aws/installer-default-and-dup-check.log` |
| Package scriptlet | `xen-hypervisor` `%post` only adds `smt=off` and the grant table limits. | `repo-facts.log` ("spec: %post cmdline handling") |
| Built-in command line | `ept=exec-sp spec-ctrl=unpriv-mmio`. The second adds a mitigation (XSA-404). The first removes one on purpose (XSA-304, DoS only); see `findings.json` EXP-U24-04. | `evidence/perf3bm/dom0-facts.log` (`xl dmesg`), `repo-facts.log` |
| Live boot settings | `smt=off` on the command line. Xen reports `SPEC_CTRL: IBRS+ STIBP+`, `IBPB-ctxt VERW BRANCH_HARDEN` and `BHB-Seq: SHORT`. XPTI is off on this host, whose CPU reports `RDCL_NO`. | `evidence/perf3bm/dom0-facts.log` |
| `xen.cfg` | Not present on the reference host. The scriptlet would add `smt=off` to it if it existed. | `evidence/perf3bm/dom0-facts.log`, `repo-facts.log` |
| Qube kernel command line | `xen_scrub_pages=0` is compensated by `CONFIG_INIT_ON_FREE_DEFAULT_ON=y` and `CONFIG_INIT_ON_ALLOC_DEFAULT_ON=y` in the Qubes kernel (read from config, not tested). `xen_privcmd.unrestricted` is deliberate; see EXP-U24-04. No `mitigations=off` or similar. | `evidence/perf3bm/dom0-facts.log`, `repo-facts.log` |
| libvirt template | No nested HVM element. `<viridian/>` is set for non-PV qubes. `e820_host` only with PCI devices. | `evidence/perf3bm/dom0-facts.log` |

## Not checked

- Embargoed XSA-533, 534, 536 to 541.
- Binaries were not disassembled.
- QEMU CVEs, and kernel CVEs outside Xen paths, for any of the three kernels.
- The 6.12 and 7.3 kernel packages beyond the presence of the XSA-544 and XSA-546 patches.
- Qubes OS 4.2 and the unreleased 4.4 branch.
