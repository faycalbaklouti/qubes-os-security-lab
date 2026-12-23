No leads

## Why Each Bug-Class Sweep Came Back Clean

`qubes-vmm-xen-stubdom-linux/pulseaudio/patches/pulseaudio-minimal-vchan-sink.patch` (lines 1-24, identical in `r44` and `r43`) is a build-time Automake patch applied by `quilt` (`Makefile.stubdom:91`) to `src/Makefile.am` of the SHA-512-verified `pulseaudio-14.2.tar.xz` tarball when building `xen-hvm-stubdom-linux-full`.

- **a. C memory & integer safety:** No C code, memory operations, or integer math appear in the patch. Lines 11-14 preserve `$(AM_CFLAGS)`, `$(MODULE_LDFLAGS)`, and `$(MODULE_LIBADD)` without disabling compiler or linker hardening flags.
- **b. Shared memory & double-fetch:** No vchan ring, Xen grant, X11 SHM, or XenStore/QubesDB memory access code exists in the patch; it only links `module-vchan-sink.la` against `-lvchan-xen`.
- **c. Path, filename & filesystem safety:** Patches only `src/Makefile.am` with no traversal, RPATH (`--disable-rpath` set in `Makefile.stubdom:99`), or writable search paths; `-I/usr/include/vchan-xen` is a fixed buildroot include path from `qubes-libvchan-xen-devel`.
- **d. Protocol framing & escaping:** Contains only static unified-diff headers/context and Automake variable assignments; no runtime parser, framing, or escaping logic.
- **e. Command & option injection:** No shell commands, `$(shell ...)` expansions, or untrusted variables appear in lines 1-24.
- **f. Policy, authorization & state machine:** Overriding `modlibexec_LTLIBRARIES` (lines 16-22), `bin_PROGRAMS` (line 23), and `lib_LTLIBRARIES` (line 24) shrinks the stubdomain PulseAudio build to only the minimal local Unix-socket, null/always fallback, and vchan sink/source modules plus `pulseaudio`/`pactl` (note `pacat` is not installed by `rootfs/gen:68-69`) and `libpulse.la`, reducing stubdomain attack surface rather than introducing exposure.
- **g. Network & firewall:** Excludes all network-listening PulseAudio protocol modules (TCP/HTTP/RTP/Zeroconf) and touches no networking or firewall rules.
- **h. Error paths & resource exhaustion:** Build-time declarative definitions only; introduces no runtime error paths or untrusted-input resource consumption.
- **i. Historical QSB & duplicate check:** `history.tsv`, `ref/tracker/`, `r43` comparison (`diff -u` empty), and `qubesidx.py` (`similar` and `query`) show no historical QSB, regression, or cross-repo variant affecting this patch.
