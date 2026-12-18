# Program counter control proofs across Qubes OS boundaries

For each analyzed finding, 31 self-contained C and Python suites check whether an attacker could control the program counter across a Qubes OS boundary. The architecture determines the register name: `PC`, `RIP` or `EIP`. These tests are not exploits and contain no shellcode or offensive payloads. With the verified patches applied, every lane reports `PC_CONTROLLED = 0`.

The suites cover the analyzed findings of every linked issue (`#11315` to `#11322`, `#11324` to `#11331`, plus closed `#11323`) and all **76 advisories** in folders [`01`](../../advisories/01-in-qubes-threat-model-qsb/README.md), [`02`](../../advisories/02-outside-threat-model-worth-fixing/README.md) and [`03`](../../advisories/03-community-vpn-guides-leaks/README.md). They also cover **12 obscure indirect `PC`-control mechanisms (`M1` to `M12`)**. The runs are in [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) and [Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt).

The evidence comes from standalone C and Python models, static disassembly (`objdump -d -r`), DWARF structure layouts (`pahole -E`) and Python AST scans on a build host. No new live Qubes OS VM test was run. The full ledger and SHA-256 manifests are in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md).

## Results

Before patching, cross-boundary `PC` control was not observed in 72 of 76 advisories. **3 end-user or VM advisories** involved cross-boundary writable page retention or cross-qube program launch. They cover 4 single- or multi-step VM paths, including the 2-step `PV-F2` grant-revoke page reuse in `40-MEDIUM-OPTIN`. **1 non-TCB build-host case** in [`53-HIGH-OPTIN`](../../advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md) does too.

| Pre-fix case | Advisory |
|---|---|
| Xen `ioreq` page lifetime (`#11325`) | [`00a-HIGH`](../../advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md) |
| Xen HVM/PVH grant-unmap P2M type check (`#11327-01`, XSA-543, QSB-126) | [`00c-CRITICAL`](../../advisories/retracted/RETRACTED-00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md), rating retracted |
| Opt-in Qubes Windows Tools `qubes.OpenURL` and `qubes.OpenInVM` | [`40-MEDIUM-OPTIN`](../../advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md) |
| Windows `PV-F2` 2-step grant-revoke page reuse | [`40-MEDIUM-OPTIN`](../../advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md) |
| `qubes-builderv2` host-`git` pipeline, on the build host only | [`53-HIGH-OPTIN`](../../advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md) |

[collapsed: Pre-fix findings, lanes and proofs]

## Run all 31 lanes from a clean clone

Run as a **non-root user**: Lane 16’s `replace-ips` test checks that root-owned home directories are refused. It needs an x86-64 Linux host with `gcc`, `clang`, `binutils` (`objdump`, `readelf`), `python3`, `pytest`, `dash`, `libglib2.0-dev` and `libjcat-dev`. It needs no Qubes installation, root privileges or lab mount, as [Trace 46 Part 2](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) shows with the lab directory masked out by an empty `tmpfs`.

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/run_all_pc_proofs.py
```

Expected output (`exit 0`):
- `gcc` and `clang` calibration of [`common/pc_guard.h`](common/pc_guard.h) under **both** native `-O2` and `-fsanitize=address,undefined` (`-fno-sanitize=function` on Clang) passes all **11/11** positive, negative, and `UNKNOWN` hardware `RIP` cases (`clean=0`, `null_data_0x18=0`, `ud2_trap=0`, `positive_canary_calibration=1`, `positive_canonical_wild_ip=1`, `positive_noncanonical_indirect_br=1`, `positive_canary_then_int3=1`, `positive_canary_then_raw_exit=1`, `positive_cs_prefix_noncanonical_call=1`, `positive_ro_elf_header_ip=1`, `negative_raw_exit_unknown_telemetry=UNKNOWN`).
- All `31/31` lanes report `PASS` (`failed=0`), compiling temporary binaries strictly inside `/tmp/pc_*` and cleaning them up on exit.

To run a single lane (for example `#11315` `dom0` `xen-blkback`):

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-01-11315-blkback/tests/run_test.py
```

Substitute the lane’s directory name or expand the commands for all 31 lanes below the table.

## Shared verification tools (`common/`) and their limits

Four shared tools in `common/` look for `PC` control at run time, in disassembly and in Python source. 

[collapsed: Checks and limits by tool]

## The 31 verification lanes

| Proof | Scope (issues, advisories, or obscure mechanisms) |
|---|---|
| [Proof 01](../../verification/pc-control-proofs/proofs/lane-01-11315-blkback.md) | `#11315` ([`01-HIGH`](../../advisories/01-in-qubes-threat-model-qsb/01-HIGH-dom0-kernel-xen-blkback-uaf.md) `dom0` `xen-blkback` + `events_base.c` UAF) |
| [Proof 02](../../verification/pc-control-proofs/proofs/lane-02-11325-xen-ioreq.md) | `#11325` ([`00a-HIGH`](../../advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md) Xen 4.19 `ioreq` P2M page UAF) |
| [Proof 03](../../verification/pc-control-proofs/proofs/lane-03-11328-netback.md) | `#11328` ([`06-MEDIUM`](../../advisories/01-in-qubes-threat-model-qsb/06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md) `xen-netback` multicast race and its two related cases) |
| [Proof 04](../../verification/pc-control-proofs/proofs/lane-04-11327-xen-ring-minus1.md) | `#11327` (`00c`, `00f`, `08-LOW`, `22-MEDIUM`, `26-HIGH` Xen Ring -1 & C `xenstored`) |
| [Proof 05](../../verification/pc-control-proofs/proofs/lane-05-xen-s1-p1.md) | Advisories `37-MEDIUM` (`s1-xen-boot`) & `45-MEDIUM` (`p1-xen-419` `vioapic_write` `cr2=0x18`) |
| [Proof 06](../../verification/pc-control-proofs/proofs/lane-06-11326-qemu-s2-p3.md) | `#11326` (`00b`, `30-MEDIUM`, `38-MEDIUM`, `46-MEDIUM` QEMU 9.0.2 stubdomain) |
| [Proof 07](../../verification/pc-control-proofs/proofs/lane-07-11329-linux-frontends-usbip.md) | `#11329` (`00e`, `10-LOW`, `39-MEDIUM`, `48-MEDIUM` Linux PV frontends & USB/IP) |
| [Proof 08](../../verification/pc-control-proofs/proofs/lane-08-11331-dom0-xen-devs-qrexec.md) | `#11331` (`16-LOW`, `28-LOW-LOCAL`, `31-MEDIUM` `qrexec-daemon` & `/dev/xen/*`) |
| [Proof 09](../../verification/pc-control-proofs/proofs/lane-09-11316-p4-gui-daemon.md) | `#11316`/QSB-128 (`02-HIGH`), `08-MEDIUM` (`P4-01`), QSB-127 (`04-MEDIUM`), `23`, `43`, `47` |
| [Proof 10](../../verification/pc-control-proofs/proofs/lane-10-11330-gui-agent-pacat-pw.md) | `#11330` (`09-LOW`, `27-LOW-LOCAL`, `29-LOW-OPTIN`, `31-MEDIUM`, `35-LOW`) |
| [Proof 11](../../verification/pc-control-proofs/proofs/lane-11-11322-qubesdb-unpacker-p5.md) | `#11322` (`06-LOW-DOS`, `17-INFO`, `18-MEDIUM`, `32`, `41`, `42`, `50-LOW`) |
| [Proof 12](../../verification/pc-control-proofs/proofs/lane-12-qwt-splitgpg-c.md) | Advisories `07-LOW` (Classic Split-GPG) & `40-MEDIUM-OPTIN` (QWT & Windows PV) |
| [Proof 13](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md) | `#11317`–`#11319`, `#11323`, `#11324` (`03`–`05` in `01/`; `01`, `02`, `06`, `11`, `19`, `21`, `49` in `02/`) |
| [Proof 14](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md) | `#11320`, `#11321` (`06`, `07` in `01/`; `05`, `24`, `41`, `49` in `02/`; `01`–`03` in `03/`) |
| [Proof 15](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md) | Advisories `03`, `12`–`14`, `20`, `25`, `32`, `33`, `36`, `41`, `42`, `50` |
| [Proof 16](../../verification/pc-control-proofs/proofs/lane-16-whonix-kicksecure.md) | Whonix & Kicksecure Advisories `15-LOW`, `34-MEDIUM`, `44-LOW`, `49-MEDIUM` (`tirdad`, `onion-grater`, `sdwdate`) |
| [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) | **Obscure M1, M3, M4a, M7:** two-frame saved-`RBP` stack pivot vs. `%fs:0x28`, Full RELRO `.got` `#PF`, glibc 2.40+ hook removal + Safe-Linking + `_IO_vtable_check`, `PTR_MANGLE` & signal-handler safety |
| [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) | **Obscure M2, M8:** 84-file / 1,544-call C format-string `%n` audit + `_FORTIFY_SOURCE=3` & negative 32→64-bit `movslq` / `malloc(0)` wraparound |
| [Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md) | **Obscure M4b, M5:** Linux 6.18 SLUB `+512` freeptr disjointness, non-kernel-`.text` upper-32-bit pointer-wrap check (PV-`dom0` accurate), & 7-binary `pahole -E` deferred-callback census |
| [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md) | **Obscure M6, M12:** VT-d/AMD-Vi IOMMU & EPT/grant code-page isolation + Xen `x86_emulate` W^X stub vs. shadow `_regs.rip` separation |
| [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) | **Obscure M9, M10, M11:** `LD_PRELOAD`/`BASH_ENV`/Shellshock/`AT_SECURE` env isolation, YAML/Jinja2/XXE/GraphicsMagick `msl:`/`-oProxyCommand` delegates, & `.bashrc`/`/proc/self/mem` symlink guards |
| [Proof 18](../../verification/pc-control-proofs/proofs/lane-18-expansion-51-56.md) | Expansion Advisories `51`–`56` (`e1`/`e2` Whonix `bindp`/`kloak`/`tb-starter`/`apparmor`, `e4` `qubes-builder-archlinux` & `qubes-builderv2` host-`git` `Class D` build-host isolation + `vchan-socket`/`pecheck`, `p1/0019`, `p3/0019-0020`, `GW-1`, `E5` Forum `50-*-fail-closed`, `c1`/`c2`/`c3` Wyng/community tools) |
| [Proof 19](../../verification/pc-control-proofs/proofs/lane-19-chain-hvm-stubdom-xen-dom0.md) | **Multi-step chain `C1`:** 3-hop `HVM → QEMU Stubdomain (piix3-ide / lsi53c895a) → Xen #11325 ioreq P2M → Victim & !SEPARATE_XENHEAP vcpu timer` + `Stubdomain → Xen bind_pt_irq / MSI-X` |
| [Proof 20](../../verification/pc-control-proofs/proofs/lane-20-chain-blkback-slub-reclaim-dom0.md) | **Multi-step chain `C2`:** `#11315` `dom0` 12-module DWARF `kmalloc-1k` `[960..967]` census, `refcount_t` saturation, PV-`dom0` non-SMEP kthread/process isolation, `#11328` `LIST_HARDENED → SLUB`, & `#11331` 3-ioctl chain |
| [Proof 21](../../verification/pc-control-proofs/proofs/lane-21-chain-grant-p2m-dma-cross-qube.md) | **Multi-step chain `C3`:** 3-step `#11327-01` (XSA-543/QSB-126) grantor page reuse, **2-step `40-MEDIUM-OPTIN` `PV-F2` (`Attempt == 101`) backend→Windows page reuse**, & `#11327-09`/`02`/`H10-02` combinations |
| [Proof 22](../../verification/pc-control-proofs/proofs/lane-22-chain-usbip-netfront-reverse-boundaries.md) | **Multi-step chain `C4`:** 3-hop `qvm-usb → sys-usb (usbip-host UAF + DMA flag) → IOMMU & dom0 input-proxy/qrexec-daemon` + `NetVM → AppVM` (`xen-netfront` + `xen-blkfront`) |
| [Proof 23](../../verification/pc-control-proofs/proofs/lane-23-chain-qrexec-qubesdb-gui-userspace.md) | **Multi-step chain `C5`:** 2-step `#11322` QubesDB ASLR leak → oracle-assisted `dom0` daemons (`qubesdb`, `qrexec`, `qubes-guid`, `pacat`), `sys-gui → AppVM` `#11330b`, & Split-GPG `07-LOW` |
| [Proof 24](../../verification/pc-control-proofs/proofs/lane-24-chain-windows-qwt-and-restore-wyng.md) | **Multi-step chain `C6`:** 2-step `QWT OpenURL/OpenInVM (F2/F8) → Pipe DACL (F1) → SYSTEM`, 3-step `#11317 → #11324 → Pillow PNG` barrier, & 3-step `wyng-backup → wyng-util-qubes` symlink chain |
| [Proof 25](../../verification/pc-control-proofs/proofs/lane-25-chain-preload-policy-audio-converters.md) | **Multi-step chain `C7`:** 3-step `preload audiovm-dom0 tag → qrexec policy → pipewire-qubes domid 0`, 3-hop `Sender → Disposable Img/PDF Converter → Receiver`, & UI/StartApp chain |
| [Proof 26](../../verification/pc-control-proofs/proofs/lane-26-chain-whonix-vpn-builderv2-supplychain.md) | **Multi-step chain `C8`:** 3-hop `anon-whonix root (51/52-MEDIUM) → sys-whonix (onion-grater + sdwdate/sclockadj)`, 3-stage `Git repo → Fetch cage → Build-host git`, & multi-hop VPN chain |
| [Proof 27](../../verification/pc-control-proofs/proofs/lane-27-chain-graph-reachability-solver.md) | **83-advisory `1..8`-hop boundary consistency & cut-set check:** verifies hand-assigned single-label edges and patch cut-sets across all 83 advisories and 23 domain states (Advisories 59 to 62 were added on 11 December 2026 and 63 to 65 on 12 December 2026, with edges that cannot extend a chain toward PC control; they have no per-issue lane) |

[collapsed: Run commands for all 31 lanes]

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
