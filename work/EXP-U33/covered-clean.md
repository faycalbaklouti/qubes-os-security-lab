# EXP-U33 — Covered & Clean Inventory (Windows PV Drivers, vchan, QWT & QWT-NG)

Audited on `2026-12-14` against both the Qubes OS 4.3 (`qubes-windows-tools-4.3.0-1`) pinned submodules of `QubesOS/qubes-vmm-xen-windows-pvdrivers` (`b3a10ee` / `e81f45fda982`) and each upstream repository's `master`/`main` HEAD as of `2026-12-14`, cross-checked against `win-pv-devel` December 2026 patch series (`msg00026`–`msg00075`, notably Tu Dinh's `[PATCH v2 00/26] General reliability fixes for XenVif` and Rafał Wojdyła's `[PATCH v3 0/2] xenbus: Batch foreign page mappings`).

## 1. Repository & Commit Matrix Audited

| Component | Qubes Pin SHA | Upstream HEAD SHA (`2026-12-14`) | Notes |
|---|---|---|---|
| `QubesOS/qubes-vmm-xen-windows-pvdrivers` | `b3a10ee` (`src/libxenvchan` unchanged through `e81f45fda982`) | `e81f45fda982` | Top-level Windows `libxenvchan.dll` (`src/libxenvchan/*`) + 5 driver submodules |
| `xenvif` (`xenbits/pvdrivers/win/xenvif.git`) | `94853a036fb3` | `c042e3b5beb1` (+ `win-pv-devel` v2 `00/26` `msg00046`–`00072`) | 41 files, 31,374 lines |
| `xennet` (`xenbits/pvdrivers/win/xennet.git`) | `cea857289225` | `8df80054cfb4` | 16 files, 6,906 lines |
| `xenvbd` (`xenbits/pvdrivers/win/xenvbd.git`) | `db1af4dede92` | `df4cd2c55715` | 48 files (`xenvbd` + `xencrsh`), 22,109 lines |
| `xenbus` (`omeg/xenbus` pin vs `xenbits/xenbus.git`) | `1647577a1f2e` (`omeg/batch-gnttab-hypercalls`) | `2c88bee40300` (+ `omeg` v3 `0/2` `msg00035`–`00037`) | 44 `.c` files (`xenbus` + `xen` + `xenfilt`), 40,125 lines |
| `xeniface` (`xenbits/pvdrivers/win/xeniface.git`) | `7b8732cba3e0` | `e2ae4b01e407` | 29 files (`xeniface` + `xencontrol` + `xenagent`), 15,751 lines |
| `QubesOS/qubes-core-vchan-xen` (`windows/`) | `866285adb878` | `866285adb878` | Windows wrapper over `libxenvchan.dll` |
| `QubesOS/qubes-core-agent-windows` | `02d51a15f681` | `02d51a15f681` | `qrexec-agent`, `qrexec-wrapper`, `qrexec-client-vm`, RPC services |
| `QubesOS/qubes-gui-agent-windows` | `e32cf3a072f7` | `e32cf3a072f7` | `gui-agent`, `vchan-handlers`, `capture`, `send` |
| `QubesOS/qubes-windows-utils` | `4bc6bebc827e` | `4bc6bebc827e` | `vchan-common`, `pipe-server`, `qubes-io`, `exec`, `utf8-conv` |
| `QubesOS/qubes-core-qubesdb` (`_WIN32`) | `ec6e82998c4a` | `ec6e82998c4a` | Windows daemon & client pipe/vchan paths |
| `QubesOS/qubes-installer-qubes-os-windows-tools` | `90dcb223b225` | `90dcb223b225` | `install-helper.c`, `prepare-private-img.ps1`, WiX `.wxs` |
| `arkenoi/qubes-win-idd-driver` (QWT-NG) | — | `ad7da1c68d90` (release `v4.3.49-agent4d1cd03`) | `IddSampleDriver`, `qubes-updates-relay.cs`, `qubes-windows-update.ps1`, `vmupdate-shim.ps1`, `packaging/dom0/qwt-ng`, `notifhost`, `wgcbroker`, `qwt-bootstrap` |
| `arkenoi/qubes-core-agent-windows` | — | `9d1d5982eb01` | QWT-NG core-agent fork (`qrexec-agent`, `qrexec-wrapper`, `qube-fatal`) |
| `arkenoi/qubes-gui-agent-windows` | — | `54d24f98ec01` | QWT-NG gui-agent fork |
| `arkenoi/qubes-windows-utils` | — | `4bc6bebc827e` | Identical to upstream `QubesOS/qubes-windows-utils` |

---

## 2. File-by-File & Line-Range Coverage Record (Clean or Already Tracked Paths)

### 2.1 `xenvif` (`src/xenvif/*`)
- `src/xenvif.inf` (`1–132`): System-class PnP driver (`PnpLockdown=1`), no user-accessible device object or symbolic link. Clean.
- `src/xenvif/parse.c` (`1–676`):
  - `__ParsePullup` (`42–69`): Checks `StartLen - *Offset < Length` before calling pullup callback (`StartLen = PAGE_SIZE - Packet->Offset <= 4096`), preventing header buffer overrun into `Packet->Mdl` page. Clean in release (note: `ASSERT3U(StartLen, >, Offset)` at line 55 can trigger on checked builds if exact `StartLen` bytes were already pulled up before a further header pullup).
  - `__ParseEthernetHeader` (`72–173`), `__ParseLlcSnapHeader` (`175–218`), `__ParseIpVersion4Header` (`220–308`), `__ParseIpVersion6Header` (`310–442`), `__ParseTcpHeader` (`444–509`), `__ParseUdpHeader` (`511–557`), `ParsePacket` (`559–676`): All variable-length options (`Header->HeaderLength << 2`, IPv6 `Option->Length`, AH `(Authentication->Length + 2) << 2`, TCP `Header->DataOffset << 2`) check header minimum length before subtraction and pass remaining `Extra` to `__ParsePullup`, where unsigned underflow fails `StartLen - *Offset < Length` safely. Clean.
- `src/xenvif/checksum.c` (`1–425`) & `src/xenvif/amd64/checksum_amd64.asm` (`1–122`):
  - `AccumulateChecksum` (`40–93`, ASM `1–122`), `ChecksumIpVersion4Header` (`176–216`), `ChecksumPseudoHeader` (`218–260`), `ChecksumTcpPacket` (`262–339`), `ChecksumUdpPacket` (`341–425`): Header pointers come from already-pulled-up `BaseVa` validated by `ParsePacket`; payload walk uses `Payload->Length` bounded by `MmGetMdlByteCount(Mdl) - Offset` and checks `Mdl != NULL` while `Length > 0`. Clean for memory safety (note: odd-byte intermediate MDL fragments would misalign 16-bit checksum folding, functional only).
- `src/xenvif/receiver.c` (`1–4143`):
  - `ReceiverRingProcessTag` (`423–485`): Only shifts 12-byte MAC header forward by `sizeof(ETHERNET_TAG)` (4 bytes) after `ParsePacket` verified `ETHERNET_TAGGED_HEADER` (18 bytes) is resident in `Packet->Mdl`. Clean.
  - `ReceiverRingProcessChecksum` (`488–648`), `ReceiverRingPullup` (`650–706`), `__ReceiverRingBuildSegment` (`738–938`): Segment header copy and payload pullup stay bounded within `PAGE_SIZE`. Clean once GSO validation (`EXP-U11` / Tu Dinh v2 `08/26`) and trailing 0-byte `Payload.Mdl` / `rsp->status <= 0` / `!EOP` fixes (`U33-F04`) are applied.
  - Known/pending upstream items not re-filed: `rsp_prod - rsp_cons` (`v2 01/26`), `rsp->offset` + `rsp->status < 0` (`PV-F1` / `v2 02/26`), GSO validation (`EXP-U11` / `v2 08/26`), deferred RX grant release (`v2 16,21,23/26`), `Ring == NULL` typo at `:2507` (fixed in `b47d5a5`).
  - **New findings recorded**: `U33-F04` (`rsp->status == 0` & trailing 0-byte `Payload.Mdl` permanent `PacketCache` leak; incomplete `!EOP`/`Extra` batch leak & next-batch misparse; `1 << extra->type` UB shift & unfenced `rsp->flags`/`extra` reads) and `U33-F05` (`ReceiverRingPollDpc` zero-progress infinite DPC spin).
- `src/xenvif/transmitter.c` (`1–5517`):
  - `__TransmitterRingCopyPayload` (`1344–1418`), `__TransmitterRingPrepareHeader` (`1420–1695`), `__TransmitterRingPreparePacket` (`1697–1968`), `__TransmitterRingPostFragments` (`2185–2380`): Outbound packet preparation reads guest NDIS `NET_BUFFER`/MDL chains; known shared-ring re-read in `__TransmitterRingPostFragments` covered by Tu Dinh `v2 04/26`, `rsp->id` OOB by `PV-F8` / `v2 03/26`, `rsp_prod` bounds by `v2 07/26`, faking/deferred grant release by `v2 06,10,17,22,24/26`.
  - Backend XenStore reads (`3980–4035`, `4715–4745`, `5360–5517`): Read integer feature flags (`feature-sg`, `feature-gso-tcpv4`, `feature-gso-tcpv6`, `feature-ipv4-csum-offload`, `feature-ipv6-csum-offload`, `feature-multicast-control`, `feature-split-event-channels`) via `strtol` and immediately free `Buffer`. Clean.
  - **New finding recorded**: `U33-F05` (`TransmitterRingPollDpc` zero-progress infinite DPC spin).
- `src/xenvif/controller.c` (`1–1213`):
  - `ControllerPutRequest` (`185–235`), `ControllerSetHashAlgorithm` (`685–725`), `ControllerGetHashFlags` (`727–755`), `ControllerSetHashKey` (`757–805`), `ControllerGetHashMappingSize` (`807–845`), `ControllerSetHashMapping` (`847–915`): `SetHashKey` and `SetHashMapping` sizes originate from guest NDIS (`XENVIF_TRANSMITTER_HASH_KEY_SIZE` / `XENVIF_FRONTEND_MAX_HASH_MAPPING_SIZE = 128`, bounded against backend `*Size` in `FrontendSetHashMapping` `frontend.c:2188`). Hash page read-write grant covered by `v2 09/26`.
  - **New finding recorded**: `U33-F05` (`ControllerGetResponse` `:254–295` checks `MaxTimeout` only inside `if (status == STATUS_TIMEOUT)`, spinning infinitely at `DISPATCH_LEVEL` holding `Frontend->Lock` + `Controller->Lock` when backend repeatedly signals `event-channel-ctrl`, plus debug-only `ASSERT` on `Response.type`).
- `src/xenvif/frontend.c` (`1–3303`), `mac.c` (`1–1177`), `pdo.c` (`1–2926`), `fdo.c` (`1–3529`), `vif.c` (`1–1303`):
  - `FrontendSetNumQueues` (`1955–1995`): Properly rejects `BackendMaxQueues == 0` (unlike `xenvbd`). Clean.
  - `mac.c` (`1–1177`): Reads `mac` and `mtu` from guest `FrontendPath` (`device/vif/<N>`), not `BackendPath`; `__MacGetSpeed` UAF in pin `94853a0` (`:723–735`) already fixed upstream in `f35970c` (`PV-F7`).
  - `pdo.c` (`1–2926`) & `fdo.c` (`1–3529`) & `vif.c` (`1–1303`): PnP dispatch, interface delegation, device enumeration under `device/vif` (written by toolstack). `__PdoParseAddress` OOB in pin `94853a0` (`:697`) already fixed upstream in `d2fa6d9` (`PV-F7`).
  - **New finding recorded**: `U33-F05` (`FrontendWaitForBackendXenbusStateChange` + `FrontendClose`/`FrontendPrepare`/`FrontendConnect` infinite `DISPATCH_LEVEL` spinlock loop on timeout or unexpected/`Closed` backend state).

### 2.2 `xennet` (`src/xennet/*`)
- `src/xennet.inf` (`1–262`), `driver.c` (`1–162`), `miniport.c` (`1–347`), `transmitter.c` (`1–422`), `adapter.c` (`1–3476`), `receiver.c` (`1–636`):
  - Thin NDIS 6.x miniport consuming `XENVIF_VIF_INTERFACE`. Drops non-zero VLAN IDs (`receiver.c:250`), receives NDIS OID structures from Windows kernel (trusted OS). `HVM_MAX_VCPUS` array bound in pin `cea8572` replaced with dynamic allocation upstream (`f2b5cd7`), `EtherType` endianness fixed upstream (`8df8005`).
  - **New minor finding recorded**: `U33-F09` (`receiver.c:243` / upstream `:293` uninitialized upper 48 bits of `NDIS_NET_BUFFER_LIST_8021Q_INFO Ieee8021QInfo` written into `NET_BUFFER_LIST_INFO` on priority-tagged 802.1p frames).

### 2.3 `xenvbd` (`src/xenvbd/*` & `src/xencrsh/*`)
- `src/xenvbd.inf` (`1–120`), `base64.c` (`1–169`), `granter.c` (`1–383`), `target.c` (`1–1643`), `adapter.c` (`1–2328`), `frontend.c` (`1–1953`), `ring.c` (`1–2820`):
  - `Base64Decode` (`base64.c:105–169`) & `TargetInquiry80`/`83` (`target.c:475–545`): Validates `len % 4 == 0`, allocates `(len / 4) * 3`, bounds copy by `Srb->DataTransferLength`. Clean.
  - `DiskInfoIsValidExtent` (`frontend.h:181–203`): Overflow-safe `StartLBA`/`CountLBA` shift and range check against `BlkifSectorCount`. Clean.
  - `granter.c` (`1–383`): Deferred grant revocation in upstream `4c4192b` / `21196dd` (missing in Qubes pin `db1af4de`, already tracked in `QubesOS/qubes-issues#11361` / `PV-F2`).
  - `src/xencrsh/*` (`frontend.c`, `pdo.c`, `pdoinquiry.c`, `store.c`, `gnttab.c`, `evtchn.c`, `queue.c`, `austere.c`): Previously audited and mailed as `[RFC PATCH 0/2] xencrsh: harden blkif ring completions and VPD inquiry parsing` (`win-pv-devel` `2026-12/msg00075.html`). Not duplicated.
  - **New findings recorded**: `U33-F01` (live `sector-size` mutation via `FrontendBackend` watch + unbounded `SectorSize > PAGE_SIZE` + unchecked `AdapterGetNextSGEntry` -> Ring-0 OOB `SGList` walk & arbitrary PFN grant/map), `U33-F02` (`multi-queue-max-queues = 0` -> Ring-0 divide-by-zero BSOD in `__RingGetBlkifRing`), `U33-F03` (unbounded `BlkifRingPoll` `rsp_prod` tight `DISPATCH_LEVEL` loop in `BlkifRingDpc` + timeout-less `__WaitState` without `KeClearEvent`).

### 2.4 `xenbus` (`src/xenbus/*` & `src/xen/*`)
- `src/xenbus/evtchn.c` (`1–2150`), `evtchn_2l.c` (`1–312`), `evtchn_fifo.c` (`1–695`), `shared_info.c` (`1–1000`), `suspend.c` (`1–583`), `sync.c` (`1–519`), `balloon.c` (`1–955`), `console.c` (`1–1016`):
  - Interface solely with Xen hypervisor and dom0 (`xenstored` / `xenconsoled`). Upstream `80e0ebf` direct port-indexed evtchn table and `2c88bee` magazine/slab cache reviewed (`msg00026`–`00028`). Clean.
- `src/xenbus/gnttab.c` (`1–1247`) & `src/xen/grant_table.c` (`1–460`):
  - Qubes pin `1647577` `Attempt == 101` grant-revoke bug (`PV-F2`, fixed upstream `b1ca5ca`, `qubes-issues#11361`) and `Handles[i] == 0` rollback / `ops` unmap allocation `BUG_ON` (`PV-F6`, fixed in Rafał Wojdyła's `[PATCH v3 1/2]` `msg00036.txt`) already tracked.
- `src/xenbus/store.c` (`1–3021`):
  - Ring copy & `StoreVerifyHeader` (`9a2ea0f`, `f92dc24`) fixed upstream (`PV-F7`).
  - **Latent kernel-API hardening recorded**: `U33-F06` (`StorePermissionToString` `:2065–2106` / upstream `:2085–2120` debug-only `ASSERT(BufferSize > 1)` -> `BufferSize == 0` 1-byte OOB write + `BufferSize - 1` underflow in `StorePermissionsSet`; unreachable from userspace via `xeniface` because `ioctl_store.c:346` pin / `:415` upstream rejects `NumberPermissions > 255`).

### 2.5 `xeniface` (`src/xeniface/*` & `src/xencontrol/*`)
- `src/xeniface.inf` (`1–140`), `fdo.c` (`1–2689`), `ioctls.c` (`1–381`), `ioctl_gnttab.c` (`1–902`), `ioctl_evtchn.c` (`1–513`), `ioctl_store.c` (`1–722`), `ioctl_suspend.c` (`1–226`), `ioctl_sharedinfo.c` (`1–75`), `irp_queue.c` (`1–168`):
  - Device object restricts open access via `SDDL_DEVOBJ_SYS_ALL_ADM_ALL` (`D:P(A;;GA;;;SY)(A;;GA;;;BA)`) + `FILE_DEVICE_SECURE_OPEN` to `SYSTEM` and `BUILTIN\Administrators` only.
  - WMI input validation (`wmi.c` `e2ae4b0`..`9a029c7`, `msg00040`–`00045`) and Oct–Nov 2026 IOCTL fixes (`541621b`, `4795dd3`, `3a92ea2`, `fe6eac7`, `b7e3945`, `ce6c9fe`, `bef7beb`, `c6e2cc8`, `29269b8`, `31a014c`, `24d57e4`, `14a09fc`) already merged in upstream `master` `e2ae4b0` (missing in Qubes pin `7b8732c`, tracked in `adv40.md` `PV-F3`/`PV-F4`). WMI event GUID ACL omission on `XenStoreWatchEvent` / `XenStoreUnsuspendedEvent` tracked as `PV-F5`. Clean beyond tracked items.

### 2.6 Windows `libxenvchan`, `qubes-core-vchan-xen`, & Stock QWT Repos
- `qubes-core-vchan-xen/windows/src/{init.c,io.c}` (`1–180`, `1–170`) & `qubes-windows-utils/src/vchan-common.c` (`1–215`): Thin wrappers over `qubes-vmm-xen-windows-pvdrivers/src/libxenvchan/{init.c,io.c}` (`1–595`, `1–585`). Ring index masking in `do_recv`/`do_send` (`real_idx = rd_cons & (rd_ring_size - 1)`) and `raw_get_data_ready`/`raw_get_buffer_space` clamping (`> ring_size -> 0`) prevent ring OOB copies from hostile peer indices.
  - **New finding recorded in `src/libxenvchan/io.c`**: `U33-F07b` (non-atomic `__sync_or_and_fetch` `((*(a)) |= (b))` + compiler-only `_ReadWriteBarrier()` instead of `MemoryBarrier()` / `_InterlockedOr8`, `libxenvchan_write` `pos += sent` wrapping to `SIZE_MAX` when `do_send` returns `-1`, and `libxenvchan_close` leaking `ctrl->event` kernel handle).
- `qubes-core-agent-windows`:
  - `file-receiver/unpack.c` (`1–380`): `SanitizePath` combines `PathCchCombineEx` + `PathIsPrefix(incomingDir, trustedPath)` and sanitizes colons/drive letters via `xutftowcs_path`, confining regular files and symlinks inside `incomingDir`.
  - `clipboard-paste.c` (`1–220`), `get-image-rgba.c` (`1–260`), `get-appmenus.ps1`, `start-app.ps1`, `set-time.ps1`, `VMExec.ps1`, `VMExec-Decode.ps1`, `qrexec-agent.c` (`1–1513`): Previously submitted PRs (`#19`, `#20`, `#21`, `qubes-windows-utils#11`, `qubes-issues#11405` `file-sender` symlinks) excluded from duplication.
  - **Finding recorded in `qrexec-wrapper.c`**: `U33-F07a` (`HandleRemoteData` `:451` passes non-NUL-terminated `malloc(MAX_DATA_CHUNK)` (4096-byte) buffer directly to `LogInfo("STDERR from vchan: %S", buffer)` on `MSG_DATA_STDERR`, causing heap buffer over-read in `SYSTEM` process `qrexec-wrapper.exe`; previously listed as source-only `F7` in `adv40.md`, unsubmitted upstream; also present in `arkenoi/qubes-core-agent-windows` `:1676`).
- `qubes-gui-agent-windows/gui-agent/vchan-handlers.c` (`1–980`): Covered by PRs `#15` and `#16` and `u11-covered-clean.md`. Clean.
- `qubes-core-qubesdb` (`daemon/db-daemon.c`, `db-cmds.c` `_WIN32` paths): Covered by PRs `#88` and `#89`. Clean.
- `qubes-installer-qubes-os-windows-tools` (`install-helper.c` `1–198`, `prepare-private-img.ps1` `1–10`): Runs once during MSI setup; grants `SeCreateSymbolicLinkPrivilege` to `Users` by design so unprivileged `file-receiver` can unpack symlinks. Clean.

### 2.7 QWT-NG (`arkenoi/qubes-win-idd-driver`, `arkenoi/qubes-core-agent-windows`, `arkenoi/qubes-gui-agent-windows`)
- `driver/IddSampleDriver/{Driver.cpp,Driver.h,IddSampleDriver.inf}` (`1–1212`): UMDF 2 IddCx indirect display driver (`WUDFHost.exe`, `LOCAL SERVICE`). `IOCTL_QIDD_RELOAD_MODES` reads registry mode list from `HKLM\SOFTWARE\QubesIDD` (Admin/SYSTEM-writable only); device interface `GUID_DEVINTERFACE_QIDD` has no restricted SDDL so local guest users can trigger mode reloads (intra-guest display flicker only, low impact).
- `tools/notifhost/{notifhost.cpp,etwproxy.cpp}`, `tools/wgcbroker/wgcbroker.cpp`, `tools/notify-proxy/NotifyClient.cs`, `tools/qwt-bootstrap/qwt-bootstrap.cpp`, `guest/qwtng-netsetup.cs`, `guest/qubes-posix-cat.cs`, `guest/qubes-windows-update.ps1`, `guest/vmupdate-shim.ps1`:
  - Named pipes in `etwproxy.cpp` (`:598`) and `notifhost.cpp` (`:4021`) apply explicit SDDLs (`SY`/`BA`/`IU`); dom0 `qubes.Notifications` server treats all VM frames as untrusted and origin-prefixes summaries. Testbed policy issue already submitted in `arkenoi/qubes-win-idd-driver#10` / `#11`.
  - **New findings recorded**: `U33-F08a` (`guest/qubes-updates-relay.cs:185–207` `Allowed`/`TargetOf` URL authority bypass via `http://windowsupdate.com:80@evil.invalid/exfil`, `http://evil.invalid?.windowsupdate.com`, and `http://evil.invalid#.windowsupdate.com` + HTTP pipelining in `HandlePlainHttp` `:1667–1715`, plus `PeerIsWinget` same-user process-gate note against `ADR-updater.md` §18) and `U33-F08b` (`packaging/dom0/qwt-ng:126–132` `guest_run_ps` SHA-256 verification TOCTOU race in user-writable `C:\Users\*\Documents\QubesIncoming\*` before `SYSTEM` execution).
