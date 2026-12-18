# qvm-template keeps writing a template download past its announced size (not submitted)

A template download can exceed the size announced by the UpdateVM and fill the file system. A live check on Qubes OS 4.3.2 on 12 December 2026 confirmed this, with a 64 MiB tmpfs as the download directory. The finding was downgraded and not sent upstream. No security impact was demonstrated, and no fix was tested.

Raw logs: [the run with 4.3.36](logs/f03-before-4336.log) and [the run with `main`](logs/f03-before-main.log).

## What happens

A compromised UpdateVM can announce a small `dlsize` in its answer to `qubes.TemplateSearch`. In `qubes.TemplateDownload` it then sends a validly signed template header followed by any amount of data. `qvm_template.qrexec_download()` compares the size with `dlsize` only when `rpmcanon` reports the total at the end, so the download keeps writing until the file system is full.

## Why it is not submitted

- `main` already refuses a download whose announced size exceeds the free space (8ccf850, "qvm-template: check free space before download and import").
- The overrun only happens while the user runs `qvm-template download`, `install` or `upgrade`.
- `rpmcanon` writes into an unlinked `O_TMPFILE`, so the space is released as soon as it fails with `ENOSPC`. The check below shows 0 bytes used and no files left afterwards.
- A compromised UpdateVM can already stall or fail template downloads.

The original finding also named a negative `dlsize` and swapped numbers in an error message, which are cosmetic. A 5-line cap in the `bytes so far` branch would close the overrun if maintainers want it.

## Live check

A throwaway qube, passed with `--updatevm`, played the compromised UpdateVM ([`logs/f03_e2e.sh`](logs/f03_e2e.sh)). It answered `qubes.TemplateSearch` with `dlsize=8388608` for `qubes-template-debian-13-minimal-4.3.0-202607181310`. It answered `qubes.TemplateDownload` with the first 4 MiB of the real ITL-signed package followed by 100 MiB of zeros. The download directory was a 64 MiB tmpfs, so the root file system of dom0 was never at risk.

| Code | Peak bytes used in the download directory | After exit |
|---|---|---|
| installed 4.3.36 | 66351104 | 0 bytes used, 0 files |
| `main` 9bd168a | 66830336 | 0 bytes used, 0 files |

Both runs end with `No space left on device (os error 28)`. The logs show the throwaway qube and the download directory under lab names. The whole log of the first run, [`logs/f03-before-4336.log`](logs/f03-before-4336.log):

```text
### host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a date 2026-12-12T16:43:20Z
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-rpm-oxide-0.2.9-1.fc41.x86_64
download dir:  67108864     0 67108864
$ runuser -u user -- env QVMT_INSTALLED=1 qvm-template --updatevm u1bver-uvm download --downloaddir /home/user/u1bver/dl debian-13-minimal
qubes-template-debian-13-minimal-0:4.3.0-202607181310: 66.1MB [00:12, 5.42MB/s]
qubes-template-debian-13-minimal-0:4.3.0-202607181310: 67.1MB [00:12, 5.44MB/s]Error canonicalizing file: No space left on device (os error 28)
qubes-template-debian-13-minimal-0:4.3.0-202607181310: 67.1MB [00:12, 5.48MB/s]
Error: 'qubes-template-debian-13-minimal-0:4.3.0-202607181310' download failed.
exit status: 1, took 38935 ms
peak bytes used in download dir while streaming (claimed dlsize 8388608): 66351104
download dir after:  67108864     0 67108864, files: 0
```

The end of the run on `main`, lines 9 to 12 of [`logs/f03-before-main.log`](logs/f03-before-main.log):

```text
Error: 'qubes-template-debian-13-minimal-0:4.3.0-202607181310' download failed.
exit status: 1, took 96862 ms
peak bytes used in download dir while streaming (claimed dlsize 8388608): 66830336
download dir after:  67108864     0 67108864, files: 0
```

## Environment

Qubes OS 4.3.2 dom0, boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, with the stock packages `qubes-core-admin-client-4.3.36-1.fc41` and `qubes-rpm-oxide-0.2.9-1.fc41`.

## Files

| File | What it holds |
|---|---|
| [logs/f03-before-4336.log](logs/f03-before-4336.log) | the run with the installed 4.3.36 |
| [logs/f03-before-main.log](logs/f03-before-main.log) | the run with `main` `9bd168a` |
| [logs/f03_e2e.sh](logs/f03_e2e.sh) | the test script |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
