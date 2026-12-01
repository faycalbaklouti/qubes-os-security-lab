# Corrections to earlier analysis

## 1. Post-free upcall counts were not valid W1 evidence

Earlier logs used the frontend XenStore `event-channel` values as if they were dom0's local event-channel ports. They are the guest's remote port numbers.

The decisive check showed:

```text
GUEST_REMOTE_PORTS p0=23 p1=25
DOM0 local ports from the two unbinds: 582 and 583
```

Therefore the earlier statements that 2,151–8,426 target-port upcalls proved repeated post-free `atomic_inc(&dev->events)` execution are **retracted**. Those counts included an unrelated dom0 event channel.

## 2. W1 is not an unbounded increment primitive

The late-EOI path keeps `info->is_active` set and masks the port. The blkback worker that could clear that state has been stopped before the free. The decisive run observed **zero** post-free `lateeoi_ack_dynirq` events on the two target IRQs.

Accordingly, earlier descriptions of an attacker-controlled, unbounded `+1` primitive are **retracted**. The supportable statement is bounded fixed-offset counter modification, with zero late-EOI acknowledgements observed in the decisive run.

## 3. XenStore error-buffer size

An earlier reclaim hypothesis referred to a 1024-byte `xenbus_vprintf` buffer. The actual `PRINTF_BUFFER_SIZE` is **4096**, so that allocation is not in `kmalloc-1k`.

## 4. Container-of arithmetic

`struct device dev` is at offset `0x50` in `struct xenbus_device`. The correct calculation is:

```text
xendev = dev - 0x50
```

An earlier analyzer used addition and initially missed the two matching unbinds. Reanalysis with subtraction confirmed both matches.

## 5. Outcome label

The work is a combined information-leak and kernel-UAF demonstrator. It is **not** a demonstrated guest-to-dom0 RCE chain. Earlier language suggesting otherwise must not be used in an advisory or report.
