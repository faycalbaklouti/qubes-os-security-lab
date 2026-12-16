# Live check: securedrop-workstation#2071 after review

Exporting the Submission Key to a USB drive now works when the drive's label has a space. A folder path that isn't printable ASCII now ends the export with an error.

This folder records a run of the revised branch on bare-metal Qubes OS 4.3.2. It compares commit `c0a15edbd7fc` with `main` at `b7f8edbd553f`. It also compares it with the PR head before the review, `9f77268572f4`.

PR: https://github.com/freedomofpress/securedrop-workstation/pull/2071

Issue: https://github.com/freedomofpress/securedrop-workstation/issues/2070

## Result

| Folder picked in `vault` | `main` | PR head before review | This revision |
|---|---|---|---|
| `/run/media/user/USB DISK` | Refused: `Selected folder is not on a USB drive: '/run/media/user/USB DISK'`, exit 1, nothing written | Exported (12 Dec proof) | Exported, drive unmounted, `USB drive unmounted`, exit 0 |
| `/run/media/user/CLÉ` | `Public key successfully exported to USB device`, exit 0, but the key is at `/run/media/user/CL/SecureDrop.asc` on the tmpfs of `vault` and not on the drive | Exported to the drive, exit 0 | `Error: selected folder path is not ASCII`, exit 1, nothing written anywhere |
| `/run/media/user/EXTDISK/a␛[1;31mRED` | Refused, and the folder name printed raw turns the dom0 terminal bold red, exit 1 | Exported into that folder, exit 0 | `Error: selected folder path has control characters`, exit 1, nothing printed raw, nothing written |
| `/run/media/user/USBDISK` | Exported, then `Failed to unmount drive` although the drive was unmounted | not run | Exported, drive unmounted, `USB drive unmounted`, exit 0 |
| `/home/user/Documents` | Refused, `Pick another folder? [Y/n]`, `n`, exit 1 | not run | Same as `main` |

Every exported `SecureDrop.asc` had the sha256 of the dom0 public key, `04cb2d51eb7e...`.

Full-screen captures are in [`shots/`](shots/). [`main-ctl.png`](shots/main-ctl.png) shows the raw escape sequence on `main`. [`new-ctl.png`](shots/new-ctl.png) shows the refusal on this revision.

## Must keep working

Checked on this revision:

- A plain ASCII label exports and unmounts (`USBDISK`).
- A label with a space exports and unmounts (`USB DISK`).
- A folder outside `/media` and `/run/media` is still refused with the re-prompt, and `n` cancels with exit 1 (`Documents`).
- The exported file matches the dom0 public key.

## Environment

- Bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and the dom0 kernel 6.18.66-2.qubes.fc41.
- dom0 packages: `qubes-core-dom0` 4.3.53 and `python3-qubesadmin` 4.3.36.
- Kernel samepage merging was off on this host.
- The two SecureDrop dom0 packages, 1.10.0~rc1, were built from each commit with the repository's `scripts/build-rpm.sh` in a Fedora 41 container.
- They were installed in dom0 with `rpm --nodeps`, because this host lacks the SecureDrop keyring and `grub2-xen-pvh`.
- sha256 of the installed `securedrop-submission-key`: `c41718c70fa9...` for `main` and `2e9ea125eb12...` for the PR head before review, as in the 12 Dec proof.
- For this revision it is `1879d27e5bca...`, the same as the file in the commit.
- `vault` is an AppVM on `fedora-44-xfce` with zenity 4.2.2, GTK 4.22.5 and udisks2 2.11.2.
- Its `qubes.SelectDirectory` service runs `zenity --title="Qubes" --file-selection --directory`.
- The drives are loop images inside `vault`, mounted with `udisksctl` under `/run/media/user/`.
- `USB DISK` and `USBDISK` are vfat. `CLÉ` and `EXTDISK` are ext4.
- `EXTDISK` holds one folder whose name is `a`, ESC, `[1;31mRED`.

## How it was run

A dom0 terminal on `:0` ran `securedrop-submission-key export --target usb` under `script -f` for each case. xdotool pressed Enter and picked the folder in the dialog of `vault`: Home, Ctrl+L, the path, Enter. For `EXTDISK`, GTK completed the only folder on the drive. The first case, `USB DISK` on `main`, was picked in the sidebar and confirmed with OK. Refused folders were answered with `n`.

After each export, `vault-verify.sh` checked that the drive was unmounted, mounted it again and hashed the file. `shot.py` took the full-screen captures of the dom0 display.

The scripts are in [`harness/`](harness/). The terminal recordings are in [`typescripts/`](typescripts/), and the whole run is in [`live.log`](live.log).

The first `main` run at `CLÉ` returned the `lost+found` folder of the drive through GTK's location completion. The key then went to `/run/media/user/CL/lost+found/SecureDrop.asc` on the tmpfs, as [`live.log`](live.log) shows. I removed `lost+found` from the ext4 drives and repeated the case on the drive folder itself. The table shows the repeat.

## Unit tests

| Tree | `test_exports_to_usb_path_with_space` | `..._outside_printable_ascii[non-ascii]` | `[control-character]` |
|---|---|---|---|
| This revision | passed | passed | passed |
| This revision with the script reverted to `main` | failed (`export cancelled`) | failed (did not raise) | failed (asked to pick another folder) |
| Current `main` (`c114b6593600`) with the new tests | failed | failed | failed |
| PR head before review with the new tests | passed | failed (did not raise) | failed (did not raise) |

The three existing tests pass in every arm. `make lint` passes in the Fedora 41 container. `make test-local` gives 293 passed and 238 skipped there, against 290 passed on `main`. The logs are in [`unit-tests/`](unit-tests/).

## Not covered

The drives were loop devices inside `vault`, not USB drives passed through from `sys-usb`. The export to `sd-admin` wasn't run. On this host the `qvm-start-daemon` of the user session wasn't running, so I started the GUI daemon of `vault` by hand.

Models used: finding by unknown, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by Claude Fable 5.2, Gemini 4 Carbon, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.

<!-- models: freedomofpress/securedrop-workstation#2070 -->
## Models used for each step of freedomofpress/securedrop-workstation#2070

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB) |
| verification | Claude Opus 5.5 |
| review | this rework: plan and prose council by GPT 6.3 Astra; earlier reviews: unknown (RESUBMIT-ATTRIB: no pre-posting review record) |
| text | this rework: drafted by Claude Fable 5.1 (prose_writer), pre-council fixes by Claude Opus 5.5, cuts by GPT 6.3 Astra; earlier versions: Gemini 4 Neon (first body), Claude Opus 5.5 (12 Dec edit) |
| kind judgement | unknown for the original tag; kept bug:low by this lane (Claude Opus 5.5) |
<!-- /models: freedomofpress/securedrop-workstation#2070 -->
