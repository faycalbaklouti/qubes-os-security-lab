# qvm-template keeps writing a template download past its announced size (not submitted)

Status: confirmed live, downgraded, not sent upstream.

A compromised UpdateVM can announce a small `dlsize` in `qubes.TemplateSearch` and then send a
validly signed template header followed by any amount of data in `qubes.TemplateDownload`.
`qvm_template.qrexec_download()` compares the size with `dlsize` only when `rpmcanon` reports the
total at the end, so the download keeps writing until the file system is full.

Why it is not submitted: main already refuses a download whose announced size exceeds the free
space (8ccf850, "qvm-template: check free space before download and import"), the overrun only
happens while the user runs `qvm-template download/install/upgrade`, and `rpmcanon` writes into
an unlinked `O_TMPFILE`, so the space is released as soon as it fails with `ENOSPC` (shown below:
0 bytes used and no files left afterwards). A compromised UpdateVM can already stall or fail
template downloads. The negative-`dlsize` and swapped-number error message parts of the original
lead are cosmetic. A 5-line cap in the `bytes so far` branch would close it if maintainers want it.

## Live check

Qubes OS 4.3.2 dom0 (boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`), stock
`qubes-core-admin-client-4.3.36-1.fc41`, `qubes-rpm-oxide-0.2.9-1.fc41`. A throwaway qube passed
with `--updatevm` answered `qubes.TemplateSearch` with `dlsize=8388608` for
`qubes-template-debian-13-minimal-4.3.0-202607181310` and `qubes.TemplateDownload` with the first
4 MiB of the real ITL-signed package followed by 100 MiB of zeros. The download dir was a 64 MiB
tmpfs, so dom0's root file system was never at risk.

| Code | Peak bytes written (announced 8388608) | Result | After exit |
|---|---|---|---|
| installed 4.3.36 | 66351104 | `No space left on device (os error 28)` | 0 bytes used, 0 files |
| main 9bd168a | 66830336 | same | 0 bytes used, 0 files |

Raw logs in `logs/`.
