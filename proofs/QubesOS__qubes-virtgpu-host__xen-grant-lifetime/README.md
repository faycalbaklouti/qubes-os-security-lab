# qubes-virtgpu-host, Xen build: ring replies can go through a guest mapping that is already gone

The Xen build of the VirtIO-GPU device server can unmap a guest's ring page while a Wayland cross-domain context still writes its replies there. The reply then crashes the server or lands in whatever the server mapped at that address in the meantime.

Before upstream commit `20d5660e3291`, this happened on every ring attachment. The 14 December runs showed it on `b81683f9b12d` with real Xen grants between two qubes on bare-metal Qubes OS 4.3.2. On 21 December, a harness showed that on main at `5b5ebc7c0740` three guest commands still unmap a ring page that a context holds: unref, detach-backing and a second attach-backing.

The server isn't packaged or used in Qubes OS yet, so no user is affected today. This page stays in our tracker until a Xen preview package ships the server and a live two-domain run confirms the three commands on that code.

| | |
|---|---|
| Project | [QubesOS/qubes-virtgpu-host][project]: audited at `b81683f9b12d`, checked again at `5b5ebc7c0740`, main on 21 December 2026 |
| Kind | `[bug:low]`, tracker only. Not a security issue today, because no Qubes OS package ships the server. |
| Code on main | the unref, detach-backing and attach-backing handlers in [`renderer.rs`][renderer-main] |
| Upstream fix | [`20d5660e3291`][upstream-fix] keeps the mappings while the resource exists. The three commands are still open. |
| Our fix | Not sent. `prototype-fix/` targets `b81683f9b12d`. |

## What goes wrong

The server turns the guest's scatter list into raw pointers for rutabaga_gfx and takes each pointer from a guard. With the `xen` feature of vm-memory, dropping a guard unmaps the grant. The drop calls `munmap` and `IOCTL_GNTDEV_UNMAP_GRANT_REF`. qubes-vhost-frontend maps all guest memory outside the virtqueues as lazy grant mappings, so every guest blob gets such guards. Without `xen`, guest memory stays mapped while the server runs.

When the guest attaches a blob, the cross-domain context copies the pointers and later writes replies through them. For `GET_IMAGE_REQUIREMENTS` the reply values come from the guest's request, for example `strides[0]` is four times the width.

On `b81683f9b12d`, a guard lived only until the end of the statement that took its pointer. That was line 119 of `sglist_to_rutabaga_iovecs()` in [`renderer.rs`][renderer]. So the ring page was gone before the first reply. Any Wayland client in the guest got there: it creates a cross-domain context and a ring blob, attaches the blob, sends `INIT` and then a query.

Since `20d5660e3291`, the server keeps the guards on the resource until one of three guest commands drops them:

| Guest command | What happens to the guards |
|---|---|
| `RESOURCE_UNREF` | dropped with the resource |
| `RESOURCE_DETACH_BACKING` | cleared |
| a second `RESOURCE_ATTACH_BACKING` | replaced by new ones |

Neither the server nor rutabaga_gfx detaches the blob from its contexts in these three, so the next reply on that ring writes through a stale pointer. The Linux guest driver detaches a buffer from its context when the guest closes the handle, before the unref, so an ordinary guest doesn't take this path. A qube whose kernel skips the detach does. By the source, the three commands work with the default capset, cross-domain only, and with `-c drm,cross-domain` from the README.

## Why it isn't a security issue yet

The server's README still says "This is NOT used in Qubes YET", and now adds that the server will be in the upcoming technical preview of VirtIO-GPU support. Package checks on 14 and 18 December found no package of it in the Qubes OS repositories they covered ([package check](../QubesOS__qubes-virtgpu-host__no-preview-packages/README.md)).

The frontend is no longer part of the reason. The published qubes-vhost-frontend never offers the backend-request channel. That holds for the audited `890f0694` and, by its source, for its newer head `2df70bc8` on 18 December. The server needed that channel until [`c1a7709aeaa1`][optional-backend] made it optional, so by the source the two can now run together on Xen.

In the README's Xen setup the server runs in dom0. Once a Xen preview ships with this code, a qube whose kernel skips the detach could crash the server. It could also make the server write a reply, with values from the qube's request, into whatever the server has mapped at that address since. That would be memory corruption in a dom0 process caused by a qube, which is inside the Qubes threat model. So the kind will be judged again then.

## Results on main, 21 December

The harness used the server's real `Renderer` at `5b5ebc7c0740` with its pinned dependencies. `poc/gntshim.c` stood in for `/dev/xen/gntdev`, so no Xen, frontend or guest kernel took part. Each run attaches one granted 4 KiB page as the query ring of a cross-domain context and sends `INIT`. It then takes one step and asks `GET_IMAGE_REQUIREMENTS` about a 64x64 ARGB8888 image. With reuse, the harness makes an unrelated mapping after the step.

| Step | No reuse | Reuse |
|---|---|---|
| none (control) | exit 0, and the guest page gets the reply | same; unrelated page stays 0 |
| unref, detach-backing or a second attach-backing | `SIGSEGV` in the freed page, exit 139 | exit 0, but the reply lands in the unrelated page and the guest page stays empty |
| context detach, then unref | the query fails cleanly, exit 0 | same; unrelated page stays 0 |

After a second attach-backing with reuse, the new ring page stays empty too. The control shows that `20d5660e3291` fixed the 14 December case. The last row follows the Linux driver's order.

From [the harness log](logs/5b5ebc7-harness.log), unref while attached, with reuse:

```text
=== RUN mode=unref reuse=1
[gntshim] mmap grant ref=9 len=4096 -> va=0x7e0277b3e000
[gntshim] munmap va=0x7e0277b3e000 len=4096
[gntshim] UNMAP_GRANT_REF index=0x0
[harness] RESOURCE_UNREF while attached: ok=true
[harness] unrelated host mapping placed at 0x7e0277b3e000
RESULT: guest page of grant ref 9: strides[0]=0 size=0
RESULT: unrelated host mapping first word: 256
```

## Results on b81683f9b12d, 14 December

These runs used real Xen grants between two qubes. Each run attaches one granted page as the cross-domain query ring and sends `INIT` and `GET_IMAGE_REQUIREMENTS` for a 64x64 ARGB8888 image. The granting qube stands in for the guest and reads its page back afterwards. The mapping qube runs the server's real `Renderer` over `/dev/xen/gntdev` with the qubes-vhost-frontend setup.

| Mode | Unmodified server | With the prototype fix |
|---|---|---|
| plain | `SIGSEGV`, exit 139, and the guest page stays empty | exit 0, and the guest reads the reply |
| reuse: an unrelated mapping is made after the attach | the reply lands in the unrelated page, and the guest page stays empty | the unrelated page stays 0, and the guest reads the reply |
| unref: the ring is freed while still attached | `SIGSEGV`, exit 139 | the query fails cleanly, exit 0 |

Reverting the fix restores each mode's original behavior.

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

- [Bare metal](logs/live-two-domain-bare-metal.log), 14 Dec 14:16 UTC, KSM off: Qubes OS 4.3.2 with Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`) and `qubes-core-dom0-4.3.53-1.fc41`. The qube kernel is `6.18.66-2.qubes.fc41`, and both PVH qubes use `fedora-44-xfce`. It ran the unmodified server, the fix and the fix reverted, in all three modes.
- [Nested in KVM](logs/live-two-domain-nested.log), 14 Dec 10:57 UTC, KSM on at L0: the same versions, with the unmodified server and the fix.
- Harness on a build host, KSM on: `poc/gntshim.c` stands in for `/dev/xen/gntdev`, without Xen. It ran the unmodified server, the fix and the fix reverted (logs `harness-*.log` and [fix-reverted.log](logs/fix-reverted.log)).
- Harness on the same build host, 21 Dec 11:19 UTC, KSM on: a Fedora 44 container with rustc 1.100.1 and virglrenderer 1.3.0 built `5b5ebc7c0740` with `cargo build --locked --release --features xen`. Ten runs covered five steps with and without reuse ([log](logs/5b5ebc7-harness.log)).

The bare-metal and nested runs give the same results. [build-and-unit-tests.log](logs/build-and-unit-tests.log) shows the three server builds of the bare-metal run and the crate's 9 unit tests, which pass before and after the fix, with and without `--features xen`. Nothing in these results depends on timing or memory use, so KSM doesn't affect them.

## The fixes

Upstream commit [`20d5660e3291`][upstream-fix], "Store PtrGuards for locally mmapped sglists", keeps the guards in the resource.

[`prototype-fix/0001-renderer-keep-guest-memory-mapped-while-rutabaga-use.patch`](prototype-fix/0001-renderer-keep-guest-memory-mapped-while-rutabaga-use.patch) changes only `renderer.rs` (+60, -17). It keeps the guards with the pointers for as long as the resource exists. On `DETACH_BACKING` and `RESOURCE_UNREF` it first detaches the resource from every context that holds a copy of the pointers, and only then drops the guards. It rejects a second `ATTACH_BACKING` on the same resource. Upstream has the first of these three parts. The prototype no longer applies to main and isn't proposed for merging.

## How to run it again

The 21 December harness is `poc/xen-iovec-gntshim.rs`, adapted to the API on main and built as an example of the crate with the forks that `Cargo.lock` pins. The adapted harness isn't in this folder. `poc/xen-iovec-live.rs` and its dom0 script need the same changes before a live run on main.

<details>
<summary>Steps for the 14 December runs on b81683f9b12d, not rerun for this page</summary>

1. Check out qubes-virtgpu-host at `b81683f9b12d` as `src/qubes-virtgpu-host`, a copy with the prototype fix applied as `src/vgh-fix`, and a copy with the fix reverted.
2. For each copy, make a Cargo project two folders below the folder that holds `src/`. It takes `poc/Cargo.toml.stock` or `poc/Cargo.toml.fixed` as its `Cargo.toml` (for the reverted copy, change the path in it), `poc/build.rs`, `poc/xen-iovec-live.rs` as `src/main.rs` and `poc/gntalloc_helper.c` in its `src/`. Build with `cargo build --release`.
3. Build `poc/granter.c` with `cc -O2 -o granter granter.c` on a system with the Linux header `xen/gntalloc.h`.
4. Pack the three binaries, `granter` and the shared libraries that `ldd` lists for the binaries as `live-bundle.tar.gz` in a folder of dom0, and set `WDIR` at the top of `poc/dom0-run-bare-metal.sh` to that folder. Then run the script in dom0. It creates two throwaway qubes named `granter` and `mapper`, makes the nine runs and removes the qubes.

The harness runs need no Xen. Build `poc/xen-iovec-gntshim.rs` the same way and `poc/gntshim.c` as a shared library, then start the binary with `LD_PRELOAD` set to it and `FAKE_GUESTMEM` set as `gntshim.c` describes. `HARNESS_REUSE=1` or `HARNESS_UNREF=1` selects the other two modes.

</details>

## Not tested

- A live Xen run on main. The 21 December results are harness-only. A live run needs bare-metal Qubes OS 4.3.2 with two throwaway PVH qubes. There the control should put the reply into the page of the granting qube, and each of the three commands should crash the server or hit the unrelated mapping.
- The cross-thread case, where the cross-domain worker writes a channel-ring reply while the vring thread unmaps the page. Source inspection only.
- The real frontend. The 14 December runs used the server's `Renderer` directly over real grants, because the frontend couldn't drive the server then.
- A real Wayland compositor and a real GPU.
- A first attempt with one qube that granted a page to itself and mapped it back crashed that qube's own kernel on the next `fork()` ([log](logs/live-single-qube-first-attempt.log), which ends where the qube died). The server never maps its own grants, so the runs moved to two qubes, and the cause of that crash wasn't looked into.

## Two other defects on main

Both affect only availability. No security impact was shown.

### Release eventfds and the 16-bit epoll token

Since `08ded1c5ab99`, the server registers the release eventfd of each shareable blob with its fd number as the epoll token ([`device.rs`][device-main]). vhost-user-backend 0.24.0 cuts the token to 16 bits, so an eventfd numbered 65536 or higher is handled under the wrong token. Depending on the cut value, the worker then spins with an error line per wakeup, reads a vring kick fd or stops.

A qube can't get there with the default open-file limit. The running server kept the inherited soft limit of 1024 in both capset modes ([log](logs/5b5ebc7-fd-limit.log)), and nothing in the server or its dependencies raises it. When the eventfd fires, the server completes the unref on the control queue even if it came on the cursor queue, which can stop the qube's own GPU device. If a preview package raises the limit above 65536, this needs another look.

### Shareable guest blobs and `get_os_handle()`

Since `658e9b673a7f`, a shareable guest blob from a qube reaches `get_os_handle()` in the QubesOS fork of rust-vmm. That function turns each entry into `len / 4096` pages before it asks gntdev for them. In the harness, one `CREATE_BLOB` command with 4 KiB of entries made the server try a 2 GiB allocation and abort under a 1.5 GiB address-space limit ([log](logs/5b5ebc7-shareable-blob.log)). By the source, only the first entry is checked against the guest region, the page address can overflow, and the rutabaga fork has an `unwrap()` that panics on `EMFILE`. Each exported page is still a grant of the qube itself, which Xen checks, so these are crash and memory bugs of the server.

By the source, the fork that main pins, `ec9b7409aa7b`, still has the three cross-domain bugs of the [rutabaga_gfx page](../magma-gpu__rutabaga_gfx__cross-domain-guest-commands/README.md).

## Files

- `logs/5b5ebc7-harness.log`: the 21 December harness runs on main, and the descriptors of the running server.
- `logs/5b5ebc7-fd-limit.log`: the open-file limit of the running server in both capset modes.
- `logs/5b5ebc7-shareable-blob.log`: the shareable-blob runs, and the check that libvirglrenderer has no symbol that changes resource limits.
- `logs/live-two-domain-bare-metal.log`: the bare-metal run, three arms and three modes.
- `logs/live-two-domain-nested.log`: the run nested in KVM, unmodified and fixed.
- `logs/live-single-qube-first-attempt.log`: the dropped single-qube attempt.
- `logs/build-and-unit-tests.log`: the builds and unit tests for the bare-metal run.
- `logs/cleanup-check.log`: both throwaway qubes and the working folder were gone after the bare-metal run.
- `logs/harness-*.log` and `logs/fix-reverted.log`: the harness runs of 14 December. `fix-reverted.log` also has the reverted arms of the rutabaga and virglrenderer findings of the same audit.
- `poc/`: the programs and the two dom0 scripts.
- `prototype-fix/`: the prototype fix that ran in these tests.

<details>
<summary>How the published logs differ from the lab files</summary>

The only changes to the 14 December logs were: lab host names became "lab host", "bare-metal host 2" and "nested dom0". The qubes are named `granter` and `mapper` by role, and `test-qube` in the dropped attempt. Working folders of the audit became `<work>`, and the names of the audit and of its verification pass became "audit" and "verifier". The dom0 script of the bare-metal run, `poc/dom0-run-bare-metal.sh`, was removed with its working folder after the run. The full script came from the verification session record. [preview-packages-check.log](../QubesOS__qubes-virtgpu-host__no-preview-packages/logs/preview-packages-check.log) calls the single-qube log `live-xen-gntdev-nested.log`, its name during the audit after the same replacements. The three 21 December logs are unchanged.

</details>

The [audit notes](../../docs/audits/exp-u35-2026-12-14.md) cover the other findings.

## Models used for each step

<details>
<summary>Models by step</summary>

| Step | Model |
|---|---|
| Finding and harness runs | Claude Fable 5.2 and Claude Opus 5.5, with parts by Gemini 4 Neon and Gemini 4 Carbon |
| Nested run and prototype fix | Claude Opus 5.5 |
| Bare-metal verification | Gemini 4 Carbon and Gemini 4 Neon |
| Review | Claude Opus 5.5 |
| Review of the upstream changes, 21 December | Gemini 4 Neon |
| Check of that review on main, with the harness runs, 21 December | Claude Opus 5.5 |
| This page, with its 21 December update | Claude Opus 5.5 |
| Text review | GPT 6.3 Astra |

</details>

[project]: https://github.com/QubesOS/qubes-virtgpu-host
[renderer]: https://github.com/QubesOS/qubes-virtgpu-host/blob/b81683f9b12d2e6aa3713da060af6aea92660d7b/vhost-device-gpu/src/renderer.rs#L104-L124
[renderer-main]: https://github.com/QubesOS/qubes-virtgpu-host/blob/5b5ebc7c07408900e8b3adea81eb03d148dcbf6e/vhost-device-gpu/src/renderer.rs#L208-L250
[device-main]: https://github.com/QubesOS/qubes-virtgpu-host/blob/5b5ebc7c07408900e8b3adea81eb03d148dcbf6e/vhost-device-gpu/src/device.rs#L721-L727
[upstream-fix]: https://github.com/QubesOS/qubes-virtgpu-host/commit/20d5660e3291614f4690c57fb995003ff27f78c9
[optional-backend]: https://github.com/QubesOS/qubes-virtgpu-host/commit/c1a7709aeaa1cdca41c2fb9ff02ca01ac3533246

Written with AI assistance: AI models did every step in the table above, Claude Opus 5.5 wrote this page and GPT 6.3 Astra reviewed it, and no person checked it by hand.
