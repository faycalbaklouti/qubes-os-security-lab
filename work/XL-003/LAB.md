# XL-003 lab results: X44-0011-02, X44-0020-01, V-002-01

All three leads behave as the verifier predicted on the Qubes OS R4.4 hypervisor as shipped (xen-hypervisor 4.22.0-1.18.fc41, release build). Each was run in three separate boots of a nested lab that this lane started and removed. The same code is in r43 (Xen 4.19.6), but r43 wasn't run here.

## Setup shared by the three entries

| | |
|---|---|
| Where | Private nested Qubes OS R4.4 VM on the lab host `aws` (KVM with nested VMX; `CPU Vendor: Intel, Family 6 (0x6), Model 173 (0xad), Stepping 1`), started by this lane under /srv/e2e/XL-003: 8 vCPUs, 16 GiB, emulated VT-d with interrupt remapping, e1000e passed through to sys-net and qemu-xhci to sys-usb. Disk: this lane's qcow2 overlay on the stopped PERF-855-BEN disk (Qubes-devel.202612061907 install), which was only read, as the backing file. |
| Versions | `rpm -q xen-hypervisor`: `xen-hypervisor-4.22.0-1.18.fc41.x86_64`. Serial banner: `Xen version 4.22.0 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Tue Dec  8 00:00:00 UTC 2026`. `xl info`: `xen_version : 4.22.0`, `nr_cpus : 8`, `xen_commandline : placeholder console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`. dom0 and qube kernel `6.18.68-1.qubes.34.fc41.x86_64`. Serial: `IRQ limits: 24 GSI, 1640 MSI/MSI-X`, `Intel VT-d Interrupt Remapping enabled.` |
| KSM | aws host: `/sys/kernel/mm/ksm/run` = 0, and the lab VM runs with `mem-merge=off`. Lab dom0: `/sys/kernel/mm/ksm/run` = 0 (`dom0_ksm_run=0` in every log header). aws2 builds only (KSM on there; no test ran on it). |
| Boots | aws boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`. Lab dom0 boot_id: run1 `722eb38e-1788-4e6c-bfc3-056affd81eb0`, run2 `4b2211e3-6cd2-4555-af1d-4499dcf85475`, run3 `0acc5d7b-7748-4470-80ec-7427a0bc9d54`. |
| Tests | XTF `453490d` with this lane's tests `xl003-pae-l3` (hvm32pae, run as PVH) and `xl003-msileak` (pv64), built on aws2 with XTF's own flags (`-Wall -Wextra -Werror`). Sources: scripts/xtf-tests/. dom0 scripts: scripts/dom0/ (checksums in SHA256SUMS). Lab scripts: scripts/lab/. |
| Order per boot | `run-boot.sh <run>` in the lab dom0: normal use, PAE test, map_pirq control, lead, second lead, second control, then the sys-net check; then the lab is powered off. Logs: logs/run1, logs/run2, logs/run3 (the dom0 logs and that boot's serial log `com1-boot.log`); host-side transcripts in logs/*.stream. |
| Normal use | Each boot, before the tests: `vault` started, `qvm-run` printed `normal use: vault kernel 6.18.68-1.qubes.34.fc41.x86_64 up 25.99 s` (run1; 38.05 s in run2, 36.98 s in run3) and exited 0, then `vault` shut down. Each test also has its own normal path, given in its entry. |

Commands:

```
# on aws: one full cycle (capacity check, boot, run-boot.sh in dom0, fetch logs, power off)
bash /srv/e2e/XL-003/scripts/run-lab.sh run2
# in the lab dom0 (files in /root/xl003)
bash /root/xl003/run-boot.sh run1
bash /root/xl003/run-pae.sh TAG                                  # X44-0020-01, V-002-01
bash /root/xl003/run-msileak.sh TAG LABEL sys-usb PIRQ CALLS     # X44-0011-02
bash /root/xl003/sysnet-after.sh TAG sys-usb PIRQ                # X44-0011-02, effect on sys-net
```

## LAB X44-0020-01: reproduced

For a 32-bit PAE guest, `compat_poll()` makes Xen walk the guest page tables for the linear address 0x100000000, and the walker reads PDPT slot 4, one past the four slots PAE has. When the PDPT sits in the last 32 bytes of its page, slot 4 is the first 8 bytes of the next machine frame, and Xen reads it.

Test `xl003-pae-l3`: a 32-bit PAE XTF guest run as a PVH domain (`type = "pvh"`, 32 MiB, 1 vCPU, HAP). It maps linear page 0xfffff000 to one of its own pages, whose last 4 bytes hold a valid, idle event-channel port. It then calls `SCHEDOP_poll` with `ports = 0xfffffffc`, `nr_ports = 2`, `timeout = 1`. Xen reads the first port at 0xfffffffc and the second at 0x100000000, because `__copy_from_guest_offset()` adds in 64-bit arithmetic. The call is made twice, and only the slot changes between the two calls. The first time the slot is empty. The second time it holds a PDPTE (present bit only) that points at the test's own page tables, which lead to a page full of 0x7fffffff, an invalid port. On a correct walker the slot can't matter: a 32-bit linear address wraps to 0, where XTF maps nothing.

- Arm A1: CR3 0x124000, PDPT at page offset 0, slot 4 at 0x124020 (same page).
- Arm A2: CR3 0x122fe0, PDPT in the last 32 bytes of gfn 0x122, slot 4 at 0x123000, the first 8 bytes of the next page. The test first made gfns 0x122-0x123 one order-1 allocation (`XENMEM_decrease_reservation`, then `XENMEM_populate_physmap`, both order 1). That way the two frames are machine-contiguous, and the read past the end of the page lands in the test's own frame.

Decisive lines, test console (run1; run2, run3 and the smoke run on the run1 boot printed the same lines):

```
Environment: HVM 32bit (PAE 3 levels)
port 3, pdpt gfn 0x124, pair gfns 0x122-0x123 (one order-1 allocation), marker 0x120001
normal path below 4 GiB: poll -> -22, exchange -> -22
A1 poll, slot 4, same page: cr3 0x124000, slot at 00124020: empty -> -14, set -> -22: Xen used the slot
A2 poll, slot 4, next page: cr3 0x122fe0, slot at 00123000: empty -> -14, set -> -22: Xen used the slot
```

With the slot empty the walk stops there and the poll returns -14 (-EFAULT). With the slot set it returns -22 (-EINVAL). That is the error for port 0x7fffffff, a value Xen could only have read by following slot 4 to the test's page. Normal path: the same two ports read from a buffer below 4 GiB give -22, as expected. Xen console: `xl dmesg` after each run printed no lines for the test domain (release build, and nothing on this path logs).

| Run | dom0 boot_id | A1 empty / set | A2 empty / set | Test result |
|---|---|---|---|---|
| run1 | 722eb38e | -14 / -22 | -14 / -22 | `Test result: FAILURE` (the defect shows) |
| run2 | 4b2211e3 | -14 / -22 | -14 / -22 | `Test result: FAILURE` |
| run3 | 0acc5d7b | -14 / -22 | -14 / -22 | `Test result: FAILURE` |

Evidence tier: live run of the shipped release hypervisor in a nested Qubes OS R4.4 VM (KVM, Intel VMX). The observation is the hypercall result, with no instrumentation in Xen. The test steers the out-of-range reads into its own memory on purpose, and it doesn't try to read a frame the domain doesn't own. So this run shows Xen reading 8 bytes past the PDPT's page. It doesn't show what happens when the next frame belongs to another domain or is missing from Xen's direct map: no host crash and no cross-domain read were shown. AMD hardware wasn't run (the lab CPU is Intel; the walk after the vmexit is common code). Neither was r43.

To test a fix: install the fixed hypervisor in a lab dom0 that has these files in /root/xl003, reboot, then run `bash /root/xl003/run-pae.sh fix`. After a fix, every arm prints `no difference` and the test ends with `Success: no slot beyond the 4 PAE entries made a difference` and `Test result: SUCCESS`.

## LAB V-002-01: reproduced

For a 32-bit PAE guest, `compat_memory_op(XENMEM_exchange)` reads extent `i` at `extent_start + 4 * i` in 64-bit arithmetic. That reaches PDPT slots past 3, up to slot 19, including a slot in the next machine frame.

The same binary, arms B1-B3: `XENMEM_exchange` with extent orders 0 for `in` and `out`, `nr_exchanged = S`, `nr_extents = S + 1`, `extent_start = B` for both lists, `domid = DOMID_SELF`. The compat layer reads one pfn from each list at B + 4S. Through the slot that pfn is 0x7fffffff, and the native exchange rejects it with -EINVAL.

- B1: S 0x40000000, B 0. Address 0x100000000, slot 4 (0x124020).
- B2: S 0xfffffe00, B 0xfffffff0. Address 0x4fffff7f0, slot 19 (0x124098). S stays more than 507 below 2^32, so `end_extent` doesn't wrap in the compat loop (COMPAT_ARG_XLAT_SIZE 8192 gives 507 extents per chunk).
- B3: as B2 with CR3 0x122fe0. Slot 19 is then at 0x123078, 0x78 bytes into the next frame of the order-1 pair.

Decisive lines, test console (run1; run2 and run3 printed the same lines):

```
normal path below 4 GiB: poll -> -22, exchange -> -22
B1 exchange, slot 4, same page: cr3 0x124000, slot at 00124020: empty -> -14, set -> -22: Xen used the slot
B2 exchange, slot 19, same page: cr3 0x124000, slot at 00124098: empty -> -14, set -> -22: Xen used the slot
B3 exchange, slot 19, next page: cr3 0x122fe0, slot at 00123078: empty -> -14, set -> -22: Xen used the slot
5 arms changed with the slot, 0 didn't
Fail: Xen used 5 PDPT slots beyond the 4 PAE entries
Test result: FAILURE
```

Normal path: the same exchange with its one pfn (0x7fffffff) in a buffer below 4 GiB gives -22.

| Run | B1 empty / set | B2 empty / set | B3 empty / set |
|---|---|---|---|
| run1 | -14 / -22 | -14 / -22 | -14 / -22 |
| run2 | -14 / -22 | -14 / -22 | -14 / -22 |
| run3 | -14 / -22 | -14 / -22 | -14 / -22 |

Evidence tier: the same as X44-0020-01, from the same runs. To test a fix, run the same command; after a fix, B1-B3 print `no difference`. X44-0066-01 (lane XF44-0066, the same `guest_l3_table_offset()` macro) is covered by these runs too.

## LAB X44-0011-02: reproduced

A device-model domain can make Xen allocate host MSI IRQs that are never freed. `PHYSDEVOP_map_pirq` (type MSI, index -1) on a pirq that is already mapped on its target returns 0. The IRQ that `allocate_and_map_msi_pirq()` created for the call stays allocated, also after the calling domain is destroyed. Once the pool (1640 MSI IRQs on this lab) is empty, other qubes can't set up MSI or MSI-X: after a restart, sys-net's network card gets no interrupts.

Test `xl003-msileak`: a PV64 XTF domain, started paused. dom0 then runs `set_target.py <test domid> <sys-usb domid>`, which calls `xc_domain_set_target()`, the call libxl makes for a qube's stub domain. With it, the test domain has the privilege of sys-usb's stub domain (`xsm_map_domain_pirq(XSM_DM_PRIV, d)` allows `current->domain->target == d` under the dummy XSM policy Qubes builds). The test then makes N calls of `PHYSDEVOP_map_pirq { domid = sys-usb, type = MAP_PIRQ_TYPE_MSI, index = -1, pirq = P }` and counts the results. P comes from the debug-key `i` dump: pirq 20 is sys-usb's INTx pirq, bound to host IRQ 20 (sys-usb's bound pirqs in every run: `20 53 54 55`). The control uses pirq 5, which isn't bound on sys-usb.

Per boot, each step in a new test domain that is destroyed when it finishes: (1) control, pirq 5, 4096 calls; (2) lead, pirq 20, 4096 calls; (3) lead again, 256 calls; (4) control again, 256 calls; (5) every qube but sys-usb shut down, then the lead again with 512 calls; then sys-net started.

Decisive lines, test consoles (run1):

```
target d3, pirq 5, 4096 calls
RESULT rc -19: 4096 calls, first at call 1
target d3, pirq 20, 4096 calls
RESULT rc 0: 1570 calls, first at call 1
RESULT rc -22: 2526 calls, first at call 1571
target d3, pirq 20, 256 calls
RESULT rc 0: 1 calls, first at call 1
RESULT rc -22: 255 calls, first at call 2
target d3, pirq 5, 256 calls
RESULT rc -22: 256 calls, first at call 1
```

| Run | (1) control, pirq 5 | (2) lead, pirq 20 | (3) lead again | (4) control again | (5) lead after shutdown |
|---|---|---|---|---|---|
| run1 | 4096 × -19 | 1570 × 0, then -22 from call 1571 | 1 × 0, then 255 × -22 | 256 × -22 | 5 × 0, then 507 × -22 |
| run2 | 4096 × -19 | 1570 × 0, then -22 from call 1571 | 256 × -22 | 1 × -19, then 255 × -22 | 6 × 0, then 506 × -22 |
| run3 | 4096 × -19 | 1570 × 0, then -22 from call 1571 | 256 × -22 | 256 × -22 | 6 × 0, then 506 × -22 |

What the counts show:

- The normal failure path frees its IRQ. The control's 4096 calls (more than the pool holds) all gave -19 (-ENODEV, no such device on sys-usb), and the lead after it still got 1570.
- The lead's 1570 successes mapped nothing. The test saw `map.pirq` unchanged on every call, and the `i` dump line for IRQ 20 is the same before and after the lead runs (run1: `(XEN)    IRQ:  20 vec:3a IO-APIC-level   status=030 aff:{1}/{1} in-flight=0 d0: 20(---),d3: 20(-M-)`).
- The IRQs those calls allocated stayed allocated after that test domain was destroyed. The next domains got at most one IRQ, and the control, which first gave -19, now gives -22: Xen can't create an IRQ, so `allocate_and_map_msi_pirq()` fails before it looks for a device.
- One IRQ showed up free in run1's step 3 and run2's step 4, and the shutdown in step 5 freed 5 IRQs in run1 and 6 in run2 and run3. Probably the same single IRQ, which something else in the lab frees and allocates again from time to time. That is an inference; I didn't check which IRQ it is.

Effect on sys-net, run1 (run2 and run3 the same). Before the shutdown, sys-net (d1) had its e1000e on MSI-X:

```
(XEN)    IRQ:  41 vec:91 PCI-MSI/-X      status=030 aff:{1}/{1} in-flight=0 d1: 55(-M-)
(XEN)    IRQ:  42 vec:a3 PCI-MSI/-X      status=030 aff:{3}/{3} in-flight=0 d1: 54(-M-)
(XEN)    IRQ:  43 vec:28 PCI-MSI/-X      status=030 aff:{3}/{3} in-flight=0 d1: 53(-M-)
```

The shutdown freed those IRQs, and the step-5 test domain took them (`RESULT rc 0: 5 calls`). `qvm-start sys-net` then exited 0, but its stub domain couldn't map MSI-X, and Xen held only the INTx line for the new sys-net (d15):

```
[2026-12-21 08:26:20] [00:05.0] msi_msix_setup: Error: Mapping of MSI-X (err: 22, vec: 0x24, entry 0x0)
(XEN)    IRQ:  23 vec:84 IO-APIC-level   status=030 aff:{2}/{2} in-flight=0 d0: 23(---),d15: 23(-M-)
ens5             DOWN           52:54:00:12:34:56 <NO-CARRIER,BROADCAST,MULTICAST,UP>
 69:          0          0 PCI-MSIX-0000:00:05.0   0-edge      ens5-rx-0
```

The stub domain log has 15 such `Mapping of MSI-X (err: 22 ...)` lines in each run. Inside sys-net the three MSI-X vectors count 0 interrupts, and `ens5` stays `NO-CARRIER`.

Xen console: the calls print nothing. The "already mapped" message in `map_domain_pirq()` is a `dprintk`, which is empty in release builds (`xen/include/xen/lib.h`).

Normal use: `vault` started, ran a command and shut down before the test, on each boot; the control run is the hypercall's normal failure path.

Evidence tier: live run of the shipped release hypervisor in a nested Qubes OS R4.4 VM, with real passthrough qubes (sys-usb, sys-net) and emulated VT-d. The stub-domain position belongs to an XTF PV domain that got it through the same domctl libxl uses. No real linux-stubdom was changed to make the call, but the privilege check (`current->domain->target == d`) is the same. The effect is a denial of service on the host's MSI pool until the next reboot; no access to another domain's memory.

To test a fix (for example Xen with upstream `3b5ad9efd286`, "x86/irq: Return -EEXIST from map_domain_pirq()"): boot the fixed hypervisor in a lab dom0 with these files and run `bash /root/xl003/run-boot.sh fix`. Expected after a fix, going by the upstream commit message as the verifier quotes it (not run here): the lead gets -17 (-EEXIST) on every call, the second control still gets -19, and sys-net comes back with MSI-X.
