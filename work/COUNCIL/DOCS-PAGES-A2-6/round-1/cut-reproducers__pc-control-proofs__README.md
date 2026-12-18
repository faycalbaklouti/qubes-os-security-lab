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

<details><summary>Pre-fix findings, lanes and proofs</summary>

  1. **Xen `ioreq` page lifetime (`#11325`, [`00a-HIGH`](../../advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md), Lane 02):** Disassembly of the 11 `ioreq` symbols in `xen-syms` (`823` instructions) and `struct ioreq_server` / `struct ioreq_page` shows `0` dynamic indirect branches and `0` function pointers, so the `ioreq` code itself does not call through the freed page *(hypervisor Ring -1 `RIP` control was not demonstrated; however, on x86 Xen without `SEPARATE_XENHEAP`, `alloc_xenheap_pages()` draws from the shared heap pool — including `struct vcpu` timer pages — and modeled in [Proof 19](../../verification/pc-control-proofs/proofs/lane-19-chain-hvm-stubdom-xen-dom0.md) as reaching a Xen `vcpu` timer callback before the fix; not tested on a live hypervisor)*. Cross-domain `PC` control was demonstrated pre-fix **only** when the freed host physical page was reassigned to a victim code/callback page while `P2M[0xfeff0]` stayed writable (**lab-assisted** in [Trace 23](../../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt); unassisted `guest → stubdomain → dom0` `PC` control was not demonstrated). Post-fix (`11325`): `PROBE_MAPPED = 0` (live, [Trace 33](../../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt)) and `PC_CONTROLLED = 0` (standalone model `test_pc_11325_xen_ioreq.c`).
  2. **Xen HVM/PVH grant-unmap P2M type check (`#11327-01` / XSA-543 / QSB-126, [`00c-CRITICAL`](../../advisories/retracted/RETRACTED-00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md), Lanes 04 & 17e):** `replace_grant_p2m_mapping` has `0` indirect branches in `xen-syms`, but pre-fix leaves a stale writable EPT/IOMMU mapping to another domain's page (`classD_grantor_canary = 1` in standalone model [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md) → `0` post-fix; not live-tested in this lab; official QSB-126 notes a compromised HVM/PVH qube can attempt to compromise other qubes, including `dom0`).
  3. **Opt-in Qubes Windows Tools `qubes.OpenURL` / `qubes.OpenInVM` ([`40-MEDIUM-OPTIN`](../../advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md), Lane 12):** Not memory corruption (`PC_CONTROLLED = 0` inside the C handler, and QWT `F3` `log.c` `fwprintf` `%n` is modeled under Windows UCRT's default `%n` disablement), but in a Linux UTF-16 harness recording calls to a non-executing mock `ShellExecuteExW("open")` (no live Windows qube was run), `21/21` cross-qube executable/script/URI/UNC vectors reached `ShellExecuteExW` pre-fix → **`0/21` post-fix** *(QWT F4–F7, F9 and Windows PV items PV-F5, PV-F7, PV-F8 were not modeled in standalone C harnesses (several are memory-safety fixes — F4/F7 NUL termination, F5 keycode bounds, F6 message-size checks, F9 full-buffer pipe reads, PV-F7 unpulled upstream OOB-write/Ring-0 UAF/overrun fixes, and PV-F8 xenvif bounds — while PV-F5 is a WMI ACL item; PV-F6 handle-0 grant rollback is modeled in Lane 17e subtest 4))*.
  4. **Windows `PV-F2` (`Attempt == 101`) 2-step grant-revoke page-reuse chain ([`40-MEDIUM-OPTIN`](../../advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md), Lane 21):** Single-step `gnttab.c` has `0` indirect branches, but false `STATUS_SUCCESS` lets Windows recycle a page still mapped writable by an untrusted backend (`1 -> 0` post-fix via `STATUS_UNSUCCESSFUL` page quarantine; `xenvbd` also needs upstream `4c4192bc`/`21196dd5`).
  5. **Build-host-only `qubes-builderv2` / `qubes-builderv2-github` host-`git` pipeline ([`53-HIGH-OPTIN`](../../advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md), Lanes 18 & 26, outside Qubes R4.3 `dom0`/guest runtime):** Pre-fix host `git` calls on `.git/` from the fetch cage ran `.git/config` `core.fsmonitor` helpers (`1 -> 0` post-fix via `.git/config` allowlisting and `core.fsmonitor=false`).

</details>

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

<details><summary>Checks and limits by tool</summary>

- [`common/pc_guard.h`](common/pc_guard.h) — `fork()` + `MAP_SHARED` atomic canary counter + `atexit()` + `sigaltstack()` + `SA_SIGINFO` `ucontext_t` (`REG_RIP` / `REG_EIP`) fault-site verifier checking `/proc/self/maps` for actual `r-xp` permissions (catching jumps into non-executable `r--p` ELF headers as `PC_CONTROLLED=1`) and decoding x86/x86-64 indirect-branch/return opcodes (`call *`, `jmp *`, `ret`, `leave`, with prefixes) so non-canonical `#GP(0)` indirect branches are caught too. 
  - *Scope & limits:* `pc_guard.h` detects `PC` control when `pc_canary_observer` runs, when a fault lands outside `/proc/self/maps` `r-xp` mappings, or when the faulting instruction is an indirect branch/`ret`/`leave` (a hypothetical jump into already-mapped `r-xp` code that exits cleanly without hitting the canary would not fault, which is why harnesses poison targets with `pc_canary_observer` or sentinels; `call *0x18(%rax)` on a NULL base and `leave` faults are classified conservatively as `PC_CONTROLLED=1`; 32-bit `-m32` `EIP` requires 32-bit libc headers). When a child terminates non-zero without pipe telemetry (such as an ASan `_exit` before any hardware branch) and `canary_hits == 0`, `pc_guard_print_report()` prints `msg_valid=0 pc_unknown=1 PC_CONTROLLED=UNKNOWN`. Every lane that builds with Clang UBSan passes `-fno-sanitize=function`.
- [`common/elf_cfg_check.py`](common/elf_cfg_check.py) — Disassembles `.o`, `.ko`, `.so`, and ELF executables with `objdump -d -r` and `readelf -W -h -l -S -d`, classifying indirect calls/jumps (`FF /2..5`, `__x86_indirect_thunk_*`, CET `notrack`), `ET_REL` relocations, Full-RELRO vs writable RIP-relative slots, verified `.rodata` PIC `switch` tables, `ud2` traps, and `__stack_chk_fail` checks. Fails closed on missing `--fn` symbols unless `--allow-missing` is specified for `-O2`-inlined static helpers.
  - *Scope & limits:* `.got`/`.plt` RIP-relative slots are always bucketed separately from writable `.data`/`.bss` function pointers regardless of RELRO state (RELRO protection of `.got` is verified separately in `lane-17a` `M3`). Use **unstripped** binaries for whole-binary checks (the first `0x250` bytes of stripped `.text` are exempted for glibc CRT `jmp *%rax`). PIC `.rodata` `switch`-base overwrite checking inspects two-operand writes to the 64-bit base register in the straight-line basic block leading to `movslq` rather than full inter-block SSA/sub-register dataflow.
- [`common/py_ast_boundary_check.py`](common/py_ast_boundary_check.py) — Two-pass `ast.parse()` verifier checking Python files for native FFI imports (`ctypes`/`cffi`), `eval`/`exec`/`compile`/`__builtins__[...]`/`getattr` sinks, unconstrained `importlib.import_module(var)`, unsafe deserializers (`pickle`/`Unpickler`/`marshal`/`yaml.load` without `SafeLoader`), `os.system`/`popen`/`runpy`, `subprocess(..., shell=True)`, and `["sh", "-c", <non-const>]`.
  - *Scope & limits:* Flags a fixed list of AST sink patterns (`no findings` is a pattern-filter result, not a formal language-wide soundness proof); generic `Popen(argv, **kwargs)` wrappers (such as `qubesadmin/app.py`) and native C libraries or external helper binaries invoked by Python (`expat`/`libxml2`, `tar`, `scrypt`, `qfile-unpacker`, `Pillow`) lie outside Python AST analysis and are covered only where dedicated C/boundary harnesses exist.
- [`common/selftest_pc_guard.c`](common/selftest_pc_guard.c) — 11-case positive, negative, and `UNKNOWN` hardware calibration test run automatically under `gcc` and `clang` (native `-O2` and ASan+UBSan) before every suite execution.

</details>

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

<details><summary>Run commands for all 31 lanes</summary>

```bash
python3 -B reproducers/pc-control-proofs/lane-01-11315-blkback/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-02-11325-xen-ioreq/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-03-11328-netback/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-04-11327-xen-ring-minus1/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-05-xen-s1-p1/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-06-11326-qemu-s2-p3/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-07-11329-linux-frontends-usbip/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-08-11331-dom0-xen-devs-qrexec/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-09-11316-p4-gui-daemon/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-10-11330-gui-agent-pacat-pw/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-11-11322-qubesdb-unpacker-p5/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-12-qwt-splitgpg-c/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-16-whonix-kicksecure/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-17-obscure-m2-m8-format-signext/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-18-expansion-51-56/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-19-chain-hvm-stubdom-xen-dom0/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-20-chain-blkback-slub-reclaim-dom0/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-21-chain-grant-p2m-dma-cross-qube/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-22-chain-usbip-netfront-reverse-boundaries/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-23-chain-qrexec-qubesdb-gui-userspace/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-24-chain-windows-qwt-and-restore-wyng/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-25-chain-preload-policy-audio-converters/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-26-chain-whonix-vpn-builderv2-supplychain/tests/run_test.py
python3 -B reproducers/pc-control-proofs/lane-27-chain-graph-reachability-solver/tests/run_test.py
```

</details>

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
