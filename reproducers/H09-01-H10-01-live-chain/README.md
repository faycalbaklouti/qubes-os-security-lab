# H09-01 + H10-01: combined live-lab PoC

## Bottom line

This directory contains a **real two-stage demonstrator**, tested only in the remote Qubes OS 4.3.2 lab on AWS. It is **not a guest-to-dom0 RCE exploit**.

- **H09-01 works as an information leak:** a compromised qube can receive residual bytes from dom0 userspace memory in QubesDB headers. In the dedicated `h10-lab` qube, a replicated WRITE contained **29 nonzero bytes out of 48 potentially uninitialized tail bytes**.
- **H10-01 works as a bounded kernel lifetime bug:** a guest can free a VBD's `struct xenbus_device` in dom0 while its event-channel bindings still refer to that object. The latest run captured the free followed by **two unbind operations using the exact same freed pointer**.
- **No RCE chain was demonstrated.** H09-01 discloses dom0 **userspace** pointers, not kernel text, kernel heap, direct-map, or SLUB-randomization information. H10-01 provides only fixed-offset atomic counter changes, not a controlled write or an indirect call.

## Final measured result

| Check | Live result | Meaning |
|---|---:|---|
| H09-01 replicated QubesDB frame | `postNUL+pad_nonzero=29/48` | Dom0 userspace residual bytes reached the qube |
| `xenbus_dev_release` | 1 | The target object was freed |
| Matching `__unbind_from_irq` operations | 2 | Both queue bindings later used the freed `xendev` pointer |
| Reclaims of that exact address | 0 | No replacement object was observed in the decisive run |
| Post-free late-EOI acknowledgements on target IRQs | 0 | No post-free generic IRQ/late-EOI acknowledgement path was observed |
| Guest-to-dom0 code execution | **Not demonstrated** | No claim of a shell, controlled PC, arbitrary write, or privilege escalation |

### Pointer identity from the decisive run

```text
release: dev=0xffff888105cb1c50
xendev = dev - 0x50 = 0xffff888105cb1c00

unbind queue 1: xendev=0xffff888105cb1c00, local=246 (582 decimal)
unbind queue 2: xendev=0xffff888105cb1c00, local=247 (583 decimal)
```

The guest-side remote ports were **23 and 25**. The actual dom0 local ports were **582 and 583**. This distinction invalidates earlier upcall counts that used the guest port numbers as a dom0 filter.

## What the high-effort reclaim work found

Several runs used a dedicated read-only test VBD behind a 750 ms device-mapper delay. Read-only direct I/O on other VBDs generated normal dom0 block activity without writing their contents.

The pinned same-CPU run recorded 64 post-free 1 KiB allocations: ELF header buffers and `xen_blkif_alloc_rings` buffers, all shorter than the UAF offsets. The decisive run recorded 332 post-free same-CPU 1 KiB allocations, with requested sizes 544, 576, 616, and 728 bytes. In all of these cases, offsets 960 and 964 are trailing slab padding, not live object fields.

Other investigated ideas did not yield a usable bridge:

- Indirect blkback request descriptors are not guest-controlled `kmalloc-1k` arrays.
- A 1 KiB virtio indirect table cannot place a device-visible descriptor at offset 960; at that size the area is driver unmap metadata or padding.
- XenStore reconnects did produce 1001-byte allocations, but they came from `process_msg -> xenbus_thread`, not the freeing `xenwatch_thread`.
- `xenbus_vprintf` uses a **4096-byte** buffer, not a 1 KiB buffer.
- Repeating one allocation call site does not reroll `CONFIG_RANDOM_KMALLOC_CACHES`; the cache is selected by call-site address and boot seed.

## Files

- `guest_trigger.c` — guest-side VBD in-flight-I/O and state trigger. The default runner uses no auxiliary XenStore spray.
- `dom0_live_test.sh` — dedicated-qube orchestration, disposable delayed VBD, trace setup, analysis, and cleanup.
- `analyze_trace.py` — pointer correlation, local-port extraction, late-EOI ACK count, and reclaim analysis.
- `layout/` — compile-time structure-offset helpers (`Makefile`, `layout.c`, `irq_layout.c`) used to derive the trace offsets.
- `h09-leak-key-lines.txt` — key captured lines from the H09-01 vchan replication leak in `h10-lab` (`postNUL+pad_nonzero=29/48`).
- `h10-decisive-key-lines.txt` — decisive H10-01 summary counts (`TARGET_RELEASE`, `DOM0_LOCAL_PORTS_FROM_UNBIND`, `W2_POINTER_MATCHES`, `POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS`, `RECLAIMS_OF_FREED_ADDRESS`, `POST_FREE_SAME_CPU_1K_ALLOCS`).
- `h10-decisive-raw.txt` — raw `xenbus_dev_release` and matching `__unbind_from_irq` kprobe trace lines plus clean teardown markers.
- `h10-decisive-summary.txt` — full `analyze_trace.py` output from the decisive H10-01 run, including local ports `582`/`583` and same-CPU 1 KiB allocation callers.
- `result.json` — structured machine-readable summary of both live results and the bounded non-RCE classification.
- `CORRECTIONS.md` — earlier claims that were withdrawn or corrected.

## Reproduce

Run only in the isolated AWS lab. The runner expects the dedicated `h10-lab` AppVM and the dom0 console helper. It shuts down only `h10-lab` during cleanup and removes the temporary loop and device-mapper devices.

```bash
# On the AWS host, after staging the files in dom0:
qvm-start --skip-if-running h10-lab
bash /root/h09h10-test.sh
```

Do not run the trigger against a qube's root, home, or other important VBD. The target must be a disposable test VBD.

## Reporting posture

Report H10-01 as a **guest-triggerable dom0 kernel use-after-free with bounded memory-corruption and denial-of-service/integrity risk**. Do not describe it as an RCE exploit without a new, separately verified reclaim-to-control-flow or reclaim-to-controlled-data chain.
