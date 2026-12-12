# Rudd-O/qubes-shared-folders: folders reached through a symlink in the share, end-to-end test

Result: with master, a client that has an "always allow" grant for `/home/user/shared` mounts `/home/user/shared/link/private` (where `link -> /home/user/outside`) without any prompt, reads `~/outside/private/key.txt` and writes a file into it. The same works after the client renames the existing symlink over a shared directory. With the patched `ruddo.ConnectToFolder` both requests are refused, and normal mounts, reads, writes, remounts and the dom0 prompt for a client without a grant work as before.

## Environment

| | |
|---|---|
| Host | bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, qubes-core-dom0 4.3.53-1.fc41, qubes-core-qrexec 4.3.15-1.fc41 (Xen dom0, no KSM) |
| Qubes | throwaway AppVMs on `fedora-44-xfce` (kernel 6.18.64-1.fc41), no network: `e2e-k1b-sfsrv` (server), `e2e-k1b-sfcli` (client with the grant), `e2e-k1b-sfcli2` (client without a grant) |
| Upstream | `https://github.com/Rudd-O/qubes-shared-folders` master `0a2fd6075a7d278feca9c154653ee37b5f37b198`; patched = that + `patch/0001-ConnectToFolder-refuse-paths-that-go-through-a-symli.patch`. p9 packaging: `Rudd-O/p9-fedora-packaging` `1cce6cd`, `Rudd-O/p9_wire_format_derive-fedora-packaging` `f4c8684` |
| Packages | built as `doc/building-from-source.md` describes (p9 srpms, then `make srpm` and a rebuild of `qubes-shared-folders.spec`), with `rpmbuild` in clean `fedora:41` / `fedora:44` containers instead of mock (`logs/sf-build.sh`); `%check` ran `make test`, 7 passed in every build. dom0: `qubes-shared-folders-dom0-0.5.1-1.fc41.noarch` (master). Qubes: `qubes-shared-folders-0.5.1-1.fc44.x86_64`, master and patched. SHA-256 in `logs/rpm-sha256.txt` |
| Date | 12 Dec 2026, 11:19-11:33 UTC |

The dom0 package was installed with `rpm -ivh` inside the host's test lock and removed afterwards (`logs/dom0-install.log`, `logs/dom0-remove.log`: package gone, its policy files, `policy.db` directory and `.rpmsave` removed). The qube package went into the three qubes' non-persistent root. The server's package was replaced by the patched build between the runs (`logs/qube-pkg-patched.log`: installed `ruddo.ConnectToFolder` has the `cd -P` check).

## Steps

Scripts: `logs/run.sh` (setup, package install, mount helper), `logs/steps.sh` (steps 1-4, run once per server package), `logs/steps2.sh` (steps 5-6).

Server (`logs/setup.log`): `~/shared/{sub,proj}`, `~/outside/private/key.txt` (`secret-outside`), `~/outside/top-marker.txt`, and `~/shared/link -> /home/user/outside`.

Grant (`logs/step1-mount-grant.log`): `qvm-mount-folder e2e-k1b-sfsrv /home/user/shared /mnt/a` in the client opened the real dom0 dialog. It was answered with xdotool on dom0's display: "Grant access to the folder", "Remember this decision", OK. Screenshots of the whole dom0 screen: `screenshots/prompt-client1-before-answer.png` (dialog as it appeared), `screenshots/prompt-client1-grant-remember.png` (choices set, just before OK). The resulting dom0 policy line is in `logs/policy79-after-grant.txt`.

## Result

| Step (client `e2e-k1b-sfcli`, as root) | master (`logs/steps-stock.log`) | patched (`logs/steps-patched.log`, `logs/steps2-patched.log`) |
|---|---|---|
| 1. `qvm-mount-folder e2e-k1b-sfsrv /home/user/shared/link/private /mnt/x`, `cat /mnt/x/key.txt`, write a file | mount-rc 0, no dom0 prompt, `secret-outside`, `client-wrote.txt` appears in the server's `~/outside/private` | mount-rc 126, `error: the folder to be shared /home/user/shared/link/private is reached through a symlink`, nothing written |
| 2. `mv proj proj.real; mv link proj` inside `/mnt/a`, then mount `/home/user/shared/proj/private` | mount-rc 0, no prompt, `secret-outside` | mount-rc 126, same error |
| 3. mount `shared/sub`, read `file.txt`, write a file, unmount, remount | works | works |
| 4. list and write through the granted root mount | works | works |
| 5. unmount and remount the granted root | not run | works, no prompt (remembered grant) |
| 6. `e2e-k1b-sfcli2` (no grant) asks for `/home/user/shared` | not run | dom0 dialog appears (`screenshots/prompt-client2-patched.png`); OK with the default "Deny" gives `Request denied`, mount-rc 13 |

`open dom0 prompts after step N: 0` in the logs is an `xdotool search` for the dialog right after each request.

## Notes

- Requesting the renamed symlink itself (`/home/user/shared/proj` while `proj -> ~/outside`) failed on master too, with the kernel's `mount: /mnt/y: bad option` (`logs/steps-stock-attempt2.log`); only a folder below the renamed symlink got through. The first attempt (`logs/steps-stock-attempt1-hung.log`) hung because the mount's helper kept `qvm-run`'s output pipe open; later runs redirect the mount command's output to a file.
- The 400-reconnect race between a rename and the attach (from the earlier harness run) was not repeated here.
- After the run the three qubes were removed and the dom0 package and its files were removed.
