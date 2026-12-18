# C userspace patches for QubesDB, the GUI daemon and agent, qrexec and vchan (`main` and `release4.3`)

The Qubes OS 4.3 fixes cover a dom0 stack leak in QubesDB headers, the 2-pixel border of override-redirect windows, `qubes-guid` and GUI-agent parsing bugs, the audio helper `pacat-simple-vchan`, `qrexec-daemon` failure handling, and `vchan` and toolstack helpers. Upstream fixed the QubesDB header leak and the missing border (QSB-128).

Every patch was built with its component's real build system on Fedora 41 (`gcc 14.3.1` / `clang 19.1.7`, matching the Qubes 4.3 dom0) and Fedora 44 (`gcc 16.2.1` / `clang 22.1.8`, matching the Qubes 4.3 templates), under `-Wall -Wextra -Werror` with zero suppressed warnings. For each patch, the production source failed a deterministic ASan, UBSan, LSan or MSan test before the fix and passed it after. All patches underwent adversarial review ([round-1 report and resolved blockers](../../../verification/verified-patches/userspace-c/adversarial-review-round1.md), [full build and test summary](../../../verification/verified-patches/userspace-c/SUMMARY.md)).

## The patches and where they were sent

State on 18 December 2026, from the advisories and [`docs/submissions.md`](../../../docs/submissions.md):

| Finding and patches | Upstream |
|---|---|
| QubesDB header stack leak ([#11322](https://github.com/QubesOS/qubes-issues/issues/11322)):<br>`11322-*`, see [the QubesDB files below](#the-qubesdb-files-11322) | Fixed: upstream pull request [qubes-core-qubesdb#86](https://github.com/QubesOS/qubes-core-qubesdb/pull/86) was merged on 5 December 2026, and #11322 is closed |
| `override_redirect` 2px border ([#11316](https://github.com/QubesOS/qubes-issues/issues/11316)):<br>[`11316-…-main.patch`](11316-qubes-gui-daemon-override-redirect-border-main.patch), [`-r43`](11316-qubes-gui-daemon-override-redirect-border-r43.patch) | Fixed by QSB-128 in `qubes-gui-daemon` 4.3.20, with upstream's own fix (merged in `4d8c251` on `main` and `v4.3.20` `0542143` on `release4.3`). 4.3.20 reached the R4.3 stable repositories on 16 December 2026. Apply these files only on `<= v4.3.18`. |
| `_NET_FRAME_EXTENTS`, `MapNotify` and `mic.py` in the GUI daemon:<br>[`h03-…-main.patch`](h03-qubes-gui-daemon-frame-extents-mapnotify-mic-main.patch), [`-r43`](h03-qubes-gui-daemon-frame-extents-mapnotify-mic-r43.patch) | Not sent ([record of unsent patches](../../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission)). The override-redirect frame work went upstream in [qubes-gui-daemon#193](https://github.com/QubesOS/qubes-gui-daemon/pull/193), and the related live microphone bug as [qubes-issues#11368](https://github.com/QubesOS/qubes-issues/issues/11368) with [qubes-gui-daemon#198](https://github.com/QubesOS/qubes-gui-daemon/pull/198). |
| The cardinal parser of `qubes-guid -p`:<br>[`11330a-…-main.patch`](11330a-qubes-gui-daemon-cmdline-prop-main.patch), [`-r43`](11330a-qubes-gui-daemon-cmdline-prop-r43.patch) | [qubes-issues#11330](https://github.com/QubesOS/qubes-issues/issues/11330) and [qubes-gui-daemon#191](https://github.com/QubesOS/qubes-gui-daemon/pull/191), both open. The PR contains only the one-line allocation fix; `11330a` also fixes the empty item ([advisory 27](../../../advisories/02-outside-threat-model-worth-fixing/27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md)). |
| Clipboard length and window flags in `qubes-gui-agent-linux`:<br>[`11330b-…-main.patch`](11330b-qubes-gui-agent-linux-clipboard-flags-main.patch), [`-r43`](11330b-qubes-gui-agent-linux-clipboard-flags-r43.patch) | Not sent ([advisory 29](../../../advisories/02-outside-threat-model-worth-fixing/29-LOW-OPTIN-gui-agent-sys-gui-clipboard-and-window-flags-overflows.md)) |
| `pacat-simple-vchan`:<br>[`11330c-…-main.patch`](11330c-qubes-gui-daemon-pacat-vchan-main.patch), [`-r43`](11330c-qubes-gui-daemon-pacat-vchan-r43.patch) | The abort and the leak are in [qubes-gui-daemon#200](https://github.com/QubesOS/qubes-gui-daemon/pull/200), open ([advisory 31](../../../advisories/02-outside-threat-model-worth-fixing/31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md#upstream)) |
| Fail-closed `qrexec-daemon`:<br>[`11331a-…-main.patch`](11331a-qubes-core-qrexec-daemon-safety-main.patch), [`-r43`](11331a-qubes-core-qrexec-daemon-safety-r43.patch) | The table read and the leaked slots are in [qubes-core-qrexec#256](https://github.com/QubesOS/qubes-core-qrexec/pull/256), for [qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331) and [#11399](https://github.com/QubesOS/qubes-issues/issues/11399), all open. The NULL dereference was not sent: it is not in 4.3.2. |
| `libvchan-xen` and `libxenvchan` init:<br>[`11327b-…-main.patch`](11327b-qubes-core-vchan-xen-init-cleanup-main.patch) + [`11327b-xen-419-libxenvchan-init-cleanup.patch`](11327b-xen-419-libxenvchan-init-cleanup.patch), [`-r43`](11327b-qubes-core-vchan-xen-init-cleanup-r43.patch) | The `libxenvchan` part went to xen-devel as an RFC on 11 December 2026, and its Qubes copy is [qubes-vmm-xen#224](https://github.com/QubesOS/qubes-vmm-xen/pull/224), open. No submission of the `qubes-core-vchan-xen` files is recorded. |
| Clipboard clear and discard in `qubes-guid`:<br>[`w2-5-05-…-main.patch`](w2-5-05-qubes-gui-daemon-clipboard-clear-main.patch), [`-r43`](w2-5-05-qubes-gui-daemon-clipboard-clear-r43.patch) | Superseded: upstream `v4.3.20` has its own fixes (`4d8c251` on `main`, `0542143` on `release4.3`). Apply these files only on `<= v4.3.18`. |
| `EAGAIN` / `insiz` underflow and FD close in `vchan-socket-proxy`:<br>[`m2-04-xen-419-vchan-socket-proxy.patch`](m2-04-xen-419-vchan-socket-proxy.patch) (R4.3 `xen-4.19.6-6` / `4.19.6-7`) | Not sent: no impact. The proxy's socket comes from libxl in dom0, and the stubdomain is already the QMP peer. |
| The `tx_buf` guard for pipelined replies in `libxl_qmp`:<br>[`libxl-qmp-01-xen-419-qmp-txbuf-guard.patch`](libxl-qmp-01-xen-419-qmp-txbuf-guard.patch) (R4.3 `xen-4.19.6-6` / `4.19.6-7`) | Pending as low priority |

The original bundled issues were narrowed. [#11330](https://github.com/QubesOS/qubes-issues/issues/11330) now covers only the `qubes-guid -p` parser, and [#11331](https://github.com/QubesOS/qubes-issues/issues/11331) only `qrexec-daemon`. [#11327](https://github.com/QubesOS/qubes-issues/issues/11327) was closed by this audit (not planned).

## How patches were tested

| Patch | Component build and sanitizer proof |
|---|---|
| `11322` | FC41 and FC44 `qubesdb-daemon` + `libqubesdb.so` with `-Wall -Wextra -Werror -fsanitize=address,undefined` and Clang MSan: `112` leaked bytes (`exit=1`) -> `0` (`exit=0`) ([log](../../../verification/verified-patches/userspace-c/11322-qubesdb-build-and-test.log)) |
| `11316` | FC41 and FC44 `qubes-guid` with `-Wall -Wextra -Werror`, plus Xvfb with ASan and UBSan (`screen_window` and the `1x1` `shmseg` covered): `0/1264` -> `1264/1264` border pixels ([log](../../../verification/verified-patches/userspace-c/11316-gui-daemon-border-build-and-test.log)) |
| `h03` | FC41 and FC44 `qubes-guid`, Xvfb with MSan and `pytest` (the `attached_vms` resync after a `sys-audio` restart covered): `3 failed` -> `4 passed`; upstream `test_mic.py` `9/9` ([log](../../../verification/verified-patches/userspace-c/h03-gui-daemon-invariants-build-and-test.log)) |
| `11330a` | FC41 and FC44 `qubes-guid` with `-Wall -Wextra -Werror -fsanitize=address,undefined` (the `snprintf` warning resolved cleanly), plus ASan for the empty token and LP64: FAIL -> PASS ([log](../../../verification/verified-patches/userspace-c/11330a-gui-daemon-cmdline-prop-build-and-test.log)) |
| `11330b` | FC44 and FC41 `qubes-gui` with `-Wall -Wextra -Werror -fsanitize=address,undefined`, plus LSan with the real `libX11` under Xvfb: `4/5 FAIL` -> `5/5 PASS` ([log](../../../verification/verified-patches/userspace-c/11330b-gui-agent-build-and-test.log)) |
| `11330c` | FC41 and FC44 `pacat-simple-vchan` with the real `libpulse` under ASan, LSan and UBSan (`pulseaudio_reconnect` and `pa_context_drain` covered): `6/6 FAIL` -> `6/6 PASS` ([log](../../../verification/verified-patches/userspace-c/11330c-gui-daemon-pacat-build-and-test.log)) |
| `11331a` | FC41 and FC44 `qrexec-daemon`, with 32-byte padded `service_params`, fail-closed on a signal kill, `libFuzzer` and `pytest` (`136` / `135 passed`): FAIL -> PASS ([log](../../../verification/verified-patches/userspace-c/11331a-qrexec-build-and-test.log)) |
| `11327b` | The real `libvchan-xen.so.1` and `libxenvchan.so` under ASan, LSan and UBSan: `3/3 FAIL` -> `3/3 PASS` ([log](../../../verification/verified-patches/userspace-c/11327b-vchan-build-and-test.log)) |
| `w2-5-05` | The real `qubes-guid` with `-Wall -Wextra -Werror` (all 6 sequential clean), plus ASan and LSan: `4/4 FAIL` -> `0/4` ([log](../../../verification/verified-patches/userspace-c/w2-5-05-gui-daemon-clipboard-build-and-test.log)) |
| `m2-04` | The real `vchan-socket-proxy` with `-Wall -Wextra -Werror`, plus ASan and UBSan: `3/3 FAIL` -> `3/3 PASS` ([log](../../../verification/verified-patches/userspace-c/m2-04-vchan-socket-proxy-build-and-test.log)) |
| `libxl-qmp-01` | The real `libxenlight.so.4.19.0` with `-Werror`, plus ASan and UBSan: `SIGABRT` / forged reply FAIL -> `ERROR_PROTOCOL_ERROR_QMP` PASS ([log](../../../verification/verified-patches/userspace-c/libxl-qmp-01-build-and-test.log)) |

Live verification on Qubes OS 4.3.2 is in [Traces 26, 29, 30 and 39](../../../traces/README.md).

## The QubesDB files (`11322`)

Upstream pull request `#86` of `QubesOS/qubes-core-qubesdb` ("Zero-initialize struct qdb_hdr across client and daemon", the fix for `#11322`) was merged on 5 December 2026. It is in `main` `ec67cc96a3` (update of 6 December 2026), and `release4.3` followed on 8 December 2026 (`v4.3.4`, `ec6e82998c`). So the three `11322-*-main.patch` files are **superseded on `main`**: the combined file and `11322-02` no longer apply there, and `11322-01` still applies but must not be used, because the rebased `s6` file contains it. All three remain for older `main` trees and existing links.

On current `main`, use the rebased [`s6`](../saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-main.patch) and [`pass2`](../post-saturation/pass2-unified/qubes-core-qubesdb-pass2-main.patch) files directly on `ec67cc96a3`. Do **not** apply `11322-01` first.

| Branch | Files |
|---|---|
| Older `main` trees | The combined mbox [`11322-qubes-core-qubesdb-zero-hdr-main.patch`](11322-qubes-core-qubesdb-zero-hdr-main.patch), or [`01`](11322-01-qubes-core-qubesdb-wextra-clean-main.patch) **then** [`02`](11322-02-qubes-core-qubesdb-zero-hdr-main.patch). `02` requires `01`; don't apply the combined file and the split files together. |
| `release4.3` up to `v4.3.3` (`aeb3c8d848`) | The combined mbox [`11322-qubes-core-qubesdb-zero-hdr-r43.patch`](11322-qubes-core-qubesdb-zero-hdr-r43.patch), or [`01`](11322-01-qubes-core-qubesdb-wextra-clean-r43.patch) **then** [`02`](11322-02-qubes-core-qubesdb-zero-hdr-r43.patch). These are superseded on the `release4.3` head since `v4.3.4` (`ec6e82998c`, 8 December 2026), where they no longer apply; use the `main` `s6` and `pass2` files there. |

## The GUI daemon files on 4.3.18 and 4.3.20

On 5 December 2026 `QubesOS/qubes-gui-daemon` merged its own fixes for `#11316` (`Merge branch 'border-bypass'`, `4d8c2519ec` on `main`, `v4.3.20` `0542143e1b` on `release4.3`) and 9 clipboard metadata and buffer commits (the `w2-5-05` area). At that time `qubes-gui-daemon-4.3.20-1.fc41` was published in R4.3 `current-testing` and `security-testing`, while R4.3 `current` still shipped `4.3.18-1.fc41`. 4.3.20 reached the R4.3 stable repositories on 16 December 2026.

Apply `11316-*` and `w2-5-05-*` only on `<= v4.3.18` trees. On `>= v4.3.20`, apply the other five `qubes-gui-daemon` patches (`11330a`, `11330c`, `h03`, `11326e`, `s4`) plus [`post-saturation/p4-gui-x11/qubes-gui-daemon-p4-{main,r43}-v4320-stack.patch`](../post-saturation/p4-gui-x11/README.md).

## Later patches that stack on this folder

- [`../saturation/s4-dom0-wm-gui/`](../saturation/s4-dom0-wm-gui/) and [`../saturation/s6-ipc-unpacker-usb-auth/`](../saturation/s6-ipc-unpacker-usb-auth/): `xfwm4`, `i3`, `qubes-gui-daemon`, `qubes_drv` of `Xorg 21.1`, `qfile-unpacker`, and `split-gpg`, refreshed on 5 December 2026.
- [`../post-saturation/p4-gui-x11/`](../post-saturation/p4-gui-x11/README.md): the ICCCM map / unmap race and the `_NET_WORKAREA` `BadValue` fix of `qubes-gui-daemon`, for both `v4.3.18` and `v4.3.20`, with live dom0 [Trace 39](../../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt) and the lab-assisted live [Trace 42](../../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt). [`08-MEDIUM`](../../../advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md) covers the title-bar issue and [`47-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/47-MEDIUM-gui-daemon-icccm-titlebar-hide-race-and-workarea-crash.md) the `_NET_WORKAREA` exit.
- [`../post-saturation/p5-ipc-userspace/`](../post-saturation/p5-ipc-userspace/README.md): the `unicode.c`, `gptfixer` and `unpack.c` LSan fixes of `qubes-linux-utils`, `parse_socket_ident()` and the fuzzers of `qubes-core-qrexec`, and `qubes-app-linux-input-proxy` ([`50-LOW`](../../../advisories/02-outside-threat-model-worth-fixing/50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md)).
- [`../post-saturation/pass2-unified/`](../post-saturation/pass2-unified/README.md): the Q1 and Q2 guards of `qubes-core-qubesdb-pass2-{main,r43}.patch`, and `qubes-app-linux-gpg-sign-main.patch`.

## Checksums

`sha256sum -c SHA256SUMS.txt`

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
