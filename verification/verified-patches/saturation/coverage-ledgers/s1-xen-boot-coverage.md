# Lane S1 coverage ledger

Date: 4 December 2026. Everything ran on the lab host as user `ubuntu`, under `/srv/qubes-lab/runs/saturation-20261204/lane-s1/`. Nothing was written to `/srv/qubes-lab/tracker/`, `/srv/qubes-lab/repos/`, dom0 or `/srv/qubes-lab/runs/virtgpu.9xi0drYu`. Repositories were read in place, and fresh clones for patching were made under `src/`.

Status key: **defect** = new finding (see `findings.md`); **clean** = read, nothing new found; **known** = already patched or reported by this project, or a public XSA; **n/a** = not reachable as a security boundary in Qubes 4.3 (reason given). "Read" means the code was read line by line at the decisive places, not just grepped.

## Environment and freshness

| Item | Value |
|---|---|
| Lab host actually used | `ssh aws` → instance `<aws-ec2-id>`, `m8i.4xlarge` (16 vCPU, 61 GiB), `<aws-lab-ip>`. **This differs from AGENTS.md** (`<aws-ec2-id>`, `m8i.8xlarge`, `<aws-prev-lab-ip>`). It is not the forbidden `<aws-ec2-id>`. Used because the parent session named `ssh aws`. |
| Upstream freshness of the 10 assigned repos | All 10 local `main`/default branches equal upstream `HEAD` (`git ls-remote`, 4 Dec 2026). |
| `qubes-vmm-xen` `release4.3` | Local tree was at `9d377656` (4.19.6-6). Upstream had moved to **`9a0e6ec` (4.19.6-7, adds XSA-543 as `0510`)**, so a fresh clone (`src/qubes-vmm-xen-fresh`) was used. XSA-543 is the same change as our verified `11327-01`. |
| Patched Xen baseline | `/srv/qubes-lab/tcb/xen-4.19` HEAD `354efbc9` (base `1e04cd7c` + 15 verified patches). The base tree (`01c93d35`) was **independently regenerated** from `xen-4.19.6.tar.gz` (sha512 `2d59bc0f…`) plus all 79 R4.3 patches with `--fuzz=0`, and the trees are identical. 4.19.6-7 differs only by `0510` (= our `11327-01`) and renamed XSA-535 files. |
| Qubes R4.3 hypervisor Kconfig | `qubes-vmm-xen` `config`: `PV`, `HVM`, `COMPAT`, `GRANT_TABLE`, `MEM_ACCESS`, `IOREQ_SERVER`, `XENOPROF`, `HYPFS`, `HAS_PASSTHROUGH`, `HAS_VPCI`, `TBOOT` on; `PV32`, `SHADOW_PAGING`, `MEM_PAGING`, `MEM_SHARING`, `XSM`, `ARGO`, `KEXEC`, `HVM_FEP`, `LIVEPATCH`, `DEBUG` off. |
| Stub domain type | PV (`tools/libs/light/libxl_dm.c:2314`), so the PV64 hypercall surface is reachable from a compromised stub domain. |
| Live Qubes lab dom0 | **Not touched** (lane rule). The inventory shows `xen-4.19.6-6` installed. Package freshness against 4.19.6-7 was **not re-verified live**. No result here is presented as a live Qubes reproduction; the live test for S1-01 used a separate throwaway nested Xen. |
| Upstream Xen used for delta checks | `stable-4.19` `e1ceabe19e` (3 Dec 2026), `staging` `fce6e50027` (3 Dec 2026). |
| Hostile review | **Not run** by `claude-fable-5-2` or `gemini-4-carbon` (no reviewer tool in this subagent). Pending. |

## The 10 assigned repositories

| Repository | Commit(s) audited | Files / patches examined | Status |
|---|---|---|---|
| `qubes-vmm-xen` | `release4.3` `9a0e6ec` (4.19.6-7); `main` `e1daec47` (4.22.0-1) | All 80 R4.3 patches by content (table below). On `main`, 51 of 64 patches carry the same change as R4.3; 2 are `main`-only XSA-523 backports; 11 are rebases that differ by 1–11 changed lines, except `0625` mwait-idle (35 lines, dom0/ACPI input only, not separately line-reviewed). `main`'s `1011` was read (not affected). Spec, `config`, `.qubesbuilder`. | **defect S1-01** (R4.3 `1011`); rest clean/known |
| `qubes-vmm-xen-guest` | `6e817bba` (`main` = `release4.3`) | `Makefile`, `debian/*` (rules, control, transform, displace) | clean (one non-security nit: unquoted glob in `transform_xen-version`) |
| `qubes-vmm-xen-unified` | `72758f9a` | `generate-boot-img.sh`, `25_unified_xen_linux`, `vmm-xen-unified.spec.in`, `README.md` | clean (dev/UKI tooling; inputs are root-owned `/boot` files; not installed in R4.3 dom0) |
| `qubes-linux-pvgrub2` | `main` `b39598f`; `release4.3` `aef14ff` | Spec, `grub-xen.cfg`, `grub-bootstrap.cfg`, `extra_deps.lst`. Qubes-authored patches `0300` (read in full) and `0280`. The other 272 Fedora patches were identified by author; not line-reviewed (in-guest bootloader). | **defect S1-02** (`0300`); search-order lead rejected |
| `qubes-grub2` | `main` `a5cc7a29` (2.12); `release4.3` `00e34f1` (2.06-8, what R4.3 dom0 ships) | Spec (`%prep` uses `git am`), `20-grub.install`, `99-grub-mkconfig.install`, `sbat.csv.in`, `bootstrap*`. Qubes patches `1000`, `1001`. TrenchBoot `1100`–`1119`: `acmod.c` read in full, the rest of `1117` read for file-size handling. os-prober default (`GRUB_DISABLE_OS_PROBER="true"`, not installed in dom0). | **defect S1-03** (R4.3 TrenchBoot `acmod.c`); rest clean |
| `qubes-grub2-theme` | `7e892f89` | Spec, `Makefile` (sha256 check), patches `0001`–`0003` (theme colours/layout) | clean |
| `qubes-seabios` | `be587ae8` | Spec, `Makefile` (sha512 check), configs, patches `0001`, `0003` (RHEL compatibility) | clean (SeaBIOS runs inside the HVM qube) |
| `qubes-sbsigntools` | `44dcde72` | Spec, all 5 patch files (2 are stale, unused, and already upstream in 0.9.5), `sbsigntools-mktarball.sh`. The committed tarball was compared with upstream tag `9cfca9fe` (0.9.5) over HTTPS: identical sources. | clean (not installed in R4.3 dom0) |
| `qubes-intel-microcode` | `0968cfa9` | Spec (`%post` regenerates initramfs and adds `ucode=scan`), `Makefile` (sha512), `Makefile.ucode` | clean |
| `qubes-linux-firmware` | `a3fb4efe` (`main` = `release4.3`) | Spec (Qubes `%post`), `Makefile` (decompresses in a disposable, `gpgv` check), `.qubesbuilder` | clean |

## Qubes R4.3 Xen patches (`qubes-vmm-xen` `9a0e6ec`), by reachability

| Patches | What they touch | Status |
|---|---|---|
| `1011` sequential domid | `xen/common/domctl.c` | **defect S1-01** |
| `0507`–`0510`, `0500`–`0506` | XSA-535/543/515/523/524/525 backports | known (public XSAs; compared with upstream `stable-4.19`) |
| `0301`, `0302`, `0306`, `0307` | XHCI DbC sub-page R/O, LPSS IDs | known: `0301` missing `+offset` is C-01. The HVM hook only acts on registered sub-page ranges, so it is n/a unless `dbgp=xhci`. |
| `1200`–`1202` GVT-g | `mm.c` hypercall, hvmloader, libxl | known (C-02); unused in R4.3 |
| `1009` console escape | `xl`/`xenconsole` clients | known (C-04) |
| `0606` | libxl device remove | known (C-05, retracted as a crash) |
| `0609`, `0610` | `vchan-socket-proxy` reconnect marker | known (verified patch `m2-04`) |
| `0611`–`0614` | stub domain suspend/resume | clean. Upstream-style suspend event-channel leak noted, DoS-only (`findings.md`). |
| `0615`, `0616` | `control/shutdown` perms; `control/feature-*` | clean (a guest only affects itself) |
| `0619` | pciback `allow_interrupt_control` for stub domain | clean (design choice; the kernel side belongs to the kernel lane) |
| `1014` | insecure PV passthrough behind a dom0 kernel flag | clean (`strtok` is not thread-safe, but the result is cached; dom0-only) |
| `1017`, `0604`, `0630`, `0632` | IGD passthrough | known (item 6 of advisory 08); n/a by default |
| `1013` | libacpi SLIC/OEM IDs | clean (only dom0-supplied passthrough ACPI tables) |
| `1001`, `1005` | Xen `block` hotplug script | clean / n/a (R4.3 qube disks use `qubes-block`) |
| `0621`, `1018` | PAT build checks; Linux PAT layout | clean (all cache-attribute code uses the `_PAGE_*` macros; the assertions pass) |
| `1015`, `1016`, `0626` | gnttab v1 default; HWP default; package C-state MSRs for hwdom | clean |
| `0304`, `0305`, `0603`, `0620`, `0624`, `0625`, `0627` | time, EFI memory map, ACPI/idle | n/a as a guest boundary (firmware or dom0 input); skimmed |
| `0200`–`0203`, `0300`, `0605`, `0617`, `0622`, `0623`, `0629`, `1000`, `1004`, `1100`–`1103` | EFI boot options, build/doc/reproducibility | clean (build-time or dom0 config) |
| `0600`, `0601`, `0607`, `0618`, `0628`, `0631`, `1002`, `1003`, `1006`–`1008`, `1010`, `1012` | small libxl changes | clean (dom0-supplied configuration; `0600` consumer belongs to another lane) |

## Xen 4.19.6 subsystems in scope

| Area | Files examined | How | Status |
|---|---|---|---|
| Domain control / domid | `xen/common/domctl.c` | read (lock frame, lock-free pre-switch, createdomain) | **defect S1-01** |
| Grant tables | `xen/common/grant_table.c`, `xen/arch/x86/hvm/grant_table.c` | read: `get_paged_frame`, `_cache_flush`, `gnttab_acquire_resource`, `replace_grant_p2m_mapping`; compared with `stable-4.19`/`staging` | known (XSA-517/519/520/543, `11327-01`, `11327-09`, `h10-02`); no new |
| Memory ops | `xen/common/memory.c`, `compat/memory.c` | read `check_get_page_from_gfn`, `prepare_ring_for_helper`; staging deltas | known (`11327-03`); `map_guest_area` RO-type gap is intra-domain (see findings) |
| Guest areas / vCPU ops | `xen/common/domain.c` (`map_guest_area`, `unmap_guest_area`, `VCPUOP_*`), `xen/arch/x86/domain.c`, `x86_64/domain.c` | read (grant/foreign refutation via `get_page_from_mfn_and_type`) | known (`11327-02`, `11327-04`); no new |
| Event channels | `xen/common/event_channel.c`, `event_fifo.c` (`map_guest_page`) | read key paths; staging `e4956d5e6bdc` triaged | clean |
| p2m / PoD | `xen/arch/x86/mm/p2m.c`, `p2m-pod.c`, `p2m-ept.c`, `p2m-pt.c` | read `p2m_get_page_from_gfn`, `decrease_reservation`, zero-check; staging `ca7698359989`, `41ddcfe808ec`, `4565af21821a` | known (`11325`, `11327-08`); no new reachable |
| `mm.c` | `xen/arch/x86/mm.c` (sub-page R/O, PAT, `_get_page_type` error path via staging `f78ced6adbae`) | read changed areas | known (C-01, C-02); no new |
| HVM ioreq / DM ops | `xen/common/ioreq.c`, `xen/arch/x86/hvm/ioreq.c`, `xen/arch/x86/hvm/dm.c` | `dm.c` read in full; ioreq read for paths not covered by `11325`/`11327-07` | known (UARCH-01, `11325`, `11327-07`); no new |
| HVM emulation and devices | `hvm/emulate.c`, `hvm/io.c`, `vioapic.c`, `vlapic.c`, `hpet.c`, `vpt.c` | `vioapic` indexing read; others via staging deltas (`aabdb184bb` XSA-510, `ad987b59ba7b`, `2b3f56ab514d`, `82d29b97d013`) | known (XSA-510); no new |
| VMX / SVM | `hvm/vmx/`, `hvm/svm/` | staging deltas only (XSA-518, `2d05921accad`, `3e6bca616b34`, nested-virt fixes: nested virt is off) | known / n/a; **not line-reviewed** |
| x86 emulator | `xen/arch/x86/x86_emulate/` | staging deltas only (`24e562a98ded`, `11a91e7a3da2`, `aa6070d2c840`, `669be2d1608c`, `cf90c8a48af2`); intra-guest correctness | known (`11327-05`, `11327-06`); **not line-reviewed** (mature, fuzzed upstream) |
| Passthrough / IOMMU | `xen/drivers/passthrough/` (`x86/hvm.c`, AMD/VT-d quarantine & teardown) | staging deltas (XSA-509, `62dbde7a7965`, `37b3e8e7badc`, `db85cf0d08a3`) and `0503` | known; **quarantine/teardown not line-reviewed** in this lane |
| libxl | `tools/libs/light/` (`libxl_dm.c`, `libxl_pci.c`, `libxl_dom_suspend.c`, `libxl_domain.c`, `libxl_create.c`, `libxl_qmp.c`) | Qubes-patched regions read; QMP via `libxl-qmp-01`; staging `1310e78c472f` | known (C-03, `libxl-qmp-01`); suspend leak note |
| libxenguest | `tools/libs/guest/xg_dom_*` | skimmed; in R4.3 every kernel it parses (qube kernels, pvgrub2, stub domain) is a dom0 file | n/a as a boundary; **decompressors not line-reviewed** |
| xenstored | `tools/xenstored/domain.c`, `core.c` | read ring I/O, `send_directory_part`, `do_set_perms` | known (`11327` xenstored); clean |
| xenconsoled | `tools/console/daemon/io.c` | read `buffer_append`, `write_all`, `ring_free_bytes` | clean |
| vchan | `tools/libs/vchan`, `tools/vchan` | covered by `11327b`, `m2-04` | known |

## Upstream delta checks

| Check | Result |
|---|---|
| `stable-4.19` after RELEASE-4.19.6 (26 commits; exported in `logs/upstream-stable-4.19-after-4.19.6/`) | Present in Qubes 4.19.6-7 or our verified tree: XSA-515/523/524/525/535/543, `vcvtps2ph`. Missing: XSA-509/510/511/516/517/518/519/520 (all "No" in the Qubes XSA tracker), plus oxenstored (unused) and build-only changes. |
| `staging` commits with `Fixes:` into 4.19.6 code, not in `stable-4.19` | 95 (`logs/staging-fixes-affecting-4.19.tsv`). Default-reachable x86 ones were read; none gives a cross-domain effect in a default Qubes install (details in `findings.md`). |
| Upstream GRUB master (`b07cc37ca`) | Same `cmdline.c` defect as `0300` (S1-02). |
| TrenchBoot GRUB branches | AEM branches have the same `acmod.c` defect; `grub-sl-2.12-v16` is correct (S1-03). |

## Not covered (stated so nobody reads too much into "clean")

- No line-by-line review of `x86_emulate/`, VMX/SVM, IOMMU quarantine/teardown, or the libxenguest decompressors. Only upstream deltas and reachability were checked.
- The 272 Fedora GRUB patches in `qubes-linux-pvgrub2` and the Fedora patches in `qubes-grub2` were not reviewed (GRUB runs inside the qube, or in dom0 with root-owned `/boot` input).
- No result was reproduced on the live Qubes lab dom0. The S1-01 live test ran on a separate throwaway nested Xen with a minimal dom0.
- The hostile reviews required by AGENTS.md (Fable + Gemini) are pending.
