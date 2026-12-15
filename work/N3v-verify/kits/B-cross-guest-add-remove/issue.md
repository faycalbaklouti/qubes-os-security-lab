### Qubes OS release
Not in a release. `QubesOS/qubes-vhost-frontend` `xenbus` at 890f069 (virtio-gpu preview, in development).

### Brief summary
One guest can stop the daemon from adding or removing devices for every other guest. Connected devices kept working in every test. The cause is the single `guests` mutex, which `add_device` (`src/frontend.rs:68`) holds across `XenDevice::new`.

### Steps to reproduce
1. Guest-paced wait (one device). During setup, leave the frontend in `Initialising` and rewrite `state` every 3 s. `wait_state` (`src/xs.rs:80-100`) restarts its 10 s timeout on each watch event while `guests` is held.
2. Lock order (two devices). Add a second device while the guest does MMIO on its first. `io_event` takes `xec` then `xfm` (`src/guest.rs:139-140`). `XenMmio::new` takes `xfm` then `xec` (`src/mmio.rs:113-115`).
3. Poisoning (two devices). Panic the guest's I/O thread through one device, as in the other report, while its second device is still being added.

### Expected behavior
One guest can't delay or block device add and remove for other guests.

### Actual behavior
1. After 25 s, the guest's add hadn't returned, add for a second guest hadn't started, and remove for a third hadn't returned. 10 s after the guest stopped writing, its add failed with `XBStateTimeout` and the other two completed.
2. Deadlock every time with a forced interleaving, and in 3 of 6 free-running runs (up to 40 adds each). Remove for another guest then never returns.
3. `XenMmio::new` panics at `src/mmio.rs:113` with `guests` held. After that, every `add_device` panics at `src/frontend.rs:68` and every `remove_device` at `:77` (`PoisonError`).

Add and remove stay stuck until the daemon restarts (case 1: until the guest stops writing).

### Additional information
A possible fix is to not hold `guests` across `XenDevice::new` and to take `xec` and `xfm` in one order.

Tested only in a harness (the real crate under `cargo test`, with `/dev/xen/*`, xenstored and the backend faked), not on Xen. The kernel patches the daemon needs aren't public. Tests, shim and logs: <EVIDENCE_URL>

Written with AI assistance.
