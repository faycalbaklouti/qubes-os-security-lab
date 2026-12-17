When the Windows desktop changes resolution outside `SetVideoMode()` (for example from Windows' own display settings), the seamless windows of a Windows qube go blank in dom0. `CaptureInitialize()` allocates `(*capture)->grant_refs` for the new desktop size, while `g_ScreenWidth` and `g_ScreenHeight` still hold the old one. `StartFrameProcessing()` then passes the old size to `SendScreenGrants()`, which reads past `grant_refs` when the desktop shrinks (or sends too few grant refs when it grows) and announces stale dimensions in `MSG_WINDOW_DUMP`.

This change gives the capture path ownership of the active dimensions and leaves mode switching and registry updates to `SetVideoMode()`:
- Update `g_ScreenWidth` and `g_ScreenHeight` from `*capture` in `StartFrameProcessing()` and pass those dimensions to `SendScreenGrants()`.
- Use `g_ScreenWidth` and `g_ScreenHeight` in `SendWindowCreate(NULL)` instead of re-querying `GetSystemMetrics()`.
- Stop writing `g_ScreenWidth`/`g_ScreenHeight` in `SetVideoMode()` and save the newly set `width`/`height` directly to the registry.
- Replace `ALIGN` and `FRAMEBUFFER_PAGE_COUNT` in `capture.h` with `NUM_PAGES` from `qubes-gui-protocol.h`.

### Tested

Tested end to end in a seamless Windows 11 qube on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, dom0 screen 1024x768) running stock Qubes Windows Tools 4.3.0-1, with `gui-agent.exe` from this branch built with the EWDK and swapped in. With Notepad open, the resolution inside Windows was lowered to 800x600 with `ChangeDisplaySettings()` and set back to 1024x768 20 s later.

| After the change to 800x600 | QWT 4.3.0 (`master`) | This branch |
|---|---|---|
| Notepad window in dom0 | blank | keeps rendering |
| dom0 GUI daemon log | `xcb_shm_attach_fd failed`, `BadAccess` | nothing new |
| gui-agent | capture restarts, no resolution sync | capture restarts, then follows the host size back to 1024x768 |

QWT 4.3.0 after the change to 800x600: the Notepad window from the Windows qube is blank.

![QWT 4.3.0: blank window after the resolution change](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/579e3156fe4a2736c63d3aa21b5f2713785bb613/proofs/QubesOS__qubes-gui-agent-windows__15/runs/pr15-before-stock/screen-2-800x600.png)

This branch, same step: the window keeps rendering.

![This branch: window renders after the resolution change](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/579e3156fe4a2736c63d3aa21b5f2713785bb613/proofs/QubesOS__qubes-gui-agent-windows__15/runs/pr15-after-pr15/screen-2-800x600.png)

dom0 GUI daemon log with QWT 4.3.0 right after the change:

```text
xcb_shm_attach_fd failed for window 0x380018f(remote 0x0)
ErrorHandler: BadAccess (attempt to access private resource denied)
```

gui-agent log with this branch after the change:

```text
ResolutionChangeThread: resolution change: 1024x768
SetVideoModeInternal: New resolution: 1024 x 768
```

Startup resolution sync, qubes.VMShell, file copy into the qube and seamless windows still work after the swap. An earlier mingw-w64 test driver under Wine, with `grant_refs` placed just before a guard page, showed the out-of-bounds read itself: shrinking 1920x1080 to 800x600 made `master` read 8100 bytes from the 1876-byte array and fault, while this branch announced 800x600 and sent 1876 bytes.

Not covered: growing past the host size, multi-monitor layouts, Windows 10/Server, and a full QWT installer built from this branch.

Full traces, scripts, hashes and all screenshots (including after the switch back to 1024x768): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/579e3156fe4a2736c63d3aa21b5f2713785bb613/proofs/QubesOS__qubes-gui-agent-windows__15/README.md

<details><summary>Before: stock QWT 4.3.0-1</summary>

```text
=== pr15 before-stock 2026-12-12T14:27:26Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
win11: AUDIO process exists. Skipping.
1271734 /usr/bin/qubes-guid -N win11 -c 0xcc0000 -i /us
gui-agent.exe sha256: dee69d138507108d72fc38527596e810e9bbd6e1894273b6f2a0414943e28b24
runs/pr15-before-stock/screen-1-start.png (1024, 768) colours(64x48): 491
--- in win11: set 800x600
current mode: 0x0
ChangeDisplaySettings(800x600) returned 0 (0 = DISP_CHANGE_SUCCESSFUL)
mode now: 800x600
runs/pr15-before-stock/screen-2-800x600.png (1024, 768) colours(64x48): 254
--- gui-agent log after the change
gui-agent log: gui-agent-20261212-142340-7080.log
[20261212.142340.690-7012-I] LogInit: Log started, module name: gui-agent
[20261212.142340.690-7012-I] LogInit: System uptime: 19.453 seconds
[20261212.142340.690-7012-I] LogInit: Running as user: SYSTEM, process ID: 7080
[20261212.142340.690-7012-I] LogInit: Module version: <public-ip>
[20261212.142340.690-7012-I] LogInit: Session: 1
[20261212.142340.690-7012-I] LogInit: Command line: "C:\Program Files\Qubes Tools\bin\gui-agent.exe"
[20261212.142340.690-7012-I] Init: Fullscreen desktop name: win11
[20261212.142340.696-7012-I] XcOpen: XenIface handle: 0000000000000240
[20261212.142340.696-7012-I] WatchForEvents: Awaiting for a vchan client, write buffer size: 65536
[20261212.142340.698-7012-I] WatchForEvents: A vchan client has connected
[20261212.142340.698-7012-W] VchanReceiveBuffer: (0000020D0B831440, version): no data, blocking read
[20261212.142340.709-7012-I] HandleXconf: host resolution: 1024x768, mem: 3073, depth: 24
[20261212.142340.709-7012-I] SetVideoModeInternal: New resolution: 1024 x 768
[20261212.142340.750-7012-I] XcOpen: XenIface handle: 0000000000000260
[20261212.142340.816-7012-I] SendWindowUnmap: Unmapping window 0x0
[20261212.142340.816-7012-I] SetSeamlessMode: Seamless mode changed to 1
[20261212.142457.199-7012-I] SendWindowMap: Mapping window 0x202b6
[20261212.142457.238-7012-W] HandleServerData: got unknown msg type 127, ignoring
[20261212.142457.493-7012-I] SendWindowUnmap: Unmapping window 0x202b6
[20261212.142458.303-7012-I] SendWindowMap: Mapping window 0x302b6
[20261212.142458.348-7012-W] HandleServerData: got unknown msg type 127, ignoring
[20261212.142548.879-7012-I] SendWindowUnmap: Unmapping window 0x302b6
[20261212.142549.725-7012-I] SendWindowMap: Mapping window 0x402d0
[20261212.142549.750-7012-W] HandleServerData: got unknown msg type 127, ignoring
[20261212.142550.310-7012-I] SendWindowMap: Mapping window 0x202d4
[20261212.142641.457-7012-I] SendWindowUnmap: Unmapping window 0x202d4
[20261212.142645.149-7012-I] SendWindowUnmap: Unmapping window 0x402d0
[20261212.142734.086-7012-I] SendWindowMap: Mapping window 0x502d4
[20261212.142734.118-7012-W] HandleServerData: got unknown msg type 127, ignoring
[20261212.142749.704-6760-E] GetFrame: duplication->AcquireNextFrame() failed with error 0x887a0026: The keyed mutex was abandoned.
[20261212.142749.704-6760-W] CaptureThread: failed to get frame
[20261212.142749.825-7012-I] SendWindowUnmap: Unmapping window 0x0
[20261212.142749.837-7012-I] XcOpen: XenIface handle: 0000000000000320
[20261212.142749.857-7012-I] SendWindowUnmap: Unmapping window 0x0
[20261212.142749.857-7012-I] SendWindowUnmap: Unmapping window 0x502d4
[20261212.142749.858-7012-I] SendWindowMap: Mapping window 0x502d4
[20261212.142749.865-7012-I] SetSeamlessMode: Seamless mode changed to 1
gui-agent processes: pid=7080 started=14:23:40
--- in win11: set 1024x768 again
current mode: 0x0
ChangeDisplaySettings(1024x768) returned 0 (0 = DISP_CHANGE_SUCCESSFUL)
mode now: 1024x768
runs/pr15-before-stock/screen-3-1024x768.png (1024, 768) colours(64x48): 464
--- gui-agent log after restoring
gui-agent log: gui-agent-20261212-142340-7080.log
[20261212.142340.816-7012-I] SetSeamlessMode: Seamless mode changed to 1
[20261212.142457.199-7012-I] SendWindowMap: Mapping window 0x202b6
[20261212.142457.238-7012-W] HandleServerData: got unknown msg type 127, ignoring
[20261212.142457.493-7012-I] SendWindowUnmap: Unmapping window 0x202b6
[20261212.142458.303-7012-I] SendWindowMap: Mapping window 0x302b6
[20261212.142458.348-7012-W] HandleServerData: got unknown msg type 127, ignoring
[20261212.142548.879-7012-I] SendWindowUnmap: Unmapping window 0x302b6
[20261212.142549.725-7012-I] SendWindowMap: Mapping window 0x402d0
[20261212.142549.750-7012-W] HandleServerData: got unknown msg type 127, ignoring
[20261212.142550.310-7012-I] SendWindowMap: Mapping window 0x202d4
[20261212.142641.457-7012-I] SendWindowUnmap: Unmapping window 0x202d4
[20261212.142645.149-7012-I] SendWindowUnmap: Unmapping window 0x402d0
[20261212.142734.086-7012-I] SendWindowMap: Mapping window 0x502d4
[20261212.142734.118-7012-W] HandleServerData: got unknown msg type 127, ignoring
[20261212.142749.704-6760-E] GetFrame: duplication->AcquireNextFrame() failed with error 0x887a0026: The keyed mutex was abandoned.
[20261212.142749.704-6760-W] CaptureThread: failed to get frame
[20261212.142749.825-7012-I] SendWindowUnmap: Unmapping window 0x0
[20261212.142749.837-7012-I] XcOpen: XenIface handle: 0000000000000320
[20261212.142749.857-7012-I] SendWindowUnmap: Unmapping window 0x0
[20261212.142749.857-7012-I] SendWindowUnmap: Unmapping window 0x502d4
[20261212.142749.858-7012-I] SendWindowMap: Mapping window 0x502d4
[20261212.142749.865-7012-I] SetSeamlessMode: Seamless mode changed to 1
[20261212.142820.332-5156-E] GetFrame: duplication->AcquireNextFrame() failed with error 0x887a0026: The keyed mutex was abandoned.
[20261212.142820.332-5156-W] CaptureThread: failed to get frame
[20261212.142820.437-7012-I] SendWindowUnmap: Unmapping window 0x0
[20261212.142820.443-7012-I] XcOpen: XenIface handle: 00000000000002D0
[20261212.142820.472-7012-I] SendWindowUnmap: Unmapping window 0x0
[20261212.142820.472-7012-I] SendWindowUnmap: Unmapping window 0x502d4
[20261212.142820.474-7012-I] SendWindowMap: Mapping window 0x502d4
[20261212.142820.479-7012-I] SetSeamlessMode: Seamless mode changed to 1
gui-agent processes: pid=7080 started=14:23:40
--- dom0 GUI daemon log (/var/log/qubes/guid.win11.log), new lines
xcb_shm_attach_fd failed for window 0x380018f(remote 0x0)
ErrorHandler: BadAccess (attempt to access private resource denied)
                 Major opcode: 130 ()
                 Minor opcode: 6
                 ResourceID:   0x1b2
                 Failed serial number:  1758
                 Current serial number: 1757
482773 /usr/bin/qubes-guid -N winmgmt-test -c 0x000000 -i /usr/share/icons/hicolor/128x128/devices/appvm-bla
1271734 /usr/bin/qubes-guid -N win11 -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.pn
```

</details>

<details><summary>After: gui-agent.exe from this branch</summary>

```text
=== pr15 after-pr15 2026-12-12T14:37:40Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
win11: AUDIO process exists. Skipping.
1309042 /usr/bin/qubes-guid -N win11 -c 0xcc0000 -i /us
gui-agent.exe sha256: 6f01cdada8cf00193d7eedc1278fae75d416a40edebae12a4963af8bccdf6cbc
runs/pr15-after-pr15/screen-1-start.png (1024, 768) colours(64x48): 490
--- in win11: set 800x600
current mode: 0x0
ChangeDisplaySettings(800x600) returned 0 (0 = DISP_CHANGE_SUCCESSFUL)
mode now: 800x600
runs/pr15-after-pr15/screen-2-800x600.png (1024, 768) colours(64x48): 520
--- gui-agent log after the change
gui-agent log: gui-agent-20261212-143634-6952.log
[20261212.143634.628-5892-I] LogInit: Log started, module name: gui-agent
[20261212.143634.628-5892-I] LogInit: System uptime: 18.218 seconds
[20261212.143634.630-5892-I] LogInit: Running as user: SYSTEM, process ID: 6952
[20261212.143634.630-5892-I] LogInit: Module version: <public-ip>
[20261212.143634.630-5892-I] LogInit: Session: 1
[20261212.143634.630-5892-I] LogInit: Command line: "C:\Program Files\Qubes Tools\bin\gui-agent.exe"
[20261212.143634.630-5892-I] Init: Fullscreen desktop name: win11
[20261212.143634.641-5892-I] XcOpen: XenIface handle: 0000000000000248
[20261212.143634.642-5892-I] WatchForEvents: Awaiting for a vchan client, write buffer size: 65536
[20261212.143634.643-5892-I] WatchForEvents: A vchan client has connected
[20261212.143634.644-5892-W] VchanReceiveBuffer: (000001E91FA91540, version): no data, blocking read
[20261212.143634.654-5892-I] HandleXconf: host resolution: 1024x768, mem: 3073, depth: 24
[20261212.143634.654-5892-I] SetVideoModeInternal: New resolution: 1024 x 768
[20261212.143634.679-5892-I] XcOpen: XenIface handle: 0000000000000260
[20261212.143634.759-5892-I] SendWindowUnmap: Unmapping window 0x0
[20261212.143634.762-5892-I] SetSeamlessMode: Seamless mode changed to 1
[20261212.143748.397-5892-I] SendWindowMap: Mapping window 0x30298
[20261212.143748.412-5892-W] HandleServerData: got unknown msg type 127, ignoring
[20261212.143803.870-1168-E] GetFrame: duplication->AcquireNextFrame() failed with error 0x887a0026: The keyed mutex was abandoned.
[20261212.143803.870-1168-W] CaptureThread: failed to get frame
[20261212.143803.972-5892-I] SendWindowUnmap: Unmapping window 0x0
[20261212.143803.976-5892-I] XcOpen: XenIface handle: 00000000000002FC
[20261212.143803.994-5892-I] SendWindowUnmap: Unmapping window 0x0
[20261212.143803.994-5892-I] SendWindowUnmap: Unmapping window 0x30298
[20261212.143803.995-5892-I] SendWindowMap: Mapping window 0x30298
[20261212.143803.996-5892-I] SetSeamlessMode: Seamless mode changed to 1
[20261212.143804.499-1468-I] ResolutionChangeThread: resolution change: 1024x768
[20261212.143804.500-1468-I] SetVideoModeInternal: New resolution: 1024 x 768
[20261212.143804.500-1468-E] AttachToInputDesktop: CloseDesktop(previous) failed with error 0xaa: The requested resource is in use.
[20261212.143804.502-8672-E] GetFrame: duplication->AcquireNextFrame() failed with error 0x887a0026: The keyed mutex was abandoned.
[20261212.143804.502-8672-W] CaptureThread: failed to get frame
[20261212.143804.599-5892-I] SendWindowUnmap: Unmapping window 0x0
[20261212.143804.607-5892-I] XcOpen: XenIface handle: 00000000000002D8
[20261212.143804.636-5892-I] SendWindowUnmap: Unmapping window 0x0
[20261212.143804.636-5892-I] SendWindowUnmap: Unmapping window 0x30298
[20261212.143804.638-5892-I] SendWindowMap: Mapping window 0x30298
[20261212.143804.638-5892-I] SetSeamlessMode: Seamless mode changed to 1
gui-agent processes: pid=6952 started=14:36:34
--- in win11: set 1024x768 again
current mode: 0x0
ChangeDisplaySettings(1024x768) returned 0 (0 = DISP_CHANGE_SUCCESSFUL)
mode now: 1024x768
runs/pr15-after-pr15/screen-3-1024x768.png (1024, 768) colours(64x48): 437
--- gui-agent log after restoring
gui-agent log: gui-agent-20261212-143634-6952.log
[20261212.143634.762-5892-I] SetSeamlessMode: Seamless mode changed to 1
[20261212.143748.397-5892-I] SendWindowMap: Mapping window 0x30298
[20261212.143748.412-5892-W] HandleServerData: got unknown msg type 127, ignoring
[20261212.143803.870-1168-E] GetFrame: duplication->AcquireNextFrame() failed with error 0x887a0026: The keyed mutex was abandoned.
[20261212.143803.870-1168-W] CaptureThread: failed to get frame
[20261212.143803.972-5892-I] SendWindowUnmap: Unmapping window 0x0
[20261212.143803.976-5892-I] XcOpen: XenIface handle: 00000000000002FC
[20261212.143803.994-5892-I] SendWindowUnmap: Unmapping window 0x0
[20261212.143803.994-5892-I] SendWindowUnmap: Unmapping window 0x30298
[20261212.143803.995-5892-I] SendWindowMap: Mapping window 0x30298
[20261212.143803.996-5892-I] SetSeamlessMode: Seamless mode changed to 1
[20261212.143804.499-1468-I] ResolutionChangeThread: resolution change: 1024x768
[20261212.143804.500-1468-I] SetVideoModeInternal: New resolution: 1024 x 768
[20261212.143804.500-1468-E] AttachToInputDesktop: CloseDesktop(previous) failed with error 0xaa: The requested resource is in use.
[20261212.143804.502-8672-E] GetFrame: duplication->AcquireNextFrame() failed with error 0x887a0026: The keyed mutex was abandoned.
[20261212.143804.502-8672-W] CaptureThread: failed to get frame
[20261212.143804.599-5892-I] SendWindowUnmap: Unmapping window 0x0
[20261212.143804.607-5892-I] XcOpen: XenIface handle: 00000000000002D8
[20261212.143804.636-5892-I] SendWindowUnmap: Unmapping window 0x0
[20261212.143804.636-5892-I] SendWindowUnmap: Unmapping window 0x30298
[20261212.143804.638-5892-I] SendWindowMap: Mapping window 0x30298
[20261212.143804.638-5892-I] SetSeamlessMode: Seamless mode changed to 1
[20261212.143834.414-8676-E] GetFrame: duplication->AcquireNextFrame() failed with error 0x887a0026: The keyed mutex was abandoned.
[20261212.143834.414-8676-W] CaptureThread: failed to get frame
[20261212.143834.421-5892-I] SendWindowUnmap: Unmapping window 0x0
[20261212.143834.423-5892-I] XcOpen: XenIface handle: 00000000000002CC
[20261212.143834.457-5892-I] SendWindowUnmap: Unmapping window 0x0
[20261212.143834.457-5892-I] SendWindowUnmap: Unmapping window 0x30298
[20261212.143834.457-5892-I] SendWindowMap: Mapping window 0x30298
[20261212.143834.459-5892-I] SetSeamlessMode: Seamless mode changed to 1
gui-agent processes: pid=6952 started=14:36:34
--- dom0 GUI daemon log (/var/log/qubes/guid.win11.log), new lines
482773 /usr/bin/qubes-guid -N winmgmt-test -c 0x000000 -i /usr/share/icons/hicolor/128x128/devices/appvm-bla
1309042 /usr/bin/qubes-guid -N win11 -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.pn
```

</details>

<details><summary>Regression after the swap: VMShell, file copy into the qube, seamless Notepad</summary>

```text
=== regression pr15 2026-12-12T14:39:04Z
--- qvm-run --pass-io win11 'ver' (qubes.VMShell)
Microsoft Windows [Version 10.0.26300.9457]
Microsoft Windows [Version 10.0.26300.9457]
--- qubes.Filecopy dom0->mgmt->win and file hashes (wps)
files in use:
  e43b7e4d40949c53683a4511e8314f2cab5fae14e5eb45b9763d174437ae8a20 windows-utils.dll
  bb07f808b4ec9c22223e9fdf8cb3a92aad1a21066fc46dc8c819c24fb77a3a93 qrexec-agent.exe
  6f01cdada8cf00193d7eedc1278fae75d416a40edebae12a4963af8bccdf6cbc gui-agent.exe
  d7932fa1e25a7541a1ec841e10b2bd3835becc37c4e66ca18c83adb37f3cfd42 open-url.exe
  b697880d6a25251223b3c21157140e17d46c33d9af97437184f24a3bec2759ca vm-file-editor.exe
  service QrexecAgent=Running
  service QubesGuiWatchdog=Running
--- GUI: qvm-run win11 notepad (seamless window), full-screen capture
runs/reg-pr15/screen.png (1024, 768) colours(64x48): 509
notepad pid=1480 title=l7b-reg.txt - Notepad
```

</details>

Written with AI assistance.
