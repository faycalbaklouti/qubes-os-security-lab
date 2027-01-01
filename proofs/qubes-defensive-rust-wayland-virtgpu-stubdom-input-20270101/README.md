# Six small fixes in the Qubes GUI Rust library, the vhost frontend and the input proxy, each with a before and after check

Each fix below fails its check on the current upstream code and passes once its patch is applied. The patches are plain `git am` patches, so anyone can re-run them. No fix changes more than 22 lines, doc comments included. The test commits add 38 and 32 lines.

None of these is a security fix. `qubes-gui-rust` and `qubes-vhost-frontend` are development code that no Qubes OS release ships. The three `qubes-app-linux-input-proxy` changes fix reliability bugs in a shipped package.

| Repository | What was wrong | Fix |
|---|---|---|
| qubes-gui-rust | `Connection::send_raw()` returns `io::Result<()>`, but it panicked on a message it could not send: an unknown type, a length that is invalid for the type (a clipboard over 65000 bytes, for example) or a message over 4 GiB. | It returns `ErrorKind::InvalidInput` and queues nothing. |
| qubes-gui-rust | `DumpAck` is the only fixed-size message that lacked a `Message` impl, so `Connection::send()` could not send `MSG_WINDOW_DUMP_ACK`. | The impl is added. |
| qubes-vhost-frontend | The guest thread added the `dead_evt` eventfd of every device to its epoll set and never removed it. The backend thread of a device holds a duplicate of that eventfd, so closing ours keeps the entry. A later write by the backend woke the guest thread again and again, and it spun at 100% CPU. | `XenEpoll::del()` deletes the entry when a device is removed or reported dead. |
| qubes-app-linux-input-proxy | The getopt string of `input-proxy-receiver` listed `v:` before `v`. The short option `-v` wanted an argument and ended in the usage message. | The `v:` is dropped. |
| qubes-app-linux-input-proxy | When `qubes-input-trigger` sets up all devices, a device that is unplugged after the directory listing made the script exit, or die on an `OSError` or `CalledProcessError`. The devices after it were never set up. | The device is skipped and the loop goes on. |
| qubes-app-linux-input-proxy | The udev rule ignores `ID_BUS=i8042`, the PS/2 devices that QEMU emulates in an HVM. The path that sets up all devices at login did not, so it started a sender for them. | That path skips `i8042` devices outside dom0, as it already does for `acpi` and `platform` devices. |

## Commits

The commits come out the same on every machine, so `verify.sh` compares them with these hashes and with `trees.json`. The last column is the tree of the last commit. Test commits come last in their repository.

| Repository | Base commit | Patch commits | `HEAD^{tree}` |
|---|---|---|---|
| qubes-gui-rust | `d5fa72c40e6e4633d7d8f55a476cc140cd95f11a` | `201feabdbf6cf70536d550c5d554e708f765783a`<br>`b3fc7374cd6e4e96d407ba3d4bf9c233c6b7f66d`<br>`d634472f5e0a0283b70325b259cda2d959f68232` (tests) | `27a6db3b218a3985bddf558d1a92bcb52bf1b4fd` |
| qubes-vhost-frontend | `6f0231b8ffce711392cf0fc187816247005ab7f2` | `a0f3d7c2b796155f3dc9771f0e3c5da584686e64`<br>`2a2b95bcdca6fed6e6f7c62c1d3ce695985fe29e` (tests) | `894b7a44cbc56778105131c86fed4569e3a2b449` |
| qubes-app-linux-input-proxy | `7d6ceb87f1b25bdff97811a91fc508f9fe783544` | `9ec31b7c25f36416ad219b92f7a6d0970d7ad3a6`<br>`c9b5d9b0c424cacb6876acd1d9fdb0b0af4e7a97`<br>`126442961e6280271ec100520f91119a215bf420` | `b28532531f8ae8e5f84358fcb5715a0000462169` |

The audited branches, and the branch that carries the commits:

| Repository | Audited branch | Fix branch |
|---|---|---|
| qubes-gui-rust | `main` | `fix/security-hardening` |
| qubes-vhost-frontend | `xenbus` | `fix/security-hardening` |
| qubes-app-linux-input-proxy | `main` | `fix/security-hardening` |

`qubes-app-linux-input-proxy` has an integration test suite, but it needs a Qubes OS installation with a USB qube, so no test commit is added there. The checks in this folder are the proof for those three patches.

## Run it

```
REPOS_DIR=/path/to/clones ./verify.sh
```

`REPOS_DIR` holds one clone per repository, named as in the table, with the base commits in their history. The script needs a C compiler, `make`, Python 3, GNU patch and a Rust toolchain of version 1.85 or newer. It downloads the crates that the vhost frontend uses from crates.io and GitHub. For each repository the script does four things:

1. It clones the base commit and runs `harnesses/<repository>.sh`. Every `fix-*` case must fail and every `keep-*` case must pass.
2. It applies the patches to a copy of the base tree with GNU `patch --fuzz=0`.
3. It applies them with `git am`, with the committer date set to the author date, so that the commit hashes come out the same. It compares every commit and the tree with `trees.json` and checks each commit for whitespace errors. Both ways must give the same files.
4. It runs the checks again. Every case must pass.

A passing run ends `verification.log` with `ALL CHECKS PASSED`. The script exits with status 2 and stops if a check does not build or start, for example because the Rust toolchain is missing. Such a run says nothing about the patches. The log in this folder comes from one run: 19 cases, each failing or passing as listed for its phase.

## What each check runs

| Repository | What the check runs | What is replaced |
|---|---|---|
| qubes-gui-rust | The real `Connection::send_raw()`, called from a test added to the crate's own test module, with three messages that cannot be sent. The real `qubes-gui` crate, built in a small program that needs `Message` for `DumpAck`, and for `Keypress` as a control. The crate's own unit tests. | The vchan is absent, which is fine because a correct `send_raw()` refuses these messages before it touches it. `libvchan-xen` is a stand-in library with the same symbols that does nothing, so that the test binaries link. |
| qubes-vhost-frontend | The real `XenEpoll` from `src/epoll.rs`, with real eventfds and a real epoll set: an eventfd is added, a duplicate of it stays open as the backend thread's copy, the original is closed, and the duplicate is written to. The whole daemon is built with its patched call sites in `guest.rs`. | Without the patch there is no `XenEpoll::del()`, so the check calls a no-op with that name, which is all the unpatched guest code does when a device is removed. |
| qubes-app-linux-input-proxy | The real `input-proxy-receiver`, built with `src/Makefile` and `-Werror`, started with `-v` and with other options on an empty standard input. The real `qubes-rpc/qubes-input-trigger`, loaded as a Python module, going through a fake `/dev/input` with keyboards that are missing, whose `udevadm` call fails, or that are on the `i8042` bus. | `os.listdir`, `os.path.exists`, `os.stat`, `udevadm` and `systemctl` are replaced. The fake `systemctl` records which services would be started. |

## Not tested

None of this ran in a Qubes OS dom0, a Xen guest or a USB qube. Each check rebuilds one behaviour around the real function and does not run the program that calls it.

The `qubes-vhost-frontend` check shows that a stale epoll entry keeps a duplicated eventfd ready after the original descriptor is closed, and that `XenEpoll::del()` ends that. It does not run a guest thread, a `vhost-user` backend or Xen. The daemon builds with the patched call sites, but no check runs them, because a guest object cannot exist without Xen.

The `-v` check stops at the end of the empty input, before the receiver opens `/dev/uinput`. It shows option parsing only. The trigger checks used no real USB device, udev daemon or qrexec call. They assume that `udevadm info` reports `ID_BUS=i8042` for an emulated PS/2 device on a real HVM, as the udev rule in the repository does.

Each patch is small, so the repositories' other checks were not run apart from the `qubes-gui-rust` unit tests and the `qubes-vhost-frontend` build. `cargo clippy --all-targets -- -D warnings` already fails on `qubes-vhost-frontend` before the patch, with the same 15 errors after it. Code formatting with `cargo fmt --check` passes before and after.

## Left alone

These findings from the same audit are not fixed here. Each one was either not confirmed, needs a build or a test that this host cannot run, or belongs to the maintainers.

- `qubes-virtgpu-host` ships `wl-secproxy`, the Wayland proxy that draws the coloured window borders. A nested synchronized subsurface tree can leave a child outside the clamped area while the border is updated. The report reads plausible, but a check needs a running compositor and the fix touches the commit logic, so it is not attempted here.
- The Wayland proxy in the same repository ends a destroyed shared-memory pool early so that its ID can be reused, but does not do that for a destroyed buffer. A guest that resizes a pool could then be disconnected. A two-line change is likely, but the check needs a compositor too.
- `rutabaga-gfx` in `qubes-virtgpu-host` leaks a pipe descriptor when the guest guesses a wrong identifier in a send command, and one duplicate event command can stop the cross-domain worker. `vhost-device-gpu` can abort a batch when a response descriptor is too short. These crates do not build here, because the `virglrenderer` sources are not in the checkout.
- `qubes-wl-cross-domain-proxy` keeps the client end of the child's socket open in the parent, misses a compiler fence around the `SIGBUS` guard, and does not reject an object ID that is already taken. The last change could refuse a client that legitimately reuses an ID after `delete_id`, and none of them can be checked without a virtio GPU.
- `qubes-gui-rust` also returns `Ok` from a write in the error state and does not notice a vchan that closes in the middle of a message. Both look like design choices, and the library has `needs_reconnect()` for a lost connection.
- `qubes-gui-agent-xen-hvm-stubdom` keeps one old framebuffer slot and does not release pressed keys when the viewer disconnects. The kernel defers unsharing a grant that is still mapped, and the keymap handler releases keys that a new viewer does not report as pressed. Both need a QEMU build of the stubdomain to check.
- `input-proxy-receiver` lets a forwarded keyboard send LED events and does not check axis ranges. Uinput in the kernel rejects an inverted range. LED events only reach the device of the sender. Nothing was shown to break.
- `qubes-video-companion` has crashes when no monitor is present or `QREXEC_REMOTE_DOMAIN` is unset, and it treats every non-JPEG format as raw video. Limiting the formats changes which cameras work, which is the maintainers' call.
- `qubes-gui-common` declares `refs[0]` in the window dump header. The suggested `refs[]` would be invalid C, because a flexible array member needs a named member before it.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Finding the issues | Gemini 4 Neon |
| Two review rounds | Gemini 4 Neon |
| Patches, checks, `verify.sh` and this page | Claude Sonnet 5.5 |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, checks and this page. Gemini 4 Neon found the issues and reviewed the work in two rounds. Nothing was checked by hand.
