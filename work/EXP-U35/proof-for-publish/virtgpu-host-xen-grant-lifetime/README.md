# qubes-virtgpu-host (Xen build): replies written through guest-memory pointers that are already unmapped

With the `xen` feature, the device server builds rutabaga's iovecs from a temporary guard (`renderer.rs:119`), and dropping that guard unmaps the guest's grant at the end of the same statement. The first reply rutabaga writes into the guest's cross-domain ring then goes to an unmapped address: the server crashes, or, if something else has been mapped there in the meantime, the reply lands in that unrelated memory.

No Qubes user is affected today. The code is unreleased, there is no package, and the published frontend (qubes-vhost-frontend `xenbus` 890f069) cannot drive the server yet because it doesn't negotiate the backend-request channel. It will matter as soon as the Xen preview runs, so this is a bug report for the developer, not a security claim. Found by code review, then shown with two real Xen domains and in a harness.

## Result

Live, nested Qubes OS 4.3.2 (two throwaway PVH qubes; the "granter" stands in for the guest and grants one page; the "mapper" runs the server's real `Renderer` over `/dev/xen/gntdev` on a `GRANT | NO_ADVANCE_MAP` region, as qubes-vhost-frontend sets it up, attaches the page as the cross-domain query ring and sends `INIT` plus `GET_IMAGE_REQUIREMENTS` for 64x64 ARGB8888):

| Mode | Stock b81683f | With the fix |
|---|---|---|
| plain | SIGSEGV, exit 139; the guest page stays `strides[0]=0 size=0` | exit 0; the guest page holds `strides[0]=256 size=16384` |
| reuse (an unrelated mapping is made after attach) | the reply lands in the unrelated page (`first_word=256`); guest page empty | unrelated page untouched (`0`); guest page correct |
| unref while attached | SIGSEGV, exit 139 | the resource is detached first; the query fails cleanly, exit 0 |

Harness on the build host (an `LD_PRELOAD` stand-in for gntdev that backs grant mappings with a file), third arm = the fix reverted with `git revert`:

| Mode | Stock | Fix | Fix reverted |
|---|---|---|---|
| plain | SIGSEGV | `strides[0]=256 size=16384` | SIGSEGV |
| reuse | unrelated mapping gets `256` | unrelated mapping `0`, ring correct | unrelated mapping gets `256` |
| unref | SIGSEGV | query fails cleanly | SIGSEGV |

<details><summary>Live run, verbatim (dom0 output; full log with guest kernel messages in logs/live-xen-two-domain.log)</summary>

```
WORKING: EXP-U35 - two-domain live Xen grant-lifetime run
2026-12-14T10:57:47Z
dom0
67a87fa9-1d40-4abe-a6a0-7488be1aa60a
xen_version            : 4.19.6
granting qube (stands in for the guest): granter domid=136
mapping qube (runs the device-server code): mapper domid=137
6.18.66-2.qubes.fc41.x86_64
1f7c960b-c6dd-4c25-b05e-32f06228503a
============================================================
RUN: xen-iovec-live-stock mode=plain remote_domid=136 gref=34
[real-xen] mapping grant ref=34 offered by remote domid=136 (two-domain mode)
[real-xen] ring blob created on GRANT|NO_ADVANCE_MAP region and attached to context 1
RESULT: SIGSEGV writing through stale Xen gntdev iovec, fault_addr=0x7c1f8ff86030
EXIT_CODE=139
--- granting qube after the run:
GREF=34
RESULT: granting domain reads its page: strides[0]=0 size=0
============================================================
RUN: xen-iovec-live-stock mode=reuse remote_domid=136 gref=34
[real-xen] mapping grant ref=34 offered by remote domid=136 (two-domain mode)
[real-xen] ring blob created on GRANT|NO_ADVANCE_MAP region and attached to context 1
[real-xen] unrelated host anonymous mmap placed at 0x7cdaf4809000
[real-xen] GET_IMAGE_REQUIREMENTS submit_ok=true
[real-xen] the granting domain reads its own page back
RESULT: unrelated host anonymous page first_word=256
EXIT_CODE=0
--- granting qube after the run:
GREF=34
RESULT: granting domain reads its page: strides[0]=0 size=0
============================================================
RUN: xen-iovec-live-stock mode=unref remote_domid=136 gref=34
[real-xen] mapping grant ref=34 offered by remote domid=136 (two-domain mode)
[real-xen] ring blob created on GRANT|NO_ADVANCE_MAP region and attached to context 1
[real-xen] RESOURCE_UNREF while still attached to context 1: ok=true
RESULT: SIGSEGV writing through stale Xen gntdev iovec, fault_addr=0x7b2c3010a030
EXIT_CODE=139
--- granting qube after the run:
GREF=34
RESULT: granting domain reads its page: strides[0]=0 size=0
============================================================
RUN: xen-iovec-live-fixed mode=plain remote_domid=136 gref=34
[real-xen] mapping grant ref=34 offered by remote domid=136 (two-domain mode)
[real-xen] ring blob created on GRANT|NO_ADVANCE_MAP region and attached to context 1
[real-xen] GET_IMAGE_REQUIREMENTS submit_ok=true
[real-xen] the granting domain reads its own page back
EXIT_CODE=0
--- granting qube after the run:
GREF=34
RESULT: granting domain reads its page: strides[0]=256 size=16384
============================================================
RUN: xen-iovec-live-fixed mode=reuse remote_domid=136 gref=34
[real-xen] mapping grant ref=34 offered by remote domid=136 (two-domain mode)
[real-xen] ring blob created on GRANT|NO_ADVANCE_MAP region and attached to context 1
[real-xen] unrelated host anonymous mmap placed at 0x71dc309ba000
[real-xen] GET_IMAGE_REQUIREMENTS submit_ok=true
[real-xen] the granting domain reads its own page back
RESULT: unrelated host anonymous page first_word=0
EXIT_CODE=0
--- granting qube after the run:
GREF=34
RESULT: granting domain reads its page: strides[0]=256 size=16384
============================================================
RUN: xen-iovec-live-fixed mode=unref remote_domid=136 gref=34
[real-xen] mapping grant ref=34 offered by remote domid=136 (two-domain mode)
[real-xen] ring blob created on GRANT|NO_ADVANCE_MAP region and attached to context 1
[real-xen] RESOURCE_UNREF while still attached to context 1: ok=true
[real-xen] GET_IMAGE_REQUIREMENTS submit_ok=false
[real-xen] the granting domain reads its own page back
EXIT_CODE=0
--- granting qube after the run:
GREF=34
RESULT: granting domain reads its page: strides[0]=0 size=0
...
CLEAN: no test qubes remain
```

</details>

## Environment

| | |
|---|---|
| Live | nested Qubes OS 4.3.2 in KVM (KSM on at L0); dom0 `qubes-core-dom0-4.3.53-1.fc41`, `xen-hypervisor-4.19.6-7.fc41` (`xl info`: 4.19.6), VM kernel `6.18.66-2.qubes.fc41`, Fedora 44 template; dom0 boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, mapper boot_id `1f7c960b-c6dd-4c25-b05e-32f06228503a`; 14 Dec 2026 10:57 UTC |
| Harness | Ubuntu build host, no GPU, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`, KSM on |
| Code | QubesOS/qubes-virtgpu-host `main` b81683f9b12d2e6aa3713da060af6aea92660d7b; rutabaga_gfx 0.1.85, vm-memory 0.18.0 (the server's Cargo.lock) |

## How to run it

1. Build `poc/xen-iovec-live.rs` twice against the server crate with the `xen` feature (`poc/Cargo.toml.stock` and `poc/Cargo.toml.fixed`, the second with `patch/0001-...` applied), plus `poc/granter.c` (`cc -O2 -o granter granter.c`) and `poc/gntalloc_helper.c` (built by `poc/build.rs`).
2. Copy `granter`, `xen-iovec-live-stock` and `xen-iovec-live-fixed` into a tarball at `/root/bundle2.tar.gz` in dom0.
3. In dom0: `bash poc/dom0-run-two-domain.sh` (creates the two qubes, runs the six cases, prints the guest's view after each, removes both qubes on exit).

Harness: `poc/xen-iovec-gntshim.rs` with `LD_PRELOAD=libgntshim.so` (`poc/gntshim.c`), modes `plain`, `reuse` (`HARNESS_REUSE=1`) and `unref`; logs in `logs/`.

## The fix

`patch/0001-renderer-keep-guest-memory-mapped-while-rutabaga-use.patch` (renderer.rs only, +60 -17) keeps the guards with the resource for as long as rutabaga holds the iovecs. On `DETACH_BACKING` and `RESOURCE_UNREF` it first detaches the resource from every context (cross-domain contexts keep their own copy of the iovecs), then drops the guards. A second `ATTACH_BACKING` on the same resource is rejected.

Must keep working, checked: a cross-domain query on a correctly attached ring gets the right reply (fixed `plain`); unref of a still-attached resource leaves no stale pointer (fixed `unref`); the non-Xen (KVM) build compiles and its 9 unit tests pass; clippy reports the same 15 pre-existing warnings before and after.

## Not covered

The real frontend (it can't run with this server yet), a real Wayland compositor, a real GPU. A first attempt in which one qube granted a page to itself and mapped it back crashed that qube's kernel on the next `fork()` (`logs/live-xen-single-qube-first-attempt.log`); the server never maps its own grants, so that setup was dropped and not investigated.

The throwaway qubes ran on a shared lab under unique names; in these files they are called `granter`, `mapper` and `test-qube`, and lab host names are removed.
