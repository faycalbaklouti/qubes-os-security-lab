# Corrections to the earlier analysis

Later checks disproved five claims in the live demonstrator's earlier logs and notes. The [README](README.md) incorporates all five corrections. Two concern W1, the notes' term for the post-free increment of the device's event counter.

## 1. Post-free upcall counts were not valid W1 evidence

Earlier logs mistook the frontend XenStore `event-channel` values, the guest's remote port numbers, for dom0's local ports.

The decisive check showed:

```text
GUEST_REMOTE_PORTS p0=23 p1=25
DOM0 local ports from the two unbinds: 582 and 583
```

So the earlier statements that 2,151 to 8,426 target-port upcalls proved repeated post-free `atomic_inc(&dev->events)` execution are retracted. Those counts included an unrelated dom0 event channel.

## 2. W1 is not an unbounded increment primitive

The late-EOI path keeps `info->is_active` set and masks the port. The blkback worker that could clear that state stopped before the free. The decisive run observed zero post-free `lateeoi_ack_dynirq` events on the two target IRQs.

So the earlier descriptions of an attacker-controlled, unbounded `+1` primitive are retracted. The evidence supports only a bounded counter change at a fixed offset.

## 3. XenStore error-buffer size

An earlier reclaim hypothesis referred to a 1024-byte `xenbus_vprintf` buffer. The actual `PRINTF_BUFFER_SIZE` is 4096, so that allocation is not in `kmalloc-1k`.

## 4. Container-of arithmetic

`struct device dev` is at offset `0x50` in `struct xenbus_device`. The correct calculation is:

```text
xendev = dev - 0x50
```

An earlier analyzer used addition and missed both matching unbinds. Subtraction confirmed both matches.

## 5. Outcome label

The work is a combined information-leak and kernel use-after-free demonstrator. It is **not** a demonstrated guest-to-dom0 code-execution chain. Do not use earlier wording suggesting otherwise in advisories or reports.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
