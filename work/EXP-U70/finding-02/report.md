# finding-02: VIRTIO_F_QUBES_PAYLOAD_POOL can never be negotiated, and the new transport range clears bits 42-61 for every virtio device

**Component:** QubesOS/linux-next `qubes-dev`, commit `79610e6d5ed5` ("virtio, virtio-mmio: support VIRTIO_F_QUBES_PAYLOAD_POOL"), used by `4172ef3beff1` ("drm/virtio: use VIRTIO_F_QUBES_PAYLOAD_POOL for command buffers"); the device side is `qubes-vhost-frontend` `828e430`. Branch tip `3d13cb0c61f3`, frontend tip `2df70bc`.

**Kind:** functional bug in unreleased code. No security effect.

## What breaks

The commit defines the feature as transport bit 62 and raises `VIRTIO_TRANSPORT_F_END` in the UAPI header `include/uapi/linux/virtio_config.h` from 42 to 63. It does not add the bit to `vring_transport_features()` (`drivers/virtio/virtio_ring.c`), whose `switch` keeps only the eight known transport bits and clears every other bit in `[VIRTIO_TRANSPORT_F_START, VIRTIO_TRANSPORT_F_END)`.

The negotiation order at the tip:

1. `virtio_dev_probe()` ANDs the driver's table (which now lists bit 62) with the device's features, then sets every transport-range bit the device offers (`drivers/virtio/virtio.c`, the loop over `VIRTIO_TRANSPORT_F_START..VIRTIO_TRANSPORT_F_END`).
2. `vm_finalize_features()` (`drivers/virtio/virtio_mmio.c`) calls `vring_transport_features()`, which clears bit 62 because it is not in the `switch`, and only then writes the features to the device.
3. `virtio_gpu_init()` tests `virtio_has_feature(vdev, VIRTIO_F_QUBES_PAYLOAD_POOL)`, which is therefore always false, so `virtio_gpu_alloc_cmd_pool()` never runs and the pool registers are never written.

The frontend offers bit 62 (`828e430`) and the guest driver asks for it, but with the published heads the feature is silently dropped and command buffers keep the per-submission grant path the commit message calls the bottleneck.

The range change also affects other devices: bits 42 to 61 are now treated as transport bits and cleared for every virtio device, although several are device bits in the specification, for example virtio-net `DEVICE_STATS` (50), `VQ_NOTF_COAL` (52), `NOTF_COAL` (53), `GUEST_USO4`/`GUEST_USO6`/`HOST_USO` (54-56), `HASH_REPORT` (57), `GUEST_HDRLEN` (59), `RSS` (60), `RSC_EXT` (61), and `VIRTIO_NET_F_STANDBY` is bit 62 itself. `drivers/vdpa/vdpa.c` also derives `VIRTIO_DEVICE_F_MASK` from the same constant, and userspace that includes the UAPI header gets the new value.

## Evidence

Source reading at the tip (the functions and lines are named above). Not run: no published device model offers bit 62 together with a guest that reaches `virtio_gpu_init()` (see the integration notes in SUMMARY.md).

## Fix direction

Add the bit to the `switch` in `vring_transport_features()` and leave `VIRTIO_TRANSPORT_F_END` at 42, or move the feature to a device-specific virtio-gpu bit; either keeps the other devices' bits intact.
