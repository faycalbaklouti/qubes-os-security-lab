# U33-F01 patch review (verifier, anthropic/claude-opus-5-5)

Patch reviewed: `EXP-U33/finding-01/patch/0001-xenvbd-Bound-sector-size-reject-live-changes-and-che.patch`
(upstream xenvbd master `df4cd2c55715`, written by anthropic/claude-fable-5-2), and the live-tested backport
`EXP-U33/patches/xenvbd-qubes-pin.diff` (Qubes pin `db1af4de`, also carries the F02 and F03 hunks).

## What is right

- `FrontendReadDiskInfo`: rejecting a sector-size change while `Frontend->Caps.Connected` and capping it at
  `PAGE_SIZE` is the root fix. `Caps.Connected` is set only at `frontend.c:1370`, after `FrontendConnect` has
  read the disk info (`frontend.c:1314`), so a disk that really has 4096-byte sectors is still accepted when it
  first connects or reconnects.
- `AdapterGetNextSGEntry`: a release-build bound on `SGIndex` turns the ASSERT into a real check.
- The patched <public-ip> `xenvbd.sys` in `u33-built.zip` (sha256 `e0d99215...` before in-guest test signing)
  contains the new `Rejecting runtime SectorSize change` string, so the finder's live patched arm ran this code.

## What a maintainer would reject

`__BlkifRingPrepareSrb` changes from

    if (!NT_SUCCESS(status))
        Srb->SrbStatus = SRB_STATUS_BUSY;

to

    if (!NT_SUCCESS(status) && Srb->SrbStatus == SRB_STATUS_PENDING)
        Srb->SrbStatus = SRB_STATUS_BUSY;

Every existing failure path in `BlkifRingPrepareReadWrite` (`ring.c` fail1-fail3), `BlkifRingPrepareSyncCache`
and `BlkifRingPrepareUnmap` sets `Srb->SrbStatus = SRB_STATUS_ERROR` before returning. Today those SRBs are
turned into `SRB_STATUS_BUSY`, so StorPort retries them. With the patch they complete with
`SRB_STATUS_ERROR`. Those paths are transient shortages: no free request or segment from the caches, no bounce
buffer (`AdapterGetBounce`), `MmMapLockedPagesSpecifyCache` failing under PTE pressure, no free grant entry
(`GranterGet`). Under load they would now fail I/O instead of retrying it, including paging I/O on the system
disk. That is a behaviour change outside the bug being fixed.

## Smaller fix in the driver's own style

`TargetReadWrite` (`target.c:212-245`) already validates every read/write SRB before it is queued
(`Srb->SrbStatus = SRB_STATUS_INVALID_REQUEST; if (!DiskInfoIsValidExtent(...)) goto fail3;`). A transfer-length
check belongs next to that one, for example rejecting the SRB when
`(ULONG64)Cdb_TransferBlock(Srb) << DiskInfo->SectorShift` blkif sectors exceed `Srb->DataTransferLength`.
With the live sector-size change rejected, `SectorShift` cannot change between that check and
`BlkifRingPrepareReadWrite`, so `__BlkifRingPrepareSrb` and its BUSY mapping can stay as they are.

Upstream maintainer Tu Dinh said on win-pv-devel (2026-12/msg00075) that patches without a Signed-off-by
cannot be accepted and offered to rewrite a fix from a description. A description of the bug and of this fix
shape therefore serves upstream better than the unsigned patch.
