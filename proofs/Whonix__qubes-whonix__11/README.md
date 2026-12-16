# Whonix/qubes-whonix#11 end-to-end test

I built `qubes-whonix` (`1:25.9-1`) as Debian packages from base `f4176a73` and PR head `b392e8c9`, installed each into a Qubes `whonix-workstation-18` template clone on Qubes OS 4.3.2, placed a symlink at `/home/user/.xchat2/xchat.conf` pointing to root-owned `0600` `/rw/l5-victim.conf` plus a FIFO at `/home/user/.config/hexchat/hexchat.conf`, changed the AppVM's Qubes IP to `10.137.0.231`, and booted the AppVM so `qubes-whonix-postinit.service` ran `/usr/lib/qubes-whonix/replace-ips` as root.

On the base package, `replace-ips` followed `/home/user/.xchat2/xchat.conf` and overwrote root-owned `/rw/l5-victim.conf` (`10.152.152.11` -> `10.137.0.231`), then hung indefinitely opening the `/home/user/.config/hexchat/hexchat.conf` FIFO (`qubes-whonix-postinit.service` stuck in `activating (start)`). With PR #11, `replace-ips` refused both the symlink and the FIFO without blocking, left `/rw/l5-victim.conf` byte-for-byte unchanged (`231c7e3f...`), exited cleanly (`ActiveState=active`, `SubState=exited`), and still rewrote a regular user-owned `/home/user/.xchat2/xchat.conf` and `/etc/resolv.conf` on a normal IP change.

## What was tested

PR: [Whonix/qubes-whonix#11](https://github.com/Whonix/qubes-whonix/pull/11)

| Revision | Commit SHA |
|---|---|
| Base (`master`) | `f4176a737239723554c20089e2cd3ddba7174264` |
| PR #11 head | `b392e8c99823268eec6174476fe0cd23a01c4b82` |

## Environment and versions

| Component | Version / Details |
|---|---|
| Host environment | Nested Qubes OS 4.3.2 lab under QEMU/KVM (`boot_id` `4d6f005e-c18b-4773-b40e-82a531d9513a`, Xen `4.19.6`) |
| Guest OS | Whonix-Workstation 18 (Debian 13.5, VM kernel `6.18.64-1.qubes.fc41.x86_64`) |
| `qubes-whonix` | `1:25.9-1` `.deb` built from base and PR head |

KSM was enabled on the outer KVM host (`mem-merge=on`) for test capacity and disabled inside dom0. All checks here are functional boot-service and filesystem-safety checks, with no timing or memory-accounting claims.

| Build | `.deb` SHA-256 | `/usr/lib/qubes-whonix/replace-ips` SHA-256 |
|---|---|---|
| Base `f4176a73` | `c7c9427a30e0accc0ccc4075b42d2621554b6ee1908814423884b07a761a025d` | `83b9f878e2e271d63a91c5a8fc3e886328ef66547440c03caa9e35965da5d8d9` |
| PR #11 `b392e8c9` | `d9f6768905904d692a1f3ae553c56b75b79faf31af8586902df576473377c629` | `3cca3cb7a8a2823cba0e576c1f90723576ea0e3af9da9e5b2fcab054a29393be` |

## Reproduction commands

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

## Results

| Check on boot after IP change | Base `f4176a73` DEB | PR #11 `b392e8c9` DEB |
|---|---|---|
| `~/.xchat2/xchat.conf` symlink -> root `0600` `/rw/l5-victim.conf` | Overwritten (`default_ws = 10.137.0.231`, SHA-256 changed `231c7e3f...` -> `5560c295...`) | Skipped with `ERROR: IPv4: file existing but failed to open for reading`; `/rw/l5-victim.conf` untouched (`231c7e3f...`) |
| `~/.config/hexchat/hexchat.conf` FIFO | `/usr/lib/qubes-whonix/replace-ips` hung (`ActiveState=activating`, `SubState=start`) | Skipped non-blocking; `qubes-whonix-postinit.service` finished (`ActiveState=active`, `SubState=exited`) |
| Regular user-owned `~/.xchat2/xchat.conf` & `/etc/resolv.conf` | Updated | Updated (`network_server = 10.137.0.25`, `nameserver 10.137.0.25`) |

## What was not covered

- IPv6 `/qubes-ip6` / `/qubes-gateway6` replacement was not exercised live because Qubes-Whonix was configured with IPv4 QubesDB addresses only; `secure_update_open()` handles both IPv4 and IPv6 file passes identically.

## Files

- [`logs/before-base.log`](logs/before-base.log): live boot trace on base `f4176a73` DEB showing root file overwrite and FIFO hang.
- [`logs/after-head.log`](logs/after-head.log): live boot trace on PR #11 `b392e8c9` DEB showing symlink and FIFO rejected safely.
- [`logs/regression-normal-files.log`](logs/regression-normal-files.log): live boot regression showing regular user-owned `~/.xchat2/xchat.conf` and `/etc/resolv.conf` updated on IP change.
- [`logs/unit-ci.log`](logs/unit-ci.log): `9/9` `secure_update_open()` edge-case checks (regular read/write, leaf symlink, intermediate directory symlink, FIFO read/write, root-owned file under `/home`, and `..` component).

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
