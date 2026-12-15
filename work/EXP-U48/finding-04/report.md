# finding-04: an unsigned file on /boot turns Heads' tamper warning into an "updates ran" message (known: linuxboot/heads#1600)

Status: duplicate of linuxboot/heads#1600 (open since 2024-02-01, filed by a Heads maintainer, proposes removing
the feature). This lane confirms it live on current master `ca3541e` with an installed Qubes OS 4.3.2. Nothing new
to file; tracker note only.

Attacker: someone with the disk in hand (evil maid). They change the dom0 initramfs and drop a two-line text file
`/boot/kexec_package_trigger_post.txt`. That file is not covered by `kexec.sig` (it is a `kexec*.txt` file, but the
hash-mismatch dialog in `verify_global_hashes()` runs before any signature check of that set).

| /boot change | Heads' dialog (stock `ca3541e`, QEMU + swtpm) |
|---|---|
| initramfs + 512 zero bytes | "The following files failed the verification process: ./initramfs-6.18.64-1... **This could indicate a compromise!**" |
| same, plus the planted trigger file | "The following files failed the verification process AFTER package updates ran: ./initramfs-... This is likely due to package triggers in dracut. You will need to update your checksums for all files in /boot." (no compromise line) |

The owner still has to choose "Update checksums now" and enter the card PIN for the tampered initramfs to be
signed. Screenshots `tamper-initramfs` and `tamper-initramfs-plus-trigger`; serial lines in `../heads-e2e/`.
