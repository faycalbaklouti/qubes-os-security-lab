# Audit update 30 December 2026: Wave 21, the virtio-gpu preview and async state in the core daemons

On 30 December 2026 we read the newest upstream code of the R4.4 virtio-gpu preview (`qubes-virtgpu-host` 0.1.0, `qubes-vhost-frontend` 0.1.0 and the Wayland proxy) and of the `qubes-dev` kernel branch. Four parallel tracks also checked the async, shared-memory and RPC state rules of 37 repositories, counting each of the seven `qubes-mgmt-salt-*` repositories on its own. We did not demonstrate a break of a Qubes isolation boundary on shipped Qubes OS 4.3.2, so none of the 38 verified defensive bugs is a security advisory.

73 defensive patch files in five proof folders now cover 31 of the 38 bugs, in whole or in part. The tests are unit, sanitizer and helper harnesses that ran on a build host. No patch ran on a Qubes OS system, on Xen or in a booted kernel, and we opened no upstream pull request or ticket, because new upstream submissions are paused.

Every candidate was checked against the current upstream code, against our earlier waves and open submissions, and against the Qubes threat model. Each patch bundle was reviewed by a model from another family than the one that wrote the patches, and each bundle page lists what its tests did not cover. A model from another family also reviewed this page, as the [model list](#models-used) shows. [submissions.md](../submissions.md) lists every issue and pull request the audit has opened so far.

| Track | Area | Bugs | With a patch | In shipped Qubes OS 4.3.2 |
|---|---|---:|---:|---|
| 1 | virtio-gpu preview stack and the `qubes-dev` kernel branch | 11 | 10 | No. The three user space packages are an R4.4 preview and the kernel defects exist only on `qubes-dev` |
| 2 | GUI agent, stubdomain GUI agent and xfwm4 | 6 | 6 | Yes, as reliability bugs |
| 3 | qrexec, QubesDB, admin daemon, memory manager and updater | 9 | 7 | Yes, as reliability bugs |
| 4 | RPC apps, split credential tools, device proxies, networking, RPM parser, builder and Salt | 12 | 8 | Mostly yes. `qubes-builderv2` runs only on build hosts |

## Defensive patches for these findings

Each patch fixes one defect and its test fails on the unpatched source and passes with the fix, except where a bundle page says a patch has no test. Every bundle names the model from another family that reviewed it.

| Proof bundle | Patch files | What it covers |
|---|---:|---|
| [Bundle 1: virtgpu, vhost and Wayland proxy][pb-w1] | 20 | `qubes-vhost-frontend`, `qubes-virtgpu-host`, `qubes-wl-cross-domain-proxy` |
| [Bundle 2: xfwm4, stubdomain and GUI agent][pb-w2] | 10 | `qubes-desktop-linux-xfce4-xfwm4`, `qubes-gui-agent-xen-hvm-stubdom`, `qubes-gui-agent-linux`, plus six standalone harnesses |
| [Bundle 3: qrexec, QubesDB, admin and meminfo][pb-w3] | 13 | `qubes-linux-utils`, `qubes-core-qrexec`, `qubes-core-qubesdb`, `qubes-core-admin`, plus three C harnesses |
| [Bundle 4: split-gpg2, agent, RPM, U2F and Salt][pb-w4] | 24 | `qubes-app-linux-split-gpg2`, `qubes-core-agent-linux`, `qubes-rpm-oxide`, `qubes-app-linux-pdf-converter`, `qubes-app-u2f`, `qubes-mgmt-salt-dom0-qvm` |
| [Bundle 5: linux-next virtgpu and gntdev][pb-w5] | 6 | `QubesOS/linux-next` `qubes-dev`: `gntdev`, `evtchn` and virtio GPU, plus six sanitizer harnesses |

None of the patches carries a `Signed-off-by`, so a person has to review them first. The rows below say which parts of a bug have no patch. Seven bugs have none, and each is explained under [Bugs without a patch](#bugs-without-a-patch).

[pb-w1]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/559b1cd11637/proofs/qubes-defensive-vhost-virtgpu-wl-proxy-20261230
[pb-w2]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/ad32f303aab2/proofs/qubes-defensive-xfwm4-stubdom-gui-agent-20261230
[pb-w3]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/0eff4c534b00/proofs/qubes-defensive-qmemman-qrexec-qubesdb-admin-20261230
[pb-w4]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/e2bb86ee2bfb/proofs/qubes-defensive-split-gpg2-agent-rpm-u2f-salt-20261230
[pb-w5]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/f2d57d9a94c7/proofs/linux-next-qubes-virtgpu-gntdev-defensive-20261230

## Track 1: virtio-gpu preview stack and the `qubes-dev` kernel branch

We read the `xenbus` branch of `qubes-vhost-frontend`, the main branch of `qubes-virtgpu-host`, `qubes-wl-cross-domain-proxy` and the `qubes-dev` branch of `QubesOS/linux-next`. The two 0.1.0 packages were released on 29 December for the R4.4 virtio-gpu technical preview and their README files say they are not used in Qubes yet. We checked the source and the integer arithmetic at the exact commits and wrote no exploit code. The patch tests are `cargo test` runs for the Rust items and sanitizer harnesses for the kernel items. None of these components is enabled in Qubes OS 4.3.2.

| Where | What goes wrong | How it was checked | Patch |
|---|---|---|---|
| `qubes-vhost-frontend`, `src/device.rs` and `src/xdm.rs` | The base address of a device comes from a XenStore key that the guest can write and is not range checked. A value near the top of memory wraps and can overlap another device. If a later setup step fails, the device stays half set up and keeps its kernel ioeventfds. | Source and arithmetic. The unit test fails before the fix | [Bundle 1][pb-w1], 01a and 01b. The alignment check is not added |
| `qubes-vhost-frontend`, `src/xs.rs` | The root daemon keeps a recursive XenStore watch on a subtree the guest can write and never reads its events. A guest that rewrites one key makes the queue, and the dom0 daemon heap, grow without limit. | Source of the daemon and of the pinned `rust-vmm-xen` | None, see [below](#bugs-without-a-patch) |
| `qubes-vhost-frontend`, `src/interrupt.rs` and `src/device.rs` | Event channel setup panics while the global guest list is locked. Cleanup stops at the first error. An access to the queue notify register that is not a 4-byte write leaves the VCPU waiting. The root socket connect follows symlinks. | Source. The predicate test fails before the fix | [Bundle 1][pb-w1], 02a, 02b and 03a. The socket connect is not changed |
| `qubes-virtgpu-host`, `vhost-device-gpu/src/sandbox.rs` and `xxx-start-virtgpu` | The Landlock sandbox is too wide. It allows the whole of `/sys`, every node in `/dev/dri` and the host Wayland socket, and has no scope for signals, sockets or network. A `ulimit -f` should be `-n`. | Source. The render node test fails to build before the fix | [Bundle 1][pb-w1], 04a, 05a and 05b. The `/sys` access, the scopes and the Wayland socket are not changed |
| `qubes-virtgpu-host`, `renderer.rs`, `device.rs` and `protocol.rs` | A blob read and a 3D submit allocate host memory from a guest length and skip the access mode and handle type checks. A capability set response reports bytes it never wrote. | Source. Two of the tests fail before the fix | [Bundle 1][pb-w1], 06a to 08b |
| `qubes-virtgpu-host`, `wl-secproxy/src/xdg.rs` | A cursor surface turned into a drag icon raises its size limit from 64 to 256 pixels. The positioner queues every anchor and parent size change without limit. A popup decoration is misplaced when its toplevel moves. | Source | [Bundle 1][pb-w1], 09a and 10a. The popup decoration is not changed |
| `qubes-wl-cross-domain-proxy`, `src/wl_proto/wire.rs` | A message with a complete header but a short body makes the parser ask for more data and take another file descriptor each pass. Lengths over 65535 are silently cut. A GEM handle leaks when a resource lookup fails. | Source. Both tests fail before the fix | [Bundle 1][pb-w1], 11a to 13a |
| `linux-next`, `drivers/xen/gntdev-dmabuf.c` | `count << PAGE_SHIFT` is a signed 32-bit shift. The Qubes limit of 4194304 pages lets it wrap to a wrong size or to 0. | Source. The sanitizer harness reports the shift before the fix | [Bundle 5][pb-w5], patch 01 |
| `linux-next`, `drivers/xen/gntdev-dmabuf.c` | The dma-buf `mmap` sets `VM_PFNMAP` before `vm_insert_page()`, so the kernel warns and the area carries both flags. It also accepts private mappings of granted pages. | Source. The harness shows both before the fix | [Bundle 5][pb-w5], patch 02. No read-only check, because this path never sets that flag |
| `linux-next`, `drivers/xen/evtchn.c` | An eventfd registered on a port is not released when the port is unbound, so the channel stays open and the eventfd cannot be removed. | Source. The harness shows the open port before the fix | [Bundle 5][pb-w5], patch 03 |
| `linux-next`, `drivers/gpu/drm/virtio/` | The payload pool puts the whole `vbuf`, with its callback pointer, in memory granted read-write to the GPU backend. The command pool leaks when `find_vqs` fails, and an aligned blob size can wrap to 0. | Source. Three harnesses show the defects before the fix | [Bundle 5][pb-w5], patches 04 to 06. A NULL pointer in the DMA mapping code and a stale pointer in the prime import code are not changed |

Five surfaces came back clean. Four were the eventfd list locking in `evtchn`, a possible deadlock when a dma-buf is released, a sign cast in the command submit path and a size computation in the Wayland parser. The fifth was the other recent `linux-next` driver commits.

## Track 2: GUI agent, stubdomain GUI agent and xfwm4

This track read the GUI daemon and agent, the stubdomain GUI agent, the stubdomain QEMU, the desktop environment packages and the shared GUI code, ten repositories in all. The audit itself was a source read. The patch bundle then added real test programs, one of which runs the xfwm4 code on a real X server. In every row the peers involved, such as `qubes-guid`, dom0 or the GUI domain, are more trusted than the code that misbehaves.

| Where | What goes wrong | How it was checked | Patch |
|---|---|---|---|
| `qubes-desktop-linux-xfce4-xfwm4`, `getQubesVmName()` | It never frees what `XGetWindowProperty()` returns, reads the property in two requests that can disagree, and skips type and length checks. A failed read shows the `[dom0]` title prefix. | Source. 7 of 11 harness cases are wrong before the fix | [Bundle 2][pb-w2], patch 01 |
| `qubes-gui-agent-xen-hvm-stubdom`, `txrx-vchan.c` and `double-buffer.c` | `read_data()` loops forever when the peer closes. `write_data()` passes NULL to `memcpy()` and can move its offset out of the buffer. | Source. 4 of 6 cases fail before the fix, one hangs | [Bundle 2][pb-w2], 02a and 02b |
| `qubes-gui-agent-linux`, `gui-agent/vmside.c` | The `_XEMBED_INFO` handler ignores docked windows, treats a failed property read as success and reads 32-bit items as `int`. | Source. 2 of 7 cases wrong before the fix | [Bundle 2][pb-w2], 03a |
| `qubes-gui-agent-linux`, `pulse/module-vchan-sink.c` | The source setup sets the card on the sink data. The sink gives an unchecked buffer size to `pa_sink_render()`. | Source. 2 of 3 sink cases wrong before the fix. The source change has no test | [Bundle 2][pb-w2], 03b and 03c |
| `qubes-gui-agent-linux`, `qubes-gui-runuser.c` | It calls `exit()` in a signal handler, skips two allocation checks and fails the session start on a systemd entry without `=`. | Source. 4 of 5 cases wrong before the fix | [Bundle 2][pb-w2], 03d to 03f |
| `qubes-gui-agent-linux`, `qubes-set-monitor-layout` and `qubes-keymap.sh` | A mode name that is a prefix of another is taken as present. Some expansions are unquoted and an output count is not bounded. | Source. 1 of 4 cases wrong before the fix | [Bundle 2][pb-w2], 03g. The keymap script and the output bound are not changed |

Five surfaces came back clean. They were the shared memory image sizes and grant counts in the GUI daemon, the clipboard image checks, the application menu file names, the unmap and override-redirect handling, and the cursor index bounds. We also found 15 more problems that earlier waves already list and left them out.

## Track 3: qrexec, QubesDB, admin daemon and updater

This track read the qrexec, QubesDB, admin daemon, shared utility and updater repositories for task interleaving, event handler re-entry, state machines and buffer handling. We ran each item as a C program with AddressSanitizer and UndefinedBehaviorSanitizer or as a Python test against the unmodified upstream source, and every run confirmed the defect.

| Where | What goes wrong | How it was checked | Patch |
|---|---|---|---|
| `qubes-core-qrexec`, `libqrexec/process_io.c` | If the local side closes its input while data is still buffered, the loop never ends after the vchan disconnects. | C program. The loop spins past the disconnect until a timer kills it | [Bundle 3][pb-w3], 02-1 |
| `qubes-core-qubesdb`, `client/qdb-client.c` | Watch events that arrive during another command come out in reverse order and are hidden from `poll()`. A closed connection leaves its descriptor registered in `qubesd`. | C and Python programs | [Bundle 3][pb-w3], patch 03 fixes the order only. The hidden events and the descriptor are not changed |
| `qubes-core-admin`, `qubes/vm/dispvm.py` | A preloaded disposable is listed before its disk exists. One that is discarded during creation still starts and runs unpaused. One that fails to start makes the caller wait 72 seconds. | Python test with a mock | [Bundle 3][pb-w3], 04-5 and 04-6 fix the unpaused start only |
| `qubes-core-admin`, `qubes/firewall.py` | `Firewall.save()` starts a timer on every call and never cancels one, so a removed qube raises an error or a new qube of the same name loses its `firewall.xml`. | Python test | [Bundle 3][pb-w3], 04-1 and 04-2 |
| `qubes-core-admin`, `qubes/app.py` and `qubes/api/admin.py` | Adding a pool, reverting a volume, clearing a volume and starting a backup each check a state before an `await` and act after it. Two requests can interleave. | Python test | None, see [below](#bugs-without-a-patch) |
| `qubes-core-admin`, `qubes/qmemman/systemstate.py` | `save_mem()` compares a string domain ID with the integer Xen reports, so every request to keep the memory of a rebooting qube fails. | Python test | [Bundle 3][pb-w3], 04-3 and 04-4 |
| `qubes-linux-utils`, `qmemman/meminfo-writer.c` | The `parse()` loop guard is inverted, so a missing `SwapFree` line reads past the buffer, and a line without `kB` leaves a stale length. | C program. AddressSanitizer reports a stack buffer overflow | [Bundle 3][pb-w3], patch 01 |
| `qubes-core-admin-linux`, `vmupdate/update_manager.py` | `qubes-vm-update` waits forever when a worker process is killed before it reports its end. | Python test | None, see [below](#bugs-without-a-patch) |
| `qubes-core-qrexec`, `agent/qrexec-agent.c` and `qrexec_policy_daemon.py` | With all 256 slots in use the agent starts a connection and never reports its end, and the client socket stays open. A malformed policy line raises an unhandled error. | C program for the agent and a Python test for the policy daemon | [Bundle 3][pb-w3], 02-2 to 02-5. The cancel of a confirmation dialog when the requester leaves is not changed |

Four surfaces came back clean. They were the backup profile path join, the volume import size and early end of input, the GUI policy check across GUI domains and the udev block script quoting.

## Track 4: RPC apps, split credential tools, device proxies and build tools

The first model we gave this track to refused it, and a second model then did the work in 49 turns. The [model list](#models-used) names both. The track read the USB and input proxies, the image and PDF converters, both split-gpg tools, split-ssh and the U2F proxy. It also read the agent RPC and network scripts, the RPM parser, the builder and the Salt modules. Three C checks with AddressSanitizer and UndefinedBehaviorSanitizer and ten Python checks confirmed the items.

| Where | What goes wrong | How it was checked | Patch |
|---|---|---|---|
| `qubes-app-u2f`, `hidemu.py` and `qctap_proxy.py` | A CTAP2 reply carries the wrong command tag. When two keys are allowed and the second is inserted, the first key's "no credential" answer ends the sign-in. | Python test | [Bundle 4][pb-w4], 05a-0, 05a-1 and 05b-1. Two open upstream pull requests overlap it |
| `qubes-core-agent-linux`, `qubes.GetImageRGBA` | For a multi-frame image it announces the size of frame 0 and sends every frame, so the reader fails. | Python test | [Bundle 4][pb-w4], 02a-1 |
| `qubes-app-linux-pdf-converter`, `server.py` and `client.py` | A failing page leaves tasks running and raises `AttributeError`. A `pdfinfo` output in another encoding fails, and a second `run()` appends the resolution twice. | Python test | [Bundle 4][pb-w4], 04a-1 and 04a-2 |
| `qubes-app-linux-split-gpg2`, `splitgpg2/__init__.py` | With `allow_keygen = yes`, keys that a client generated are deleted when the source keyring directory changes. | Python test | [Bundle 4][pb-w4], 01a-1 |
| `qubes-app-linux-split-gpg`, `gpg-server.c` and `multiplex.c` | A command header that arrives in two reads is rejected. A partial write drops bytes and breaks the frame stream. The client wrapper passes one spelling of `--auto-key-locate` through. | C program and Python test | None, see [below](#bugs-without-a-patch) |
| `qubes-app-linux-usb-proxy` and `qubes-app-linux-input-proxy` | `usb-export` tests `&&` where an `or` is meant and uses the wrong variables. An unplugged device makes `usb-reset` raise. `input-proxy-receiver` skips a NULL check after `calloc()`. | Python test | None, see [below](#bugs-without-a-patch) |
| `qubes-core-agent-linux`, `setup-ip` and `qvm-connect-tcp` | `setup-ip` aborts when the secondary DNS server is empty. `qvm-connect-tcp` announces `localhost` but listens on all addresses. | Python test that runs the scripts | [Bundle 4][pb-w4], 02a-2 and 02a-3. A user who relied on the wide listen address must now forward the port another way |
| `qubes-core-agent-linux`, `qvm-template-repo-query` | Key paths are rewritten once per line and key files are written without a path check. A failed download breaks the byte count in some locales. | Python test that runs the script | None, see [below](#bugs-without-a-patch) |
| `qubes-core-agent-linux`, `tar2qfile.c` | V7 regular files are skipped. A filter `vm1` also matches `vm10/`. A size on a directory or link entry makes it skip data. | C program with sanitizers | [Bundle 4][pb-w4], 02a-4 |
| `qubes-rpm-oxide`, `rpmgetsigheadersize` and `immutable.rs` | The signature header size leaves out the 8-byte padding, and bad input panics. The length of the alternate payload digest is not checked. | Python test | [Bundle 4][pb-w4], 03a-1 and 03a-2 |
| `qubes-builderv2`, container and local executors, `verify-file` | The podman path fails when `environment` is omitted. The builder directory is placed unquoted in a `sed` command. Only one of several public key files is checked. | Python test | None, see [below](#bugs-without-a-patch) |
| `qubes-mgmt-salt-dom0-qvm`, `ext_module_qvm.py` and `ext_state_qvm.py` | Detaching a device raises `TypeError`. The `defualt` service spelling is ignored, duplicate names skip entries and `template_installed` returns the wrong comment. | Python test | [Bundle 4][pb-w4], 06a-1 to 06a-3 |

Six surfaces came back clean. They were colons in USB serial numbers, the event stream and bit tests in the input proxy, and extra commands during a GPG `INQUIRE`. The others were credential scoping across allowed keys, the old package option and signature tag handling, and the symlink checks of the image copy.

## Bugs without a patch

| Bug | Why there is no patch |
|---|---|
| `qubes-vhost-frontend` XenStore watch queue | Not written in this wave. The unbounded queue sits in the pinned `rust-vmm-xen` crate as well as in the daemon, and Bundle 1 covers only the three Qubes repositories |
| `qubes-core-admin` Admin API races | Not written in this wave. A fix needs a lock or a reserved name across four handlers |
| `qubes-core-admin-linux` updater hang | A worker killed by a signal never finishes its task, so a callback or an `AsyncResult.ready()` check would change nothing, and `Pool.join()` blocks too. A fix needs a way to tell which qube a dead worker updated |
| `qubes-app-linux-split-gpg` header read and write | Not written in this wave |
| `qubes-app-linux-usb-proxy` and `qubes-app-linux-input-proxy` error paths | Not written in this wave |
| `qvm-template-repo-query` key handling | Not written in this wave |
| `qubes-builderv2` executors and `verify-file` | Not written in this wave |

Four of the rows marked "Not written in this wave" now have patches in the [follow-up bundle](#follow-up-28-patches-for-six-more-repositories) below.

## Follow-up: 28 patches for six more repositories

Later on 30 December 2026 a companion bundle, [`proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230`](../../proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230), was published in commit `57d89e9fd468`. It holds 28 patch files for six repositories: 17 minimal fixes and 11 test commits. The bundle gives patches to four rows of [Bugs without a patch](#bugs-without-a-patch) that said "Not written in this wave". Those are the split-gpg header read and write, the USB and input proxy error paths, the `qvm-template-repo-query` key handling and the builder `verify-file` check. It also fixes the podman container executor, so only the `sed` quoting in the local executor stays unpatched. The bundle also fixes small bugs in the same repositories that this page does not list. The bundle page says what each patch changes and what it leaves alone.

The intro and the bundle table above count 73 patch files in five folders and 31 of 38 bugs. Those figures stay as published and do not include this bundle. We opened no upstream pull request. The tests run the real scripts and programs with stubs for the package manager, the downloader, the signature tools, sysfs and the container client. None of them ran inside a Qubes OS installation or with a real USB device.

| Repository | Base commit | Tree after all patches | Fixes | Tests |
|---|---|---|---:|---:|
| `qubes-app-linux-split-gpg` | `7cf73390709f` | `8c103e6ac5e4` | 3 | 2 |
| `qubes-app-linux-usb-proxy` | `7c09f19ec505` | `1b0278d82705` | 2 | 1 |
| `qubes-app-linux-input-proxy` | `7d6ceb87f1b2` | `a39da0c56a31` | 2 | 1 |
| `qubes-core-agent-linux` | `b7b82087aaf3` | `bbd38748057d` | 5 | 3 |
| `qubes-builderv2` | `2dfa6e104f91` | `2fdfff080ade` | 4 | 3 |
| `qubes-mgmt-salt` | `f3619c8a669c` | `aedda7d0ac02` | 1 | 1 |

The patch files by repository, in the order they apply. The fix patches come first, and each test patch is built to fail on the base commit and pass with the fixes.

- `qubes-app-linux-split-gpg`. Fixes: [01a-1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/01a-1-split-gpg-gpg-server-read-the-whole-command-header.patch), [01a-2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/01a-2-split-gpg-multiplex-write-complete-frames.patch), [01a-3](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/01a-3-split-gpg-gpg-client-wrapper-ignore-auto-key-locate-local-wkd.patch). Tests: [01b-1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/01b-1-split-gpg-tests-read-and-write-short-chunks-in-gpg-server.patch), [01b-2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/01b-2-split-gpg-tests-check-auto-key-locate-in-gpg-client-wrapper.patch).
- `qubes-app-linux-usb-proxy`. Fixes: [02a-1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/02a-1-usb-proxy-usb-export-skip-a-usb-device-that-has-no-busnum-or-devn.patch), [02a-2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/02a-2-usb-proxy-usb-reset-report-a-device-that-is-gone.patch). Tests: [02b-1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/02b-1-usb-proxy-tests-check-usb-export-and-usb-reset-with-a-fake-sysfs.patch).
- `qubes-app-linux-input-proxy`. Fixes: [03a-1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/03a-1-input-proxy-input-proxy-receiver-check-the-device-name-allocation.patch), [03a-2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/03a-2-input-proxy-qubes-input-trigger-exit-when-an-event-has-no-action.patch). Tests: [03b-1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/03b-1-input-proxy-tests-check-receiver-and-qubes-input-trigger-errors.patch).
- `qubes-core-agent-linux`. Fixes: [04a-1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/04a-1-core-agent-qvm-template-repo-query-rewrite-every-key-path-of-a-rep.patch), [04a-2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/04a-2-core-agent-qvm-template-repo-query-keep-key-files-in-the-keys-dire.patch), [04a-3](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/04a-3-core-agent-qvm-template-repo-query-read-the-dd-byte-count-in-any-l.patch), [04a-4](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/04a-4-core-agent-bind-dirs-resolve-a-symlink-into-a-missing-directory.patch), [04a-5](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/04a-5-core-agent-qvm-actions-stop-when-there-are-no-files.patch). Tests: [04b-1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/04b-1-core-agent-tests-check-qvm-template-repo-query-with-stubs.patch), [04b-2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/04b-2-core-agent-tests-check-bind-dirs-with-a-symlink-to-a-missing-direc.patch), [04b-3](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/04b-3-core-agent-tests-check-that-qvm-actions-sh-stops-without-files.patch).
- `qubes-builderv2`. Fixes: [05a-1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/05a-1-builderv2-executors-allow-a-container-run-without-an-environment.patch), [05a-2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/05a-2-builderv2-verify-file-check-that-every-public-key-file-exists.patch), [05a-3](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/05a-3-builderv2-verify-file-remove-the-temporary-keyring-on-failure.patch), [05a-4](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/05a-4-builderv2-fetch-show-the-hash-that-a-tag-points-to-in-the-error-m.patch). Tests: [05b-1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/05b-1-builderv2-tests-run-a-podman-container-without-an-environment.patch), [05b-2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/05b-2-builderv2-tests-check-verify-file-with-several-public-key-files.patch), [05b-3](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/05b-3-builderv2-tests-check-the-error-for-a-tag-that-points-at-another.patch).
- `qubes-mgmt-salt`. Fixes: [06a-1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/06a-1-mgmt-salt-ssh-wrapper-quote-the-scp-target-and-reject-extra-argum.patch). Tests: [06b-1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/57d89e9fd468055503acfec6ccc2774ec40b6936/proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230/06b-1-mgmt-salt-tests-check-the-scp-mode-of-ssh-wrapper.patch).

## What this changes for readers

No fixed package exists for any of these bugs, and we have not submitted them upstream. Nothing here asks you to change a default install. The virtio-gpu items matter only if you build the R4.4 preview, and the kernel items only if you run the `qubes-dev` kernel.

If you use `qvm-connect-tcp`, note that it listens on all addresses today, so avoid it on a qube that other networks can reach. If you give a qube two FIDO2 keys through the U2F proxy and sign-in fails with the second key, the first key's answer is the likely cause.

## Source references

The commits of the repositories with findings, each linked by its full 40-character SHA.

| Repository | Commit |
|---|---|
| `qubes-vhost-frontend (xenbus)` | [`7f6c41f28c36`](https://github.com/QubesOS/qubes-vhost-frontend/commit/7f6c41f28c36245c3de63fc848b3a40e7510bd3b) |
| `qubes-virtgpu-host (main)` | [`a1c072b6a8b5`](https://github.com/QubesOS/qubes-virtgpu-host/commit/a1c072b6a8b5ec0646666cbea162d79797f37f19) |
| `linux-next (qubes-dev)` | [`58840e5e0a51`](https://github.com/QubesOS/linux-next/commit/58840e5e0a51bf2b68e910cb85a803b8b9d81f06) |
| `qubes-desktop-linux-xfce4-xfwm4` | [`4ff19c6e6061`](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/commit/4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f) |
| `qubes-gui-agent-xen-hvm-stubdom` | [`9c7c0302c40b`](https://github.com/QubesOS/qubes-gui-agent-xen-hvm-stubdom/commit/9c7c0302c40b8c1c31accabe66fc40bff443996f) |
| `qubes-gui-agent-linux` | [`da90c4ff73e9`](https://github.com/QubesOS/qubes-gui-agent-linux/commit/da90c4ff73e9db5f6a25971af29737cce039d149) |
| `qubes-core-admin` | [`8e45f31d198d`](https://github.com/QubesOS/qubes-core-admin/commit/8e45f31d198d5e70a991e77ab38395ea60424ada) |
| `qubes-core-qrexec` | [`e0e9458a9e3a`](https://github.com/QubesOS/qubes-core-qrexec/commit/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770) |
| `qubes-core-qubesdb` | [`f018c1646439`](https://github.com/QubesOS/qubes-core-qubesdb/commit/f018c1646439f1c1ae9a655798e87d6211ca864f) |
| `qubes-core-admin-linux` | [`3cddca7df6b8`](https://github.com/QubesOS/qubes-core-admin-linux/commit/3cddca7df6b8223894f446ce1b2b159c8a1eddfd) |
| `qubes-linux-utils` | [`fc2391371f38`](https://github.com/QubesOS/qubes-linux-utils/commit/fc2391371f38e23cd996822fb6950a18a0a311db) |
| `qubes-app-u2f` | [`c3e581b080c4`](https://github.com/QubesOS/qubes-app-u2f/commit/c3e581b080c4315a3d311bdc4d5ac873cfcfa796) |
| `qubes-core-agent-linux` | [`b7b82087aaf3`](https://github.com/QubesOS/qubes-core-agent-linux/commit/b7b82087aaf33042bae818978a7606c12079c11d) |
| `qubes-app-linux-pdf-converter` | [`653c74b0ada4`](https://github.com/QubesOS/qubes-app-linux-pdf-converter/commit/653c74b0ada4b3661eb18b8fc6f290e7d26c9ccf) |
| `qubes-app-linux-split-gpg2` | [`c72f19ce425e`](https://github.com/QubesOS/qubes-app-linux-split-gpg2/commit/c72f19ce425e16f5120322422c52ad1568ffcbb2) |
| `qubes-app-linux-split-gpg` | [`7cf73390709f`](https://github.com/QubesOS/qubes-app-linux-split-gpg/commit/7cf73390709f547cfa5065d74b3c7849183d10ae) |
| `qubes-app-linux-usb-proxy` | [`7c09f19ec505`](https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/7c09f19ec50519fafa578d7edace23e6f8be8760) |
| `qubes-app-linux-input-proxy` | [`7d6ceb87f1b2`](https://github.com/QubesOS/qubes-app-linux-input-proxy/commit/7d6ceb87f1b25bdff97811a91fc508f9fe783544) |
| `qubes-rpm-oxide` | [`7d453a288966`](https://github.com/QubesOS/qubes-rpm-oxide/commit/7d453a288966e12e0fd174be0f2208efc1c2bb6b) |
| `qubes-builderv2` | [`2dfa6e104f91`](https://github.com/QubesOS/qubes-builderv2/commit/2dfa6e104f91eceb8e46bd37ed4d2a80be593f03) |
| `qubes-mgmt-salt-dom0-qvm` | [`763d186277bb`](https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/commit/763d186277bb74a7e5d1c6bcfbf1e7ca39400591) |
| `qubes-wl-cross-domain-proxy (qubes-dev)` | [`8824e1e575bf`](https://github.com/QubesOS/qubes-wl-cross-domain-proxy/commit/8824e1e575bf994f1a31eefea918122cd64338f7) |

<details id="models-used">
<summary>Models used</summary>

| Step | Model |
|---|---|
| Virtio-gpu preview stack and `linux-next` track, 43 model turns | Gemini 4 Neon |
| GUI, stubdomain and xfwm4 track, 30 model turns | Gemini 4 Neon |
| qrexec, QubesDB and admin daemon track, 75 model turns | Gemini 4 Carbon |
| RPC apps, device proxies and build tools track, started on GPT 6.3 Astra, whose safety classifier refused it, and run in 49 model turns | Gemini 4 Carbon |
| Defensive patches, tests, commit messages and bundle pages | Claude Sonnet 5.5 |
| Cross-family review of the five patch bundles | Gemini 4 Neon and Gemini 4 Carbon, as each bundle page lists |
| This page and the root README update | Claude Sonnet 5.5 |
| Cross-family review of this page and the root README update | Gemini 4 Carbon |
| Follow-up section on this page and the root README entry for the companion bundle | Claude Sonnet 5.5, reviewed by Gemini 4 Carbon |
| The companion bundle of 28 patches, its tests and its page | Claude Sonnet 5.5, reviewed by Gemini 4 Carbon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found the items, Claude Sonnet 5.5 wrote patches and page, Gemini 4 Carbon reviewed them, and nobody checked by hand.
