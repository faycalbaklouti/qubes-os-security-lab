# Bug-Class Sweep Checklist: Q44-S-0001

Chunk: `Q44-S-0001` (`r44`, class `S`, 128 lines, 1 entry `<header-defs>`)
File: `qubes-core-vchan-xen/windows/include/libvchan.h:1-128`
Comparison against `r43`: byte-for-byte identical (`diff -u` empty; confirmed in `/srv/lanes/qubeswave/r43-delta.tsv`).
Build scope: Windows guest Qubes Windows Tools library (`libvchan.dll` via `windows/vs2022/libvchan/libvchan.vcxproj` and `Makefile.builder` `WIN_SOURCE_SUBDIRS = windows`). Not included or built in Linux dom0, Linux VM, or stubdomain targets (`Makefile`, `vchan/Makefile.linux`, `vchan/Makefile.stubdom`, `rpm_spec/libvchan.spec.in`, `debian/rules`).

## Sweep by Bug Class

### a. C memory & integer safety
- Checked `windows/include/libvchan.h:1-128` line by line for inline functions, function-like macros, struct definitions with padding, and prototype/ABI mismatches against `windows/src/init.c`, `windows/src/io.c`, `windows/src/libvchan_private.h`, `windows/src/vchan-test.c`, and `qubes-core-qubesdb/daemon/db-daemon.c`.
- Lines 25-26 (`#include <windows.h>`, `typedef HANDLE EVTCHN;`): matches Win32 `HANDLE` event-channel model used by `libvchan_fd_for_select()` (`windows/src/io.c:127`) and `WaitForMultipleObjects` (`qubes-core-qubesdb/daemon/db-daemon.c:235-237`).
- Lines 54-55 (`struct libvchan; typedef struct libvchan libvchan_t;`): opaque forward declaration only; no struct layout or padding exposed in the public header.
- Line 57 (`libvchan_logger_t`) and lines 60-110 (all 14 `LIBVCHAN_API` prototypes): every parameter and return type matches its definition in `windows/src/init.c:34,59,84` and `windows/src/io.c:44,48,52,56,60,107,117,127,131,135,139`. The x64-only Visual Studio project (`windows/vs2022/libvchan/libvchan.vcxproj`) uses a single x64 calling convention, and `int logLevel` matches MSVC `enum` (`XENCONTROL_LOG_LEVEL`) width/ABI.
- Lines 78, 81, 84, 87, 107, 110 (`size_t size` parameters with signed `int` return values for `libvchan_write`/`send`/`read`/`recv`/`data_ready`/`buffer_space`): identical to Linux `vchan/libvchan.h:63-73` and Xen's `libxenvchan.h` convention where `-1` signals error; ring sizes and clamping are enforced in the implementation (`windows/src/io.c` / `libxenvchan`), not in this header.
- Result: clean (no memory or integer safety defects in this chunk).

### b. Shared memory & double-fetch
- Checked `windows/include/libvchan.h:1-128` for any direct Xen grant-ring structure layout, volatile/barrier macros, or inline shared-memory accessors.
- None exist in this file; `libvchan_t` is opaque (`lines 54-55`), and all shared-memory ring accesses occur in `libxenvchan` (`qubes-vmm-xen-windows-pvdrivers`) and `windows/src/{init,io}.c` (chunk `Q44-S-0002`).
- Result: clean.

### c. Path, filename & filesystem safety
- Checked `windows/include/libvchan.h:1-128` for path macros, XenStore path templates, or filesystem helpers.
- None exist in this header (XenStore path construction is in `windows/src/init.c:66,125-127`, outside this chunk).
- Result: clean.

### d. Protocol framing & escaping
- Checked `windows/include/libvchan.h:1-128` for wire-protocol structs, length constants, format-string wrappers, or escaping macros.
- Line 57 defines `libvchan_logger_t` taking `(IN int logLevel, IN const char *function, IN const WCHAR *format, IN va_list args)`. All `Log(...)` format strings passed to `_Log()` in `windows/src/init.c` and `windows/src/io.c` are compile-time wide-string literals (`windows/src/libvchan_private.h:39`), and no peer-controlled string is formatted into them.
- Lines 38-44 define stale object-like macros `QREXEC_RING_V2` (unused anywhere in `r44`) and `ASYNC_INIT` (defined unconditionally at line 40 and redundantly under `#ifdef CONFIG_STUBDOM` at lines 42-44, while `libvchan_client_init_async*` at lines 112-122 remain commented out under `/* TODO: ... */`). No file in `r44` branches on `QREXEC_RING_V2` or `ASYNC_INIT`; even if a consumer did check `ASYNC_INIT`, calling the commented-out symbols would fail at compile/link time rather than causing a runtime flaw.
- Result: clean (stale `QREXEC_RING_V2`/`ASYNC_INIT` macros noted as minor non-security hygiene only).

### e. Command & option injection (Shell/C/Python)
- Checked `windows/include/libvchan.h:1-128` for shell/command execution, environment handling, or unsafe preprocessor macro expansion.
- Contains only object-like macros (`_LIBVCHAN_H`, `LIBVCHAN_API`, `QREXEC_RING_V2`, `ASYNC_INIT`, `VCHAN_DISCONNECTED`, `VCHAN_CONNECTED`, `VCHAN_WAITING`) and C declarations.
- Note on build macro hygiene: `windows/vs2022/libvchan/libvchan.vcxproj:70,89` sets `VCHAN_EXPORTS` while `windows/include/libvchan.h:32` checks `LIBVCHAN_EXPORTS`; both `windows/src/init.c:22` and `windows/src/io.c:22` explicitly `#define LIBVCHAN_EXPORTS` before including the header, so DLL exports/imports remain consistent.
- Result: clean.

### f. Policy, authorization & state machine
- Checked `windows/include/libvchan.h:46-52` (`VCHAN_DISCONNECTED 0`, `VCHAN_CONNECTED 1`, `VCHAN_WAITING 2`) against `vchan/libvchan.h:37-41` and `windows/src/io.c:139-167`. Values match exactly across Linux and Windows.
- Checked `windows/include/libvchan.h:92-95` (`libvchan_cleanup`) and lines 112-122 (commented-out async client init). No state-machine logic lives in the header itself; `libvchan_set_blocking` (present in Linux `vchan/libvchan.h:78`) is absent from the Windows header and implementation alike (Windows `libvchan` only runs inside Windows guests, never dom0/GuiVM).
- Result: clean.

### g. Network & firewall
- Checked `windows/include/libvchan.h:1-128`; no networking, routing, DNS, proxy, or firewall rules or interfaces exist in this file.
- Result: clean (not applicable to this vchan C header).

### h. Error paths & resource exhaustion
- Checked `windows/include/libvchan.h:63-69` (`ERROR_NOT_SUPPORTED` contract note for `libvchan_*_init`) and lines 92-98 (`libvchan_cleanup` / `libvchan_close` lifecycle declarations).
- No executable error paths or resource allocations exist in the header itself; runtime cleanup/failure behavior is in `windows/src/init.c` and `windows/src/io.c` (chunk `Q44-S-0002`).
- Result: clean.

### i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/` (`qubes-secpack/QSBs/` and `tracker/`).
- Reviewed historical advisories touching `qubes-core-vchan-xen`:
  - `QSB-010` (2014, XSA-86/XSA-87): signed/unsigned ring-index bug in old `vchan/vchan/io.c` and `pacat-simple-vchan` storing signed `libvchan_read()` result in unsigned `size_t`. `windows/include/libvchan.h:78-110` keeps the standard signed `int` return signatures matching `vchan/libvchan.h`; ring bounds clamping happens in `libxenvchan` (verified in `tracker/docs/audits/exp-u33-2026-12-14.md`).
  - `QSB-023` (2015, XSA-155/XSA-166): double-fetch in Xen shared-memory rings (implementation layer, not header declarations).
  - `QSB-089` (2023): qrexec service request handling in `qubes-core-qrexec` (unrelated to this Windows header).
  - Prior tracker audits (`AUDIT:exp-u33-2026-12-14`, `AUDIT:upstream-delta-2026-12-14`, `AUDIT:fuzzing-qemu-qrexec-gui-2026-12-13`, `ADV:31`, `QubesOS/qubes-core-vchan-xen#49`): none identify any security defect in `windows/include/libvchan.h`.
- Cross-repo index check (`qubesidx.py similar` and `qubesidx.py query` on `r44`) confirmed the closest counterparts (`vchan/libvchan.h`, `windows/src/libvchan_private.h`, `windows/src/init.c`, `windows/src/io.c`, `qubes-core-qubesdb/daemon/db-daemon.c:vchan_logger`) have no header-induced mismatch or sibling vulnerability originating in `windows/include/libvchan.h`.
- Result: clean; no regressions or sibling variants found in this chunk.
