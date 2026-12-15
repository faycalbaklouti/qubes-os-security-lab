# rutabaga_gfx cross-domain: three guest commands that hang or crash the host-side device process

A guest that talks to rutabaga's cross-domain (Wayland) context can make the host-side process spin forever and grow without limit (a command with `cmd_size = 0`), panic it (a ring blob with no memory entries), or block it forever on context destroy (a second `INIT`). All three are in rutabaga_gfx 0.1.85, which QubesOS/qubes-virtgpu-host pins, and are unchanged on magma-gpu/rutabaga_gfx main 5b1daf8.

These are availability bugs, not security claims. The first one affects the host process (one core at 100 % and memory growth of about 700 MB per second); the other two only stop the guest's own device thread. In Qubes the device server is unreleased, so no Qubes user is affected; other rutabaga users with cross-domain enabled (crosvm, libkrun) have the same code. Found by fuzzing the server's command loop and confirmed with a small program that drives the server's real `Renderer`.

## Result

`poc/xdomain.rs` drives qubes-virtgpu-host's `Renderer` (b81683f) with one `SUBMIT_3D` buffer per case and a 5 s watchdog. Stock is crates.io rutabaga_gfx 0.1.85; fixed is 0.1.85 plus the three patches; reverted is the fixed tree with all three `git revert`ed.

| Case | Stock 0.1.85 | Fixed | Fix reverted |
|---|---|---|---|
| `POLL` with `cmd_size = 0` | still running after 5 s, +4.99 s CPU | `Err(InvalidCommandSize(0))` at once | still running, +5.00 s CPU |
| `GET_IMAGE_REQUIREMENTS` with `cmd_size = 0` | still running, RSS 4.5 MB -> 3.7 GB in 5 s | `Err(InvalidCommandSize(0))` | still running, RSS -> 3.4 GB |
| query ring blob with zero memory entries | panic `common.rs:158:59 index out of bounds`, exit 101 | `Err(InvalidIovec)` | same panic, exit 101 |
| second `INIT` with a live Wayland channel, then `CTX_DESTROY` | second `INIT` accepted; destroy still blocked after 5 s | second `INIT` rejected (`InvalidCrossDomainState`); destroy returns in 2 ms | destroy still blocked |
| control: `GET_IMAGE_REQUIREMENTS` with `cmd_size = 24` | `Ok` | `Ok` | |

<details><summary>Stock vs fixed, verbatim (logs/xdomain-pinned-stock-vs-fixed.log)</summary>

```
host=build-host boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636 ksm_run=1 date=2026-12-14T11:02:26Z
qubes-virtgpu-host=b81683f9b12d rutabaga_gfx stock=crates.io 0.1.85, fixed=0.1.85 + 3 commits in src/rutabaga_gfx-0.1.85-hard (72d31df)
$ xdomain-stock control
RESULT control: GET_IMAGE_REQUIREMENTS cmd_size=24: submit returned after 0.000s: Ok(())
exit=0
$ xdomain-stock poll0
RESULT POLL with cmd_size=0: call still running after 5s; process CPU +4.99s; RSS 4376 KiB -> 4452 KiB
exit=0
$ xdomain-stock reqs0
RESULT GET_IMAGE_REQUIREMENTS with cmd_size=0: call still running after 5s; process CPU +4.99s; RSS 4576 KiB -> 3732576 KiB
exit=0
$ xdomain-stock emptyring
thread 'main' (4162476) panicked at rutabaga_gfx-0.1.85/src/cross_domain/common.rs:158:59:
index out of bounds: the len is 0 but the index is 0
note: run with `RUST_BACKTRACE=1` environment variable to display a backtrace
RESULT 
exit=101
$ xdomain-stock reinit
second CROSS_DOMAIN_CMD_INIT on the same context: Ok(())
RESULT reinit: destroy_context returned after 0.000s: Ok(())
exit=0
$ xdomain-fixed control
RESULT control: GET_IMAGE_REQUIREMENTS cmd_size=24: submit returned after 0.000s: Ok(())
exit=0
$ xdomain-fixed poll0
RESULT POLL with cmd_size=0: submit returned after 0.000s: Err("ErrRutabaga(InvalidCommandSize(0))")
exit=0
$ xdomain-fixed reqs0
RESULT GET_IMAGE_REQUIREMENTS with cmd_size=0: submit returned after 0.000s: Err("ErrRutabaga(InvalidCommandSize(0))")
exit=0
$ xdomain-fixed emptyring
RESULT query ring blob created with zero memory entries: submit returned after 0.000s: Err("ErrRutabaga(InvalidIovec)")
exit=0
$ xdomain-fixed reinit
second CROSS_DOMAIN_CMD_INIT on the same context: Err("ErrRutabaga(InvalidCrossDomainState)")
RESULT reinit: destroy_context returned after 0.000s: Ok(())
exit=0

# repeated INIT with a live Wayland channel (fake compositor socket)
$ xdomain-stock control
RESULT control: GET_IMAGE_REQUIREMENTS cmd_size=24: submit returned after 0.000s: Ok(())
exit=0
$ xdomain-stock reinit
first CROSS_DOMAIN_CMD_INIT opened a Wayland channel (worker thread running)
second CROSS_DOMAIN_CMD_INIT on the same context: Ok(())
RESULT reinit: CTX_DESTROY after a second INIT: call still running after 5s; process CPU +0.00s; RSS 4756 KiB -> 4772 KiB
exit=0
$ xdomain-fixed control
RESULT control: GET_IMAGE_REQUIREMENTS cmd_size=24: submit returned after 0.000s: Ok(())
exit=0
$ xdomain-fixed reinit
first CROSS_DOMAIN_CMD_INIT opened a Wayland channel (worker thread running)
second CROSS_DOMAIN_CMD_INIT on the same context: Err("ErrRutabaga(InvalidCrossDomainState)")
RESULT reinit: destroy_context returned after 0.002s: Ok(())
exit=0
```

</details>

<details><summary>Fix reverted, verbatim (from logs/third-arm-revert.log)</summary>

```
## findings 02-04 rutabaga fixes reverted (rerun with the path fixed)
  poll0     fixed        : RESULT POLL with cmd_size=0: submit returned after 0.000s: Err("ErrRutabaga(InvalidCommandSize(0))") | exit=0
  poll0     fix reverted : RESULT POLL with cmd_size=0: call still running after 5s; process CPU +5.00s; RSS 4484 KiB -> 4560 KiB | exit=0
  reqs0     fixed        : RESULT GET_IMAGE_REQUIREMENTS with cmd_size=0: submit returned after 0.000s: Err("ErrRutabaga(InvalidCommandSize(0))") | exit=0
  reqs0     fix reverted : RESULT GET_IMAGE_REQUIREMENTS with cmd_size=0: call still running after 5s; process CPU +4.99s; RSS 4572 KiB -> 3425356 KiB | exit=0
  emptyring fixed        : RESULT query ring blob created with zero memory entries: submit returned after 0.000s: Err("ErrRutabaga(InvalidIovec)") | exit=0
  emptyring fix reverted : thread 'main' (838498) panicked at ./tmp/arm3/rutabaga-revert/src/cross_domain/common.rs:158:59: | index out of bounds: the len is 0 but the index is 0 | exit=101
  reinit    fixed        : RESULT reinit: destroy_context returned after 0.000s: Ok(()) | exit=0
  reinit    fix reverted : RESULT reinit: CTX_DESTROY after a second INIT: call still running after 5s; process CPU +0.00s; RSS 4664 KiB -> 4696 KiB | exit=0
```

</details>

## Why it happens

`CrossDomainContext::submit_cmd` loops over the command buffer and advances with `commands.get_mut(hdr.cmd_size as usize..)` (`context.rs:734`); `cmd_size` is only checked exactly for `INIT`, so 0 never advances, and `GET_IMAGE_REQUIREMENTS` adds a table entry on every pass. `write_to_ring` indexes `iovecs[0]` (`common.rs:158`) although a guest blob may have no entries, and copies 8 bytes into `[0..8]` of a slice it doesn't check (`common.rs:205-207`, found by reading only). `initialize()` replaces existing state, so the first worker thread keeps waiting on the old job queue and `Drop` joins it forever (`context.rs:806`).

## The fixes

| Patch | Change |
|---|---|
| `patch/0001-cross_domain-reject-a-command-smaller-than-its-heade.patch` | reject a command whose `cmd_size` is smaller than the header (+6) |
| `patch/0002-cross_domain-don-t-index-an-empty-ring-iovec-list-or.patch` | `iovecs.first()` with `InvalidIovec`; check the event slice length (+5 -1) |
| `patch/0003-cross_domain-initialize-a-context-only-once.patch` | reject `INIT` when the context already has state (+6) |

They apply to 0.1.85 and to magma-gpu/rutabaga_gfx main 5b1daf8 (`git apply --check`).

Must keep working, checked: a well-formed `GET_IMAGE_REQUIREMENTS` (the control case); the fuzzer's cross-domain coverage with a fake Wayland peer (`INIT` with and without a channel, `SEND`, `RECEIVE`, `READ`, `WRITE`, `POLL`), which ran for hours on the fixed build without new artifacts. Remaining hardening that the patches don't address: the image-requirements table has no size limit, so many valid queries still grow it slowly.

## Fuzzer reproducers

Target: qubes-virtgpu-host's real `VhostUserBackend::handle_event()` on a fake guest's control queue (`poc/fuzz_device.rs`, cargo-fuzz with ASan). Stock = server b81683f + rutabaga 0.1.85; hardened = the server with its own fixes plus these patches.

| Reproducer | Stock | Hardened |
|---|---|---|
| `poc/t1-rutabaga-cmdsize0-hang.bin` | libFuzzer timeout | runs in 6 ms |
| `poc/t1-rutabaga-empty-ring.bin` (`-runs=3`) | rutabaga's `cross domain` thread panics at `common.rs:158` | runs in 14 ms |
| `poc/t1-rutabaga-reinit-hang.bin` (`FUZZ_WL=1`) | timeout with patches 0001+0002 only | runs in 6 ms with all three |

## Environment

Ubuntu build host, no GPU, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`, KSM on, 14 Dec 2026. qubes-virtgpu-host b81683f9b12d2e6aa3713da060af6aea92660d7b, rutabaga_gfx 0.1.85 from crates.io (also checked: 0.1.90 spins on `cmd_size = 0` and panics on the empty ring at `common.rs:159`, `logs/xdomain-stock-rutabaga-0.1.90.log`; that log's first line says 0.1.85 by mistake, the panic path shows the 0.1.90 crate). Build: `cargo build --release` of `poc/xdomain.rs` with `poc/Cargo.toml.stock` or `poc/Cargo.toml.fixed`; run `./xdomain-stock <case>` with `control`, `poll0`, `reqs0`, `emptyring`, `reinit`.

Not covered: a real Wayland compositor and a real guest (the published Qubes frontend can't run the server yet).
