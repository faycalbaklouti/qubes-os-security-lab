# QubesOS/rust-vmm#1: lazy Xen grant memory accesses (rework of 16 Dec 2026)

A process that maps guest memory lazily from Xen grants crashes in six of the ordinary vm-memory operations tested below, because they skip the per-access mapping. The lazy mode is `MmapXenFlags::GRANT | NO_ADVANCE_MAP`. This page holds the tests of the reworked branch: six fix commits, then one tests-only commit, on top of `os-handle` (`f811a5d0`). The final branch head is `f013c2af`, tree `39d6c238565bd47029e57145c600ebc5c8ff3639`.

| | `git diff --shortstat os-handle` |
|---|---|
| Earlier PR head `14af3454` | 4 files changed, 337 insertions(+), 46 deletions(-) |
| This branch | 3 files changed, 185 insertions(+), 38 deletions(-) (fixes +74 -38, tests +111) |

## Live test on real Xen grants

Where: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, KSM off (`KSM run: 0` in the log).

How: a throwaway Fedora 44 qube without network, named `work`, exported 16 contiguous writable grant pages to dom0 with gntalloc. The script is [harness/gnt_export.py](harness/gnt_export.py). In dom0, a small probe mapped them through gntdev with vm-memory and ran one access per process, so a crash ended only that case. Its source is [harness/probe/src/main.rs](harness/probe/src/main.rs). I built the probe three times: against stock `os-handle`, against this branch, and against this branch with the six fix commits reverted. After the writes, the qube reported what had reached its memory. Runner: [harness/run-live.sh](harness/run-live.sh). Full output: [live-run.log](live-run.log).

| Case | stock `os-handle` | branch, fixes reverted | this branch |
|---|---|---|---|
| read the guest's marker (normal use) | ok | ok | ok |
| `write_obj`/`read_obj` across pages (normal use) | ok | ok | ok |
| `copy_to_volatile_slice` into a local buffer | SIGSEGV | SIGSEGV | ok, marker copied |
| `get_host_address(0x100)` | `Ok(0x100)` | `Ok(0x100)` | `Err(HostAddressNotAvailable)` |
| atomic store/load at 0x200 | SIGSEGV, guest sees `00000000` | SIGSEGV, guest sees `00000000` | `0xfeedbeef`, guest sees `efbeedfe` |
| `get_atomic_ref` | SIGSEGV | SIGSEGV | `Err(IOError(Kind(Unsupported)))` |
| `u64` array of 4 at 0xff0 (crosses a page) | SIGSEGV, guest has 16 of 32 bytes | SIGSEGV, guest has 16 of 32 bytes | ok, guest has all 32 bytes |
| empty slice at 0x1000 | panic, `mmap` EINVAL | panic, `mmap` EINVAL | ok, length 0 |
| 16 KiB copy shifted by +16 bytes in the region | SIGSEGV | SIGSEGV | `mismatches=0/16384` |

Not covered: a real vhost-user device backend, because Qubes OS 4.3.2 ships no vhost-user frontend for Xen grants. The PR stays a draft for that reason.

## Unit tests

Six tests in the existing `mmap::xen` test module, using its mocked gntdev ioctls. [unit-arms.log](unit-arms.log) runs each test alone in four setups:

- on `os-handle` plus only the tests commit, every test fails (SIGSEGV, SIGABRT, panic or assertion);
- on the branch, every test passes;
- with one fix commit reverted, that fix's test fails again (commits 2 to 6). Commit 1, the wrapping pointer arithmetic for placeholder addresses, has no observable outside Miri;
- with only the same-region buffer path removed from the copy, the overlapping-copy test fails, so two separate guards alone corrupt overlapping copies.

[per-commit.log](per-commit.log): each of the seven commits passes `cargo test -p vm-memory --all-features` and `--features xen,backend-bitmap` on its own.

## CI commands

[ci-base.log](ci-base.log) and [ci-branch.log](ci-branch.log) run the commands from the repository's `.buildkite` files on both trees (rustc 1.100.1, [harness/ci.sh](harness/ci.sh)). The format check is clean and the test runs pass. Seven other steps already fail on `os-handle` itself: the release build, clippy, rustdoc, the Windows check, the non-xen feature sets, virtio-queue and Miri. The causes are unused imports and an import that only exists with the xen feature. The branch log has the same findings, apart from line numbers. [nonxen-base.log](nonxen-base.log) and [nonxen-branch.log](nonxen-branch.log) add the missing import in a scratch copy. The build then stops at a type mismatch that is also on `os-handle`, so those feature sets couldn't be tested on either tree.

Written with AI assistance: AI models wrote the patch, the tests, the harness and this page, and ran every test listed here. The logs were not checked by hand.
