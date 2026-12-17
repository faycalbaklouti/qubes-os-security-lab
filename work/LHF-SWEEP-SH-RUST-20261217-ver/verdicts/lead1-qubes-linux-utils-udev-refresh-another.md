# Lead 1: qubes-linux-utils `udev-block-add-change` `refresh_another()` unquoted `$launch_env`

Verdict: **downgraded** to a non-security quoting bug (`bug:low`, tracker note only). The security claim (an untrusted USB device or disk gets root in sys-usb or dom0) is **refuted** for device-controlled data.

Code: `udev/udev-block-add-change:58-64` on current upstream main `3272160ced6a` (local clone equals `git ls-remote`), see `raw/lead1-udev/01-source.log`.

## What holds

The bug itself is real. `env -i PATH=$PATH $launch_env $0` word-splits on TAB and newline (spaces are turned into `:` first), and the first word without `=` becomes the command `env` runs, as root under udevd. The model run feeds one property value with a TAB through the exact function body, and the injected word runs instead of the script (`raw/lead1-udev/lead1-tab-props-test.log`, section "mechanism model": `INJECTED-WORD-RAN-AS-COMMAND`). Tier: model (stub `udevadm`, no real device).

## Why it is not a security issue

The attacker the lead needs is a device or disk image whose own data (partition names, filesystem labels, vendor or model strings) reaches a udev property raw. That data never gets there:

| Data a malicious disk controls | What udev stores (systemd 255, live) | Evidence |
|---|---|---|
| GPT partition name `evil<TAB>/bin/id<TAB>x` | `ID_PART_ENTRY_NAME=evil\x09\x2fbin\x2fid\x09x` | `lead1-tab-props-test.log` |
| GPT partition name with a newline | `ID_PART_ENTRY_NAME=two\x0a\x2fbin\x2fid` | same |
| ext4 label `lab<TAB>/bin/id` | `ID_FS_LABEL=lab_/bin/id`, `_ENC` hex-escaped | same |
| vfat label with a TAB | refused by `mkfs.vfat` | same |
| sysfs attributes copied by rules (`$attr{model}`, `$attr{serial}`) | `udev_replace_chars(vbuf, UDEV_ALLOWED_CHARS_INPUT)` replaces whitespace other than space and all control bytes with `_`, in v255, v257 and main | `lead1-4-upstream-source.log` |
| USB and SCSI vendor, model and serial | `udev_replace_whitespace` + `udev_replace_chars(.., NULL)` in `usb_id` | `systemd-main-escaping-grep.txt` |

With those values the real `refresh_another()` pipeline produced 15, 35 and 25 words with 0 words lacking `=` on the disk and both partitions (live, aws2, `systemd 255 (255.4-1ubuntu8.19)`, boot_id `e8ad5338-...`). Qubes 4.3 templates ship systemd 257, and the v257 source uses the same sanitizing calls (source tier, not run on a Qubes template).

The only raw value found is `ID_LOOP_BACKING_FILENAME` (present in v255, v257 and main source). It was not set in the live loop test on Ubuntu's systemd 255 (`loop-tab-test.log`). Whoever names a loop backing file is a process in the same qube, which already has root by default (passwordless sudo), so it crosses no Qubes boundary. The finder's cross-qube variant needs a file name with a control byte from `qvm-copy`, which `qfile-unpacker` rejects unless the user passes `--allow-all-names`, and then needs the user to set it up as a partitioned loop device by hand.

Exported block devices that arrive from another qube appear as `xvd*` (major 202) and are skipped by `udev-qubes-block.rules:14`, so a peer qube can't reach this code through a block attach.

## Duplicates

No issue or PR of ours or anyone else's mentions `refresh_another` (`raw/lead1-udev/02-dup-search.log`, `raw/dup-check.log`). The one judge-queue hit (`EXP-U25-fix7000.md`) is about the `loop/backing_file` read for partitions, not this quoting.

## Proposal

Tracker note only (non-security submissions are stopped). Fix direction for whoever takes it later: `mapfile -t` the `udevadm info -q property` lines into an array and call `env -i PATH="$PATH" "${launch_env[@]}" "$0"`.
