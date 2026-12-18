# qubes-shared-folders: a granted folder that contains a symlink gives access outside it (fixed upstream)

A client qube allowed to mount one folder of a server qube could follow a symlink inside it to read and write files outside it. With `master` at `0a2fd607`, before the fix, a client with an "always allow" grant for `/home/user/shared` mounted `/home/user/shared/link/private`, where `link -> /home/user/outside`, without any prompt. It read `~/outside/private/key.txt` and wrote a file into that folder. The same worked after the client renamed the existing symlink over a shared directory. With the patched `ruddo.ConnectToFolder`, both requests were refused. Normal mounts, reads, writes and remounts worked with both. This ran on bare-metal Qubes OS 4.3.2 on 12 December 2026, from 11:19 to 11:33 UTC, and the logs are in [logs/](logs/).

The fix went upstream as [Rudd-O/qubes-shared-folders#29](https://github.com/Rudd-O/qubes-shared-folders/pull/29), with the commit `bcef275d` "ConnectToFolder: refuse paths that go through a symlink". Rudd-O merged it on 12 December 2026 at 18:48 UTC and tagged 0.5.2 a minute later. This folder lacks `patch/0001-ConnectToFolder-refuse-paths-that-go-through-a-symli.patch`, so the tested change can't be compared byte for byte. The merged commit adds the same `cd -P` check, with the error message and the exit status 126 that the patched runs show.

## Result

Each step ran as root in the client with the grant. The commands and their output are in [logs/steps-stock.log](logs/steps-stock.log) for `master`, and in [logs/steps-patched.log](logs/steps-patched.log) and [logs/steps2-patched.log](logs/steps2-patched.log) for the patched server.

| Step | `master` | patched |
|---|---|---|
| 1. a folder below the symlink | mounted with no dom0 prompt; the key was read, and a file written | refused, nothing written |
| 2. the same after a rename | mounted with no prompt; the key was read | refused |
| 3. a normal subfolder | works | works |
| 4. the granted root | works | works |
| 5. a remount of the granted root | not run | works, with no prompt |
| 6. the client without a grant | not run | the dom0 dialog appears, and "Deny" refuses |

1. `qvm-mount-folder <server> /home/user/shared/link/private /mnt/x`, then read `/mnt/x/key.txt` and write a file. With `master` the mount gives `mount-rc 0`, the read gives `secret-outside`, and `client-wrote.txt` appears in `~/outside/private` of the server. The patched server refuses with `mount-rc 126` and `error: the folder to be shared /home/user/shared/link/private is reached through a symlink`.
2. Inside `/mnt/a`, `mv proj proj.real; mv link proj`, then mount `/home/user/shared/proj/private`. With `master` that gives `mount-rc 0` and `secret-outside`, and the patched server refuses with `mount-rc 126` and the same error.
3. Mount `shared/sub`, read `file.txt`, write a file, unmount and remount.
4. List and write through the granted root mount.
5. Unmount and remount the granted root. The grant was remembered, so no prompt appeared.
6. The client without a grant asks for `/home/user/shared`. The dom0 dialog appears ([screenshots/prompt-client2-patched.png](screenshots/prompt-client2-patched.png)), and OK with the default "Deny" gives `Request denied`, `mount-rc 13`.

The line `open dom0 prompts after step N: 0` in the logs comes from an `xdotool search` for the dialog right after each request.

## Setup

The scripts are [logs/run.sh](logs/run.sh) for the setup, the package install and the mount helper, [logs/steps.sh](logs/steps.sh) for steps 1 to 4, run once per server package, and [logs/steps2.sh](logs/steps2.sh) for steps 5 and 6.

The server has `~/shared/{sub,proj}`, `~/outside/private/key.txt` with the text `secret-outside`, `~/outside/top-marker.txt` and `~/shared/link -> /home/user/outside` ([logs/setup.log](logs/setup.log)).

The grant ([logs/step1-mount-grant.log](logs/step1-mount-grant.log)): `qvm-mount-folder <server> /home/user/shared /mnt/a` in the client opened the real dom0 dialog. It was answered with xdotool on the dom0 display: "Grant access to the folder", "Remember this decision", OK. The screenshots show the whole dom0 screen: [the dialog as it appeared](screenshots/prompt-client1-before-answer.png), and [the choices set, just before OK](screenshots/prompt-client1-grant-remember.png). [screenshots/NOTE.md](screenshots/NOTE.md) says how they were taken, and that the other windows on screen belong to unrelated tests. The resulting dom0 policy line is in [logs/policy79-after-grant.txt](logs/policy79-after-grant.txt).

In the logs, the server, the client with the grant and the client without one have lab names that end in `sfsrv`, `sfcli` and `sfcli2`.

## Environment

- Host: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, qubes-core-dom0 4.3.53-1.fc41 and qubes-core-qrexec 4.3.15-1.fc41. Xen dom0 without KSM, and nothing here depends on timing or memory.
- Qubes: throwaway AppVMs on `fedora-44-xfce` (kernel 6.18.64-1.fc41), with no network: the server, the client with the grant and a client without a grant.
- Upstream: `https://github.com/Rudd-O/qubes-shared-folders`, `master` at `0a2fd6075a7d278feca9c154653ee37b5f37b198`. The patched build adds `patch/0001-ConnectToFolder-refuse-paths-that-go-through-a-symli.patch`. The p9 packaging comes from `Rudd-O/p9-fedora-packaging` `1cce6cd` and `Rudd-O/p9_wire_format_derive-fedora-packaging` `f4c8684`.
- Packages: built as `doc/building-from-source.md` describes, with the p9 source RPMs first, then `make srpm` and a rebuild of `qubes-shared-folders.spec`. `rpmbuild` ran in clean `fedora:41` and `fedora:44` containers instead of mock ([logs/sf-build.sh](logs/sf-build.sh)). `%check` ran `make test`, with 7 passed in every build. dom0 got `qubes-shared-folders-dom0-0.5.1-1.fc41.noarch` from `master`, and the qubes got `qubes-shared-folders-0.5.1-1.fc44.x86_64`, from `master` and patched. The sha256 are in [logs/rpm-sha256.txt](logs/rpm-sha256.txt).

The dom0 package was installed with `rpm -ivh` inside the test lock of the host and removed afterwards. Its policy files, its `policy.db` directory and the `.rpmsave` file were removed too ([logs/dom0-install.log](logs/dom0-install.log), [logs/dom0-remove.log](logs/dom0-remove.log)). The qube package went into the non-persistent root of the three qubes. Between runs, the server got the patched package. The installed `ruddo.ConnectToFolder` has the `cd -P` check ([logs/qube-pkg-patched.log](logs/qube-pkg-patched.log)).

## Notes

- Requesting the renamed symlink itself, `/home/user/shared/proj` while `proj -> ~/outside`, failed on `master` too, with the kernel message `mount: /mnt/y: bad option` ([logs/steps-stock-attempt2.log](logs/steps-stock-attempt2.log)). Only a folder below the renamed symlink got through.
- The first attempt ([logs/steps-stock-attempt1-hung.log](logs/steps-stock-attempt1-hung.log)) hung, because the helper of the mount kept the output pipe of `qvm-run` open. Later runs redirect the output of the mount command to a file.
- The race of 400 reconnects between a rename and the attach, from an earlier harness run, was not repeated here.
- The three qubes were removed after the run.

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
