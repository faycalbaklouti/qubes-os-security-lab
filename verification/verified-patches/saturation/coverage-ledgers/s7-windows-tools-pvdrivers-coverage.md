# Lane S7 - coverage ledger: Qubes Windows Tools (QWT) R4.3

Audit date 2026-12-04. Every file at the audited commit is listed (generated from `git ls-tree`).
Upstream freshness: each audited SHA equalled `git ls-remote <upstream> HEAD` at audit time (12:57 UTC).

Depth: **Full read** = every line read; **Targeted review** = security-relevant parts (data from other
qubes, buffers, process/ACL/registry/exec calls) read, rest skimmed; **Build/packaging** and **Not code** = not
part of the runtime attack surface. F1-F9 = findings in findings.md; O1-O11 = observations; R1-R9 = checks
that found no issue (see findings.md).

| Repository | Commit | Files | Coverage |
|---|---|---|---|
| qubes-core-agent-windows | `02d51a15f681` | 123 | Build/packaging: 38, Full read: 46, Not code: 30, Targeted review: 9 |
| qubes-gui-agent-windows | `c572c07e3471` | 54 | Build/packaging: 12, Full read: 9, Not code: 11, Targeted review: 22 |
| qubes-windows-utils | `4bc6bebc827e` | 44 | Build/packaging: 8, Full read: 28, Not code: 7, Targeted review: 1 |
| qubes-vmm-xen-windows-pvdrivers | `e81f45fda982` | 34 (+ 576 submodule files) | Build/packaging: 13, Full read: 5, Submodules audited in v2: 5 (`xenbus`, `xeniface`, `xennet`, `xenvbd`, `xenvif` — 576 files / 140,929 lines), Not code: 10, Targeted review: 1 |
| qubes-installer-qubes-os-windows-tools | `c9bf9eedc71a` | 45 | Build/packaging: 19, Full read: 4, Not code: 14, Targeted review: 8 |

## qubes-core-agent-windows

Commit `02d51a15f681ffc9207e2c02d823126c672c105d` (default branch `main`), 123 files, 31 C/C++/C# sources and headers.

| File | Lines | Depth | Result |
|---|---|---|---|
| `.gitignore` | 1 | Not code | - |
| `.gitlab-ci.yml` | 7 | Build/packaging | build tooling, not shipped |
| `.qubesbuilder` | 61 | Build/packaging | build tooling, not shipped |
| `LICENSE` | 338 | Not code | - |
| `README.md` | 37 | Not code | - |
| `build.cmd` | 4 | Build/packaging | build tooling, not shipped |
| `clean.cmd` | 4 | Build/packaging | build tooling, not shipped |
| `src/advertise-tools/advertise-tools.c` | 283 | Full read | legitimate qrexec_trigger caller: dom0|qubes.NotifyTools|(null)|(null) (F1 context) |
| `src/advertise-tools/advertise-tools.manifest` | 8 | Not code | - |
| `src/advertise-tools/advertise-tools.rc` | 2 | Not code | - |
| `src/advertise-tools/version.rc` | 3 | Not code | - |
| `src/autologon/autologon.c` | 206 | Full read | BCryptGenRandom password stored as LSA secret; no issue |
| `src/autologon/version.rc` | 3 | Not code | - |
| `src/network-setup/qubes-network-setup.c` | 357 | Full read | O6 (QubesDB DNS values into system(); dom0-provided) |
| `src/network-setup/version.rc` | 3 | Not code | - |
| `src/qrexec-agent/qrexec-agent.c` | 1512 | Full read | **F1**, **F6**; O2 (Q:\ overrides first), O5 (>64 wait handles), O8, O9 (Autostart loop) |
| `src/qrexec-agent/qrexec-agent.h` | 52 | Full read | no issue |
| `src/qrexec-agent/qrexec-agent.manifest` | 8 | Not code | - |
| `src/qrexec-agent/qrexec-agent.rc` | 2 | Not code | - |
| `src/qrexec-agent/version.rc` | 3 | Not code | - |
| `src/qrexec-client-vm/qrexec-client-vm.c` | 117 | Full read | client side of the qrexec_trigger protocol (F1 context) |
| `src/qrexec-client-vm/version.rc` | 3 | Not code | - |
| `src/qrexec-wrapper/qrexec-wrapper.c` | 1003 | Full read | **F1** (user "(null)" = SYSTEM), **F7**; peer data length checked (R2) |
| `src/qrexec-wrapper/qrexec-wrapper.h` | 66 | Full read | no issue |
| `src/qrexec-wrapper/version.rc` | 3 | Not code | - |
| `src/qubes-rpc-services/VMExec-Decode.ps1` | 32 | Full read | argument limited to [A-Za-z0-9_.+-] by qrexec (R3); VMExec runs commands by design; its '-' check is ineffective (no impact) |
| `src/qubes-rpc-services/VMExec.ps1` | 10 | Full read | argument limited to [A-Za-z0-9_.+-] by qrexec (R3); VMExec runs commands by design; its '-' check is ineffective (no impact) |
| `src/qubes-rpc-services/clipboard-copy/clipboard-copy.c` | 143 | Full read | O9 (FAILED() on a Win32 error code); local data only |
| `src/qubes-rpc-services/clipboard-copy/version.rc` | 3 | Not code | - |
| `src/qubes-rpc-services/clipboard-paste/clipboard-paste.c` | 184 | Full read | bounded and terminated (R8); no issue |
| `src/qubes-rpc-services/clipboard-paste/version.rc` | 3 | Not code | - |
| `src/qubes-rpc-services/common/dvm2.h` | 22 | Full read | no issue |
| `src/qubes-rpc-services/common/filecopy-error.c` | 110 | Full read | no issue |
| `src/qubes-rpc-services/common/filecopy-error.h` | 29 | Full read | no issue |
| `src/qubes-rpc-services/common/filecopy.c` | 81 | Full read | no issue |
| `src/qubes-rpc-services/common/filecopy.h` | 85 | Full read | no issue |
| `src/qubes-rpc-services/common/linux.h` | 36 | Full read | no issue |
| `src/qubes-rpc-services/file-receiver/file-receiver.c` | 120 | Full read | incoming dir from Documents + QREXEC_REMOTE_DOMAIN; no issue |
| `src/qubes-rpc-services/file-receiver/file-receiver.manifest` | 8 | Not code | - |
| `src/qubes-rpc-services/file-receiver/file-receiver.rc` | 2 | Not code | - |
| `src/qubes-rpc-services/file-receiver/unpack.c` | 447 | Full read | path/link sanitising checked, no escape found (R1); logs sender-chosen names (F3 reachability, lines 225, 284) |
| `src/qubes-rpc-services/file-receiver/version.rc` | 3 | Not code | - |
| `src/qubes-rpc-services/file-sender/file-sender.c` | 456 | Full read | reply parsing bounded (R9); no issue |
| `src/qubes-rpc-services/file-sender/file-sender.manifest` | 20 | Not code | - |
| `src/qubes-rpc-services/file-sender/file-sender.rc` | 2 | Not code | - |
| `src/qubes-rpc-services/file-sender/gui-progress.c` | 178 | Targeted review | progress UI; no issue |
| `src/qubes-rpc-services/file-sender/gui-progress.h` | 26 | Targeted review | progress UI; no issue |
| `src/qubes-rpc-services/file-sender/version.rc` | 3 | Not code | - |
| `src/qubes-rpc-services/get-appmenus.ps1` | 86 | Full read | output parsed by dom0; no issue for this qube |
| `src/qubes-rpc-services/get-image-rgba/get-image-rgba.c` | 258 | Full read | O7 (buffer size assumes 32 bpp; dom0-triggered) |
| `src/qubes-rpc-services/get-image-rgba/version.rc` | 3 | Not code | - |
| `src/qubes-rpc-services/log.ps1` | 50 | Full read | no issue |
| `src/qubes-rpc-services/open-in-vm/qopen-in-vm.c` | 132 | Full read | no issue (returned edit replaces the file by design, as on Linux) |
| `src/qubes-rpc-services/open-in-vm/version.rc` | 3 | Not code | - |
| `src/qubes-rpc-services/open-url/open-url.c` | 58 | Full read | **F2** |
| `src/qubes-rpc-services/open-url/version.rc` | 3 | Not code | - |
| `src/qubes-rpc-services/qubes.ClipboardCopy` | 1 | Full read | service definitions; %1 substitution safe given qrexec charset (R3) |
| `src/qubes-rpc-services/qubes.ClipboardPaste` | 1 | Full read | service definitions; %1 substitution safe given qrexec charset (R3) |
| `src/qubes-rpc-services/qubes.Filecopy` | 1 | Full read | service definitions; %1 substitution safe given qrexec charset (R3) |
| `src/qubes-rpc-services/qubes.GetAppMenus` | 0 | Full read | service definitions; %1 substitution safe given qrexec charset (R3) |
| `src/qubes-rpc-services/qubes.GetImageRGBA` | 1 | Full read | service definitions; %1 substitution safe given qrexec charset (R3) |
| `src/qubes-rpc-services/qubes.OpenInVM` | 1 | Full read | service definitions; %1 substitution safe given qrexec charset (R3) |
| `src/qubes-rpc-services/qubes.OpenURL` | 1 | Full read | service definitions; %1 substitution safe given qrexec charset (R3) |
| `src/qubes-rpc-services/qubes.SetDateTime` | 0 | Full read | service definitions; %1 substitution safe given qrexec charset (R3) |
| `src/qubes-rpc-services/qubes.SetGuiMode` | 1 | Full read | service definitions; %1 substitution safe given qrexec charset (R3) |
| `src/qubes-rpc-services/qubes.StartApp` | 1 | Full read | service definitions; %1 substitution safe given qrexec charset (R3) |
| `src/qubes-rpc-services/qubes.SuspendPostAll` | 1 | Full read | service definitions; %1 substitution safe given qrexec charset (R3) |
| `src/qubes-rpc-services/qubes.VMExec` | 1 | Full read | service definitions; %1 substitution safe given qrexec charset (R3) |
| `src/qubes-rpc-services/qubes.VMShell` | 1 | Full read | service definitions; %1 substitution safe given qrexec charset (R3) |
| `src/qubes-rpc-services/qubes.WaitForSession` | 1 | Full read | service definitions; %1 substitution safe given qrexec charset (R3) |
| `src/qubes-rpc-services/set-gui-mode/set-gui-mode.c` | 63 | Full read | bounded; no issue |
| `src/qubes-rpc-services/set-gui-mode/version.rc` | 3 | Not code | - |
| `src/qubes-rpc-services/set-time.ps1` | 24 | Full read | time from the clock qube, as on Linux; no issue |
| `src/qubes-rpc-services/start-app.ps1` | 40 | Full read | registry lookup by name; qrexec charset rules out wildcards (R3) |
| `src/qubes-rpc-services/update-time.bat` | 7 | Full read | O9 (passes 3 fields to qrexec-client-vm, never works) |
| `src/qubes-rpc-services/vm-file-editor/version.rc` | 3 | Not code | - |
| `src/qubes-rpc-services/vm-file-editor/vm-file-editor.c` | 325 | Full read | **F8**; O9 (missing path separator, single ReadFile) |
| `src/qubes-rpc-services/wait-for-logon/version.rc` | 3 | Not code | - |
| `src/qubes-rpc-services/wait-for-logon/wait-for-logon.c` | 237 | Full read | **F4** |
| `src/relocate-dir/io.c` | 1154 | Targeted review | boot-time copy of C:\Users (local data, install time); reparse data validated by NTFS; no remote surface |
| `src/relocate-dir/io.h` | 57 | Targeted review | boot-time copy of C:\Users (local data, install time); reparse data validated by NTFS; no remote surface |
| `src/relocate-dir/main.c` | 434 | Targeted review | boot-time copy of C:\Users (local data, install time); reparse data validated by NTFS; no remote surface |
| `src/relocate-dir/nt.h` | 165 | Targeted review | boot-time copy of C:\Users (local data, install time); reparse data validated by NTFS; no remote surface |
| `src/relocate-dir/version.rc` | 3 | Targeted review | boot-time copy of C:\Users (local data, install time); reparse data validated by NTFS; no remote surface |
| `src/version_common.rc` | 49 | Not code | - |
| `version` | 1 | Not code | - |
| `vs.cmd` | 36 | Build/packaging | build tooling, not shipped |
| `vs2022/.gitignore` | 4 | Not code | - |
| `vs2022/advertise-tools/advertise-tools.vcxproj` | 108 | Build/packaging | build tooling, not shipped |
| `vs2022/advertise-tools/advertise-tools.vcxproj.filters` | 12 | Build/packaging | build tooling, not shipped |
| `vs2022/autologon/autologon.vcxproj` | 102 | Build/packaging | build tooling, not shipped |
| `vs2022/autologon/autologon.vcxproj.filters` | 8 | Build/packaging | build tooling, not shipped |
| `vs2022/core-agent-windows.sln` | 198 | Build/packaging | build tooling, not shipped |
| `vs2022/network-setup/network-setup.vcxproj` | 102 | Build/packaging | build tooling, not shipped |
| `vs2022/network-setup/network-setup.vcxproj.filters` | 8 | Build/packaging | build tooling, not shipped |
| `vs2022/qrexec-agent/qrexec-agent.vcxproj` | 117 | Build/packaging | build tooling, not shipped |
| `vs2022/qrexec-agent/qrexec-agent.vcxproj.filters` | 15 | Build/packaging | build tooling, not shipped |
| `vs2022/qrexec-client-vm/qrexec-client-vm.vcxproj` | 102 | Build/packaging | build tooling, not shipped |
| `vs2022/qrexec-client-vm/qrexec-client-vm.vcxproj.filters` | 8 | Build/packaging | build tooling, not shipped |
| `vs2022/qrexec-wrapper/qrexec-wrapper.vcxproj` | 105 | Build/packaging | build tooling, not shipped |
| `vs2022/qrexec-wrapper/qrexec-wrapper.vcxproj.filters` | 11 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/clipboard-copy/clipboard-copy.vcxproj` | 102 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/clipboard-copy/clipboard-copy.vcxproj.filters` | 8 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/clipboard-paste/clipboard-paste.vcxproj` | 102 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/clipboard-paste/clipboard-paste.vcxproj.filters` | 8 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/file-receiver/file-receiver.vcxproj` | 113 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/file-receiver/file-receiver.vcxproj.filters` | 17 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/file-sender/file-sender.vcxproj` | 116 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/file-sender/file-sender.vcxproj.filters` | 20 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/get-image-rgba/get-image-rgba.vcxproj` | 102 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/get-image-rgba/get-image-rgba.vcxproj.filters` | 8 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/open-in-vm/open-in-vm.vcxproj` | 109 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/open-in-vm/open-in-vm.vcxproj.filters` | 15 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/open-url/open-url.vcxproj` | 102 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/open-url/open-url.vcxproj.filters` | 8 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/set-gui-mode/set-gui-mode.vcxproj` | 100 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/set-gui-mode/set-gui-mode.vcxproj.filters` | 8 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/vm-file-editor/vm-file-editor.vcxproj` | 105 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/vm-file-editor/vm-file-editor.vcxproj.filters` | 11 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/wait-for-logon/wait-for-logon.vcxproj` | 108 | Build/packaging | build tooling, not shipped |
| `vs2022/qubes-rpc-services/wait-for-logon/wait-for-logon.vcxproj.filters` | 8 | Build/packaging | build tooling, not shipped |
| `vs2022/relocate-dir/relocate-dir.vcxproj` | 105 | Targeted review | boot-time copy of C:\Users (local data, install time); reparse data validated by NTFS; no remote surface |
| `vs2022/relocate-dir/relocate-dir.vcxproj.filters` | 13 | Targeted review | boot-time copy of C:\Users (local data, install time); reparse data validated by NTFS; no remote surface |

## qubes-gui-agent-windows

Commit `c572c07e3471a36ae2d631ee7cd33cf8d884e545` (default branch `master`), 54 files, 25 C/C++/C# sources and headers.

| File | Lines | Depth | Result |
|---|---|---|---|
| `.gitignore` | 0 | Not code | - |
| `.gitlab-ci.yml` | 7 | Build/packaging | build tooling, not shipped |
| `.qubesbuilder` | 12 | Build/packaging | build tooling, not shipped |
| `LICENSE` | 338 | Not code | - |
| `README.md` | 40 | Not code | - |
| `build.cmd` | 4 | Build/packaging | build tooling, not shipped |
| `clean.cmd` | 4 | Build/packaging | build tooling, not shipped |
| `gui-agent/blank.cur` | binary | Not code | - |
| `gui-agent/capture.c` | 579 | Targeted review | framebuffer granted read-only to the GUI domain; no issue |
| `gui-agent/capture.h` | 77 | Targeted review | framebuffer granted read-only to the GUI domain; no issue |
| `gui-agent/debug.c` | 421 | Targeted review | debug name tables, bounded loops; no issue |
| `gui-agent/debug.h` | 39 | Targeted review | debug name tables, bounded loops; no issue |
| `gui-agent/gui-agent.manifest` | 15 | Not code | - |
| `gui-agent/main.c` | 1613 | Targeted review | QubesDB reads, window tracking, dirty rects; no issue found |
| `gui-agent/main.h` | 88 | Full read | no issue |
| `gui-agent/qga.rc` | 9 | Not code | - |
| `gui-agent/resolution.c` | 249 | Targeted review | minimum-only bounds, modes applied via ChangeDisplaySettings; no issue |
| `gui-agent/resolution.h` | 29 | Targeted review | minimum-only bounds, modes applied via ChangeDisplaySettings; no issue |
| `gui-agent/resource.h` | 22 | Full read | no issue |
| `gui-agent/send.c` | 460 | Targeted review | agent->daemon messages (validated by the daemon); no issue |
| `gui-agent/send.h` | 62 | Full read | declarations and constants only; no issue |
| `gui-agent/util.c` | 338 | Targeted review | O3 (named events open to Authenticated Users) |
| `gui-agent/util.h` | 32 | Targeted review | O3 (named events open to Authenticated Users) |
| `gui-agent/vchan-handlers.c` | 644 | Full read | **F5**; MSG_CLIPBOARD_DATA not parsed (R4); O9 (BitSet index) |
| `gui-agent/vchan-handlers.h` | 27 | Full read | declarations and constants only; no issue |
| `gui-agent/vchan.c` | 70 | Full read | no issue |
| `gui-agent/vchan.h` | 43 | Full read | no issue |
| `gui-agent/xorg-keymap.c` | 804 | Targeted review | 256-entry tables (used verbatim in the F5 harness) |
| `gui-agent/xorg-keymap.h` | 45 | Targeted review | 256-entry tables (used verbatim in the F5 harness) |
| `include/.gitignore` | 1 | Not code | - |
| `include/common.h` | 50 | Full read | no issue |
| `include/version_common.rc` | 49 | Not code | - |
| `test/dump-windows/dump-windows.c` | 267 | Targeted review | test tool, not shipped by the installer; skimmed only |
| `test/dump-windows/dump-windows.manifest` | 15 | Targeted review | test tool, not shipped by the installer; skimmed only |
| `test/dump-windows/dump-windows.rc` | 2 | Targeted review | test tool, not shipped by the installer; skimmed only |
| `test/pattern-generator/pattern-generator.cs` | 84 | Targeted review | test tool, not shipped by the installer; skimmed only |
| `test/test-window/Resource.h` | 52 | Targeted review | test tool, not shipped by the installer; skimmed only |
| `test/test-window/small.ico` | binary | Targeted review | test tool, not shipped by the installer; skimmed only |
| `test/test-window/test-window.cpp` | 442 | Targeted review | test tool, not shipped by the installer; skimmed only |
| `test/test-window/test-window.ico` | binary | Targeted review | test tool, not shipped by the installer; skimmed only |
| `test/test-window/test-window.rc` | binary | Targeted review | test tool, not shipped by the installer; skimmed only |
| `test/test-window/version.rc` | 4 | Targeted review | test tool, not shipped by the installer; skimmed only |
| `version` | 1 | Not code | - |
| `vs.cmd` | 4 | Build/packaging | build tooling, not shipped |
| `vs2022/.gitignore` | 4 | Not code | - |
| `vs2022/dump-windows/dump-windows.vcxproj` | 103 | Build/packaging | build tooling, not shipped |
| `vs2022/dump-windows/dump-windows.vcxproj.filters` | 11 | Build/packaging | build tooling, not shipped |
| `vs2022/gui-agent-windows.sln` | 44 | Build/packaging | build tooling, not shipped |
| `vs2022/gui-agent/gui-agent.vcxproj` | 141 | Build/packaging | build tooling, not shipped |
| `vs2022/gui-agent/gui-agent.vcxproj.filters` | 95 | Build/packaging | build tooling, not shipped |
| `vs2022/watchdog/watchdog.vcxproj` | 105 | Build/packaging | build tooling, not shipped |
| `vs2022/watchdog/watchdog.vcxproj.filters` | 26 | Build/packaging | build tooling, not shipped |
| `watchdog/version.rc` | 2 | Not code | - |
| `watchdog/watchdog.c` | 281 | Full read | O3 (gui-agent started as SYSTEM in the user session; restarts by process name) |

## qubes-windows-utils

Commit `4bc6bebc827efdca5b97f9136152ad97ba0bd731` (default branch `main`), 44 files, 29 C/C++/C# sources and headers.

| File | Lines | Depth | Result |
|---|---|---|---|
| `.gitignore` | 0 | Not code | - |
| `.gitlab-ci.yml` | 7 | Build/packaging | build tooling, not shipped |
| `.qubesbuilder` | 26 | Build/packaging | build tooling, not shipped |
| `LICENSE` | 338 | Not code | - |
| `README.md` | 35 | Not code | - |
| `build.cmd` | 4 | Build/packaging | build tooling, not shipped |
| `clean.cmd` | 4 | Build/packaging | build tooling, not shipped |
| `include/.gitignore` | 1 | Not code | - |
| `include/buffer.h` | 77 | Full read | headers; no issue |
| `include/config.h` | 86 | Full read | headers; no issue |
| `include/crc32.h` | 39 | Full read | headers; no issue |
| `include/error.h` | 41 | Full read | headers; no issue |
| `include/exec.h` | 103 | Full read | headers; no issue |
| `include/getopt.h` | 59 | Full read | headers; no issue |
| `include/list.h` | 149 | Full read | headers; no issue |
| `include/log.h` | 154 | Full read | headers; no issue |
| `include/pipe-server.h` | 184 | Full read | headers; no issue |
| `include/qrexec.h` | 147 | Full read | headers; no issue |
| `include/qubes-io.h` | 65 | Full read | headers; no issue |
| `include/qubes-string.h` | 94 | Full read | headers; no issue |
| `include/service.h` | 70 | Full read | headers; no issue |
| `include/utf8-conv.h` | 61 | Full read | headers; no issue |
| `include/vchan-common.h` | 61 | Full read | headers; no issue |
| `src/buffer.c` | 250 | Full read | ring buffer arithmetic checked (R6); no issue |
| `src/config.c` | 307 | Full read | HKLM only, zeroed buffers, terminated; no issue |
| `src/crc32.c` | 121 | Full read | no issue |
| `src/dllmain.c` | 37 | Full read | no issue |
| `src/error.c` | 59 | Full read | no issue |
| `src/exec.c` | 559 | Full read | **F1** (Everyone pipe DACL; NULL user = SYSTEM token); O4 |
| `src/getopt.c` | 262 | Full read | no issue |
| `src/log.c` | 703 | Full read | **F3**; empty message would index g_BufferUtf8[-1] (local, not claimed) |
| `src/pipe-server.c` | 923 | Full read | **F1** (no client identity), **F9**; O4 (instance squatting, blocking accept) |
| `src/qubes-io.c` | 99 | Full read | QioReadUntilEof never terminates; callers must (root of F2) |
| `src/qubes-string.c` | 157 | Full read | bounds correct; no issue |
| `src/service.c` | 309 | Targeted review | service control plumbing; no issue |
| `src/utf8-conv.c` | 118 | Full read | output bounded to 65536 units (R7); no issue |
| `src/vchan-common.c` | 146 | Full read | no issue |
| `src/version.rc` | 39 | Not code | - |
| `version` | 1 | Not code | - |
| `vs.cmd` | 4 | Build/packaging | build tooling, not shipped |
| `vs2022/.gitignore` | 4 | Not code | - |
| `vs2022/windows-utils.sln` | 25 | Build/packaging | build tooling, not shipped |
| `vs2022/windows-utils/windows-utils.vcxproj` | 154 | Build/packaging | build tooling, not shipped |
| `vs2022/windows-utils/windows-utils.vcxproj.filters` | 112 | Build/packaging | build tooling, not shipped |

## qubes-vmm-xen-windows-pvdrivers

Commit `e81f45fda982246ee8da057596bbb3399736c59a` (default branch `master`), 34 files, 6 C/C++/C# sources and headers.

| File | Lines | Depth | Result |
|---|---|---|---|
| `.gitignore` | 1 | Not code | - |
| `.gitlab-ci.yml` | 13 | Build/packaging | build tooling, not shipped |
| `.gitmodules` | 15 | Not code | - |
| `.qubesbuilder` | 49 | Build/packaging | build tooling, not shipped |
| `LICENSE` | 338 | Not code | - |
| `README.md` | 37 | Not code | - |
| `build.cmd` | 4 | Build/packaging | build tooling, not shipped |
| `clean.cmd` | 90 | Build/packaging | build tooling, not shipped |
| `include/.gitignore` | 1 | Not code | - |
| `include/libxenvchan.h` | 215 | Full read | headers; no issue |
| `include/libxenvchan_ring.h` | 95 | Full read | headers; no issue |
| `sources` | 5 | Not code | - |
| `src/libxenvchan/dllmain.c` | 17 | Full read | trivial; no issue |
| `src/libxenvchan/init.c` | 595 | Full read | ring order validation present (R5); O10 (_snprintf may leave buf unterminated, local path) |
| `src/libxenvchan/io.c` | 590 | Full read | ring index checks as in upstream libxenvchan after XSA-86 (R5); no issue |
| `src/libxenvchan/version.rc` | 39 | Not code | - |
| `src/xenvchan-test/xenvchan-test.c` | 210 | Targeted review | test tool, not shipped; skimmed only |
| `version` | 1 | Not code | - |
| `vs.cmd` | 4 | Build/packaging | build tooling, not shipped |
| `vs2022/.gitignore` | 4 | Not code | - |
| `vs2022/libxenvchan/libxenvchan.vcxproj` | 108 | Build/packaging | build tooling, not shipped |
| `vs2022/libxenvchan/libxenvchan.vcxproj.filters` | 40 | Build/packaging | build tooling, not shipped |
| `vs2022/pvdrivers/build.ps1` | 26 | Build/packaging | build tooling, not shipped |
| `vs2022/pvdrivers/pvdrivers.vcxproj` | 92 | Build/packaging | build tooling, not shipped |
| `vs2022/pvdrivers/pvdrivers.vcxproj.filters` | 5 | Build/packaging | build tooling, not shipped |
| `vs2022/pvdrivers/readme.txt` | 1 | Not code | - |
| `vs2022/vmm-xen-windows-pvdrivers.sln` | 40 | Build/packaging | build tooling, not shipped |
| `vs2022/xenvchan-test/xenvchan-test.vcxproj` | 103 | Build/packaging | build tooling, not shipped |
| `vs2022/xenvchan-test/xenvchan-test.vcxproj.filters` | 21 | Build/packaging | build tooling, not shipped |
| `xenbus` | submodule | NOT AUDITED | git submodule (Xen Project win-pv drivers / omeg/xenbus), not initialised in the lab clone; outside the 6-file scope |
| `xeniface` | submodule | NOT AUDITED | git submodule (Xen Project win-pv drivers / omeg/xenbus), not initialised in the lab clone; outside the 6-file scope |
| `xennet` | submodule | NOT AUDITED | git submodule (Xen Project win-pv drivers / omeg/xenbus), not initialised in the lab clone; outside the 6-file scope |
| `xenvbd` | submodule | NOT AUDITED | git submodule (Xen Project win-pv drivers / omeg/xenbus), not initialised in the lab clone; outside the 6-file scope |
| `xenvif` | submodule | NOT AUDITED | git submodule (Xen Project win-pv drivers / omeg/xenbus), not initialised in the lab clone; outside the 6-file scope |

## qubes-installer-qubes-os-windows-tools

Commit `c9bf9eedc71a5b6b1524cc634cd6a18df9958d16` (default branch `main`), 45 files, 1 C/C++/C# sources and headers.

| File | Lines | Depth | Result |
|---|---|---|---|
| `.gitignore` | 4 | Not code | - |
| `.gitlab-ci.yml` | 7 | Build/packaging | build tooling, not shipped |
| `.gitmodules` | 0 | Not code | - |
| `.qubesbuilder` | 29 | Build/packaging | build tooling, not shipped |
| `LICENSE` | 338 | Not code | - |
| `LICENSE.rtf` | 213 | Not code | - |
| `README.md` | 35 | Not code | - |
| `build-all.cmd` | 16 | Build/packaging | build tooling, not shipped |
| `build.cmd` | 7 | Build/packaging | build tooling, not shipped |
| `clean-all.cmd` | 17 | Build/packaging | build tooling, not shipped |
| `clean.cmd` | 9 | Build/packaging | build tooling, not shipped |
| `iso-README.txt` | 39 | Not code | - |
| `qubes-logo.png` | binary | Not code | - |
| `qubes.ico` | binary | Not code | - |
| `qubes.png` | binary | Not code | - |
| `rel` | 1 | Not code | - |
| `rpm_spec/win-iso.spec.in` | 39 | Full read | dom0 package only wraps the signed installer into an ISO; no issue |
| `src/install-helper/install-helper.c` | 176 | Full read | O1 (SeCreateSymbolicLinkPrivilege for all Users), O11 (auto-confirms driver prompts) |
| `src/prepare-private-img.ps1` | 8 | Full read | O2 (Q: created with the default NTFS ACL) |
| `version` | 1 | Not code | - |
| `vs.cmd` | 37 | Build/packaging | build tooling, not shipped |
| `vs2022/.gitignore` | 3 | Not code | - |
| `vs2022/install-helper/install-helper.vcxproj` | 98 | Build/packaging | build tooling, not shipped |
| `vs2022/install-helper/install-helper.vcxproj.filters` | 5 | Build/packaging | build tooling, not shipped |
| `vs2022/install-helper/install-helper.vcxproj.user` | 3 | Build/packaging | build tooling, not shipped |
| `vs2022/installer-bundle/.gitignore` | 1 | Not code | - |
| `vs2022/installer-bundle/Bundle.wxs` | 43 | Targeted review | no permission / service changes beyond those noted |
| `vs2022/installer-bundle/installer-bundle.wixproj` | 29 | Targeted review | no permission / service changes beyond those noted |
| `vs2022/installer.sln` | 40 | Build/packaging | build tooling, not shipped |
| `vs2022/installer/.gitignore` | 2 | Not code | - |
| `vs2022/installer/CoreComponents.wxs` | 363 | Full read | two conflicting LogDir defaults (F3 context: lines 110, 328); SendTo shortcuts; services as LocalSystem |
| `vs2022/installer/Folders.wxs` | 17 | Targeted review | no permission / service changes beyond those noted |
| `vs2022/installer/GuiComponents.wxs` | 114 | Targeted review | no permission / service changes beyond those noted |
| `vs2022/installer/Package.en-us.wxl` | 34 | Targeted review | no permission / service changes beyond those noted |
| `vs2022/installer/Package.wxs` | 161 | Targeted review | custom actions run as SYSTEM (install-helper, prepare-private-img, autologon) |
| `vs2022/installer/PvDriversComponents.wxs` | 88 | Targeted review | no permission / service changes beyond those noted |
| `vs2022/installer/installer.wixproj` | 49 | Targeted review | no permission / service changes beyond those noted |
| `vs2022/nuget.config` | 7 | Build/packaging | build tooling, not shipped |
| `vs2022/qwt.sln` | 392 | Build/packaging | build tooling, not shipped |
| `wixtoolset.bal.wixext.4.0.5.nupkg.sha256` | 1 | Build/packaging | build tooling, not shipped |
| `wixtoolset.difxapp.wixext.4.0.5.nupkg.sha256` | 1 | Build/packaging | build tooling, not shipped |
| `wixtoolset.iis.wixext.4.0.5.nupkg.sha256` | 1 | Build/packaging | build tooling, not shipped |
| `wixtoolset.sdk.4.0.5.nupkg.sha256` | 1 | Build/packaging | build tooling, not shipped |
| `wixtoolset.ui.wixext.4.0.5.nupkg.sha256` | 1 | Build/packaging | build tooling, not shipped |
| `wixtoolset.util.wixext.4.0.5.nupkg.sha256` | 1 | Build/packaging | build tooling, not shipped |

## Windows PV-Driver Submodules Audited in v2 (`qubes-vmm-xen-windows-pvdrivers` @ `e81f45fda982`)

Audited in full in `/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s7/report.md` and remediated/tested in `lane-s7/patches/pvdrivers-*.patch` + `lane-s7/tests/pv-f*`:

| Submodule | Pinned Commit | Total Files | Driver C/C++/ASM (`src/`) | Driver Headers (`include/` + `src/`) | INF / MOF | Xen Public Headers | Build / Docs | Audited Lines | Findings & Patches |
|---|---|---|---|---|---|---|---|---|---|
| `xenbus` | `1647577a1f2e` | 186 | 48 | 64 | 1 | 21 | 52 | 52,224 | **PV-F2** (`0001`), **PV-F6** (`0002`), PV-F7 |
| `xeniface` | `7b8732cba3e0` | 87 | 17 | 26 | 2 | 0 | 42 | 18,791 | **PV-F3** (`0001`–`0003`), PV-F4, PV-F5 |
| `xennet` | `cea857289225` | 64 | 6 | 18 | 1 | 6 | 33 | 9,001 | Clean (inherits `xenvif` MDLs) |
| `xenvbd` | `db1af4dede92` | 132 | 25 | 49 | 1 | 18 | 39 | 25,715 | PV-F2 (upstream `4c4192b`/`21196dd` pin update needed), PV-F7 |
| `xenvif` | `94853a036fb3` | 107 | 17 | 41 | 1 | 12 | 36 | 35,198 | **PV-F1** (`0001`), **PV-F8** (`0002`), PV-F7 |
| **Total** | — | **576** | **113** | **198** | **6** | **57** | **202** | **140,929** | **7 patches across 3 submodules (`SHA256SUMS.txt` OK)** |
