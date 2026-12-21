# freedomofpress/securedrop-workstation#2071: Submission Key export to a USB drive with a space in its label (first test)

On main before the fix, exporting the Submission Key to a USB drive fails when the drive label has a space, as in USB DISK. `securedrop-submission-key export --target usb` quotes the path with `shlex.quote()` before it checks for `/media/` or `/run/media/`, so the check sees a leading quote. The first head of PR #2071 exported the key and unmounted the drive cleanly. The test ran on 12 Dec 2026 on bare-metal Qubes OS 4.3.2, with dom0 packages built from both commits.

The pull request is for freedomofpress/securedrop-workstation#2070. deeplow asked for changes on 15 Dec, and the branch was revised: [the live check of the revision](../freedomofpress__securedrop-workstation__2071-revision/README.md) has the current results, and [a later record](../freedomofpress__securedrop-workstation__2071-split/README.md) shows the fix and its tests in separate commits. micahflee approved the pull request on 16 Dec after testing a disk named `USB DISK` by hand. The revision now rejects folder paths outside printable ASCII, such as `CLÉ`, with an export error. micahflee merged it on 21 Dec 2026 and closed the issue.

## Result

`securedrop-submission-key export --target usb`, with the folder picked in `vault`:

| Folder | `main` `b7f8edbd553f` | PR head `9f77268572f4` |
|---|---|---|
| `/run/media/user/USB DISK`, a label with a space | refused: `Selected folder is not on a USB drive: '/run/media/user/USB DISK'` (`EXIT_CODE=1`), nothing written | exported `SecureDrop.asc` (`sha256` matches dom0 `sd-journalist.pub`), unmounted cleanly with `udisksctl`, printed `USB drive unmounted` (`EXIT_CODE=0`) |
| `/run/media/user/CLÉ`, a UTF-8 label | the ASCII decode stripped `É` (`CL`) | exported `SecureDrop.asc` (`sha256` matches dom0 `sd-journalist.pub`) and unmounted cleanly (`EXIT_CODE=0`) |
| `/run/media/user/USBDISK`, a plain label | exported `SecureDrop.asc`, then printed a misleading `Failed to unmount drive` although `udisksctl unmount` succeeded | exported `SecureDrop.asc` (`sha256` matches), unmounted cleanly, printed `USB drive unmounted` (`EXIT_CODE=0`) |
| `/home/user/Documents`, not on a USB drive | refused (`EXIT_CODE=1`) | refused: `Selected folder is not on a USB drive: /home/user/Documents` (`EXIT_CODE=1`) |

The whole dom0 screen with `main`, after `USB DISK` was picked:

![Whole dom0 screen: on main, the export refuses /run/media/user/USB DISK as not on a USB drive](shots/02-before-stock-rejected.png)

The same steps with the PR head:

![Whole dom0 screen: with the PR head, the public key is exported, the USB drive unmounted, and the exit code is 0](shots/03-after-pr2071-exported.png)

[`shots/01-select-directory-dialog.png`](shots/01-select-directory-dialog.png) shows the `[vault] Qubes` folder dialog with `/run/media/user/USB DISK` selected.

## Setup

- `main` at `b7f8edbd553f5f133546ec22c94fc290dfacb87e`. PR head: `9f77268572f429ade6700db11b90accdf7d8682e`.
- Bare-metal Qubes OS 4.3.2 dom0 with the Xfce desktop on `Xorg :0`, Xen 4.19.6 and kernel `6.18.64-1.qubes.fc41.x86_64`. KSM was off, and nothing here depends on timing or memory.
- `securedrop-dom0-manager-1.10.0~rc1-1.fc41.noarch` and `securedrop-workstation-dom0-config-1.10.0~rc1-1.fc41.noarch`, built from each commit and installed in turn.
- A `vault` AppVM on `fedora-44-xfce` with `zenity 4.2.2`. `udisks2` and `udisksctl` mounted loop devices as removable filesystems.

## Not covered

The USB block devices in `vault` were loop devices set up with `udisksctl loop-setup` and `udisksctl mount`, not drives passed through from `sys-usb`. The unchanged `sd-admin` export was not tested.

## Files

- [The two dom0 logs](./): the larger contains the full run from 12 Dec 2026 16:53 UTC. The other is empty.
- [`shots/`](shots/): the three full-screen captures.
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces and test summary for the PR description.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
