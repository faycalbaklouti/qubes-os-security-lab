# qubes-virtgpu-host, Xen build: replies go through a guest mapping that is already gone

The Xen build of the VirtIO-GPU device server unmaps a guest's ring page before rutabaga writes its reply there. The reply then crashes the server, or it lands in whatever the server mapped at that address in the meantime. This was shown with real Xen grants between two qubes on bare-metal Qubes OS 4.3.2, before and after a prototype fix and with the fix reverted.

| | |
|---|---|
| Project | [QubesOS/qubes-virtgpu-host][project], main at `b81683f9b12d`, unchanged on 18 December 2026 |
| Kind | bug, `[bug:low]`. Not a security issue today, because no system can run this code (see below). |
| Code | `sglist_to_rutabaga_iovecs()` in [`renderer.rs`][renderer], the statement at line 119 |
| Fix state | Not sent. A prototype fix is in `prototype-fix/`. |

## What goes wrong

The server turns the guest's scatter list into raw pointers for rutabaga. Line 119 takes each pointer from a guard that lives only until the end of that statement. With the `xen` feature of vm-memory, dropping the guard unmaps the grant (`munmap` and `IOCTL_GNTDEV_UNMAP_GRANT_REF`). rutabaga's cross-domain context keeps the pointers and writes its replies through them later.

qubes-vhost-frontend maps all guest memory outside the virtqueues this lazy way, so every guest blob takes this path. Any Wayland client in the guest gets there: it creates a cross-domain context and a ring blob, attaches the blob, sends `INIT` and then a query. For `GET_IMAGE_REQUIREMENTS` the reply values come from the guest's request, for example `strides[0]` is four times the width.

Without `xen`, guest memory stays mapped while the server runs.

## Why it isn't a security issue yet

The server's README says "This is NOT used in Qubes YET", and none of the Qubes OS repositories checked has a package of it ([package check](../QubesOS__qubes-virtgpu-host__no-preview-packages/README.md)). The published frontend can't drive the server either: it never offers the backend-request channel that the server needs. That was true of the audited frontend `890f0694` and, by a search of its source, of its newer head `2df70bc8` on 18 December. Once a Xen preview of the device ships with this code, a guest could place values from its own request in unrelated memory of the device server. The kind should then be judged again.

## Results

Each run attaches one granted page as the cross-domain query ring and sends `INIT` and `GET_IMAGE_REQUIREMENTS` for a 64x64 ARGB8888 image. The granting qube stands in for the guest and reads its page back afterwards. The mapping qube runs the server's real `Renderer` over `/dev/xen/gntdev`, set up as qubes-vhost-frontend sets it up.

| Mode | Unmodified server | With the prototype fix |
|---|---|---|
| plain | `SIGSEGV`, exit 139, and the guest page stays empty | exit 0, and the guest reads the reply |
| reuse: an unrelated mapping is made after the attach | the reply lands in the unrelated page, and the guest page stays empty | the unrelated page stays 0, and the guest reads the reply |
| unref: the ring is freed while still attached | `SIGSEGV`, exit 139 | the query fails cleanly, exit 0 |

With the fix reverted, each mode behaves as on the unmodified server.

From [the bare-metal log](logs/live-two-domain-bare-metal.log), unmodified server, then the fix:

```text
RUN: xen-iovec-live-stock mode=reuse remote_domid=238 gref=1177
RESULT: unrelated host anonymous page first_word=256
RESULT: granting domain reads its page: strides[0]=0 size=0
RUN: xen-iovec-live-fixed mode=reuse remote_domid=238 gref=1177
RESULT: unrelated host anonymous page first_word=0
RESULT: granting domain reads its page: strides[0]=256 size=16384
```

## Where it ran

- [Bare metal](logs/live-two-domain-bare-metal.log), 14 Dec 14:16 UTC, KSM off: Qubes OS 4.3.2 with Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), `qubes-core-dom0-4.3.53-1.fc41` and the qube kernel `6.18.66-2.qubes.fc41`. Both PVH qubes use `fedora-44-xfce`. It ran the unmodified server, the fix and the fix reverted, in all three modes.
- [Nested in KVM](logs/live-two-domain-nested.log), 14 Dec 10:57 UTC, KSM on at L0: the same versions, with the unmodified server and the fix.
- Harness on a build host, KSM on: `poc/gntshim.c` stands in for `/dev/xen/gntdev`, without Xen. It ran the unmodified server, the fix and the fix reverted (logs `harness-*.log` and [fix-reverted.log](logs/fix-reverted.log)).

The bare-metal and nested runs give the same results. [build-and-unit-tests.log](logs/build-and-unit-tests.log) shows the three server builds of the bare-metal run and the crate's 9 unit tests, which pass before and after the fix, with and without `--features xen`. Nothing in these results depends on timing or memory use, so KSM doesn't affect them.

## The prototype fix

[`prototype-fix/0001-renderer-keep-guest-memory-mapped-while-rutabaga-use.patch`](prototype-fix/0001-renderer-keep-guest-memory-mapped-while-rutabaga-use.patch) changes only `renderer.rs` (+60, -17). It keeps the guards with the pointers for as long as the resource exists. On `DETACH_BACKING` and `RESOURCE_UNREF` it first detaches the resource from every context that holds a copy of the pointers, and only then drops the guards. It rejects a second `ATTACH_BACKING` on the same resource. It isn't a proposed patch.

## How to run it again

These steps weren't rerun for this page.

1. Check out qubes-virtgpu-host at `b81683f9b12d` as `src/qubes-virtgpu-host`, a copy with the prototype fix applied as `src/vgh-fix`, and a copy with the fix reverted.
2. For each copy, make a Cargo project two folders below the folder that holds `src/`. It takes `poc/Cargo.toml.stock` or `poc/Cargo.toml.fixed` as its `Cargo.toml` (for the reverted copy, change the path in it), `poc/build.rs`, `poc/xen-iovec-live.rs` as `src/main.rs` and `poc/gntalloc_helper.c` in its `src/`. Build with `cargo build --release`.
3. Build `poc/granter.c` with `cc -O2 -o granter granter.c` on a system with the Linux header `xen/gntalloc.h`.
4. Pack the three binaries, `granter` and the shared libraries that `ldd` lists for the binaries as `live-bundle.tar.gz` in a folder of dom0, and set `WDIR` at the top of `poc/dom0-run-bare-metal.sh` to that folder. Then run the script in dom0. It creates two throwaway qubes named `granter` and `mapper`, makes the nine runs and removes the qubes.

The harness runs need no Xen. Build `poc/xen-iovec-gntshim.rs` the same way and `poc/gntshim.c` as a shared library, then start the binary with `LD_PRELOAD` set to it and `FAKE_GUESTMEM` set as `gntshim.c` describes. `HARNESS_REUSE=1` or `HARNESS_UNREF=1` selects the other two modes.

## Not tested

- The real frontend. It can't drive the server yet, so the runs use the server's `Renderer` directly over real grants.
- A real Wayland compositor and a real GPU.
- A first attempt with one qube that granted a page to itself and mapped it back crashed that qube's own kernel on the next `fork()` ([log](logs/live-single-qube-first-attempt.log), which ends where the qube died). The server never maps its own grants, so the runs moved to two qubes, and the cause of that crash wasn't looked into.

## Files

- `logs/live-two-domain-bare-metal.log`: the bare-metal run, three arms and three modes.
- `logs/live-two-domain-nested.log`: the run nested in KVM, unmodified and fixed.
- `logs/live-single-qube-first-attempt.log`: the dropped single-qube attempt.
- `logs/build-and-unit-tests.log`: the builds and unit tests for the bare-metal run.
- `logs/cleanup-check.log`: both throwaway qubes and the working folder were gone after the bare-metal run.
- `logs/harness-*.log` and `logs/fix-reverted.log`: the harness runs. `fix-reverted.log` also has the reverted arms of the rutabaga and virglrenderer findings of the same audit.
- `poc/`: the programs and the two dom0 scripts.
- `prototype-fix/`: the prototype fix that ran in these tests.

The logs are unchanged apart from these replacements: lab host names became "lab host", "bare-metal host 2" and "nested dom0". The two qubes of each run are named `granter` and `mapper` by their role, and the qube name of the dropped attempt is `test-qube`. Working folders of the audit became `<work>`, and the names of the audit and of its verification pass became "audit" and "verifier". The dom0 script of the bare-metal run, `poc/dom0-run-bare-metal.sh`, was removed with its working folder after the run. The verification session record supplied the full script. [preview-packages-check.log](../QubesOS__qubes-virtgpu-host__no-preview-packages/logs/preview-packages-check.log) calls the single-qube log `live-xen-gntdev-nested.log`, its name during the audit after the same replacements.

The [audit notes](../../docs/audits/exp-u35-2026-12-14.md) cover the other findings.

[project]: https://github.com/QubesOS/qubes-virtgpu-host
[renderer]: https://github.com/QubesOS/qubes-virtgpu-host/blob/b81683f9b12d2e6aa3713da060af6aea92660d7b/vhost-device-gpu/src/renderer.rs#L104-L124

Models used: finding and harness runs by Claude Fable 5.2 and Claude Opus 5.5, with parts by Gemini 4 Neon and Gemini 4 Carbon, nested run and prototype fix by Claude Opus 5.5, bare-metal verification by Gemini 4 Carbon and Gemini 4 Neon, review by Claude Opus 5.5, this page by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
