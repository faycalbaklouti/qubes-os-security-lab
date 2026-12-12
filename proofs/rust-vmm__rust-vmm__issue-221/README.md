# vm-memory lazy-grant tests behind rust-vmm/rust-vmm#221

Native and Miri runs of vm-memory with mocked Xen ioctls; not run on Xen.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`pre-miri-slice-copy.log`](pre-miri-slice-copy.log) | 6182 |
| [`pre-native-slice-copy-segv.log`](pre-native-slice-copy-segv.log) | 2956 |
| [`pre-native-atomic-segv.log`](pre-native-atomic-segv.log) | 2959 |
| [`pre-native-array-guard.log`](pre-native-array-guard.log) | 3512 |
| [`pre-native-unguarded-refs.log`](pre-native-unguarded-refs.log) | 3319 |
| [`post-v2-miri.log`](post-v2-miri.log) | 5554 |
| [`post-v2-vm-memory-all-features.log`](post-v2-vm-memory-all-features.log) | 14029 |
| [`post-v2-vm-memory-no-default.log`](post-v2-vm-memory-no-default.log) | 8288 |
| [`post-v2-virtio-queue.log`](post-v2-virtio-queue.log) | 16868 |
| [`post-v2-clippy-clean.log`](post-v2-clippy-clean.log) | 4177 |
