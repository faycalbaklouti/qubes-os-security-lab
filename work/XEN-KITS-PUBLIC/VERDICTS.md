# XEN-KITS-PUBLIC: verdict per held Xen kit

Final, 2026-12-15, Claude Opus 5.5 (this session; the writer gate fell back from Claude Fable 5.2). It replaces
draft 1 (Claude Fable 5.2, 09:46 UTC). Two verdicts changed against the judge notes of 14 Dec, with the reasons
given below: ioreq (security, not an ordinary bug) and vcpu-time (possible security, reported as such).

## Sources

Read at xen.git staging `3ddf525d3708` (15 Dec 2026, still the head at 10:35 UTC):

- `SUPPORT.md`: x86/HVM domU "Supported"; `xl` "Supported"; "Linux device model stubdomains ... Supported, with
  caveats. Any issue in the stubdomain affecting only the guest it is servicing or itself will not be regarded a
  security issue"; "Device Model Stub Domains ... Supported, with caveats"; "EXPERT and DEBUG Kconfig options are
  not security supported".
- `AGENTS.md` (commit `16f1eff127`, 7 Dec 2026, addressed to AI assistants). Section 5.1, three steps: who can
  trigger it, is the feature security supported, does the effect cross a privilege boundary; "If steps 1 to 3 all
  say yes, or you cannot rule one of them out, treat it as a security issue." Step 1 lists "the privileges of a
  device-model or stub domain over its target domain" as an ordinary bug. Where `AGENTS.md` and `SUPPORT.md`
  disagree, `SUPPORT.md` wins (lines 8-22). Rule 1 (lines 26-29): "A possible security issue goes to
  `security@xenproject.org` first, and nowhere else." Line 286: "This applies even when you are not sure."
- The security policy (https://xenproject.org/developers/security-policy/): discoverers report "by email to
  security (at) xenproject (dot) org"; an embargo is negotiated only "If the vulnerability is not already public",
  and the discoverer's date is honoured.
- XSA-276 (2018, ioreq server page life cycle): "A compromised DM stubdomain may cause Xen to crash ... Privilege
  escalation as well as information leaks cannot be ruled out." XSA-238 (2017, DMOP): "Malicious or buggy stub
  domain kernels ... can mount a denial of service attack which, if successful, can affect the whole system."

Trees: the live runs of this lane used staging `e1b61f9f54f7` (14 Dec). Between it and `3ddf525d3708` only
`x86_emulate.c`, `xmalloc_tlsf.c` and two other unrelated files changed. Between the audited `fd1959f8f6f5` and
`3ddf525d3708` the only change to the files of these bugs is two lines of XSM hooks in `common/domain.c`
(`94873e1406`), outside the code involved. Staging `217b999d4264` (15 Dec, with that day's XSA fixes) changes none of
the functions involved (only `arch/x86/domain.c` after the cited lines and `common/memory.c` above
`prepare_ring_for_helper()`).

Stable branches, compared by source on 15 Dec against `217b999d4264` (heads stable-4.17 `8c9ebf3f31`, 4.18
`f1e71090c5`, 4.19 `43da705865`, 4.20 `539665a2a2`, 4.21 `2e40b1f2c8`, 4.22 `1d52afd7ca`; stable-4.17 is security
supported until 2027-12-12): the vPIC, ioreq and libxl code is the same on stable-4.17 to 4.22; `stime2tsc()` and
`scale_delta()` are the same on 4.22, and 4.17 to 4.21 have older versions with the same unchecked shift; the
time-area code is the same on 4.18 to 4.22 and absent from 4.17. This replaces the earlier note based on the refs of
11 Dec, which covered 4.19 to 4.22 only.

## Result

| Kit | Verdict under Xen's policy | Shown on a release build | New item |
|---|---|---|---|
| XKe2e2-xen-01-vpic-poll-lock | security: a guest crashes the host | yes, `e1b61f9f54f7` and `fd1959f8f6f5` | XEN-KITS-vpic |
| EXP-U19-ver-02-stime2tsc-saturate-rfc | security: a guest livelocks a host CPU | yes, `e1b61f9f54f7` (PV guest, single-shot timer) | XEN-KITS-stime2tsc |
| EXP-U19-ver-01-ioreq-alloc-pages-rfc | security (disputed step 1): a compromised stub domain frees its target's page while it stays mapped | yes, `e1b61f9f54f7` and `fd1959f8f6f5` | XEN-KITS-ioreq |
| XKe2e2-xen-02-vcpu-time-remote-update | possible security: write through a stale mapping; host crash shown on debug builds only | no (debug only) | none: Xen published it as XSA-552 (15 Dec) |
| EXP-U29-xen-libxl-disk-eject | possible security: regression of the XSA-175 fix; the shown crash hits only the guest's own `xl` monitor | yes, `fd1959f8f6f5` tools | XEN-KITS-libxl-eject |
| XKe2e2-xen-03-gnttab-eperm | not security: debug-build `ASSERT()` only | - | none, stays held |
| XKe2e2-xen-xen-hvm-mtrr-save | not security: effect stays inside the guest | - | none, stays held |
| XKe2e2-xen-xen-hypfs-path-buffer | not security: control domain only | - | none, stays held |
| XKe2e2-xen-xen-libxl-qmp-early-reply | not security as shown: the QMP peer was in dom0 | - | none, stays held |
| XKe2e2-xen-xen-vchan-socket-proxy-eagain | not security: no effect across a domain boundary shown | - | none, stays held |

All five reports are patchless bug reports (Stefano Stabellini, xen-devel 15 Dec 01:30 +0100, archive msg01088):
what breaks and for whom, a short reproducer, where the bug is, and what a fix has to do, in words. The route
(xen-devel with security@ in Cc, as the brief says, or security@ alone saying the finding is public, which is the
user's second option and Xen's `AGENTS.md` rule 1) is decided in `PLAN.md` and its council round.

## Security kits

### XKe2e2-xen-01-vpic-poll-lock: security

- Attacker: the kernel of an x86 HVM guest with two vCPUs. One vCPU toggles special mask mode with OCW3 writes,
  the other issues poll commands and reads the master PIC. No device model or toolstack help.
- Boundary: guest to hypervisor. Xen reaches `BUG_ON(irq < 0)` in `vpic_intack()` and panics: the host and every
  domain on it stop.
- Precondition: an HVM guest (PVH and PV have no emulated PIC) with an ISA interrupt source; the test uses the
  emulated 16550 UART (`serial = "pty"`) and the PIT.
- Shown: release build of unmodified staging `e1b61f9f54f7`, Xen nested under KVM (aws3, 15 Dec 10:50 UTC):
  `Xen BUG at arch/x86/hvm/vpic.c:169`, `Panic on CPU 3`, within about 20 s of the race starting. Same on
  `fd1959f8f6f5`, 2 of 2 runs (lane XK-e2e2, tracker proof `proofs/xen__staging-rfc-e2e-2026-12-12/`). A prototype
  that tests and clears `poll` under the vPIC lock ran the same test without a crash (result in SUMMARY.md).
- Xen's steps: 1 yes ("several vCPUs racing each other"), 2 yes (x86/HVM domU Supported; code from `00a70f44a68c`,
  2006, in every release), 3 yes ("a reachable `BUG()`").
- Where: `xen/arch/x86/hvm/vpic.c`, `vpic_ioport_read()` clears the `poll` bitfield without the vPIC lock. The bit
  shares a byte with `special_mask_mode`, `auto_eoi` and the other mode bits that `vpic_ioport_write()` changes
  under the lock, so a racing OCW3 write can be undone and `int_output` no longer matches the PIC state.

### EXP-U19-ver-02-stime2tsc-saturate-rfc: security

- Attacker: the kernel of any PV, PVH or HVM guest. It calls `VCPUOP_set_singleshot_timer` with a timeout just
  over 2^62 ns in the future (the exponent depends on the TSC frequency; 2^62 at 2.7 GHz). The Viridian synthetic
  timers and the vLAPIC TSC-deadline MSR reach the same conversion.
- Boundary: guest to hypervisor. The host CPU that holds the timer livelocks: it never schedules again, so every
  vCPU that runs there stops (including dom0's, which hung dom0 in wave 1).
- Precondition: Xen uses the TSC-deadline timer, its default on CPUs that have one (`tdt`, `apic.c`).
- Shown: release build of unmodified staging `e1b61f9f54f7`, nested under KVM with "TSC deadline timer enabled"
  (aws3, 10:50 UTC): a probe guest pinned to the same CPU completed in 1 s before the timer was set and did not run
  at all in 40 s after it; Xen's `d` key showed that CPU in `__do_softirq()` from the idle loop. With a prototype
  that saturates the conversion, the probe completed in 2 s and the CPU was idle. The Viridian entry gave a host
  soft lockup on `fd1959f8f6f5` (tracker proof `proofs/xenproject__xen__viridian-stimer-overflow/`).
- Xen's steps: 1 yes (a hypercall every guest has), 2 yes (TSC-deadline use since `fd1291a826`, 2010; unclamped
  single-shot timer since `eb1a565927`, 2007), 3 yes ("a livelock").
- Where: `xen/arch/x86/time.c`, `stime2tsc()` hands the delta to `scale_delta()`, which shifts it left and drops
  the high bits. `reprogram_timer()` (`apic.c`) writes the wrapped value to `MSR_IA32_TSC_DEADLINE`. A deadline in
  the past fires at once; `__do_softirq()` always runs `TIMER_SOFTIRQ` (bit 0) first, so `TIME_CALIBRATE_SOFTIRQ`
  and `SCHEDULE_SOFTIRQ` never run, the per-CPU stamp never moves and the same past deadline is written again.
  `do_set_timer_op()` clamps such timeouts; `VCPUOP_set_singleshot_timer` does not.
- Related: our RFC of 12 Dec (archive msg00923, no reply) clamps only the Viridian entry.

### EXP-U19-ver-01-ioreq-alloc-pages-rfc: security, step 1 disputed

- Attacker: whoever controls the device model of an HVM guest when it runs in a stub domain (the default for HVM
  qubes in Qubes OS). It issues `XEN_DMOP_get_ioreq_server_info` (which maps the legacy ioreq page from a guest
  frame) and then `XENMEM_acquire_resource` for the same server.
- Boundary: stub domain to hypervisor and other domains. Xen drops the allocation reference of the target's page
  while the target's p2m still maps it, so the page returns to the heap and can be handed to another domain or to
  Xen while the target keeps access to it.
- Precondition: control of the device model (a compromised QEMU in the stub domain). Without it both calls are
  refused.
- Shown: release build of unmodified staging `e1b61f9f54f7` (aws4, 10:00 UTC): the acquire call returns `-EPERM`,
  the target's page count drops from 32752 to 32751 and GFN 0xfeff0 still reads as RAM; Xen stays up. Same on
  `fd1959f8f6f5` (tracker proof `proofs/xenproject__xen__ioreq-alloc-pages-free-gfn/`). With a prototype that
  undoes only what this call allocated, the count stays at 32752 (aws3, 10:50 UTC). Not shown: reuse of the
  freed page while it is still mapped.
- Xen's steps: step 1 of `AGENTS.md` calls a trigger needing device-model privileges an ordinary bug. Against
  that: `SUPPORT.md` lists device model stub domains as "Supported, with caveats" and excludes only effects on
  "the guest it is servicing or itself"; this effect reaches the heap. XSA-276 was issued for this attacker and
  this code. `AGENTS.md` yields to `SUPPORT.md` and says "If in doubt, treat it as one". Step 2 yes (code from
  `6e387461ed`, Xen 4.11), step 3 yes (a page freed while a mapping of it remains, section 5.2).
- The report states the precondition in its first lines and leaves the classification to Xen's security team.
- Where: `xen/common/ioreq.c`, `ioreq_server_alloc_pages()` calls `ioreq_server_free_mfn(s, false)` on any error,
  including the `-EPERM` that `ioreq_server_alloc_mfn()` returns for a page mapped from a guest frame.
- Not a duplicate of our "x86/ioreq: prevent mapping freed page into guest P2M" (msg00877, the
  `hvm_add_ioreq_gfn()` path, qubes-issues#11325) or of Jan Beulich's "ioreq: avoid insufficiently set up
  servers" (`fefe9682f9`).

### XKe2e2-xen-02-vcpu-time-remote-update: possible security

- Attacker: the kernel of an HVM guest with two vCPUs. vCPU 1 registers and unregisters its secondary time area
  by guest physical address; vCPU 0 keeps registering a handle-based time area for vCPU 1, which makes Xen update
  vCPU 1's areas from vCPU 0.
- Boundary: guest to hypervisor. Xen writes 32 bytes of time data through vCPU 1's mapping after that vCPU
  unmapped it and Xen dropped the page's references.
- Precondition: two vCPUs and Xen 4.18 or later (`c2e285ea0e6d`).
- Shown: debug build of `fd1959f8f6f5`: `FATAL PAGE FAULT` in `update_secondary_system_time()`, 2 of 2 runs
  (lane XK-e2e2). Release builds of `e1b61f9f54f7` (aws3) and `fd1959f8f6f5`: no fault and no late write found in
  2 x 200,000 iterations. The test can miss a late write that lands before the guest clears the page.
- Xen's steps: 1 yes, 2 yes. Step 3: the crash needs a `DEBUG` build (not security supported); on a release build
  the stale pointer is a directmap address, so the write lands in a page Xen holds no reference to. If the guest
  frees that page inside the window, the write corrupts memory that may then belong to another domain or to Xen.
  That was not shown, and it can't be ruled out, so section 5.1 says to treat it as a security issue ("a page
  freed while a mapping of it remains, use after free", section 5.2).
- Under our own claim bar the report claims only the debug-build crash and the code path, and says in its first
  lines that no release-build effect was shown.
- Update, 15 Dec 21:30 UTC: Xen published this race as XSA-552 v1 (xenbits 19:21 UTC, xen-devel msg01167, "x86:
  race between update and replacement of a vCPU's time area"), with the fix in staging `0f55dac2b9` and
  `63ff34b475`. Its impact text: "A malicious guest may be able to crash Xen ... Privilege escalation and
  information leaks cannot be ruled out." That agrees with the verdict above. No report goes out for it: the
  XEN-KITS-vcpu-time text is withdrawn and gets no queue item.
- Where: `xen/arch/x86/time.c`, `update_secondary_system_time()` reads `v->arch.time_guest_area.map` of a vCPU
  that is not `current` without the domain lock; `unmap_guest_area()` (`common/domain.c`) clears the pointer under
  that lock, then unmaps the page and drops its reference after unlocking.

### EXP-U29-xen-libxl-disk-eject: possible security

- Attacker: the kernel of an HVM guest that has a CD-ROM drive and is managed by `xl`. It writes `eject` to its own
  frontend node `device/vbd/<devid>/eject`, optionally after rewriting `device/vbd/<devid>/backend`, which it owns.
- Boundary: guest to the toolstack in dom0. `xl`'s monitor process for that domain dies with `SIGSEGV`; the eject
  event it receives carries a backend domid and backend type parsed from the guest's own node.
- Precondition: `xl` manages the domain (it calls `libxl_evenable_disk_eject()` for removable disks). Neither
  libvirt's libxl driver nor Qubes OS's qubesd calls it, so default Qubes OS is not affected.
- Shown: staging `fd1959f8f6f5` tools (same `libxl_disk.c` at `3ddf525d3708`), real `xl create` of an HVM guest
  with a CD-ROM, three arms: stock and reverted `xl[...]: segfault at 0`, patched alive (lane EXP-U29-ver, run on
  Gemini 4 Neon; tracker proof `proofs/xenproject__xen__libxl-disk-eject-libxl-path/`). Cross-family check by this
  lane (Claude Opus 5.5, source only, 15 Dec): `libxl_evenable_disk_eject()` reads `backend` and `dev` from the
  frontend path (`libxl_disk.c:107-113`); the frontend has no `dev` node, so `vdev` is NULL and `xl` passes the
  event to `libxl_cdrom_insert()`, which calls `strcmp(disk->vdev, ...)` (`libxl_disk.c:1012`). This lane did not
  re-run it live.
- Xen's steps: 1 yes (guest writes its own xenstore nodes), 2 yes (`xl` Supported; since `43a858403e9d`, Xen 4.11,
  through 4.22). Step 3: the crash shown hits only the process that manages the attacker's own domain. But the fix
  for XSA-175 (`e4dccc73a36f`) moved this exact read to the toolstack-owned `/libxl` path because a guest-chosen
  backend pointer let guests "confuse and/or deny service to management facilities", and `43a858403e9d` moved it
  back. A guest that writes `dev` before `xl` enables the event (it unpauses the domain first, `xl_vmcontrol.c`
  lines 1030 and 1065) passes the NULL check, and libxl then acts on a backend domid the guest chose. That path
  wasn't run; it can't be ruled out.
- Where: `tools/libs/light/libxl_disk.c`, `libxl_evenable_disk_eject()` builds `be_ptr_path` and the `dev` read
  with `libxl__domain_device_frontend_path()` instead of `libxl__domain_device_libxl_path()`.

## Kits that are not security issues: they stay held

The user stopped new non-security submissions on 14 Dec, and our reply to Jan Beulich (msg01030) promised not to
send the other non-security Xen fixes until the project decides. These five stay in the tracker with their proofs.

- XKe2e2-xen-03-gnttab-eperm. Attacker: an HVM or PVH guest passing a `p2m_mmio_direct` frame to
  `GNTTABOP_copy`. Boundary: guest to hypervisor, but only a debug build stops (on `ASSERT_UNREACHABLE()` in
  `get_paged_frame()`); a release build returns `GNTST_bad_page`. Step 1: "A guest-reachable `ASSERT()` that only
  fires in a debug build falls here". Shown on `fd1959f8f6f5`.
- XKe2e2-xen-xen-hvm-mtrr-save. No attacker: save and restore of an HVM guest turns variable MTRRs 1-7 into copies
  of range 0. Step 3: the effect stays inside the guest. Shown on `fd1959f8f6f5` with `xl save`/`xl restore`.
- XKe2e2-xen-xen-hypfs-path-buffer. Two threads in the control domain reading hypfs at once get each other's node
  or `-ENOENT`; the hypercall needs `XSM_PRIV`. Step 1: the control domain is trusted.
- XKe2e2-xen-xen-libxl-qmp-early-reply. As tested, a fake QMP server in dom0 sent a reply before its command; the
  libxl user trips `assert(!ev->tx_buf)` or takes it as the next command's reply. Step 1: a dom0 device model is
  trusted. The stub domain case (QMP through vchan-socket-proxy) was not run; if it shows the same abort in a
  long-running libxl user such as libvirtd, this verdict has to be redone (follow-up, not this lane).
- XKe2e2-xen-xen-vchan-socket-proxy-eagain. A second local reader on the proxy's socket makes `read()` return
  `EAGAIN`, after which the proxy passes a negative size on and aborts. The trigger is local to dom0; no effect
  across a domain boundary was shown.
