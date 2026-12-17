# VirtIO-GPU payload pool is never turned on with the qubes-dev kernel

The payload pool that the R4.4 development kernel added for virtio-gpu command buffers can never be turned on. Command submission therefore keeps the slow path the pool was meant to replace. The same change also makes the kernel drop twenty feature bits of every other virtio device.

The pool is transport feature bit 62. The change raised the end of the transport range in the UAPI header from 42 to 63. It did not add the new bit to the list of known transport bits in `vring_transport_features()`, and that function clears every transport bit it doesn't know. The virtio-mmio transport calls it after the driver and the device both asked for the bit, and before it writes the result to the device. So the virtio-gpu driver never sees the bit and never writes the pool registers.

Moving the end of the range also clears bits 42 to 61 for every virtio device. Several of those are device bits in the specification, for example the virtio-net bits for USO, hash reporting, RSS and device statistics. Bit 62 itself is the virtio-net standby bit.

A fix can add the bit to the known list and keep the end of the range at 42. Moving the pool to a virtio-gpu device bit would also work.

This was seen by reading the code at `qubes-dev` commit `3d13cb0c61f3`. The frontend at `2df70bc` offers the bit. The code was not run, because no published device model reaches the virtio-gpu probe on Xen yet.

Written with AI assistance: the AI read the code and wrote this note.
