# QubesDB leak and `xen-blkback` use-after-free: combined live-lab demonstrator

This two-stage demonstrator shows how a compromised qube can trigger two dom0 bugs. H09-01 is a QubesDB header that carries leftover dom0 memory, and H10-01 is a use-after-free in the block backend of the dom0 kernel. It ran only in the remote Qubes OS 4.3.2 test lab. It is **not a guest-to-dom0 code-execution exploit**.

 `qubes-db` 4.3.4 fixes the QubesDB leak, as its [advisory](../../advisories/02-outside-threat-model-worth-fixing/18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md) says. [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt) ships the fix for the use-after-free as XSA-544, and its [advisory](../../advisories/01-in-qubes-threat-model-qsb/01-HIGH-dom0-kernel-xen-blkback-uaf.md) has the details.

## Findings

H09-01 leaks leftover bytes from dom0 userspace memory to a compromised qube through QubesDB headers. In the dedicated `h10-lab` qube, a replicated WRITE contained **29 nonzero bytes out of 48 potentially uninitialized tail bytes**.

H10-01 is a bounded kernel lifetime bug. A guest can free the `struct xenbus_device` of a VBD in dom0 while its event-channel bindings still refer to that object. The latest run captured the free, followed by **two unbind operations using the exact same freed pointer**.

**No code-execution chain was demonstrated.** H09-01 discloses dom0 **userspace** pointers, not kernel text, kernel heap, direct-map or SLUB-randomization information. H10-01 gives only fixed-offset atomic counter changes, not a controlled write or an indirect call.

## Measurements

| Check | Live result |
|---|---|
| H09-01 replicated QubesDB frame | `postNUL+pad_nonzero=29/48`: dom0 userspace leftovers reached the qube |
| `xenbus_dev_release` | 1: the target object was freed |
| Matching `__unbind_from_irq` operations | 2: both queue bindings later used the freed `xendev` pointer |
| Reclaims of that exact address | 0: no replacement object was observed in the decisive run |
| Post-free late-EOI acknowledgements on target IRQs | 0: no post-free generic IRQ or late-EOI acknowledgement path was observed |
| Guest-to-dom0 code execution | **Not demonstrated**: no claim of a shell, controlled PC, arbitrary write or privilege escalation |

### Pointer identity from the decisive run

```text
release: dev=0xffff888105cb1c50
xendev = dev - 0x50 = 0xffff888105cb1c00

unbind queue 1: xendev=0xffff888105cb1c00, local=246 (582 decimal)
unbind queue 2: xendev=0xffff888105cb1c00, local=247 (583 decimal)
```

The guest remote ports were **23 and 25**; the dom0 local ports were **582 and 583**. Earlier upcall counts are invalid because they used guest port numbers to filter dom0 events (see the [corrections](CORRECTIONS.md)).

## Reclaim results

None of the attempts to place a new object at the freed address gave a usable bridge from the use-after-free to live object fields.

<details><summary>Allocations seen after the free, and the ideas that did not work</summary>

Several runs used a dedicated read-only test VBD behind a 750 ms device-mapper delay. Read-only direct I/O on other VBDs generated normal dom0 block activity.

The pinned same-CPU run recorded 64 post-free 1 KiB allocations: ELF header buffers and `xen_blkif_alloc_rings` buffers, all shorter than the UAF offsets. The decisive run recorded 332 post-free same-CPU 1 KiB allocations, with requested sizes 544, 576, 616, and 728 bytes. In every case, offsets 960 and 964 are trailing slab padding, not live object fields.

Other unsuccessful approaches:

- Indirect blkback request descriptors are not guest-controlled `kmalloc-1k` arrays.
- A 1 KiB virtio indirect table cannot place a device-visible descriptor at offset 960; at that size the area is driver unmap metadata or padding.
- XenStore reconnects did produce 1001-byte allocations, but they came from `process_msg -> xenbus_thread`, not the freeing `xenwatch_thread`.
- `xenbus_vprintf` uses a **4096-byte** buffer, not a 1 KiB buffer.
- Repeating one allocation call site does not reroll `CONFIG_RANDOM_KMALLOC_CACHES`; the cache is selected by call-site address and boot seed.

</details>

## Files

| File | What it holds |
|---|---|
| `guest_trigger.c` | Guest-side trigger for in-flight VBD I/O and state changes. The default runner uses no extra XenStore spray. |
| `dom0_live_test.sh` | dom0 runner: the dedicated qube, a throwaway delayed VBD, trace setup, analysis and cleanup |
| `analyze_trace.py` | Pointer correlation, local-port extraction, late-EOI ACK count and reclaim analysis |
| `layout/` | Compile-time helpers for structure offsets (`Makefile`, `layout.c`, `irq_layout.c`), used to derive the trace offsets |
| `h09-leak-key-lines.txt` | Key captured lines from the H09-01 vchan replication leak in `h10-lab` (`postNUL+pad_nonzero=29/48`) |
| `h10-decisive-key-lines.txt` | Summary counts from the decisive H10-01 run |
| `h10-decisive-raw.txt` | Raw kprobe trace lines for `xenbus_dev_release` and the matching `__unbind_from_irq`, plus clean teardown markers |
| `h10-decisive-summary.txt` | Full `analyze_trace.py` output of the decisive H10-01 run, with local ports `582`/`583` and the callers of same-CPU 1 KiB allocations |
| `result.json` | Machine-readable summary of both live results and of their bounded classification, with no code execution |
| `CORRECTIONS.md` | Withdrawn or corrected claims |

The counts in `h10-decisive-key-lines.txt` are `TARGET_RELEASE`, `DOM0_LOCAL_PORTS_FROM_UNBIND`, `W2_POINTER_MATCHES`, `POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS`, `RECLAIMS_OF_FREED_ADDRESS` and `POST_FREE_SAME_CPU_1K_ALLOCS`.

## Reproduce

Run it only in an isolated test lab. The runner expects the dedicated `h10-lab` AppVM and the dom0 console helper. During cleanup it shuts down only `h10-lab`, and it removes the temporary loop and device-mapper devices.

```bash
# On the AWS host, after staging the files in dom0:
qvm-start --skip-if-running h10-lab
bash /root/h09h10-test.sh
```

Do not run the trigger against a qube's root, home or other important VBD. The target must be a disposable test VBD.

## Reporting limits

Report H10-01 as a **guest-triggerable dom0 kernel use-after-free with bounded memory-corruption and denial-of-service/integrity risk**. Don't describe it as a code-execution exploit without a new, separately verified reclaim-to-control-flow or reclaim-to-controlled-data chain.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
