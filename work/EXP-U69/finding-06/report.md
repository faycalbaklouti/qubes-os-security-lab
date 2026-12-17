# xen/privcmd: ioeventfd registration indexes past its single ioreq page [bug:low]

A privcmd user can register up to 4,096 vCPUs for one ioeventfd, but the kernel maps only the first page of the ioreq area, which holds 128 entries. An event for a higher vCPU number makes `ioeventfd_interrupt()` read and write past that page. The caller is a privileged user of `/dev/xen/privcmd` in the same domain, typically a device-model backend, so this is a robustness bug in that domain's kernel.

Qubes OS kernels don't build this code. The ioeventfd support (`CONFIG_XEN_PRIVCMD_EVENTFD`) depends on `CONFIG_XEN_VIRTIO`, which `config-qubes` turns off because under a PV dom0 it behaves like the forced-grant mode. The R4.4 virtio work that would turn it on is reviewed separately.

## Where it is

Linux 6.18.68 `drivers/xen/privcmd.c` (the same code in 7.3.9):

- `privcmd_ioeventfd_assign()` accepts `vcpus` from 1 to 4096.
- `alloc_ioreq()` sets `kioreq->ioreq` to `page_to_virt(pages[0])`, the first page only, and finds the area with `find_vma()`, which can return a mapping that starts above the given address.
- `ioeventfd_interrupt()` uses `&kioreq->ioreq[port->vcpu]`.

## What a fix has to do

Limit `vcpus` to the entries that fit in the mapped ioreq area (or map every page it covers), look the area up with `vma_lookup()` and check that it is a privcmd mapping with populated pages. No patch was written for this note.

Written with AI assistance: Gemini 4 Neon found the bounds gap by source review, and Claude Opus 5.5 re-read the code and the Qubes kernel configuration and wrote this note. Nothing was run.
