# Wave 49: GUI Rust libraries, vhost frontend, input proxy, screen locker, Xvfb and Xfce settings

This wave audited 15 Qubes OS repositories for Qubes OS 4.3.2. It published 13 tracker-only commits (11 fixes and 2 test commits) in 6 of them, in two verified proof bundles.

None of the 24 findings is a confirmed security issue, and none of the fixes is presented as one. The audit labelled 4 findings as security candidates. It read them in the source, and none ran on Qubes OS. Nine repositories have no commit, and their findings are listed in the last table.

Bundle 1 covers the Rust GUI library, the vhost frontend and the input proxy, plus five Wayland, VirtIO-GPU, stubdomain, video and protocol repositories that got no commit. Bundle 2 covers the dom0 screen locker, the Xvfb wrapper script and the Xfce settings package, plus four window manager and desktop repositories that got no commit.

## Scope

Two audit tracks read the code. A later step wrote the fixes and a before and after check for each one.

| Audit track | Repositories audited | Findings reported | Repositories with commits |
|---|---|---|---|
| Rust GUI library, vhost frontend, VirtIO-GPU host, Wayland cross-domain proxy, HVM stubdomain GUI agent, video companion, input proxy and GUI protocol header | 8 | 12 | 3 |
| Xfce window manager, screen locker, KDE, i3 and Awesome window manager packages, Xfce settings and X server | 7 | 12 | 3 |

A repository without a commit is not clean. Nine of the 15 audited repositories have none, and five of the six that have commits also have findings that stay open next to their fixes (see the last table).

Both tracks compared each finding with open issues, pull requests, Qubes security bulletins and earlier waves. Track 1 set aside 7 groups of candidates that these already cover, and Track 2 set aside 12. The Track 2 groups include window placement and use-after-free reports for the Xfce window manager, lock screen reports for monitor hotplug, and an upstream X.Org EDID overflow. The fixes below repeat none of them.

## Bundle 1: Rust GUI library, vhost frontend and input proxy

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-gui-rust` | 3 | `Connection::send_raw()` returns `io::Result<()>`, but it panicked on a message it could not send: an unknown type, a length that is invalid for the type (a clipboard over 65000 bytes, for example) or a message over 4 GiB. It now returns `ErrorKind::InvalidInput` and queues nothing. `DumpAck` was the only fixed-size message without a `Message` impl, so `Connection::send()` could not send `MSG_WINDOW_DUMP_ACK`. It has the impl now. Two fixes, 1 test commit. |
| `QubesOS/qubes-vhost-frontend` | 2 | The guest thread added the `dead_evt` eventfd of every device to its epoll set and never removed it. The backend thread of a device holds a duplicate of that eventfd, so closing ours keeps the entry, and a later write by the backend woke the guest thread again and again at 100% CPU. `XenEpoll::del()` now deletes the entry when a device is removed or reported dead. One fix, 1 test commit. |
| `QubesOS/qubes-app-linux-input-proxy` | 3 | The getopt string of `input-proxy-receiver` listed `v:` before `v`, so the short option `-v` wanted an argument and ended in the usage message. When `qubes-input-trigger` sets up all devices, a device that was unplugged after the directory listing made the script exit, and the devices after it were never set up. The udev rule ignores `ID_BUS=i8042`, the PS/2 devices that QEMU emulates in an HVM, but the path that sets up all devices at login started a sender for them. Three fixes. |

Proof bundle: [qubes-defensive-rust-wayland-virtgpu-stubdom-input-20270101](../../proofs/qubes-defensive-rust-wayland-virtgpu-stubdom-input-20270101/README.md), also as a [folder at commit c0ee0f9](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/c0ee0f9c849efb840c46f2baa4ab81db49ab8c2b/proofs/qubes-defensive-rust-wayland-virtgpu-stubdom-input-20270101). It holds 8 commits in 3 repositories: 6 fixes and 2 test commits. No fix changes more than 22 lines, doc comments included, and the test commits add 38 and 32 lines. The input proxy has an integration test suite, but it needs a Qubes OS installation with a USB qube, so its checks live in the bundle.

`qubes-gui-rust` and `qubes-vhost-frontend` are development code that no Qubes OS release ships. The three input proxy changes fix reliability bugs in a shipped package.

## Bundle 2: screen locker, Xvfb and Xfce settings

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-xfce4-screensaver` | 3 | The listener asked the manager to lock but ignored the answer. After a failed grab it still reported itself active and refused every later lock request as "already active". It now records the locked state only when the lock was taken, and deactivation still always clears it. When logind refused an inhibitor, the next release closed file descriptor 0, because the inhibitors started as zeroed memory. They now start at -1, and the sleep inhibitor is cleared after closing. A screen that grew in one direction shrank the black overlay in the other, for example 11520x2160 gave an overlay of 2160 pixels height. The overlay now resizes to the larger of screen and overlay in each direction. Three fixes. |
| `QubesOS/qubes-xorg-x11-server` | 1 | `xvfb-run` made a cookie but gave Xvfb no authority file, because the server reads `-auth` and ignores `XAUTHORITY`, so every local user could connect. The script now fills its own authority file with the cookie before the server starts, passes it with `-auth` and accepts the long option `--auto-display`. The `xvfb-run.sh.sha512` file is refreshed to match the edited script. One fix. |
| `QubesOS/qubes-desktop-linux-xfce4` | 1 | The `%postun` scriptlet of the Xfce settings package moved every backup back, including backups that were never made, so removing the package printed an `mv` error for each one. It now skips files without a backup. One fix. |

Proof bundle: [qubes-defensive-screensaver-xfwm4-xorg-desktop-wms-20270101](../../proofs/qubes-defensive-screensaver-xfwm4-xorg-desktop-wms-20270101/README.md), also as a [folder at commit 6a4a4cb](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/6a4a4cb14fb9bc427fe896702195fa76c173a6bb/proofs/qubes-defensive-screensaver-xfwm4-xorg-desktop-wms-20270101). It holds 5 commits in 3 repositories, all fixes. The checks live in the bundle as harnesses, not as test commits.

Two fixes change behavior. `xvfb-run` now refuses a client that has no cookie, where it accepted every local client. A failed lock attempt no longer leaves the screen locker stuck in the active state. The first screen locker patch is a reduced form of an upstream Xfce change, and Xfce master still has the other two bugs, so those two should go to Xfce first.

## Three findings that need a closer look

The audit read these findings in the source and did not run them. None has a patch. The last table lists the other open items.

### Window border bypass in the Wayland proxy

In `qubes-virtgpu-host`, the proxy `wl-secproxy` draws the coloured border that tells a user which qube owns a window. It does not track whether a subsurface is synchronized, which is the Wayland default, or desynchronized, while its own border subsurface is desynchronized. The audit read that a nested tree of synchronized subsurfaces can leave a child outside the clamped area while the border is updated. An untrusted guest Wayland client would need only valid committed state, with no protocol error.

The VirtIO-GPU and Wayland code is a technical preview that no Qubes OS release ships. We left it alone because a check needs a running compositor and the fix touches the commit logic.

### Window border colours in the Xfce window manager

In the Xfce window manager package, the colouring patches pass the label colour only to the XPM loader. A theme that ships PNG or SVG files without XPM base files would then draw every qube window with uncoloured borders that look like dom0. In a GuiVM, the window label is read from the window itself and not from the root window, so a local window falls back to the uncoloured dom0 look. The audit also read that the qube name is cached once, so early GuiVM windows can carry a `[dom0]` prefix.

We did not reproduce any of it, because the test environment has no Xfce session and no window manager build. The repository has no commit.

### PAM account checks in the screen locker

In `qubes-xfce4-screensaver`, the password thread asks PAM for an account check after a successful password check. It then ignores every error that the check returns. A locked or expired account would still unlock the dom0 screen for someone at the keyboard. The audit rated this low.

We left it alone because a comment in the upstream code says it does not care about the result. Enforcing the check could lock an administrator out of dom0 after a password expires. That is for Xfce to decide.

## Verification

Each bundle has a `verify.sh` that rebuilds the patched trees from the patches on clean clones and compares the result with the recorded hashes. The script runs each fix check before the patch, where it must fail, and after the patch, where it must pass. Unchanged behavior has its own checks that pass on both trees. Both logs end with `ALL CHECKS PASSED`.

| Run | Check | Result |
|---|---|---|
| Bundle 1 | The real `Connection::send_raw()` runs from a test in the crate's own module with three messages that cannot be sent. A small program needs `Message` for `DumpAck`. The real `XenEpoll` runs with real eventfds and a real epoll set. The real `input-proxy-receiver` builds with `-Werror`, and the real `qubes-input-trigger` runs against a fake `/dev/input`. | 19 cases. Every fix case fails before the patches and passes after, and every unchanged-behavior case passes on both. The `qubes-gui-rust` unit tests and the `qubes-vhost-frontend` build pass. |
| Bundle 2 | The real screen locker listener compiles and runs against a private D-Bus daemon that has no logind. The real overlay code runs on Xvfb screens of 11520x2160, 4000x6000 and 1024x768. `xvfb-run` starts a real Xvfb, and a stand-in for Xvfb records whether the authority file already holds the cookie when the server starts. The `%postun` scriptlet runs in a scratch tree. | Every fix check fails on the base tree and passes on the fixed tree. The 1024x768 overlay check passes on both. Every spec patch applies with fuzz 0 and both trees build. |
| Review | Bundle 1 had two review rounds and Bundle 2 had three. Rounds 1 and 2 of each bundle rebuilt the commits and trees on fresh clones. Round 3 of Bundle 2 changed only the text, so it checked that the patch, tree and log timestamps and SHA-256 checksums were unchanged and read the updated disclosure. | Both bundles were cleared. Every commit and tree hash matched. Early rounds found leaked lab paths, an invalid `cargo clippy` command, a missing hash table, an unclear disclosure and a race in the first `--auto-display` fix, and all were corrected. |

Nothing ran on a Qubes OS system or in a real qube. Everything ran on plain Linux (Ubuntu 24.04, Python 3.12.3, GCC 13.3, Rust 1.101), and no step used a real Xen, dom0 or GuiVM.

Bundle 1 rebuilt one behavior around each real function and did not run the programs that call them. The vhost frontend check shows that a stale epoll entry keeps a duplicated eventfd ready after the original descriptor closes, and that `XenEpoll::del()` ends that. It does not run a guest thread, a `vhost-user` backend or Xen. The daemon builds with the patched call sites, but no check runs them. `libvchan-xen` is a stand-in library. The `-v` check stops at the end of empty input, before the receiver opens `/dev/uinput`. The trigger checks used no real USB device, udev daemon or qrexec call, and they assume that `udevadm info` reports `ID_BUS=i8042` for an emulated PS/2 device on a real HVM. `cargo clippy --all-targets -- -D warnings` already fails on `qubes-vhost-frontend` with 15 errors before the patch, and it reports the same 15 after it.

Bundle 2 built the screen locker against Ubuntu 24.04 libraries (GTK 3.24.41), not Fedora. A real grab failure takes about 12 seconds, so the listener test uses a signal handler that refuses in its place. The overlay test calls the size handler directly, with no RandR hotplug and no real monitors. The `xvfb-run` test covers same-user clients only, with no second user and no TCP. The scriptlet ran under plain `sh`, and no RPM was built. No `qubes-builderv2` build, installation on Qubes OS or live lock screen was tested.

## Observations without a patch

A fix can close one defect of a finding and leave its others open. This table lists the main items that stay open, and it leaves out smaller defects of the same findings. The audit read each item in the source. None ran on Qubes OS. Five of the six patched repositories appear here too.

| Repository | Left unpatched | Why |
|---|---|---|
| `qubes-gui-rust` | A write in the error state returns `Ok`, and a vchan that closes in the middle of a message goes unnoticed. | Both look like design choices, and the library has `needs_reconnect()` for a lost connection. |
| `qubes-app-linux-input-proxy` | A forwarded keyboard may send LED events, and the receiver does not check axis ranges. | The kernel rejects an inverted range, and LED events only reach the device of the sender. Nothing was shown to break. |
| `qubes-virtgpu-host` | The border case above. `wl-secproxy` ends a destroyed shared-memory pool early so that its ID can be reused, but not a destroyed buffer, so a guest that resizes a pool could be disconnected. `rutabaga-gfx` leaks a pipe descriptor when the guest guesses a wrong identifier, and one duplicate event command can stop the cross-domain worker. `vhost-device-gpu` can abort a batch when a response descriptor is too short. | Each needs a compositor or a virtio GPU to check. The graphics crates do not build on the test host, because the `virglrenderer` sources are not in the checkout. |
| `qubes-wl-cross-domain-proxy` | The parent keeps the client end of the child's socket open, a compiler fence is missing around the `SIGBUS` guard, and an object ID that is already taken is not rejected. | None can be checked without a virtio GPU. Rejecting a taken ID could refuse a client that legitimately reuses an ID after `delete_id`. |
| `qubes-gui-agent-xen-hvm-stubdom` | One old framebuffer slot is kept, and pressed keys are not released when the viewer disconnects. | The kernel defers unsharing a grant that is still mapped, and the keymap handler releases keys that a new viewer does not report as pressed. Both need a QEMU build of the stubdomain to check. |
| `qubes-video-companion` | Crashes when no monitor is present or `QREXEC_REMOTE_DOMAIN` is unset, and every non-JPEG format is treated as raw video. | Limiting the formats changes which cameras work, which is the maintainers' call. |
| `qubes-gui-common` | The protocol header defines `__attribute__` away on Windows and declares `refs[0]` in the window dump header. | The suggested `refs[]` would be invalid C, because a flexible array member needs a named member before it. |
| `qubes-xfce4-screensaver` | The PAM case above. The overlay is not raised and unlock input can be stranded during monitor changes. | The PAM result is ignored on purpose upstream. The monitor case was not reproduced, because the test environment has no Xfce session. |
| `qubes-desktop-linux-xfce4-xfwm4` | The border colour cases above. A missing patch file named in `series-debian.conf` goes unnoticed, because the quilt script skips absent files. | Not reproduced, and the quilt script is the same template in many Qubes repositories. |
| `qubes-desktop-linux-kde` | The generated Breeze palette omits `inactiveForeground`, so unfocused windows of dark-labelled qubes can be hard to read. | Not reproduced, and it is cosmetic. |
| `qubes-desktop-linux-i3` | The border defaults overwrite user settings, and some colour directives are unused. | The patch says it overwrites them on purpose. The unused directives were not tested. |
| `qubes-desktop-linux-awesome` | The report said the Lua 5.5 patch misses two assignments. | Wrong. Lua 5.5.0 builds and compiles every Lua file of awesome 4.3 with the current patch, and only the first variable of a `for` loop is read-only. |
| `qubes-xorg-x11-server` | The Xephyr size patch and the DRI2 patch lack some error checks. | They are carried from maintainers and upstream, and no failure was reproduced. |
| `qubes-desktop-linux-xfce4` | The `update-xfce-config` migration script and XML file headers. | No failure reproduced, or cosmetic. |

## Result

No exploit was run against Qubes OS and no Qubes OS security impact is confirmed. The 11 fixes are reliability or hardening changes, and the other 2 commits are tests.

Two of the patched packages run in dom0 with input from less trusted places. The input proxy receiver takes events from the USB qube, and the screen locker guards the dom0 session. Their fixes were tested only in local harnesses, not on Qubes OS.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding in Track 1 | Gemini 4 Neon |
| Bug finding in Track 2 | Gemini 4 Carbon |
| Patches, tests, harnesses and bundle texts | Claude Sonnet 5.5 |
| Review of Bundle 1, two rounds | Gemini 4 Neon |
| Review of Bundle 2, three rounds | Gemini 4 Neon |
| This report | Claude Sonnet 5.5 |
| Review of this report, three rounds | Gemini 4 Neon |
| Provider fallbacks | None |

</details>

Written with AI assistance: Gemini 4 Neon and Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote the patches, tests and this report, and Gemini 4 Neon reviewed them, without hand checks.
