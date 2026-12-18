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

[collapsed: Source locations and mechanisms]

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

[collapsed: Results, proof files and commands to rerun both checks]

## Corrections to this page

12 December 2026: added [upstream status](#upstream) for each patch.

## Review records

[collapsed: Finding IDs, the hostile reviews and the ledger (links)]

[pr200]: https://github.com/QubesOS/qubes-gui-daemon/pull/200
[pr224]: https://github.com/QubesOS/qubes-vmm-xen/pull/224
[pr256]: https://github.com/QubesOS/qubes-core-qrexec/pull/256
[i11331]: https://github.com/QubesOS/qubes-issues/issues/11331
[i11399]: https://github.com/QubesOS/qubes-issues/issues/11399

Models used: finding and verification by Gemini 4 Neon, patches by a model the records don't name, patch review by Gemini 4 Neon, text by Claude Opus 5.5.
