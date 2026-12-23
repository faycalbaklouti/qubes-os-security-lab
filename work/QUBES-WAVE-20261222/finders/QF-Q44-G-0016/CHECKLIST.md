# Bug-Class Sweep Checklist: Q44-G-0016

Target: `qubes-gui-daemon/pulse/config.h:1-625` (tree `r44`, class `G`, 1 unit: `<header-defs>`).
Build status: Not compiled or packaged in any default build. The only include site across the entire `r44` tree is `qubes-gui-daemon/pulse/pacat-simple-vchan.c:41-43`, guarded by `#ifdef HAVE_CONFIG_H`. `HAVE_CONFIG_H` is never defined in `qubes-gui-daemon/Makefile`, `qubes-gui-daemon/pulse/Makefile`, `qubes-gui-daemon/rpm_spec/gui-daemon.spec.in`, `qubes-gui-daemon/debian/rules`, or `qubes-gui-daemon/archlinux/PKGBUILD.in`. All 625 lines were read in full; the file contains 139 active object-like `#define` macros (0 function-like macros), 60 commented-out `/* #undef ... */` lines, 17 preprocessor conditional lines, and zero executable code. Identical in `r43` and `r44` (0-line diff).

## a. C memory & integer safety
- Checked: `qubes-gui-daemon/pulse/config.h:1-625` (especially type-replacement macros at `L604-625`: `const`, `gid_t`, `off_t`, `pid_t`, `size_t`, `ssize_t`, `uid_t`, `vfork`, and `GETGROUPS_T` at `L35`, `SELECT_TYPE_ARG*` at `L513-519`).
- Result: Clean (`not-built`). Zero functions, structs, buffers, allocations, or arithmetic expressions exist in this file. All standard type-override macros (`L604-625`) are commented out (`/* #undef ... */`).

## b. Shared memory & double-fetch
- Checked: `qubes-gui-daemon/pulse/config.h:1-625`.
- Result: Clean (`not-built`). No vchan, Xen grant ring, X11 SHM, QubesDB, or XenStore code or macros are present.

## c. Path, filename & filesystem safety
- Checked: String macros in `qubes-gui-daemon/pulse/config.h` (`CANONICAL_HOST` at `L17`, `ENABLE_LEGACY_RUNTIME_DIR` at `L28`, `GETTEXT_PACKAGE` at `L38`, `LT_OBJDIR` at `L464`, `PACKAGE*` at `L476-494`, `PA_ACCESS_GROUP` at `L497`, `PA_SYSTEM_GROUP` at `L503`, `PA_SYSTEM_USER` at `L506`, `USE_PER_USER_ESOUND_SOCKET` at `L536`).
- Result: Clean (`not-built`). None of these macros are referenced anywhere in `qubes-gui-daemon/pulse/*` or any other file in `qubes-gui-daemon`, and the header is excluded from compilation and packaging.

## d. Protocol framing & escaping
- Checked: `qubes-gui-daemon/pulse/config.h:1-625`.
- Result: Clean (`not-built`). Contains no protocol framing, parser definitions, escaping logic, or wire-format macros.

## e. Command & option injection (Shell/C/Python)
- Checked: `qubes-gui-daemon/pulse/config.h:500` (`PA_CFLAGS` string macro) and build files (`qubes-gui-daemon/pulse/Makefile:3,10`, `qubes-gui-daemon/Makefile:60-61`, `rpm_spec/gui-daemon.spec.in`, `debian/rules`, `archlinux/PKGBUILD.in`).
- Result: Clean (`not-built`). `PA_CFLAGS` is an unreferenced upstream PulseAudio 0.9.21 informational string macro and is never expanded into compiler flags or shell commands.

## f. Policy, authorization & state machine
- Checked: Feature-test and platform macros in `qubes-gui-daemon/pulse/config.h` (`_ALL_SOURCE` `L539-541`, `_GNU_SOURCE` `L543-545`, `_POSIX_PTHREAD_SEMANTICS` `L547-549`, `_TANDEM_SOURCE` `L551-553`, `__EXTENSIONS__` `L555-557` and `L601`, `WORDS_BIGENDIAN` `L565-573`).
- Result: Clean (`not-built`). No policy, authorization, or runtime state logic. Because `HAVE_CONFIG_H` is never defined, none of these feature-test macros enter compilation; even if included, `_GNU_SOURCE` is already set by `pulse/Makefile:3` (`-D_GNU_SOURCE=`) and `pulse/pacat-simple-vchan.c:45` (`#define _GNU_SOURCE`).

## g. Network & firewall
- Checked: Network capability macros in `qubes-gui-daemon/pulse/config.h` (`HAVE_ARPA_INET_H` `L51`, `HAVE_GETADDRINFO` `L106`, `HAVE_INET_NTOP` `L157`, `HAVE_INET_PTON` `L160`, `HAVE_IPV6` `L166`, `HAVE_NETDB_H` `L214`, `HAVE_NETINET_IN_H` `L217`, `HAVE_NETINET_IP_H` `L223`, `HAVE_NETINET_TCP_H` `L226`, `HAVE_SYS_SOCKET_H` `L394`, `HAVE_SYS_UN_H` `L412`).
- Result: Clean (`not-built`). Static autoconf probe flags only; no sockets, routing, firewall rules, or network code.

## h. Error paths & resource exhaustion
- Checked: `qubes-gui-daemon/pulse/config.h:1-625`.
- Result: Clean (`not-built`). No runtime code, error handling, allocations, locks, or loops. The file is harmless legacy build detritus from PulseAudio 0.9.21 (same era as `pulse/.gitignore` entries for `module-vchan-sink.so` and `pulse/qubes-default.pa`).

## i. Historical QSB, duplicate & cross-repo check
- Checked: `/srv/lanes/qubeswave/history.tsv` (59 entries matching `gui-daemon`/`pulse`/`pacat`/`audio`; 0 entries mention `pulse/config.h` — prior audio findings `ADV:05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping` and `ADV:31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp` cover `pulse/pacat-simple-vchan.c` and `qubesguidaemon/mic.py`).
- Checked: `/srv/lanes/qubeswave/ref/tracker/` (0 hits for `qubes-gui-daemon/pulse/config.h`).
- Checked: `qubesidx.py callers`, `qubesidx.py callees`, `qubesidx.py similar`, and `qubesidx.py query` on `r44:qubes-gui-daemon/pulse/config.h:<header-defs>` (0 callers, 0 callees, no security variants).
- Checked: `r43` comparison tree (`/srv/lanes/qubeswave/trees/r43/qubes-gui-daemon/pulse/config.h`) — byte-for-byte identical to `r44`.
