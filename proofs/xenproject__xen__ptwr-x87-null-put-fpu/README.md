# Xen: a 64-bit PV guest kernel can crash the host with an x87 store to its own page table

A 64-bit PV guest kernel needs no special device, option or privilege to crash the host: one x87 store to one of its own page tables is enough. In the lab, local release builds of Xen 4.22.0 and Xen 4.19.6, made from the Qubes OS R4.4 and R4.3 sources, crashed this way on all 8 boots.

By default, Qubes OS runs dom0 and the QEMU stub domains for HVM qubes such as sys-net and sys-usb in PV mode. A stub domain could do this only after an attacker took over QEMU from its qube and then ran code in the stub domain's kernel. A qube switched to non-default PV mode could do it from its own kernel. Both scenarios are inferred from the configuration, not reproduced on Qubes OS.

The test showed denial of service only, which the Qubes OS security model excludes. Xen's [SUPPORT.md](https://github.com/xen-project/xen/blob/28bd01fa26a3/SUPPORT.md) lists 64-bit PV guests as supported. As of 30 December 2026, upstream has fixed it. On 28 December 2026 the Xen Project published [XSA-553](https://xenbits.xen.org/xsa/advisory-553.html) (`CVE-2026-161219`, "x86: PV emulation may invoke NULL put-FPU hook") for this bug. Qubes OS fixed R4.3 in [`868e9a9b`](https://github.com/QubesOS/qubes-vmm-xen/commit/868e9a9b84beef6b2e547512aecaf34ceccbda67) (`v4.19.6-10`) and published [QSB-133](https://github.com/QubesOS/qubes-secpack/blob/30d049f/QSBs/qsb-133-2026.txt) on 29 December 2026, scoped to systems without SMEP. R4.4 development (Xen 4.22.1) did not yet carry the XSA-553 fix when checked on 30 December 2026.

## Results

Each boot started a fresh nested host with a release build of Xen. A test guest first ran two normal-use checks: an ordinary write to its page table through Xen's emulator, and x87 stores to ordinary memory. Both passed on every boot. The guest then made one x87 store to its own page table.

| Xen build | Instruction | Boots | Result |
|---|---|---|---|
| 4.22.0 (R4.4) | `fsts` | 3 | Panic every time |
| 4.22.0 (R4.4) | `fnstcw` | 1 | Panic |
| 4.19.6 (R4.3) | `fsts` | 3 | Panic every time |
| 4.19.6 (R4.3) | `fnstcw` | 1 | Panic |

In every panic, Xen jumped to address 0 from the FPU clean-up step of its instruction emulator, which it ran while handling the guest's page-table write. The test guest had left address 0 unmapped, so the jump failed as an instruction fetch from a page that isn't present. Xen then stopped with `FATAL PAGE FAULT`.

<details>
<summary>Decisive console lines: first <code>fsts</code> boot on each build, and the normal-use checks</summary>

Xen 4.22.0, lines 10, 12, 892-894, 901-902, 928-930, 933, 935, 938-942 and 945-948 of [`logs/xen44-release-fsts-run1.serial.log`](logs/xen44-release-fsts-run1.serial.log). The `xen44 login:` prefix is the test dom0's login prompt, which the panic interrupted.

```text
(XEN) [000000032204fa6e] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:24:17 UTC 2026
(XEN) [0000000323fc6332] build-id: 4d65352013e26a85327393fa0e6cd257e0600d1b
xen44 login: (XEN) [   18.378822] ----[ Xen-4.22.0  x86_64  debug=n  Not tainted ]----
(XEN) [   18.384937] CPU:    0
(XEN) [   18.387556] RIP:    e008:[<0000000000000000>] 0000000000000000
(XEN) [   18.437193] r15: 0000000000000000   cr0: 0000000080050033   cr4: 00000000003426e0
(XEN) [   18.444708] cr3: 000000027db56000   cr2: 0000000000000000
(XEN) [   18.637318] Xen call trace:
(XEN) [   18.640434]    [<ffff82d04032f780>] S x86_emulate.c#put_fpu+0x100/0x20c
(XEN) [   18.647099]    [<ffff82d040330d77>] S x86_emulate+0x587/0x24c49
(XEN) [   18.666492]    [<ffff82d0402f4429>] S pv_ro_page_fault+0x3d9/0x3f0
(XEN) [   18.679557]    [<ffff82d04032e325>] S traps.c#handle_PF+0x485/0x641
(XEN) [   18.695724] Pagetable walk from 0000000000000000:
(XEN) [   18.700732]  L4[0x000] = 000000027db57067 0000000000000157
(XEN) [   18.706496]  L3[0x000] = 000000027db58067 0000000000000158
(XEN) [   18.712246]  L2[0x000] = 000000027db59067 0000000000000159
(XEN) [   18.717991]  L1[0x000] = 0000000000000000 ffffffffffffffff
(XEN) [   18.730746] Panic on CPU 0:
(XEN) [   18.733851] FATAL PAGE FAULT
(XEN) [   18.737018] [error_code=0010]
(XEN) [   18.740276] Faulting linear address: 0000000000000000
```

Xen 4.19.6, lines 10, 12, 891-893, 927-931, 938 and 941-944 of [`logs/xen43-release-fsts-run1.serial.log`](logs/xen43-release-fsts-run1.serial.log):

```text
(XEN) [0000000309e23fc4] Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:27:19 UTC 2026
(XEN) [000000030bde161c] build-id: 2b40b081744b307f192b91d250575de2a446fa9b
xen43 login: (XEN) [   18.584003] ----[ Xen-4.19.6  x86_64  debug=n  Not tainted ]----
(XEN) [   18.590253] CPU:    0
(XEN) [   18.592892] RIP:    e008:[<0000000000000000>] 0000000000000000
(XEN) [   18.848100] Xen call trace:
(XEN) [   18.851275]    [<ffff82d040329240>] S x86_emulate.c#put_fpu+0x100/0x210
(XEN) [   18.858126]    [<ffff82d04032a8dd>] S x86_emulate+0x63d/0x23210
(XEN) [   18.864391]    [<ffff82d0402efa29>] S pv_ro_page_fault+0x359/0x370
(XEN) [   18.870742]    [<ffff82d04032828f>] S do_page_fault+0x48f/0x640
(XEN) [   18.909214]  L1[0x000] = 0000000000000000 ffffffffffffffff
(XEN) [   18.922070] Panic on CPU 0:
(XEN) [   18.925535] FATAL PAGE FAULT
(XEN) [   18.928789] [error_code=0010]
(XEN) [   18.932105] Faulting linear address: 0000000000000000
```

KSM state and the two normal-use checks before the trigger, lines 5, 13, 345 and 357-358 of [`logs/xen44-release-fsts-run1.log`](logs/xen44-release-fsts-run1.log). Every run log has the same lines.

```text
host_ksm: 0
dom0_ksm: 0
[2026-12-21 09:50:49] Test result: SUCCESS
[2026-12-21 09:50:49] NORMAL_OK: ptwr movq cleared/restored RW (RO #PF verified); normal fsts/fnstcw OK
[2026-12-21 09:50:49] Test result: SUCCESS
```

</details>

The [logs folder](logs/) holds a Xen console log (`.serial.log`) and a run log for each of the 8 boots. The console logs are unedited. The only run-log edits were replacing the lab host, run, finding and tool names and removing the test program's disassembly. [SHA256SUMS](SHA256SUMS) lists the published copies.

## Test setup

The test ran on 21 December 2026 on a Debian Xen host nested in KVM.

| Part | Version or setting |
|---|---|
| Xen 4.22.0 | Release build (`debug=n`) of the Qubes OS R4.4 sources: Xen 4.22.0 with the qubes-vmm-xen `main` patches at `9b0525df4b`. build-id `4d65352013e26a85327393fa0e6cd257e0600d1b` |
| Xen 4.19.6 | Release build (`debug=n`) of the Qubes OS R4.3 sources: Xen 4.19.6 with the qubes-vmm-xen `release4.3` patches at `60777e871b`, release 9. build-id `2b40b081744b307f192b91d250575de2a446fa9b` |
| Compiler | Debian GCC 14.2.0, not the Fedora GCC 14.3.1 of the Qubes packages |
| dom0 | Debian 13 with Linux `6.12.122+deb13-amd64` and `xl`, not Qubes dom0 |
| CPU | Intel family 6 model 173, 4 vCPUs, SMEP and SMAP on, CET-IBT not exposed |
| KSM | Off on the KVM host and in dom0 (`host_ksm: 0` and `dom0_ksm: 0` in each run log) |
| Test guest | A 64-bit PV guest from the Xen Test Framework with 1 vCPU, address 0 unmapped |
| Boots | 8, each with its own dom0 boot ID in the run log |

These local builds used the Qubes packages' sources and patches, not the shipped RPMs. The test guest stands in for a stub domain kernel: the code path is inside Xen and is the same for any 64-bit PV guest.

## Why it happens

A PV guest normally maps its page tables read-only. With the writable-pagetables assist, which a 64-bit PV guest can turn on itself, Xen emulates a guest kernel's write to such a page and checks the new entry. That emulator uses an operations table with no FPU hooks, but it accepts x87 stores as writes.

Before the emulator checks that the table has FPU hooks, the `get_fpu()` macro already records that the x87 unit is in use. The check then fails, and emulation ends early. On the way out, the emulator runs `put_fpu()` because of that record. This function calls the hook of the table without checking it, and for this table the hook is NULL.

The emulator does check for a missing `put_fpu` hook, but only after a `get_fpu` hook has succeeded, so the check never runs here. Commit [`abf5fb62f7`](https://github.com/xen-project/xen/commit/abf5fb62f73d0dbeabc6a8cd6dbb55174b36c8d1) ("x86/HVM: eliminate custom #MF/#XM handling", March 2018, first released in Xen 4.11.0) moved the record into the macro, in front of the hook call.

PVH and HVM guests use emulator tables that have both FPU hooks, so their normal emulation doesn't reach this. The affected code is upstream Xen: no Qubes patch touches it.

## Affected versions

Checked on 21 December 2026.

| Where | How checked | State |
|---|---|---|
| Xen staging and master, [`28bd01fa26`][xen-master] | Source read | Not fixed |
| Xen stable-4.22, [`59e7e39179`][xen-4.22] (has 4.22.1) | Source read | Not fixed |
| Xen stable-4.19, [`f671f965a5`][xen-4.19] | Source read | Not fixed |
| Qubes OS R4.4 in development, Xen 4.22.0 | Source read, lab test of a local build | Not fixed, crashes |
| Qubes OS R4.3, Xen 4.19.6-9 | Source read, lab test of a local build | Not fixed, crashes |

[xen-master]: https://github.com/xen-project/xen/tree/28bd01fa26a3
[xen-4.22]: https://github.com/xen-project/xen/tree/59e7e3917930
[xen-4.19]: https://github.com/xen-project/xen/tree/f671f965a517

Releases and branches between 4.11.0 and 4.19 weren't checked. XSA-551 changed another part of the same page-fault handler.

### Upstream resolution, 30 December 2026

When this proof was published on 21 December 2026 (`0bb63c2fc19f`), no public XSA through XSA-552 covered this path. On 28 December 2026 the Xen Project published XSA-553 (`CVE-2026-161219`). The advisory credits an automated scan by AMD and the `OSS-Scanner` service, and says the issue was also reported in public. Qubes OS applied `xen-4.19.6-10` on `release4.3` on 28 December 2026 and published QSB-133 on 29 December 2026. The table above is the 21 December check and was not redone.

## What a fix has to do

The emulator must not call the `put_fpu` hook of a table unless the `get_fpu` hook of that table ran and succeeded. Recording the FPU state only after that hook succeeded gives this, as the code did before `abf5fb62f7`. For a table without FPU hooks, the clean-up step then does nothing, and the guest gets its page fault back for the store.

A NULL check at the call alone isn't enough. On Xen 4.19, a debug build would stop at an assertion just before that call for the read-only MMIO emulator. The fix belongs in the shared emulator, so that it also covers the other tables without FPU hooks listed below.

## Not tested

The test guest left address 0 unmapped, on a CPU with SMEP. So the test doesn't show what happens on a CPU without SMEP, or with Xen booted with `smep=0`, when the guest maps a page at address 0. From the code, Xen would then fetch its next instruction from that guest page, because the call runs while the guest's page tables are loaded. With SMEP on and a page mapped at 0, Xen would still stop with a page fault, because a 64-bit PV guest's pages are user pages. Both are inferences from the code. Neither a privilege escalation nor its absence was shown.

The test didn't cover CPUs with CET-IBT, where the call would end in a page fault or a control-protection fault, both fatal. It didn't cover 32-bit PV guests, which take the same path in builds with PV32, or the shipped Qubes packages, Qubes dom0 or a real stub domain.

Other emulator tables without FPU hooks, known from the source only:

- the shadow-paging emulator, which an HVM guest could reach in builds with shadow paging, the upstream default. Qubes builds Xen without shadow paging.
- on Xen 4.19 only, the two tables of `hvm_emulate_one_mmio()`, which an HVM guest reaches only when Xen's XHCI debug console runs with `share=yes`. Xen doesn't security-support that mode, and Qubes doesn't use the console by default.
- the two PV read-only MMIO tables, which only the hardware domain reaches.

## Steps and models

<details>
<summary>Models by step</summary>

| Step | What was done | Model |
|---|---|---|
| Finding | A review of the x87 emulator in the Xen 4.22.0 source of Qubes OS R4.4 found the early record and the PV path to it | Gemini 4 Neon |
| Verification | Checked the finding in the source and asked for a lab test | Claude Opus 5.5. An earlier attempt on Gemini 4 Neon and Gemini 4 Carbon was discarded |
| Second verification | Rechecked the finding and its variants in the R4.4 and R4.3 sources and asked for a lab test | Claude Opus 5.5. The provider's filter declined 8 turns, and each ran again on Claude Opus 5.5 |
| Lab test | Wrote the test guest, ran the 8 boots and wrote the lab notes | Gemini 4 Neon |
| Triage | Checked the code again on R4.4, R4.3 and upstream, searched for duplicates, judged the security grounds and the priority, and wrote the fact sheet | Claude Opus 5.5 |
| Review | Checked the triage and the fact sheet against the code and the logs and asked for factual fixes, which the triage applied | Gemini 4 Neon |
| Second review | Checked the fixes and accepted the fact sheet | Gemini 4 Neon, then Gemini 4 Carbon after provider errors |
| This page | Written from the fact sheet and the logs, with the upstream branch heads checked again | Claude Opus 5.5, reviewed by OpenAI GPT 6.3 Astra |
| Upstream status update, 30 December 2026 | Recorded XSA-553, QSB-133 and the state of `release4.3` and `main` | Claude Sonnet 5.5, reviewed by Gemini 4 Neon |

</details>

Written with AI assistance: AI models did every step in the table above, Claude Sonnet 5.5 wrote the 30 December 2026 update and Gemini 4 Neon reviewed it, and no person checked it by hand.
