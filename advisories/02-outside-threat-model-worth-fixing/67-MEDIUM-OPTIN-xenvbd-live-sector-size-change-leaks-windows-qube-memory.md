# A storage qube can read unrelated Windows qube memory by changing the sector size of an attached disk

A compromised storage qube can read unrelated memory of a Windows qube that uses one of its disks. A storage qube here is any qube that provides a block device to the Windows qube, such as `sys-usb` exporting a USB drive, or a qube whose disk image you attach with `qvm-block`. The storage qube only needs to raise the sector size in its own XenStore backend directory while the disk is attached, for example from 512 to 4096 bytes. The Windows PV disk driver then sizes later requests with the new value and fills the extra space with whatever memory the entries past the end of its scatter-gather list point to.

The issue affects only a Windows qube that uses the Xen PV storage driver, `xenvbd.sys`, and has a block device attached from the attacker's qube. That setup is opt-in and uncommon: Qubes OS creates no Windows qubes by default. Qubes Windows Tools installs that driver, which comes from the upstream Xen PV drivers. The QWT-NG test qube had a Xen PV storage adapter too, but this audit didn't check which driver it uses. A live test showed the leak on bare-metal Qubes OS 4.3.2, with Windows 11 and version 9.1.0.0 of the driver from Qubes Windows Tools 4.3.0-1. The test wrote to a raw disk without a file system. One 4 KiB write reached the storage qube as 32 KiB. Besides the written pattern, it carried 22,594 nonzero bytes, including 16 KiB of tagged data from another Windows process. The control run showed none of these bytes, and a run with a prototype driver set showed none either. Upstream `xenvbd` has the same code, and there is no fix yet. Until there is one, don't attach block devices from less trusted qubes to a Windows qube that uses this driver.

| | |
|---|---|
| **Classification** | Security issue under the Qubes OS threat model, `sec:mid`: the leak crosses a qube boundary. This tracker keeps folder `01` for issues in common installations, so this opt-in setup goes in folder `02`. |
| **Affected versions** | `xenvbd.sys` version 9.1.0.0 in Qubes Windows Tools 4.3.0-1. The current Qubes PV driver package pins the `xenvbd` commit `db1af4dede92`, but which commit version 9.1.0.0 was built from wasn't checked. Upstream `master` at `df4cd2c55715` has the same code (checked on 15 December 2026). |
| **How it was proven** | The leak: live on one bare-metal Qubes OS 4.3.2 host with KSM off, Xen 4.19.6 and Windows 11. An earlier run on a second host showed the disk break and a crash, not the leak. The [proof folder](../../proofs/xenproject__xenvbd__live-sector-size-memory-leak/README.md) has every run with its raw log. |
| **Fix** | None upstream. A reference change in three parts stopped the leak in a test build and passed the normal-use checks. An earlier prototype also stopped the leak but isn't proposed, because its storage driver also stops retrying requests when it runs short of resources. |
| **Upstream** | Reported on 16 December 2026 to the xenvbd maintainers on [win-pv-devel](https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00083.html) and as [QubesOS/qubes-issues#11420](https://github.com/QubesOS/qubes-issues/issues/11420). andrewdavidwong labelled the Qubes issue on 17 December. Neither report has a reply yet. |

## Am I affected?

You are exposed only if a Windows qube with the Xen PV storage driver uses a block device that a qube other than dom0 provides. The Windows qube's own volumes come from dom0, which is trusted, so they don't count. Linux qubes use a different disk driver, which this audit did not cover.

1. In dom0, list block devices and the qubes that use them:

   ```shell
   qvm-block list
   ```

   If a Windows qube uses a device whose backend is a qube other than dom0, for example `sys-usb`, go on to step 2 for that Windows qube. If none does, this issue doesn't affect you now. Check again before you attach such a device.

2. In that Windows qube, read the version of the PV storage driver in PowerShell:

   ```powershell
   (Get-Item C:\Windows\System32\drivers\xenvbd.sys).VersionInfo.FileVersion
   ```

   - Version 9.1.0.0 is the version that leaked in the test, and Qubes Windows Tools 4.3.0-1 ships it. The qube is affected.
   - For any other version, treat the qube as affected until a fixed driver is released. This audit tested no other released version. The same code is in upstream `master` and in the commit that the Qubes PV driver package pins. This audit didn't read the source of other releases.
   - If the file doesn't exist, open Device Manager and look under Storage controllers. If a Xen storage adapter is listed, treat the qube as affected. If there is none, this issue doesn't apply. The QWT-NG test qube had such an adapter, `Xen PV Storage Host Adapter` ([test log](../../proofs/arkenoi__qubes-win-idd-driver__updates-relay-and-staging/qwtng-3-arms-live.log)), but this audit didn't check the file or the version of its driver.

## Workaround

Don't attach block devices from less trusted qubes to a Windows qube that uses the Xen PV storage driver. If such a device is attached now, detach it in dom0:

```shell
qvm-block detach <WINDOWS_QUBE> <BACKEND_QUBE>:<DEVICE>
```

Use the names that `qvm-block list` shows, without the angled brackets, for example `sys-usb:sda` for the device. The test runner detaches its disk the same way. To move files from a USB drive, attach the drive to a Linux disposable instead, then send the files to the Windows qube with `qvm-copy`. This audit didn't run that route.

To verify the workaround, run `qvm-block list` in dom0 again. The Windows qube should use no device from a qube other than dom0.

## What goes wrong

The steps below refer to `xenvbd` at `df4cd2c55715`. The pinned commit has the same code.

1. The driver re-reads the disk geometry whenever the XenStore directory of the backend changes. It accepts any power-of-two sector size of at least 512 bytes, with no upper limit and no rule against changes while the disk is connected (`frontend.c`).
2. Windows keeps sizing requests in the old 512-byte blocks. The driver converts them with the new sector size, so a 4 KiB write becomes a 32 KiB request at eight times the offset (`ring.c`). Nothing checks that the result still fits the data buffer of the request (`target.c`).
3. The scatter-gather walk checks its index only with a debug assertion (`adapter.c`). In release builds it reads entries past the end of the list and uses the page numbers it finds there.
4. Aligned segments grant those pages to the backend, read-only for a write and writable for a read. Unaligned segments go through a bounce buffer: for a write the driver copies the page out, and for a read it copies data from the backend into the page. So a write puts the contents of those pages into the storage qube's disk image. Corruption of Windows memory through reads cannot be ruled out, but no run observed a change.

## What the tests showed

The leak test used one Windows 11 qube with Driver Verifier off, and a storage qube with an unformatted 128 MiB test disk at 512-byte sectors. A separate Windows process kept writing tagged lines to its own disk. In each attack run, root in the storage qube changed `sector-size` from 512 to 4096 in its own backend directory. A test program running as SYSTEM then wrote known patterns straight to the raw disk, unbuffered. The runs were a control run, an attack with the stock driver, an attack with a prototype driver set, an attack after restoring the stock driver, and a regression run of the prototype set.

With the stock driver, every write that succeeded landed at eight times its offset with eight times its length. The 4 KiB write became 32 KiB, and its extra space held 22,594 nonzero bytes outside the written pattern, among them 256 tagged lines of the other process. A 512-byte write carried 1,579 such bytes. That write filled the last 512 bytes of a page. The control run and the run with the prototype driver set showed none. After the stock driver was restored, the 4 KiB write carried 2,328 such bytes, but no tagged lines of the other process. The [proof folder](../../proofs/xenproject__xenvbd__live-sector-size-memory-leak/README.md) has the table for every run. These are the decisive lines from the [stock attack log](../../proofs/xenproject__xenvbd__live-sector-size-memory-leak/logs/2-attack-stock-9.1.0.0.log):

```text
XS_WRITE_OK tool=xenstore-write
DOM0_VIEW /local/domain/242/backend/vbd/198/51840/sector-size=4096
REGION W1PAGE-shifted-x8(lba512=2048) off=0x800000 len=32768 nonzero=26690 trigger_bytes=4096 other_nonzero=22594 victim_secret_hits=256
TOTAL victim_secret_hits_in_image=256
```

An earlier test ran on the other host with Driver Verifier on. For this issue, it checked only whether the test disk stayed usable. With the stock driver, Windows switched the disk to 4096-byte sectors, lost its GPT volume and logged four disk paging errors. With the prototype driver set, the disk stayed at 512 bytes and the volume stayed readable. Then the stock driver was restored, the disk passed its 512-byte check again, and the change to 4096 was repeated. Windows crashed with bugcheck `0x1a` (`0x1233, 0x89073, 0x1, 0x0`), which indicates that a driver mapped a page that wasn't locked.

Some limits matter for the priority. The attacker can't choose an address: it gets whatever pages the entries past the end of the list point to. In the test those included the buffer of the other process, probably because that process kept writing it to disk. On a real system they are probably pages of recent disk I/O, such as file data, but that is an inference. No run showed the leak with file writes to a mounted volume: the earlier test had a mounted volume, but didn't scan what reached the storage qube. Windows hands file writes to the driver as the same kind of disk request, so they probably take the same path, but that is an inference too. The other process also checked its own lines after the reads and found no corruption. The leak also hits only I/O that Windows still sizes with the old block size, so an attacker has to time or repeat the change.

## Fix

The [reference change](../../proofs/xenproject__xenvbd__live-sector-size-memory-leak/README.md#the-reference-change) has three parts:

- Read both sector sizes only while connecting. Keep reading the disk size on watch events for online resize.
- Next to the existing extent check, reject reads or writes that exceed their data buffer at the current sector size.
- Bound the scatter-gather index in release builds, not only with a debug assertion.

A test build with all three parts ignored the new sector size. Every read and write completed at the right offset. The scanned ranges contained only bytes the test had written. The build also passed the normal-use checks: disks that start with 4096-byte or 512-byte sectors, the system disk, an online resize, and Driver Verifier on `xenvbd.sys`. Builds without the first part stopped the leak as well, but failed the first writes after the change.

The test build would still accept a new sector size on reconnect, such as after suspend and resume. The upstream report proposes the same three parts, but with a first part that keeps both sizes for the frontend's lifetime to prevent this. That version wasn't built. The earlier prototype isn't proposed as a fix, because its storage driver also turns resource shortages into failed requests instead of returning them to Windows for a retry.

## Where the fix belongs

Xen Project doesn't handle backend-triggered bugs in its Windows frontends as security issues: for the block frontend, its [`SUPPORT.md`](https://github.com/xen-project/xen/blob/8deb1ca947a01c1c2117a6a5736efb4e29046ac7/SUPPORT.md?plain=1#L559-L563) says the Windows frontend "currently trusts the backend". Qubes OS does count such attacks. [QSB-082](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-082-2022.txt) covers the same class of leak in the Linux disk and network frontends (XSA-403). Its Impact section says that a qube with a block device from an untrusted backend qube "can be attacked by that backend". Qubes OS takes PV driver fixes from upstream. On [QubesOS/qubes-issues#11361](https://github.com/QubesOS/qubes-issues/issues/11361), about other fixes the pinned drivers lack, a maintainer answered that Qubes OS will update the drivers once the batch hypercall series is fully upstream. So a fix for this bug will probably reach Qubes OS through upstream `xenvbd` too.

[`40-MEDIUM-OPTIN`](40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md) lists the other Windows PV driver and Qubes Windows Tools issues from earlier audits. The [audit notes page](../../docs/audits/exp-u33-2026-12-14.md) has the other results of this audit, including the non-security bugs and the refuted claim.

Models used: finding and prototype fixes by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, reference change and its test runs by Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5.
