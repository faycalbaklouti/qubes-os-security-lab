# <a name="verified-non-qsb--downgraded-pass-4-memory-safety-fixes-pacat-simple-vchan-libxenvchan-vchan-socket-proxy-xen-pciback-xen-scsiback-qrexec-daemon-libxl_qmp-xsidec-get_paged_frame"></a>Crashes, hangs and memory errors in dom0 audio and vchan helpers, Xen backends, qrexec and libxl

Nine bugs in dom0 or Xen can crash or hang a daemon or corrupt its memory. Some can be triggered by a qube against its own audio or GUI daemon. Others need a compromised stubdomain, a kernel module that Qubes OS doesn't load, or an error on the host. 

Hostile verification confirmed all nine upstream defects but found no demonstrated security vulnerability under the Qubes threat model. Each falls below this tracker's QSB bar because it only denies service, affects an unloaded module, requires a host error or stays within one domain. These are memory-safety and lifecycle bugs in dom0 or the hypervisor. 

| Status | 18 December 2026 |
|---|---|
| Severity | MEDIUM on this tracker's scale: defence in depth, availability and upstream hardening. The scsiback bug is HIGH upstream where the module is loaded. |
| Threat model | Outside: denial of service only, an unloaded module, a host error, or one domain |
| Shown by | Hostile verification, `objdump` of the live 6.18.64 kernel, and sanitizer harnesses that fail before and pass after each fix. The qrexec fix was also checked live. |
| Upstream | Three items are in open pull requests or an RFC, the rest not sent, see [Upstream](#upstream) |
| Fix | Standalone patches in this repository for all nine |
| Workaround | Keep `xen-scsiback` unloaded, and turn off audio where it isn't needed |

## <a name="finding-by-finding-summary-with-hostile-verification-caveats"></a>The nine bugs and their limits

### 1. The audio helper reuses freed pointers after a reconnect

When `pacat-simple-vchan` in `qubes-gui-daemon` reconnects, it doesn't zero the pointers it freed, and it closes the QubesDB watch descriptor twice. ASan with the real `libpulse-mainloop-glib.so.0` showed a write fault and a double free.

A guest alone can trigger only an abort, an unbounded leak of PulseAudio operations, a main-loop leak and a double close. The use-after-free and double free also need the PulseAudio stream to end while it is still being created, or a QubesDB or out-of-memory failure on reconnect.

The fix [`11330c-qubes-gui-daemon-pacat-vchan-main.patch`](../../patches/verified/userspace-c/11330c-qubes-gui-daemon-pacat-vchan-main.patch), with [`r43`](../../patches/verified/userspace-c/11330c-qubes-gui-daemon-pacat-vchan-r43.patch), supersedes the partial draft [`23-qubes-gui-daemon`](../../patches/fourth-pass/23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch). It checks the stream before using it, releases every cork and drain operation and the main loop, and resets the pointers and descriptors on reconnect. It passes Fedora 41 and 44 `-Werror` builds and ASan/LSan.

### 2. libxenvchan frees uninitialized fields when setup fails

Xen's `libxenvchan` allocates its control structure with `malloc()` instead of `calloc()`. On setup failure, it frees an uninitialized path and buffer and unshares grants it never shared. It also leaves a blocking flag uninitialized in the root-owned `vchan-socket-proxy`. ASan showed it.

Patch 10 is [WITHDRAWN](../../patches/fourth-pass/10-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch), because of its unsafe `xenstored` hunk. The verified standalone fixes are [`11327b-xen-419-libxenvchan-init-cleanup.patch`](../../patches/verified/userspace-c/11327b-xen-419-libxenvchan-init-cleanup.patch) and [`11327b-qubes-core-vchan-xen-init-cleanup-main.patch`](../../patches/verified/userspace-c/11327b-qubes-core-vchan-xen-init-cleanup-main.patch), with [`r43`](../../patches/verified/userspace-c/11327b-qubes-core-vchan-xen-init-cleanup-r43.patch).

### 3. vchan-socket-proxy miscounts on `EAGAIN` and mishandles the reconnect marker

On `EAGAIN`, the proxy's input counter drops to `-1`, which wraps the size of a later `memmove`. ASan showed this on the local socket from libxl only. Qubes Patch `0609` (`0607` on `main`) runs the proxy with a reconnect marker in dom0's client mode. A stubdomain that sends the marker byte makes it close an accepted descriptor twice and carry old output into the next QMP session, with no memory corruption.

Patch 10 doesn't touch the proxy or Qubes patch `0609`. The verified standalone fix is [`m2-04-xen-419-vchan-socket-proxy.patch`](../../patches/verified/userspace-c/m2-04-xen-419-vchan-socket-proxy.patch) ([ASan and build log](../../verification/verified-patches/userspace-c/m2-04-vchan-socket-proxy-build-and-test.log)).

### 4. pciback unbinds its interrupt before its work is done

On disconnect, `xen-pciback` unbinds its interrupt handler before it waits for pending work. This was verified in the live 6.18.64 `xen-pciback.ko`. Qubes connects `xen-pciback` to the stubdomain (`sys-net-dm`, `sys-usb-dm`), not the HVM. The late-EOI use-after-free doesn't occur on normal paths.

A stubdomain can reliably deadlock dom0's `xenwatch` by keeping the device active across the closing state. The fix is [`11331f-linux-xen-pciback.patch`](../../patches/verified/linux-kernel/11331f-linux-xen-pciback.patch) ([ASan and Kbuild log](../../verification/verified-patches/linux-kernel/11331f-asan-pre-post.log)), which replaces [withdrawn patch 17](../../patches/fourth-pass/17-linux-xen-pciback-and-scsiback-fixes.patch).

### 5. scsiback has four memory bugs, in a module Qubes doesn't load

The live 6.18.64 `xen-scsiback.ko` has a crash on a zero-size scatter list, an 8-byte read past the end of a page, a double fetch of a length from the shared page, and a use-after-free on disconnect. A fifth finding was only a UBSAN warning. This falls below the QSB bar because Qubes OS 4.3.2 never loads `xen-scsiback`.

The fix is [`11331g-linux-xen-scsiback.patch`](../../patches/verified/linux-kernel/11331g-linux-xen-scsiback.patch) ([ASan and Kbuild log](../../verification/verified-patches/linux-kernel/11331g-asan-pre-post.log)), which replaces [withdrawn patch 17](../../patches/fourth-pass/17-linux-xen-pciback-and-scsiback-fixes.patch).

### 6. qrexec-daemon reads past its table and can dereference NULL

`qrexec-daemon` reads one entry past its table of 256 pending calls, made worse because it leaks the slots of policy handlers killed by a signal. A forked per-request child also dereferences a NULL command line.

The fail-closed fix is [`11331a-qubes-core-qrexec-daemon-safety-main.patch`](../../patches/verified/userspace-c/11331a-qubes-core-qrexec-daemon-safety-main.patch), with [`r43`](../../patches/verified/userspace-c/11331a-qubes-core-qrexec-daemon-safety-r43.patch) ([ASan and pytest log](../../verification/verified-patches/userspace-c/11331a-qrexec-build-and-test.log)). It replaces [withdrawn patch 25](../../patches/fourth-pass/25-qubes-core-qrexec-daemon-oob-and-null-deref.patch), and it was verified live in [Trace 30](../../traces/30-live-qrexec-11331a-h02-pre-and-post-fix.txt).

### 7. libxl's QMP client can be made to assert

libxl uses a fixed initial QMP message ID. A compromised stubdomain can reply before libxl flushes its request, triggering an assertion in the root-owned `virtxend`. This only denies service.

Patch 10 doesn't touch the QMP code. The verified standalone fix is [`libxl-qmp-01-xen-419-qmp-txbuf-guard.patch`](../../patches/verified/userspace-c/libxl-qmp-01-xen-419-qmp-txbuf-guard.patch) ([ASan and build log](../../verification/verified-patches/userspace-c/libxl-qmp-01-build-and-test.log)).

### 8. The GUI daemon clears the clipboard without its lock and leaks rejected data

A zero-length or oversized clipboard message makes the GUI daemon clear the clipboard without taking the lock, checking timestamps or resetting the request flag. Discarding a message by timestamp leaks 256 KiB per message.

Old patch 23 touched only the audio helper. The verified standalone fix is [`w2-5-05-qubes-gui-daemon-clipboard-clear-main.patch`](../../patches/verified/userspace-c/w2-5-05-qubes-gui-daemon-clipboard-clear-main.patch), with [`r43`](../../patches/verified/userspace-c/w2-5-05-qubes-gui-daemon-clipboard-clear-r43.patch) ([ASan and LSan log](../../verification/verified-patches/userspace-c/w2-5-05-gui-daemon-clipboard-build-and-test.log)).

These patches apply only to trees up to `v4.3.18`. Upstream `v4.3.20` (5 December 2026) merged its own clipboard fixes, for oversize and empty error handling, the discarded-reply leak and the paste event time. We haven't retested these cases on `v4.3.20`.

### 9. A grant-table lookup skips a read-only check

In Xen, the grant-table function `get_paged_frame()` doesn't refuse a writable mapping of a read-only or ioreq-server page. That bypasses an EPT read-only or ioreq write trap inside one domain, and only a debug build asserts on it.

The verified standalone fix is [`11327-09-xen-419-gnttab-ro-and-ioreq-write-guard.patch`](../../patches/verified/xen-qemu/11327-09-xen-419-gnttab-ro-and-ioreq-write-guard.patch), which supersedes the snapshot [`09-xen-419`](../../patches/fourth-pass/09-xen-419-p2m-pod-ioreq-superpage-and-gnttab-ro.patch).

<details>
<summary>Source locations and mechanisms</summary>

Bug 1 is in `qubes-gui-daemon/pulse/pacat-simple-vchan.c`. Across `quit: -> goto main;`, the freed pointers `u.play_stdio_event`, `u.control_socket_event` and `u.qdb_*` are not zeroed, and `control_cleanup()` double-closes the QubesDB watch FD. A guest alone triggers a `SIGABRT` (`pa_stream_is_corked(NULL)` at `:487`), an unbounded `pa_operation*` leak (`:482, 509`), a `GMainLoop` leak and an `EBADF` double close. The use-after-free and double free additionally require PulseAudio stream termination during `PA_STREAM_CREATING`, or a QubesDB or OOM failure on reconnect. The fix guards `u->play_stream != NULL` before `pa_stream_is_corked()`, calls `pa_operation_unref()` on all cork and drain operations, and calls `g_main_loop_unref()`.

Bug 2 is in Xen `tools/libs/vchan/init.c:338-379, 416-430`. `malloc()` instead of `calloc()` leads to an uninitialized `xs_path` and buffer `free()` and `xengntshr_unshare()` on init errors, and leaves `ctrl->blocking` uninitialized.

Bug 3 is in Xen `tools/vchan/vchan-socket-proxy.c:98-114, 338-361` and Qubes Patch `0609`. `if (ret) insiz += ret;` decrements `insiz` to `-1` on `EAGAIN`, which wraps the `memmove` size; it is ASan-proven, on the local AF_UNIX `input_fd` only. Patch `0609` runs `--reconnect-marker=1` in dom0 client mode, so a stubdomain sending `0x01` triggers an accepted-FD double close (`EBADF`) and carries the retained `outbuf` into the next QMP session.

Bug 4 is in Linux `6.18.64` `drivers/xen/xen-pciback/xenbus.c:67-86`. `xen_pcibk_disconnect()` calls `unbind_from_irqhandler()` **before** `flush_work(&pdev->op_work)`. The hostile refutations (`v-m4-kernel`): (a) Qubes connects `xen-pciback` to the stubdomain, not the HVM; (b) the `pm_ctrl_write` `lateeoi_list_add()` use-after-free is refuted on normal paths, because `system_wq` is `WQ_PERCPU` and `irq_epoch` increments before `op_work` starts. The confirmed deadlock holds `_XEN_PCIF_active = 1` across `XenbusStateClosing`.

Bug 5 is in Linux `6.18.64` `drivers/xen/xen-scsiback.c:521-613`, an unloaded `=m` module in Qubes. It is a `ZERO_SIZE_PTR` `sg_init_table` crash, an 8-byte adjacent-page read out of bounds, a shared-page `seg->length` double fetch, and a `scsiback_disconnect()` teardown use-after-free. Sub-bug 3, `seg[26]`, was downgraded to a UBSAN warning splat only.

Bug 6 is in `qubes-core-qrexec/daemon/qrexec-daemon.c:603-615, 822-823` and `qrexec-daemon-common.c:577-579`. It is a global `.bss` read out of bounds past `policy_pending[256]`, compounded by `reap_children()` leaking slots for signal-terminated children, and a NULL dereference (`cmd->cmdline`) in `handshake_and_go()`, which affects the forked per-request child at `qrexec-daemon.c:1252`.

Bug 7 is in Xen `tools/libs/light/libxl_qmp.c:1459-1782`. The deterministic initial QMP `id` (`0x786c7101`) lets a compromised stubdomain pipeline a reply before `POLLOUT` flushes `ev->tx_buf`, hitting `assert(!ev->tx_buf)`.

Bug 8 is in `qubes-gui-daemon/gui-daemon/xside.c:1357-1381, 1483-1488`. A zero-length or oversized `MSG_CLIPBOARD_DATA` calls `clear_clipboard()` without `inter_appviewer_lock()`, timestamp checks, or resetting `g->clipboard_requested = 0`, and the timestamp-discard path leaks `untrusted_data`.

Bug 9 is in Xen `xen/common/grant_table.c:498-533`. `get_paged_frame()` omits `!readonly && (p2mt == p2m_ram_ro || p2mt == p2m_ioreq_server)`, an intra-domain EPT RO/ioreq write-trap bypass behind a debug-only `ASSERT_UNREACHABLE`.

</details>

## <a name="workaround--fix"></a>Workaround

Keep `xen-scsiback` blacklisted or unloaded, which is the default in Qubes. To avoid exposing `pacat-simple-vchan`, turn off audio on untrusted qubes that don't need it. In dom0:

```bash
qvm-prefs untrusted audiovm ''
```

## Fixes and testing

All nine standalone patches were built with `-Werror` and tested under sanitizers. They are in [`patches/verified/`](../../patches/verified/README.md), with indexes for [userspace C](../../patches/verified/userspace-c/README.md), the [kernel](../../patches/verified/linux-kernel/README.md) and [Xen](../../patches/verified/xen-qemu/README.md). The qrexec fix `11331a` was also verified live in `qrexec-daemon` ([Trace 30](../../traces/30-live-qrexec-11331a-h02-pre-and-post-fix.txt)).

The evidence is hostile verification (`v-m1m2`, `v-m4-kernel`, `v-w2-xen`), `objdump` of the live `6.18.64` kernel, and ASan/UBSan harnesses that fail before each fix and pass after it ([Traces 18](../../traces/18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt), [19](../../traces/19-asan-linux-61864-xen-netback-pciback-scsiback.txt), [22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt)).

The old bundles remain [withdrawn](../../patches/WITHDRAWN.md): [`09-xen-419`](../../patches/fourth-pass/09-xen-419-p2m-pod-ioreq-superpage-and-gnttab-ro.patch), [`10-xenstored-libxenvchan`](../../patches/fourth-pass/10-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch), [`17-linux-pciback-scsiback`](../../patches/fourth-pass/17-linux-xen-pciback-and-scsiback-fixes.patch), [`23-qubes-gui-daemon`](../../patches/fourth-pass/23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch) and [`25-qubes-core-qrexec`](../../patches/fourth-pass/25-qubes-core-qrexec-daemon-oob-and-null-deref.patch).

## Upstream

As of 17 December 2026: [submissions](../../docs/submissions.md), [manifest](../../docs/audit-completion-and-submission-manifest-2026-12-11.md) and [unsent patches](../../docs/not-sent-accounting-2026-12-12.md#3-d-xen).

| Bug | State |
|---|---|
| 1. Audio helper | The abort and the leak: [qubes-gui-daemon#200][pr200], open |
| 2. libxenvchan | An RFC to xen-devel on 11 December 2026 has the same `calloc()` change and `NULL` guard. The Qubes copy is [qubes-vmm-xen#224][pr224], open. |
| 3. vchan-socket-proxy | Not sent: no impact. The proxy's socket comes from libxl in dom0, and the stubdomain is already the QMP peer. |
| 4. pciback | Not sent: it needs a compromised stubdomain or a real AER event |
| 5. scsiback | Not sent: Qubes doesn't load the module |
| 6. qrexec-daemon | The table read and the leaked slots: [qubes-core-qrexec#256][pr256] for [qubes-issues#11331][i11331] and [#11399][i11399], all open. The NULL dereference was not sent: it is not in 4.3.2. |
| 7. libxl QMP | Pending as low priority |
| 8. Clipboard | Upstream `v4.3.20` has its own fixes |
| 9. Grant table | No submission recorded |

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check tested whether an attacker could control the instruction pointer (`RIP`). For `qrexec-daemon` and the `/dev/xen/*` drivers it found `0` dynamic indirect calls and no path from another domain. For the GUI, audio and notification bugs, no tested case gave cross-qube `PC` control. After the fixes, all subtests pass with `PC_CONTROLLED = 0`.

<details>
<summary>Results, proof files and commands to rerun both checks</summary>

The first proof, `lane-08-11331-dom0-xen-devs-qrexec`, classifies `qrexec-daemon` as Class A1 and `/dev/xen/*` as Class B (`0660 root:qubes`, local only). `PC_CONTROLLED = 0` before and after the fixes.

`elf_cfg_check.py` found `0` dynamic indirect calls across all `4,919` `.text` instructions of `qrexec-daemon`, with `0` non-CRT dynamic indirect jumps. Only the 2 glibc CRT startup stubs `register_tm_clones`/`deregister_tm_clones` use `jmp *%rax`. `struct _policy_pending` has `0` pointers, and `i == 256` only reads the adjacent `.bss` `clients[0].version` into `qrexec_log`. It also found `0` indirect calls across `xen-gntalloc.ko` (`24` functions), `xen-gntdev.ko` (`98`), `xen-privcmd.ko` (`58`), `xen-scsiback.ko` (`92` functions, unloaded by default) and `xen_pcibk_disconnect`.

The mechanism suites ([Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M3`/`M7`, [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M9`) confirm PIE, Full RELRO and NX, an async-signal-safe `sigchld_handler`, and `0` `LD_PRELOAD`/`BASH_ENV` environment fields in `qrexec.h`. After the fixes (`11331a..g`, `11327b`, `m2-04`, `libxl-qmp-01`), `12/12` subtests exit `0` with `PC_CONTROLLED = 0`.

The second proof, `lane-10-11330-gui-agent-pacat-pw`, files its result as Class A1 / B / C: `0` cross-boundary `PC` control before the fixes, under Fedora `-fstack-protector-strong -fcf-protection=full`, and `PC_CONTROLLED = 0` in all cases after them.

In it, `#11330a` (`qubes-guid -p`) is a local command-line flag only (`Class B`, `0` guest reachability). In `#11330b`, the cross-boundary `handle_clipboard_data(0xFFFFFFFF)` faults on an unmapped `+4 GiB` data store in `.text`, and `handle_window_flags` writes at most one X11 `Atom` integer into 16-byte stack alignment padding, 8 bytes *below* `%fs:0x28` (both `PC_CONTROLLED = 0`). The intra-qube `09-LOW` case (`act_fmt == 8`) is caught before `leave`/`ret` by Fedora's `-fstack-protector-strong` `__stack_chk_fail` (`SIGABRT`, `PC_CONTROLLED = 0`), including two-frame `RBP`-pivot attempts ([Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M1`).

`#11330c` (`pacat-simple-vchan`) hits a deterministic `pa_assert` `SIGABRT`. `qubes-notification-proxy` uses `#![forbid(unsafe_code)]` Rust unwind. The `pipewire-qubes` `qdb_watch_source` unload use-after-free is local teardown inside one qube only (`Class B`). After the fixes (`-DFIX_APPLIED`), all subtests exit `0`, even under `-fno-stack-protector`, with `PC_CONTROLLED = 0`.

The proofs are [`lane-08-11331-dom0-xen-devs-qrexec.md`](../../verification/pc-control-proofs/proofs/lane-08-11331-dom0-xen-devs-qrexec.md) and [`lane-10-11330-gui-agent-pacat-pw.md`](../../verification/pc-control-proofs/proofs/lane-10-11330-gui-agent-pacat-pw.md), with their JSON verdicts [`lane-08-11331-dom0-xen-devs-qrexec.json`](../../verification/pc-control-proofs/verdicts/lane-08-11331-dom0-xen-devs-qrexec.json) and [`lane-10-11330-gui-agent-pacat-pw.json`](../../verification/pc-control-proofs/verdicts/lane-10-11330-gui-agent-pacat-pw.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To rerun both checks from a clone:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-08-11331-dom0-xen-devs-qrexec/tests/run_test.py
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-10-11330-gui-agent-pacat-pw/tests/run_test.py
```

</details>

## Corrections to this page

12 December 2026: added [upstream status](#upstream) for each patch.

## Review records

<details>
<summary>Finding IDs, the hostile reviews and the ledger (links)</summary>

The qrexec items are `QREXEC-01` and `QREXEC-02`, and the libxl QMP item is `LIBXL-QMP-01`. The IDs of the other findings are in the [master ledger of the fourth pass](../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md). 

</details>

[pr200]: https://github.com/QubesOS/qubes-gui-daemon/pull/200
[pr224]: https://github.com/QubesOS/qubes-vmm-xen/pull/224
[pr256]: https://github.com/QubesOS/qubes-core-qrexec/pull/256
[i11331]: https://github.com/QubesOS/qubes-issues/issues/11331
[i11399]: https://github.com/QubesOS/qubes-issues/issues/11399

Models used: finding and verification by Gemini 4 Neon, patches by a model the records don't name, patch review by Gemini 4 Neon, text by Claude Opus 5.5.
