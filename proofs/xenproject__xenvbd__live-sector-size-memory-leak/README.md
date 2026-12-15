# Proof: the Windows PV disk driver leaks unrelated memory after a live sector-size change

A storage qube changed the sector size of an attached disk from 512 to 4096 bytes. After that, a test program in the Windows qube wrote to the raw disk, which had no file system. Every write that succeeded landed at eight times its offset with eight times its length. For a 4 KiB write and for a 512-byte write at the end of a page, the extra space held other Windows memory. The 4 KiB write put 22,594 nonzero bytes outside the written pattern into the storage qube's disk image, including 16 KiB of tagged data from another Windows process. The control run and a run with a prototype driver set showed no such bytes. After the stock driver was restored, such bytes came back, but no tagged lines of the other process.

The advisory is [`67-MEDIUM-OPTIN`](../../advisories/02-outside-threat-model-worth-fixing/67-MEDIUM-OPTIN-xenvbd-live-sector-size-change-leaks-windows-qube-memory.md).

## Setup

The host was bare-metal Qubes OS 4.3.2 with `xen-hypervisor-4.19.6-7.fc41` and `qubes-core-dom0-4.3.53-1.fc41`. Its dom0 kernel was `6.18.66-2.qubes.fc41`. KSM was off (`KSM_RUN=0`), and all runs share the boot ID `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`. The Windows qube ran Windows 11, version `10.0.26300.9457`, with Driver Verifier off. The storage qube was a Fedora 44 app qube exporting a 128 MiB loop device at 512-byte sectors.

```text
stock driver:  xenvbd.sys version 9.1.0.0, from Qubes Windows Tools 4.3.0-1
  SHA-256 ab8487bff3c339663aa872e67fe8095da8be33470ac5c8d76610951452286613
prototype set: xenvbd.sys version 9.1.0.7, test-signed
  SHA-256 76b9737b9b7bbfa0bcbad2bd39570379dac145de7d0d4323eca0265f333dfe4e
```

Runs 1, 2, 4 and 7 print `package qubes-windows-tools is not installed`. That line comes from `rpm -q` in dom0 of this host. The stock hash above matches the driver that the ISO in the `qubes-windows-tools-4.3.0-1.fc41` package installs in a Windows qube, but these logs don't show that install. To check that a qube has the same stock driver, compare the output of `(Get-FileHash C:\Windows\System32\drivers\xenvbd.sys).Hash` with the stock hash above.

The prototype install ([run 3](logs/3-install-patched-9.1.0.7.log)) replaced six PV drivers with test-signed builds of version 9.1.0.7, and also `libxenvchan.dll` and `qrexec-wrapper.exe`. So the prototype runs used that whole set, not only a new storage driver.

The logs name the qubes by role: `win11` is the Windows qube and `storage-qube` provides the disk. In runs 1 to 7 the host appears as `bare-metal host 2`. Apart from those names, the logs are unchanged.

## How the test works

[`poc/run_f01.sh`](poc/run_f01.sh) runs in dom0. It attaches the storage qube's test image to the Windows qube and starts a separate Windows process ([`poc/victim.ps1`](poc/victim.ps1)) that keeps writing tagged lines to its own disk. Then [`poc/trigger.ps1`](poc/trigger.ps1), running as SYSTEM, opens the raw test disk without buffering and writes known patterns at known offsets. The disk has no file system. In an attack run, root in the storage qube writes `sector-size` = 4096 into its own backend directory just before those writes. In a second phase the program reads two other offsets. The image of the storage qube holds its own marker lines at eight times those offsets ([`poc/make_image.py`](poc/make_image.py)). Afterwards the storage qube runs [`poc/backend_scan.py`](poc/backend_scan.py) on its image. For each region it counts the nonzero bytes that aren't part of the written pattern, and the tagged lines of the other process.

The runner is the record of what ran, with qube and host names replaced. It assumes throwaway qubes: it reuses a qube named `storage-qube` if one exists, detaches every loop device in it and deletes its test image. To repeat the test, you need a root shell in dom0, the `fedora-44-xfce` template, and a throwaway Windows 11 qube named `win11` with Qubes Windows Tools 4.3.0-1. Make sure no other qube is named `storage-qube`, so that the runner creates a new one from that template. Then copy `poc/` to `/root/proof/poc` in dom0 and run:

```shell
bash /root/proof/poc/run_f01.sh control no write,read
bash /root/proof/poc/run_f01.sh stock-attack yes write,read
```

The runner writes its logs to `/root/proof/logs`. Remove both qubes afterwards. This folder doesn't include the scripts of runs 3, 5 and 6, or those of the earlier run below. Those runs can be read but not repeated from here.

## Results

Each attack run changed the sector size from 512 to 4096 bytes. The control run left it alone.

| Run and log | Driver | 4 KiB write: nonzero bytes outside the pattern | 512-byte write at the end of a page: nonzero bytes outside the pattern |
|---|---|---|---|
| [1. Control](logs/1-control-stock-9.1.0.0.log) | stock, version 9.1.0.0 | 0 | 0 |
| [2. Attack](logs/2-attack-stock-9.1.0.0.log) | stock, version 9.1.0.0 | 22,594, with 256 tagged lines of the other process | 1,579 |
| [4. Attack](logs/4-attack-patched-9.1.0.7.log) | prototype set, version 9.1.0.7, which ignored the change | 0 | 0 |
| [7. Attack after restore](logs/7-attack-reverted-stock-9.1.0.0.log) | stock, version 9.1.0.0 | 2,328 | 1,643 |

In the last column, the 512-byte write started at offset `0xE00` of its page. A second 512-byte write, at the start of a page, also landed at eight times its offset in runs 2 and 7, but its extra space held only the test pattern. Runs 3 and 6 installed the prototype set and restored the stock driver ([run 3](logs/3-install-patched-9.1.0.7.log), [run 6](logs/6-revert-to-stock-9.1.0.0.log)). In both stock attacks the 16 KiB write failed with error 1117, and Windows logged a disk retry (event 153). Every other write reported success, and nothing crashed. The other process's own integrity check reported `corrupted_lines=0` in runs 1, 2, 4 and 7. The log keeps the first 96 bytes of each read. In both stock attacks, those bytes were marker lines of the storage qube from eight times the read offset. In runs 1 and 4 they were zero.

These lines from run 2 show the change made from inside the storage qube, and what reached its image:

```text
backend-qube=storage-qube user=root
XS_WRITE_OK tool=xenstore-write
DOM0_VIEW /local/domain/242/backend/vbd/198/51840/sector-size=4096
REGION W1PAGE-shifted-x8(lba512=2048) off=0x800000 len=32768 nonzero=26690 trigger_bytes=4096 other_nonzero=22594 victim_secret_hits=256
  page+0x04000 nonzero=4096 trigger_bytes=0 other_nonzero=4096 victim_secret_hits=64
    ascii=U33V-VICTIM-SECRET-000004193536-in-another-process-memory-01234\nU33V-VICTIM-SECRET-000004193537-
TOTAL victim_secret_hits_in_image=256
```

## Must keep working

[Run 5](logs/5-regression-patched-9.1.0.7.log) checked the prototype set against normal use:

| Check | Result |
|---|---|
| A disk that starts with 4096-byte sectors | Windows reports `LogicalSectorSize  : 4096`, and a 4 KiB write reads back equal in Windows and in the storage qube's image |
| A disk that starts with 512-byte sectors | the same with `LogicalSectorSize  : 512` |
| The system disk `C:` and qrexec | `REG_C_OK` |

## Earlier run with Driver Verifier on

An earlier run used another bare-metal Qubes OS 4.3.2 host with the same Xen and dom0 packages and dom0 kernel `6.18.64-1.qubes.fc41`. KSM was off, the boot ID was `2b9452b8-8c8e-474c-81a2-e988c10e27da`, and Driver Verifier was on (`0x001209bb`). For this issue, that run checked whether the test disk stayed usable, not what reached the backend. Its prototype set replaced eight PV drivers, the two network drivers among them, and the same two Qubes Windows Tools files as run 3. It was signed with another test certificate. The signature is part of the file, so its prototype `xenvbd.sys` has another hash, `daee4ab0d3deeb7ce6a0c1b5b6e40420d00ac0a4d0d6121c864483839c364c28`. The logs don't show whether both sets came from the same build. The [log](logs/first-run-driver-verifier-3-arms.log) shows three arms:

| Arm | After the change to 4096 |
|---|---|
| Stock, version 9.1.0.0 | Windows switched the disk to 4096-byte sectors, the GPT volume `D:` disappeared, a raw read failed, and four disk paging errors (event 51) were logged |
| Prototype set, version 9.1.0.7 | The disk stayed at 512-byte sectors, `D:` stayed readable, and the 512-byte check matched |
| Stock again | After the restore and a reboot, the disk passed the 512-byte check. When the change to 4096 was repeated, Windows crashed. After the next reboot, event 1001 recorded bugcheck `0x0000001a` with the parameters `0x1233, 0x89073, 0x1, 0x0`, as the [bugcheck log](logs/first-run-reverted-bugcheck.log) shows |

The [log of this run](logs/first-run-driver-verifier-3-arms.log) also records two live tests for other [findings of this audit](../../docs/audits/exp-u33-2026-12-14.md). All three arms tested stderr logging in the qrexec wrapper, and the first two also sent 32 crafted network frames each to the Windows qube. Neither test showed an effect, with the stock binaries or with the prototype set. In every arm, `qrexec-client-vm` exited with 0, and no new wrapper log appeared. After the frames, the Windows qube could still ping its gateway. So those tests neither confirm nor rule out the other findings.

## Not tested

- Writes into foreign memory. For reads, the code grants the out-of-range pages writable to the backend, and the start of both reads came from the shifted offsets in the image of the storage qube. No run traced the grants or put a marker into the pages that the reads went to. The other process kept checking its own lines and found no corruption.
- A fix that keeps retries working. The prototype storage driver also turns resource shortages into failed requests instead of retries. So this folder doesn't include it, and it isn't a fix to apply.
- File writes to a mounted volume. Every leak above came from raw, unbuffered writes by the test program to a disk without a file system. The earlier run had a mounted volume, but it didn't scan what reached the storage qube.
- A real `sys-usb` as the storage qube. The test used an app qube exporting a loop device, which uses the same backend driver and XenStore directory.
- Other `xenvbd` builds. Upstream `master` at `df4cd2c55715` has the same code, but that was checked by reading the source only.

The [harness folder](../QubesOS__qubes-vmm-xen-windows-pvdrivers__source-harness-runs/README.md) has a source-bound sanitizer run of the same code path. There, AddressSanitizer catches the scatter-gather walk reading past the list.

## Files

- `logs/1-...` to `logs/7-...`: the seven runs on the host above, in order.
- `logs/first-run-*.log`: the earlier run with Driver Verifier on.
- `poc/`: the dom0 runner, the Windows scripts, and the storage qube's image and scan tools.

Models used: finding and prototype fixes by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5.
