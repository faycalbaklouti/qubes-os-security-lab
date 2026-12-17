# xenvbd: live sector-size increase reads past SGList and exposes guest memory

A compromised Xen block backend can read arbitrary memory from a Windows guest by increasing the advertised sector size of an attached disk at runtime. Once the backend updates the sector size in XenStore, the Windows block driver applies the larger sector shift immediately without rechecking SCSI transfer lengths, walks past the end of the StorPort scatter-gather list, and writes unrelated guest physical pages into the backend's disk image.

Security grounds: a compromised storage qube (`qvm-block` backend) that controls its own XenStore `backend/vbd/<domid>/<devid>/sector-size` node can read arbitrary unrelated guest RAM (including memory from other Windows processes) and grant out-of-bounds pages writable across the untrusted-backend to Windows-guest boundary. The precondition is an opt-in Windows HVM qube running Qubes Windows Tools 4.3.0-1 (`xenvbd.sys` <public-ip>) with a block device attached from an untrusted storage qube and normal I/O to that disk after the mutation. Shown live on bare-metal Qubes OS 4.3.2 with stock Windows 11 and Driver Verifier disabled: a single 4 KiB write leaked 22,594 foreign bytes, including 16 KiB (256 records) from a separate victim process's memory, into the storage qube's backing image.

Note on Xen security support: Xen `SUPPORT.md` currently states that Windows PV frontends trust the backend and are not covered by Xen security support against a malicious backend. Qubes OS treats compromised storage/device backends attacking frontends as a cross-qube security boundary (see QSB-078, QSB-082, and QSB-129).

## Environment and versions

- Host: bare-metal Qubes OS 4.3.2 (`xen-hypervisor-4.19.6-7.fc41`, dom0 kernel `6.18.66-2.qubes.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41`, KSM off: `/sys/kernel/mm/ksm/run = 0`).
- Guest: Windows 11 (`10.0.26300.9457`), Driver Verifier disabled (`Verifier Flags: 0x00000000`).
- Stock driver tested (QWT 4.3.0-1, `xenvbd` pin `db1af4dede92`): `xenvbd.sys` `<public-ip>`, SHA-256 `ab8487bff3c339663aa872e67fe8095da8be33470ac5c8d76610951452286613`.
- Upstream `xenvbd` checked: `master` commit `df4cd2c55715cbca1e8f5739e346830e5f09d297` (same vulnerable paths in `src/xenvbd/frontend.c`, `src/xenvbd/ring.c`, and `src/xenvbd/adapter.c`).
- Patched test build (test-signed for verification only): `xenvbd.sys` `<public-ip>`, SHA-256 `76b9737b9b7bbfa0bcbad2bd39570379dac145de7d0d4323eca0265f333dfe4e`.
- Log scrubbing note: tests ran on a shared bare-metal Qubes host with per-run qube names; in the published logs below those names are mapped consistently to `lab-host`, `win11`, and `storage-qube`, and lab IP addresses are stripped.

## Root cause

1. `FrontendBackend` (`src/xenvbd/frontend.c:1866`) calls `FrontendReadDiskInfo` on every backend XenStore watch event while `Frontend->Active` is set.
2. `FrontendReadDiskInfo` (`src/xenvbd/frontend.c:866-897`) accepts any power-of-two `sector-size >= 512` with no upper cap (`PAGE_SIZE`) and no rejection of runtime changes while `Frontend->Caps.Connected` is set, updating `DiskInfo->SectorSize` and `DiskInfo->SectorShift` live.
3. `BlkifRingPrepareReadWrite` (`src/xenvbd/ring.c:847-849`) shifts `Cdb_LogicalBlock(Srb)` and `Cdb_TransferBlock(Srb)` by the updated `SectorShift` without checking that the resulting byte count fits in `Srb->DataTransferLength`.
4. `AdapterGetNextSGEntry` (`src/xenvbd/adapter.c:1675`) enforces `SrbExt->SGIndex < SGList->NumberOfElements` only through debug-only `ASSERT3U`. When a 512-byte disk mutates to 4096 bytes (`SectorShift` 0 -> 3), a 4 KiB write requests 8 pages from a 1-element `SGList`, reading 7 stale `STOR_SCATTER_GATHER_ELEMENT` entries past the end of the allocation in `NonPagedPool` and granting those physical pages to the backend.

## Live results (control, before, patched, and reverted)

Each run attaches a 128 MiB loop-backed image (`storage-qube:/home/user/u33v.img`) at 512-byte sectors to `win11`, starts a separate victim process (`poc/victim.ps1`) performing unbuffered 256 MiB writes to `C:` filled with tagged lines (`U33V-VICTIM-SECRET-...`), and runs `poc/trigger.ps1` against the attached disk (raw writes `W1PAGE` 4 KiB, `W2SECT_E00` 512 B at `+0xE00`, `W3SECT_000` 512 B, `W4FOURPAGES` 16 KiB, then raw reads `R1PAGE` 4 KiB and `R2SECT_E00` 512 B). On mutation runs, `root` inside `storage-qube` runs `xenstore-write backend/vbd/<win_domid>/<devid>/sector-size 4096` before the post-baseline I/O.

| Run | `xenvbd.sys` | Live `512 -> 4096` | `W1PAGE` (4 KiB write) in backend image | `W2SECT_E00` (512 B write) | `R1PAGE` / `R2SECT_E00` reads | Raw log |
|---|---|---|---|---|---|---|
| Control | Stock `<public-ip>` (`ab8487bf`) | No | Unshifted `0x100000`, `other_nonzero=0`, `victim_secret_hits=0` | Unshifted `0x80000`, `other_nonzero=0` | All zeroes from unshifted offsets | `logs/control-stock-<public-ip>.log` |
| Before (stock) | Stock `<public-ip>` (`ab8487bf`) | Yes | Shifted 8x to `0x800000` (32 KiB): **22,594 foreign bytes**, **256 victim secret hits (4 pages, 16 KiB)** | Shifted 8x to `0x400000`: **1,579 foreign bytes** | Returned backend data from 24 MiB / 20 MiB; `W4FOURPAGES` `err=1117` (Event 153) | `logs/before-stock-<public-ip>-attack.log` |
| After (patched) | Patched `<public-ip>` (`76b9737b`) | Yes | Unshifted `0x100000`, `other_nonzero=0`, `victim_secret_hits=0` | Unshifted `0x80000`, `other_nonzero=0` | All zeroes from unshifted offsets; `W4FOURPAGES` `ok=True` | `logs/after-patched-<public-ip>-attack.log` |
| Reverted | Stock `<public-ip>` (`ab8487bf`) | Yes | Shifted 8x to `0x800000` (32 KiB): **2,328 foreign bytes** (pages `+0x1000`, `+0x7000`) | Shifted 8x to `0x400000`: **1,643 foreign bytes** | Returned backend data from 24 MiB / 20 MiB; `W4FOURPAGES` `err=1117` (Event 153) | `logs/reverted-stock-<public-ip>-attack.log` |

### Key verbatim output from the before run (`logs/before-stock-<public-ip>-attack.log`)

```text
backend-qube=storage-qube user=root
XS_WRITE_OK tool=xenstore-write
DOM0_VIEW /local/domain/242/backend/vbd/198/51840/sector-size=4096
...
REGION W1PAGE-shifted-x8(lba512=2048) off=0x800000 len=32768 nonzero=26690 trigger_bytes=4096 other_nonzero=22594 victim_secret_hits=256
  page+0x04000 nonzero=4096 trigger_bytes=0 other_nonzero=4096 victim_secret_hits=64
    ascii=U33V-VICTIM-SECRET-000004193536-in-another-process-memory-01234\nU33V-VICTIM-SECRET-000004193537-
TOTAL victim_secret_hits_in_image=256
```

## Must-keep-working regression check (patched `<public-ip>`)

Verified in `logs/regression-patched-<public-ip>-4k-512.log`:

1. Genuine initial 4096-byte sector disk (`losetup -b 4096`): attached with `XS sector-size=4096`, reported `LogicalSectorSize : 4096` in Windows, 4 KiB read/write matched in both Windows (`WIN_RW_CHECK sector=4096 read_bytes=4096 match=True`) and the backend image (`BACKEND_VERIFY sector=4096 match= True head_zero= True`).
2. Genuine initial 512-byte sector disk (`losetup -b 512`): attached with `XS sector-size=512`, reported `LogicalSectorSize : 512`, 4 KiB read/write matched in both Windows (`WIN_RW_CHECK sector=512 read_bytes=4096 match=True`) and the backend image (`BACKEND_VERIFY sector=512 match= True head_zero= True`).
3. System disk `C:` file I/O and `qrexec` execution (`REG_C_OK`).

## Fix design note and caveat on the tested binary

The patched `<public-ip>` binary used in the patched run confirmed that rejecting runtime `sector-size` changes while `Frontend->Caps.Connected` stops the leak while keeping genuine initial 4096-byte and 512-byte disks working. However, code review found a regression in one hunk of that prototype patch: changing `__BlkifRingPrepareSrb` to preserve `SRB_STATUS_ERROR` instead of converting prepare failures to `SRB_STATUS_BUSY` would fail I/O instead of retrying on transient resource shortages (cache, bounce buffer, mapping, or grant exhaustion), because every existing failure path in `BlkifRingPrepare*` sets `SRB_STATUS_ERROR` before returning.

The recommended upstream fix keeps `__BlkifRingPrepareSrb` unchanged and places the checks where `xenvbd` already validates requests:
- In `FrontendReadDiskInfo` (`src/xenvbd/frontend.c`), reject `sector-size` changes once `Frontend->Caps.Connected` is set and cap `SectorSize <= PAGE_SIZE`.
- In `TargetReadWrite` (`src/xenvbd/target.c`), next to `DiskInfoIsValidExtent`, reject any SRB whose shifted blkif byte count exceeds `Srb->DataTransferLength` with `SRB_STATUS_INVALID_REQUEST`.
- In `AdapterGetNextSGEntry` (`src/xenvbd/adapter.c`), enforce `SrbExt->SGIndex < SGList->NumberOfElements` in release builds rather than only via `ASSERT3U`.

## Untested scope

- Cross-process memory corruption via the read path (`R1PAGE` / `R2SECT_E00`): both reads returned shifted attacker data and granted out-of-bounds pages writable to the backend, but `victim.ps1` reported `corrupted_lines=0` during those two probes because the stale `SGList` slots read on the read phase did not point into `victim.ps1`'s 256 MiB buffer.
- The final upstream fix rewrite without the `__BlkifRingPrepareSrb` hunk was not separately compiled; upstream maintainers rewrite fixes from bug descriptions when a contributor cannot provide a real-name `Signed-off-by:`.

## Files

- `logs/control-stock-<public-ip>.log`: unmodified stock driver, no XenStore mutation.
- `logs/before-stock-<public-ip>-attack.log`: unmodified stock driver, live `512 -> 4096` mutation from `storage-qube`.
- `logs/swap-install-<public-ip>.log`: installation and test-signing of patched `<public-ip>` driver stack.
- `logs/after-patched-<public-ip>-attack.log`: patched `<public-ip>` driver under the same live `512 -> 4096` mutation.
- `logs/regression-patched-<public-ip>-4k-512.log`: genuine 4096-byte and 512-byte sector disk regression check plus `C:` / `qrexec` check.
- `logs/swap-revert-<public-ip>.log`: revert to stock `<public-ip>` with SHA-256 verification.
- `logs/reverted-stock-<public-ip>-attack.log`: reverted stock driver confirming the leak returns.
- `poc/`: standalone reproducer scripts (`make_image.py`, `backend_scan.py`, `victim.ps1`, `trigger.ps1`, `task.ps1`, `xs_write.py`).

Models used: initial finding and prototype patch by `anthropic/claude-fable-5-2` and `ai-gateway/gemini/gemini-4-neon`; independent source verification, patch review, live PoC design, and this write-up by `anthropic/claude-opus-5-5` (with live test commands run via `ai-gateway/gemini/gemini-4-neon`).
Written with AI assistance.
