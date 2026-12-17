# EXP-U11: surfaces audited that held up

Scope: Qubes Windows Tools and the Xen Windows PV drivers at upstream HEAD on 12 Dec 2026, read against the Qubes threat model (another qube, a NetVM or block backend, or a network peer attacking a Windows qube). Items already in advisories 40, 63, 64, the open QWT PRs and the 11 Dec xeniface commits were not re-reported and are not listed as "clean".

Evidence labels: **live** = run against the shipped binaries in a Windows 11 qube with QWT 4.3.0-1 on bare-metal Qubes OS 4.3.2 (logs in `live/`); **read** = source read only.

## Versions

| Component | Revision audited | What ships in QWT 4.3.0-1 |
|---|---|---|
| qubes-core-agent-windows | `02d51a15` (main, 21 Oct 2026) | same tree (no commits since) |
| qubes-windows-utils | `4bc6bebc` (main, 19 Oct 2026) | same tree |
| qubes-gui-agent-windows | `e32cf3a0` (master, v4.2.3, 8 Dec 2026) | same tree |
| qubes-vmm-xen-windows-pvdrivers | `b3a10ee8` (v4.2.1); pins xenbus `1647577` (omeg fork), xeniface `7b8732c`, xenvif `94853a0`, xennet `cea8572`, xenvbd `db1af4d` | drivers report <public-ip> in the test qube |
| qubes-installer-qubes-os-windows-tools | `90dcb223` (v4.3.0-1) | `qubes-windows-tools-4.3.0-1.fc41` |
| qubes-core-vchan-xen (`windows/`) | `6a629c8b` | |
| qubes-core-qubesdb (Windows parts) | `ec6e8299` | |
| Xen Project win-pv master | xenbus `2c88bee`, xeniface `e2ae4b0`, xenvif `c042e3b`, xennet `8df8005`, xenvbd `df4cd2c`, xencons `075a8b6`, xenhid `40b8d67`, xenvkbd `863c687` | not shipped (newer than the pins) |
| qvm-create-windows-qube | `3da35c5` (11 Dec 2026) | |

Test qube: Windows 11 Enterprise Evaluation 10.0.26300.9457 (26H2), user `host\user` (administrator, as QWT sets it up), no NetVM. Host: Qubes OS 4.3.2 on bare metal, dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`, KSM off.

## 1. qubes.Filecopy into Windows (`file-receiver.exe`) — live

`unpack.c` `SanitizePath` (207-291) converts the name (`xutftowcsn`, 53-136), joins it to the incoming directory with `PathCchCombineEx`, canonicalises with `PathCchCanonicalizeEx` and requires `PathIsPrefix(incomingDir, result)` (282) before any file system call. 36 hostile names were sent from a Linux qube with a hand-written packer (`live/pack.py`, logs `live/t1-filecopy.log`, `live/t1b-filecopy.log`). Nothing was created outside `Documents\QubesIncoming\<sender>`.

| Attempt | Result | Guard |
|---|---|---|
| `../x`, `..\..\x` | refused, error 22 | prefix check, `unpack.c:282` |
| `/Users/Public/x`, `\Users\Public\x` | refused, error 22 | rooted path fails the prefix check |
| `//127.0.0.1/c$/...` (UNC, would cause an SMB connection) | refused, error 22, before any file system access | prefix check is purely lexical |
| `//?/GLOBALROOT/Device/...`, `//./NUL` | refused, error 22 | same |
| `C:/Users/Public/x` | `:` becomes `_`, lands in `C_\...` inside the incoming dir (error 5 because the directory does not exist) | `unpack.c:79-80` |
| `file.txt:stream` (alternate data stream) | created as `file.txt_stream` | `unpack.c:79-80` |
| overlong UTF-8 `/` (`c0 af`), fullwidth `／` | not treated as separators; odd but harmless file names | `unpack.c:88-125` (overlong forms rejected) |
| `.. /.. /x`, `.../x` (dot-dot with trailing space or extra dot) | error 5, nothing created | not `..` for the canonicaliser, and no such directory |
| `NUL`, `CON`, `COM1`, `aux.txt`, `CONOUT$` | on this Windows 11 build they become ordinary files (or go to the null device); no effect outside the directory | Windows path parsing |
| trailing dot or space | stripped by Windows, file stays inside | |
| 200-character component | error 5 | |
| symlink with absolute or UNC target | refused, error 1 | `PathIsRelative`, `unpack.c:223` |
| symlink `../..` and deeper | refused, error 22 | target goes through the same `SanitizePath` (367) |
| symlink to `..` then writing through it | allowed, stays inside the incoming dir | link target is stored as an absolute path inside the incoming dir (`CreateSymbolicLink(trustedLinkPath, trustedLinkTargetPath)`, 377) |
| symlink target with `.. ` components (`.. /.. /.. /Windows/win.ini`) | link is created, but it dangles: Windows does not treat `.. ` as parent when it resolves the stored target (reads through it fail) | NT symlink resolution |
| chain `a -> b`, `b -> ../../x` | second link refused | |

Also read: lengths (`namelen`, link `filelen` capped at `FC_MAX_PATH - 1`, 353 and 402), `FcCopyFile` chunking (`filecopy.c` 30-67), the incoming directory comes from `Documents` plus `QREXEC_REMOTE_DOMAIN`, which dom0 supplies. The service file is `file-receiver.exe` with no `%1`, so a service argument cannot redirect the incoming directory (`GetArgument()` path, `file-receiver.c:77`).

Note, not a finding: `SeCreateSymbolicLinkPrivilege` is granted to Users by the installer so that received symlinks work (observation O1 of the earlier audit). See finding-02 for what `file-sender` then does with such links.

## 2. qrexec agent, wrapper and service dispatch — read

- `qrexec-agent.c` `InterceptRPCRequest` (465-633): the service name and argument reach the agent from dom0's `qrexec-daemon`, which restricts their characters; `%1` substitution (`StrReplace`, 605) therefore cannot inject quotes or separators into `qubes.VMExec` / `qubes.StartApp` command lines (as in R3 of the earlier audit). A service name of `..` only makes `CreateFile` fail on a directory.
- `QREXEC_REMOTE_DOMAIN`: set by `SetEnvironmentVariableW` (910) in the single thread that handles daemon messages and inherited by the wrapper started right after it, so two calls cannot swap source names.
- `qrexec-wrapper.c` `HandleDataMessage` (487-584): `header.len > MAX_DATA_CHUNK` is rejected (509) before the 4096-byte buffer is used; fixed-size reads for `MSG_HELLO` and the exit code; unknown types end the wrapper. Data after EOF fails in `WriteFile` and ends the wrapper.
- `clipboard-paste.c` (35-112): input capped at 65000 bytes, NUL-terminated, `MB_ERR_INVALID_CHARS` conversion.
- `file-sender.c` `WaitForResult` (69-133): reply name length capped to the buffer (91-95); error text bounded by `StringCchVPrintf` into 1024 WCHARs (`filecopy-error.c`).
- `qopen-in-vm.c`: the returned file replaces the original by design, as on Linux.
- Already reported elsewhere and not repeated: the `qrexec_trigger` pipe (PRs 11, 19, 20), `open-url` and `vm-file-editor` (PR 21, issues 11362/11363), the `%S` stderr logging, daemon message sizes.

## 3. vchan on Windows — read

- `libxenvchan` `init.c` `init_gnt_cli` (194-308): ring orders from the peer's page are copied once and range-checked (220-225) before use; `io.c`: `raw_get_data_ready` / `raw_get_buffer_space` refuse an index distance larger than the ring (163, 218), `do_recv` / `do_send` mask the index and bound the copy by the ring size (279-306, 416-443). A peer that rewrites indices can stall the channel but not move the copy outside the ring.
- `qubes-core-vchan-xen/windows/src/init.c`: XenStore values from the peer are read with a size (`XcStoreRead`); `IoctlStoreRead` fails when the buffer is too small and terminates the string (`ioctl_store.c` 143-158).
- `vchan-common.c`: callers pass fixed or checked sizes.

## 4. GUI agent — read (threat-model note)

Everything the Windows GUI agent parses comes from the GUI daemon in dom0 or in a GuiVM (`vchan-handlers.c` 575-644). A GuiVM already controls the qube's keyboard and mouse, so parsing bugs there do not cross a boundary; the keycode bound is PR 16. `MSG_CLIPBOARD_DATA` is not handled by the agent at all: the clipboard goes through the `qubes.ClipboardPaste` service (section 2), text only (`CF_UNICODETEXT`), no image formats. Unknown message bodies are discarded in 256-byte pieces (626-635). The new framebuffer code since the last audit (`790d5da`, `036b5a7`, `5f7f503`) was not read line by line; it produces data for the GUI daemon, which validates it on its side.

## 5. QubesDB daemon on Windows — read plus live ACL listing

Requests on the pipe go through the same `handle_client_data` as on Linux. The pipe is created with default security (`db-daemon.c` 410-419, `NULL` attributes), so unprivileged local users cannot open the inbound pipe for writing. The blocking accept loop (`pipe-server.c` "FIXME: this blocks forever") lets a local user stall new QubesDB clients; that stays inside one qube (observation O4 of the earlier audit). Not a cross-qube issue.

## 6. Xen PV drivers

Live (`live/t2-acls.log`, `live/t3-drivers.log`): the xeniface device is restricted to SYSTEM and Administrators (`xeniface.inf:90`), and the three XenStore WMI classes carry `O:BAD:(A;;GA;;;BA)(A;;GA;;;SY)`. The two WMI event classes have no entry (already known as PV-F5, still so at upstream HEAD, `xeniface.inf:77-79`). `xenvif.inf` and `xennet.inf` are in the driver store but not bound in the test qube (no NetVM), so no live network-driver test was possible there.

Read at upstream master:

- `xenvif/parse.c` (whole file): every header pull-up goes through `__ParsePullup` (47-67), which checks the remaining header buffer, and `ReceiverRingPullup` (`receiver.c` 650-706), which checks the remaining payload. Header offsets can only grow by the amount just checked, so `Offset <= StartLen` always holds. IPv6 extension headers: at most 100 iterations (337); a too-small AH length wraps to a huge value that the pull-up rejects (377-387). IPv4 total length larger than the data is rejected (210-212). This is the code that sees packets from remote peers.
- `xenvif/checksum.c` `ChecksumTcpPacket` / `ChecksumUdpPacket`: the length taken from the IP header is clamped with `__min(Length, Payload->Length)` before the MDL walk (305, 380), so a short or wrapped length cannot walk past the chain.
- `xenvif/receiver.c` `ReceiverRingProcessTag`, `ReceiverRingProcessStandardPacket` (frame size checked against the MAC maximum, 1134), `__ReceiverRingPullupPacket` (bounded by `PAGE_SIZE - ByteCount`).
- `xenvif/controller.c` `ControllerPoll` / `ControllerGetResponse` (159-183 and following): the response is copied out of the ring once and only its `id`, `status` and `data` are used.
- `xennet/receiver.c` `__ReceiverReceivePacket`: uses the lengths xenvif computed; frames with a non-zero VLAN ID are dropped.
- `xenvbd/ring.c` `BlkifRingPoll` (1312-1375) and `__BlkifRingGetSubmittedRequest` (1223-1244): a response id is only accepted if it equals the address of a request on the submitted list; read data is copied with lengths the frontend chose (1266-1277). `RingConnect` clamps `max-ring-page-order` (3085-3096). `frontend.c` 887-912: sector sizes from the backend are checked for zero and power of two before use.
- `xeniface` IOCTLs at HEAD (`ioctl_gnttab.c` 367-410, 661-720; `ioctls.c` 259): reachable by SYSTEM and Administrators only; sizes, page counts and notify offsets are bounded after the October and 11 December commits. Not examined further because no unprivileged or cross-qube caller exists.

Not read line by line this time: `xenbus` (store, evtchn, gnttab, the new cache allocator `2c88bee`), `xenvif/transmitter.c` beyond what advisory 40 covers, `xencons`, `xenhid`, `xenvkbd` (not shipped by QWT), `xenvbd/xencrsh`. The earlier ledger covers the pinned revisions of the first two.

## 7. qvm-create-windows-qube — read

Changes since advisory 63 / PR 102 (`ce2aa58`, `cd341dd`, `4ebf330`, `3da35c5`): firewall rule ordering in `airgap` / `break_airgap` now adds the new rule before deleting the old one, so there is no moment with an empty rule list; a longer shutdown timeout; the QWT ISO stays attached for the last step; a key added to the maintainers keyring. Nothing new to report.

## Limits of this pass

- No Windows qube with a NetVM, an attached block device from another qube, or a GuiVM was available, so the PV network and block paths were read, not run.
- Windows 10 and Server were not tested; reserved device names behave differently there.
- The GUI agent's new capture code and the drivers listed under "not read" remain open.

## 8. Verifier-lane additions (EXP-U11-ver, 12 Dec 2026)

- **`qubes-gui-agent-windows` (`e32cf3a0`, v4.2.3) — `gui-agent/capture.c` (1-631), `gui-agent/send.c` (1-460), `gui-agent/main.c` (1-1613) — read:**
  - `capture.c` (`790d5da`, `036b5a7`): `ShareFramebuffer` grants the agent-owned framebuffer read-only (`XENIFACE_GNTTAB_READONLY`) to `g_GuiDomainId`; `CopyToFramebuffer` (388-402) clips every rectangle against `{0, 0, ctx->width, ctx->height}` with `IntersectRect` and indexes rows with `size_t` arithmetic; `GetFrame` (438-484) sizes `move_rects` and `changed_rects` from `TotalMetadataBufferSize` (`sizeof(DXGI_OUTDUPL_MOVE_RECT) == 24 > sizeof(RECT) == 16`, so `move_count` destinations plus remaining dirty rects always fit) and handles partial `realloc` failure without double-free; `StopFrameProcessing` / `WatchForEvents` (`main.c:1385-1406`) delays `CaptureTeardown` (`XcGnttabRevokeForeignAccess`) until the GUI daemon confirms `MSG_DESTROY` on `0x0`.
  - `send.c` (`5f7f503`): `SendScreenGrants` bounds `numGrants` to `1..MAX_GRANT_REFS_COUNT`; `SendWindowName` bounds titles with `RTL_NUMBER_OF(nameMsg.data)` via `StringCchPrintfA` / `GetWindowTextA`; `SendProtocolVersion` sends hardcoded `QUBES_GUI_PROTOCOL_VERSION_WINDOWS`.
  - `main.c`: incoming vchan traffic is only from the GUI domain (already covered by open PRs `#15` and `#16`); QubesDB `/qubes-gui-domain-xid` is range-checked to `0..USHRT_MAX`. No new issues.
- **`xeniface` (`e2ae4b01`, 11 Dec 2026) — `src/xeniface/wmi.c` (1-3294) — read:**
  - Commits `9a029c7`..`e2ae4b0` fix `Utf16FromUtf32` low-surrogate masking, `GetUTF8String` `ULONG` bytecount overflow, `AccessWmiBuffer` `USHORT` counted-string length wrap and odd-byte rejection, `AccessWmiBuffer` `va_arg(vl, size_t)` output size truncation, and `Utf32FromUtf8` / `Utf32FromUtf16` end-of-buffer OOB reads.
  - Checked `GetInstanceName` (`wmi.c:581-595`): `(USHORT)destsz` wraps if an Admin `AddSession` passes a ~32,750-char `StringId`, but `AllocUnicodeStringBuffer` sets `dest->MaximumLength` to the wrapped allocation size and `RtlUnicodeStringPrintf` fails safely with `STATUS_BUFFER_OVERFLOW` (`goto fail3`). Store directory/read outputs are bounded by `XENSTORE_PAYLOAD_MAX` (4096 bytes). Remaining WMI items (`DataBlockOffset` bounds, `WmiRegInfo` small-buffer `reginfo == NULL`, event-class INF SDDL) are already tracked in Advisory 40 (`PV-F3`, `PV-F5`). No new issues.
- **Windows `qrexec-agent` interrupted-transfer hang lead — live + read (refuted):**
  - `qrexec-agent.c` (`HandleExec`, `HandleServiceConnect`) delegates every data vchan to an independent `qrexec-wrapper.exe` child process and returns immediately to `WatchForEvents`.
  - Live test on `perf2bm` (`EXP-U11-ver/live/ver-qrexec-check.log`) before cleanup: single mid-stream `qubes.Filecopy` abort from `e2e-u11-snd`, 5 consecutive mid-stream `qubes.Filecopy` aborts, killing dom0 `qvm-run` mid-execution, and interrupting outbound `qrexec-client-vm.exe`, followed by a normal `qvm-copy-to-vm`: `qrexec-agent` answered immediately (`rc=0`) after every step. The timeout in `EXP-U11` `t5b-attempt1.log` occurred because `qvm-shutdown` had already been sent to `e2e-u11-win` at `16:04:16Z` (`NOTES.txt`), so Windows was shutting down its services when `t5b` connected at `16:05:19Z`.
