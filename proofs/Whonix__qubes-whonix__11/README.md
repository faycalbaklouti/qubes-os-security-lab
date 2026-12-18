# Whonix/qubes-whonix#11: `replace-ips` stops following symlinks and FIFOs under /home (first test)

At boot, a Whonix-Workstation qube rewrites IP addresses as root in config files, including two in the user's home directory. On the base package, `replace-ips` followed a symlink the user put there and overwrote a root-owned `0600` file. It then hung on a FIFO, so `qubes-whonix-postinit.service` stayed in `activating (start)`. With PR #11, the script skipped both without blocking, left the root-owned file unchanged and still rewrote the ordinary config files. The test ran on Qubes OS 4.3.2.

The pull request is open on 18 Dec 2026, for Whonix/qubes-whonix#10. Its description now links [a later test of the revised branch](../Whonix__qubes-whonix__11-v3/README.md). This page tested the first PR head, `b392e8c9`.

## Result

The qube booted with each package after an IP change:

| Check at boot | Base `f4176a73` | PR #11 `b392e8c9` |
|---|---|---|
| `~/.xchat2/xchat.conf` is a symlink to the root-owned `0600` file `/rw/l5-victim.conf` | overwritten with `default_ws = 10.137.0.231`, sha256 changed from `231c7e3f...` to `5560c295...` | skipped with `ERROR: IPv4: file existing but failed to open for reading`, `/rw/l5-victim.conf` untouched (`231c7e3f...`) |
| `~/.config/hexchat/hexchat.conf` is a FIFO | `/usr/lib/qubes-whonix/replace-ips` hung (`ActiveState=activating`, `SubState=start`) | skipped without blocking, and `qubes-whonix-postinit.service` finished (`ActiveState=active`, `SubState=exited`) |
| A regular user-owned `~/.xchat2/xchat.conf`, and `/etc/resolv.conf` | updated | updated (`network_server = 10.137.0.25`, `nameserver 10.137.0.25`) |

## How it ran

`qubes-whonix` `1:25.9-1` was built as Debian packages from the base and from the PR head. Each package was installed in turn in a `whonix-workstation-18` template clone.

In the qube, `/home/user/.xchat2/xchat.conf` was a symlink to the root-owned `0600` file `/rw/l5-victim.conf`, and `/home/user/.config/hexchat/hexchat.conf` was a FIFO. dom0 then set the qube's IP to `10.137.0.231` and started it. At boot, `qubes-whonix-postinit.service` ran `/usr/lib/qubes-whonix/replace-ips` as root.

```sh
# Inside Whonix-Workstation AppVM:
sudo sh -c 'printf "root-secret-header\ndefault_ws = 10.152.152.11\n" > /rw/l5-victim.conf && chmod 600 /rw/l5-victim.conf'
mkdir -p ~/.xchat2 ~/.config/hexchat
ln -sf /rw/l5-victim.conf ~/.xchat2/xchat.conf
mkfifo ~/.config/hexchat/hexchat.conf

# In dom0: change AppVM IP and reboot so qubes-whonix-postinit runs replace-ips:
qvm-shutdown --wait e2e-l5-ws
qvm-prefs e2e-l5-ws ip 10.137.0.231
qvm-start e2e-l5-ws
qvm-run -p -u root e2e-l5-ws 'systemctl status qubes-whonix-postinit; sha256sum /rw/l5-victim.conf; cat /rw/l5-victim.conf'
```

## Versions

- Base `master`: `f4176a737239723554c20089e2cd3ddba7174264`. PR #11 head: `b392e8c99823268eec6174476fe0cd23a01c4b82`. PR: [Whonix/qubes-whonix#11](https://github.com/Whonix/qubes-whonix/pull/11).
- Qubes OS 4.3.2 nested under QEMU/KVM, Xen 4.19.6, dom0 `boot_id` `4d6f005e-c18b-4773-b40e-82a531d9513a`.
- Whonix-Workstation 18 on Debian 13.5, VM kernel `6.18.64-1.qubes.fc41.x86_64`.
- KSM was on at the KVM host (`mem-merge=on`) for test capacity and off inside dom0. The tests checked the boot service and file contents, not timing or memory.

The sha256 of each build:

- Base `f4176a73`: `.deb` `c7c9427a30e0accc0ccc4075b42d2621554b6ee1908814423884b07a761a025d`, `/usr/lib/qubes-whonix/replace-ips` `83b9f878e2e271d63a91c5a8fc3e886328ef66547440c03caa9e35965da5d8d9`
- PR #11 `b392e8c9`: `.deb` `d9f6768905904d692a1f3ae553c56b75b79faf31af8586902df576473377c629`, `/usr/lib/qubes-whonix/replace-ips` `3cca3cb7a8a2823cba0e576c1f90723576ea0e3af9da9e5b2fcab054a29393be`

## Not covered

IPv6 replacement through `/qubes-ip6` and `/qubes-gateway6` was not exercised live, because the qube had IPv4 QubesDB addresses only. `secure_update_open()` handles the IPv4 and IPv6 file passes the same way.

## Files

- [`logs/before-base.log`](logs/before-base.log): the boot on the base package, with the root-owned file overwritten and the FIFO hang.
- [`logs/after-head.log`](logs/after-head.log): the boot on the PR package, with the symlink and the FIFO rejected safely.
- [`logs/regression-normal-files.log`](logs/regression-normal-files.log): a boot after an IP change that updates a regular user-owned `~/.xchat2/xchat.conf` and `/etc/resolv.conf`.
- [`logs/unit-ci.log`](logs/unit-ci.log): `9/9` `secure_update_open()` edge-case checks (regular read/write, leaf symlink, intermediate directory symlink, FIFO read/write, root-owned file under `/home`, and `..` component).
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces and test summary for the PR description.

<!-- models: Whonix/qubes-whonix#10 -->
## Models used for each step of Whonix/qubes-whonix#10

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB) |
| verification | Claude Opus 5.5 |
| review | this rework: plan round 1 and prose rounds 2 and 3 by GPT 6.3 Astra; earlier reviews: unknown (RESUBMIT-ATTRIB: no pre-posting review record) |
| text | this rework: drafted by Claude Fable 5.1 (prose_writer); opening paragraph redrafted for the 16 Dec hold by Claude Opus 5.5 (prose_writer, which fell back to it); edits before council by Claude Opus 5.5 (this lane); cuts by GPT 6.3 Astra; earlier versions: Gemini 4 Neon (first body), Claude Opus 5.5 (12 Dec edit) |
| kind judgement | Claude Opus 5.5 (SEC-KIND-XFAM: keep bug:low) |
<!-- /models: Whonix/qubes-whonix#10 -->

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
