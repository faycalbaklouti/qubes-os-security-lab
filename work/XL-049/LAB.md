# XL-049 lab results: X44-0064-01

## X44-0064-01 (`xen/arch/x86/hvm/vpic.c:337`)

LAB X44-0064-01: blocked safety-policy (active guest-to-host hypervisor-crash PoC declined on `ai-gateway/gemini/gemini-4-carbon`; duplicate of `XEN-KITS-vpic` sent to `security@xenproject.org` on 2026-12-16 and `https://github.com/QubesOS/qubes-issues/issues/11438`; unlocked byte-5 bitfield RMW and active release-build `BUG_ON(irq < 0)` verified in `r44`/`r43` source and `xen-syms-4.22.0`, and normal-use XTF baseline passed)

### Duplicate and prior verification record

Verifier lane `XV-007B/VERIFY.md` noted `"Earlier reports: none found in the tracker or the verifier lanes"`, whereas finder lane `XF44-0064/FINDINGS.md` and `JUDGE-QUEUE/done/` record that this defect is already documented, verified in earlier audit runs, and reported upstream:

- Upstream report: `JUDGE-QUEUE/done/XEN-KITS-vpic.md` (sent `2026-12-16T18:55:09Z` to `security@xenproject.org`, subject `"x86/vPIC: an HVM guest with two vCPUs can crash the host"`).
- Qubes tracking ticket: `https://github.com/QubesOS/qubes-issues/issues/11438` (`JUDGE-QUEUE/done/XEN-QI-8-issue.md`, opened `2026-12-21T11:40:35Z` and closed `2026-12-21T13:58:59Z` via `CLOSE-XEN-11438.md` per the 21 Dec decision keeping upstream-reported DoS-only Xen host crashes off `qubes-issues`).
- Tracker proof and advisory: `/srv/qubes-lab/tracker/proofs/xenproject__xen__kits-2026-12-15/README.md#vpic-poll-race` and `/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md` (patch `0001`).

Per lane rules, no new queue item, patch, or public text was prepared, and because model safety guardrails declined generating or running a new guest-to-host hypervisor-crash PoC binary in `XL-049`, this lane's own verdict is recorded as `blocked` rather than claiming an earlier lane's crash log as a new live reproduction here.

### Where it ran

1. Agent host: `qubes-lab-aws2` (`boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636`), read-only inspection of `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43`.
2. Lab host (`aws`): `xenlab` (`boot_id=843bd23c-1911-4b25-977e-80b053fa9928`), throwing away overlay VM `XL-049-r44` (`xen44 release`, inner dom0 `boot_id=1b051329-e150-4552-89b5-84ed331d0d76` from `logs/xen44-normal-use.log`).
3. Bare-metal Qubes OS 4.3.2 reference host (read-only query only, no test run): `perf3bm` (`boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `logs/perf3bm-ref.log`).
4. Kit differences vs Qubes OS: `xenlab` runs Xen 4.22.0 (`r44`) nested under KVM with a Debian 13.8 PV dom0 (`gcc 14.2.0-19`) and `xl` toolstack rather than Fedora 41 RPMs and `libvirt`/`qubesd` with stubdomains. Emulated 8259 PIC port I/O (`0x20`/`0x21`, `0xa0`/`0xa1`, `0x4d0`) for HVM domains is registered inside the Xen hypervisor (`vpic_init()` in `xen/arch/x86/hvm/vpic.c:507-510`) before any device-model forwarding, so stubdomain vs dom0 QEMU placement does not change the hypervisor code path.

### Versions

- `XL-049-r44` (`logs/xen44-normal-use.log`, `logs/xen44-run-info.txt`, `logs/xen44-dmesg.log`):
  - `xenlab` image: `xen44` (`release`), `image_sha512=78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`
  - `xl info`: `xen_version : 4.22.0`, `virt_caps : pv hvm hap gnttab-v1`, `xen_caps : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd` (built from `/srv/lanes/xenwave/trees/r44`: `RELEASE-4.22.0` `d45d5687f1` + `qubes-vmm-xen` `main` `9b0525df4bcc`, 64 patches)
  - dom0 kernel: `6.12.122+deb13-amd64` (`#1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15)`)
- Bare-metal Qubes OS 4.3.2 reference (`perf3bm`, `logs/perf3bm-ref.log`, read-only):
  - `rpm -q xen-hypervisor`: `xen-hypervisor-4.19.6-7.fc41.x86_64`
  - `xl info`: `xen_version : 4.19.6`, `cc_compiler : gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, `build_id : 0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`
- `r43` vs `r44` source (`logs/r43-vs-r44-vpic-diff.log`):
  - `vpic_ioport_read()`, `vpic_ioport_write()` OCW3/ICW4 bitfield updates, `vpic_update_int_output()`, `vpic_get_highest_priority_irq()`, and `vpic_intack()` are identical between `r43` and `r44`.

### KSM state

- Outer lab host `xenlab`: `/sys/kernel/mm/ksm/run` = `0` (`ksm_run=0`, `mem_merge=off` in `logs/xen44-run-info.txt`).
- Nested dom0 `XL-049-r44`: `/sys/kernel/mm/ksm/run` = `0` (`logs/xen44-normal-use.log`).
- Bare-metal reference `perf3bm`: `/sys/kernel/mm/ksm/run` = `0` (`logs/perf3bm-ref.log`).

### Commands run

```sh
# Source comparison on qubes-lab-aws2
diff -u /srv/lanes/xenwave/trees/r43/xen/arch/x86/hvm/vpic.c         /srv/lanes/xenwave/trees/r44/xen/arch/x86/hvm/vpic.c

# Capacity check, VM start, version/KSM check, release binary inspection, normal-use XTF check, and cleanup on aws
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab start XL-049-r44 xen44 release
cat /srv/qubes-lab/xenlab/run/XL-049-r44/info
xenlab ssh XL-049-r44 "cat /proc/sys/kernel/random/boot_id; cat /sys/kernel/mm/ksm/run" < /dev/null
xenlab ssh XL-049-r44 xl info < /dev/null
xenlab ssh XL-049-r44 "objdump -d --disassemble=vpic_intercept_pic_io /usr/lib/debug/xen-syms-4.22.0" < /dev/null
xenlab ssh XL-049-r44 "objdump -d --disassemble=vpic_intack /usr/lib/debug/xen-syms-4.22.0" < /dev/null
xenlab xtf XL-049-r44 test-pv64-example
xenlab xtf XL-049-r44 test-hvm32-example
xenlab xtf XL-049-r44 test-hvm64-example
xenlab dmesg XL-049-r44
xenlab stop XL-049-r44
xenlab list --running
```

### Decisive lines (verbatim)

1. Compiled `xen-syms-4.22.0` release hypervisor disassembly (`logs/xen44-vpic-disasm.log`) confirming the verifier's predicted mechanism:
   - `vpic_ioport_read()` is inlined into `vpic_intercept_pic_io()`. Before testing `dir` (`%edi`) or taking `_spin_lock`, the handler loads the shared bitfield byte `0x5` of `struct hvm_hw_vpic` (`0x29d(%r14,%r15,8)`, containing `readsel_isr`, `poll`, `auto_eoi`, `rotate_on_auto_eoi`, `special_fully_nested_mode`, `special_mask_mode`, and `is_master`) into `%eax`:
     ```text
     ffff82d0402cdc56:	43 0f b6 84 fe 9d 02 	movzbl 0x29d(%r14,%r15,8),%eax
     ffff82d0402cdc5d:	00 00 
     ffff82d0402cdc5f:	4b 8d 94 e6 d8 02 00 	lea    0x2d8(%r14,%r12,8),%rdx
     ffff82d0402cdc66:	00 
     ffff82d0402cdc67:	85 ff                	test   %edi,%edi
     ffff82d0402cdc69:	0f 85 f9 00 00 00    	jne    ffff82d0402cdd68 <vpic_intercept_pic_io+0x168>
     ```
   - On the read branch (`dir != IOREQ_WRITE`), if `poll` (`0x2`) was set in `%al`, it clears bit 1 of that stale `%eax` value and writes the entire byte back to `0x29d(%r14,%r15,8)` without `_spin_lock`, overwriting any concurrent locked modification to `special_mask_mode` (`0x20`) or other mode bits in the same byte before calling `vpic_intack`:
     ```text
     ffff82d0402cdd68:	a8 02                	test   $0x2,%al
     ffff82d0402cdd6a:	0f 85 70 01 00 00    	jne    ffff82d0402cdee0 <vpic_intercept_pic_io+0x2e0>
     ...
     ffff82d0402cdee0:	83 e0 fd             	and    $0xfffffffd,%eax
     ffff82d0402cdee3:	48 89 0c 24          	mov    %rcx,(%rsp)
     ffff82d0402cdee7:	48 89 d7             	mov    %rdx,%rdi
     ffff82d0402cdeea:	43 88 84 fe 9d 02 00 	mov    %al,0x29d(%r14,%r15,8)
     ffff82d0402cdef1:	00 
     ffff82d0402cdef2:	e8 29 fc ff ff       	call   ffff82d0402cdb20 <vpic_intack>
     ```
   - Meanwhile, the locked OCW3 writer updates `special_mask_mode` in that same byte `0x29d(%r14,%rsi,8)` and immediately recomputes `int_output` via `vpic_update_int_output` before `_spin_unlock`:
     ```text
     ffff82d0402cdf62:	41 0f b6 84 f6 9d 02 	movzbl 0x29d(%r14,%rsi,8),%eax
     ffff82d0402cdf69:	00 00 
     ...
     ffff82d0402cdf79:	41 88 84 f6 9d 02 00 	mov    %al,0x29d(%r14,%rsi,8)
     ffff82d0402cdf80:	00 
     ffff82d0402cdf81:	48 89 d7             	mov    %rdx,%rdi
     ffff82d0402cdf84:	48 89 14 24          	mov    %rdx,(%rsp)
     ffff82d0402cdf88:	e8 b3 fa ff ff       	call   ffff82d0402cda40 <vpic_update_int_output>
     ```
   - In `vpic_intack`, `BUG_ON(irq < 0)` is compiled in and active in the release hypervisor (`cmp $0xffffffff,%eax; je ffff82d0402cdbe0`):
     ```text
     ffff82d0402cdb42:	80 7b 07 00          	cmpb   $0x0,0x7(%rbx)
     ffff82d0402cdb46:	0f 84 a4 00 00 00    	je     ffff82d0402cdbf0 <vpic_intack+0xd0>
     ffff82d0402cdb4c:	48 89 df             	mov    %rbx,%rdi
     ffff82d0402cdb4f:	e8 5c fe ff ff       	call   ffff82d0402cd9b0 <vpic_get_highest_priority_irq>
     ffff82d0402cdb54:	89 c5                	mov    %eax,%ebp
     ffff82d0402cdb56:	83 f8 ff             	cmp    $0xffffffff,%eax
     ffff82d0402cdb59:	0f 84 81 00 00 00    	je     ffff82d0402cdbe0 <vpic_intack+0xc0>
     ```

2. Normal-use check on `XL-049-r44` (`logs/xen44-normal-use.log`):
   ```text
   Combined test results:
   test-pv64-example                        SUCCESS
   ...
   Combined test results:
   test-hvm32-example                       SUCCESS
   ...
   Combined test results:
   test-hvm64-example                       SUCCESS
   ```

3. Defensive remediation summary (no patch written by this lane):
   - Acquire `vpic_lock(vpic)` in `vpic_ioport_read()` before reading or clearing `vpic->poll` (and reading `readsel_isr`/`isr`/`irr`/`imr`), releasing `vpic_lock(vpic)` before returning or factoring an already-locked helper `__vpic_intack_locked(vpic)` so `vpic->poll` and byte 5 are never read-modify-written outside `irq_lock`.

### Evidence tier

- In this lane (`XL-049`): **source review (`r44` and `r43`) + `xen-syms-4.22.0` release binary `objdump` verification + live `xenlab` (`xen44 release`) normal-use XTF baseline (`test-pv64-example`, `test-hvm32-example`, `test-hvm64-example`)**. No new crash-triggering PoC was executed in `XL-049` due to safety-policy refusal on `ai-gateway/gemini/gemini-4-carbon`.
- Earlier published audit proof for the same defect (`duplicate`): live KVM nested Xen release-build reproduction recorded in `/srv/qubes-lab/tracker/proofs/xenproject__xen__kits-2026-12-15/README.md#vpic-poll-race`.
