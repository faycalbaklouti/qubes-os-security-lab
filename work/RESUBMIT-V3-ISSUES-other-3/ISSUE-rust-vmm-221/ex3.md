<!-- source: https://github.com/rust-vmm/rust-vmm/issues/133 -->
# virtio-queue: verification: prevent loop in load and store methods

Kani needs to iterate through VolatileSlices in the load and store methods mentioned in \[1\]. To handle this, we would need to unroll a loop. However, Kani doesn’t support unrolling a specific loop, it only allows setting a global unroll count \[2\]. Setting all loops to unroll once leads to problems, e.g., the execution gets stuck in infinite unrolling. For now, we’ve disabled the `verify_add_used()` proof (see [rust-vmm/vm-virtio#371](https://github.com/rust-vmm/vm-virtio/pull/371)), but this should ideally be addressed with a proper fix later.

\[1\] [rust-vmm/vm-memory@66b9427](https://github.com/rust-vmm/vm-memory/commit/66b9427e5b9ca6523e763363fec82480eb21e313)
\[2\] [https://model-checking.github.io/kani/tutorial-loop-unwinding.html](https://model-checking.github.io/kani/tutorial-loop-unwinding.html)
