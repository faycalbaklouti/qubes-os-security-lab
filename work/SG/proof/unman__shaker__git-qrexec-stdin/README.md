# unman/shaker sys-git: `git-qrexec` loses git's data on clients whose `/bin/sh` is bash

On a client whose `/bin/sh` is bash (every Fedora template), `git clone`, `git pull` and `git push` through shaker's sys-git usually hang or fail. `git-qrexec` starts its logging pipeline in the background, and under bash that pipeline's `cat` reads part of git's stdin, so those bytes never reach `qrexec-client-vm`. dash gives the background job `/dev/null` as stdin (as POSIX asks when job control is off), so Debian clients work. The one-line fix gives the logging pipeline `</dev/null` explicitly.

Upstream base: `https://github.com/unman/shaker` `main` `963a992539822518245dfb40533f909e33cac51e` (still the head on 12 Dec 2026). The open PR `unman/shaker#36` changes only `git/qubes.Git` (server side) and doesn't touch this line. No existing issue or PR about it.

Patch: [`0001-git-keep-git-qrexec-s-logging-line-off-git-s-stdin.patch`](0001-git-keep-git-qrexec-s-logging-line-off-git-s-stdin.patch)

```diff
-( echo $GIT_EXT_SERVICE $2 $3; exec cat)| tee -a  /home/user/log > /home/user/log2 &
+( echo $GIT_EXT_SERVICE $2 $3; exec cat) </dev/null | tee -a  /home/user/log > /home/user/log2 &
```

## Environment (live, bare metal)

| Component | Version |
|---|---|
| Host | Qubes OS 4.3.2 on bare metal, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xen page sharing off (`sharing_used_memory: 0`; no KSM in dom0) |
| dom0 packages | `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-4.3.15-1.fc41`, `qubes-mgmt-salt-dom0-4.2.4-1.fc41`, `salt-3007.15-2.fc41` |
| Server qube `e2e-sg-git` | AppVM on `debian-13-xfce`, prefs as `git/create.sls` sets them (no netvm, 400/800 MB, 2 vcpus, cups off), `git 2.47.3`; `git.install` applied with `qubesctl` |
| Fedora client `e2e-sg-fc` | AppVM on stock `fedora-44-xfce`, `/bin/sh` -> `bash 5.3.9`, `git-core 2.56.1` (the template has no git; installed from the Fedora 44 RPM); `git.install_client` applied with `qubesctl` |
| Debian client `e2e-sg-deb` | AppVM on `debian-13-xfce`, `/bin/sh` -> `dash`, `git 2.47.3`; `git.install_client` applied with `qubesctl` |
| `git-qrexec` SHA-256 | main: `d5dea509c0dbb99275e592c536ceae9e8111cc11c6aed0f0ff97fc2a0c451be5`; patched: `21437f180087a89e38cc6adedada8a9ca2c32da6fbda1fbf4aa879395fa9a239` |
| Policy | `qubes.Git * <client> @anyvm allow target=e2e-sg-git` (the README rule, with `allow` instead of `ask`) |

Details: `logs/env.log`, `logs/setup.log`, `logs/apply-stock.log`, `logs/apply-fixed.log`.

## How it was run

`scripts/sg.sh` (dom0 driver) and `scripts/client-test.sh` (runs in each client as `user`):

1. Copied shaker's `git/` directory (main, then patched) to `/srv/salt/git` in dom0, as the `3isec-qubes-git` RPM does, and ran the real states: `qubesctl --skip-dom0 --targets=e2e-sg-git state.apply git.install` and `qubesctl --skip-dom0 --targets=e2e-sg-fc,e2e-sg-deb state.apply git.install_client`.
2. In the server: bare repos `big` (5 commits of 20 random 100 kB files, 9.7 MB), `small` (one README) and `push` (empty) under `/home/user/repos` (`logs/repos.log`).
3. In each client, 5 times each, with a 60 s timeout: `git clone ext::git-qrexec e2e-sg-git 3 big`, the same for `small`, and `git push` of a new 4 MB commit into `push` from a repo set up like the README (`git init; git remote add sg 'ext::git-qrexec e2e-sg-git 3 push'`). Then the README's "existing repository" flow on `small` (`git init`, remote, `git pull sg master`). After each run the script prints how many bytes the logging pipeline wrote to `~/log2`.
4. `scripts/loop.sh`: 30 clones of `big` (15 s timeout each), each checked with `git fsck`.
5. `scripts/anatomy.sh`: one clone of `small`, snapshot of the process tree and `~/log2` after 5 s.

## Results

| Client, operation | main (`logs/test-stock.log`, `logs/loop-stock.log`) | patched (`logs/test-fixed.log`, `logs/loop-fixed.log`) |
|---|---|---|
| Fedora 44 (bash): clone `big`, 5 runs | 1 ok, 4 hung | 5 ok, `git fsck` clean |
| Fedora 44 (bash): clone `small`, 5 runs | 1 ok, 4 hung | 5 ok |
| Fedora 44 (bash): push 4 MB, 5 runs | 0 ok (4 `remote end hung up`, 1 `unpacker error`); no refs on the server | 5 ok, all 5 refs on the server |
| Fedora 44 (bash): README flow `git pull sg master` | hung | ok |
| Fedora 44 (bash): 30 clones of `big` | 2 of 30 ok | 30 of 30 ok |
| Debian 13 (dash): all 16 operations above | 16 ok | 16 ok |

What the logging pipeline read from git's stdin during a hung clone on main (`logs/anatomy-stock.log`). These are git's `want`/`done` lines, which `qrexec-client-vm` never got:

```
$ cat ~/log2     # what the logging pipeline read from git's stdin
git-upload-pack 3 small
00a2want 0e1bb9773e919207cd217304500a25add98b32c1 multi_ack_detailed side-band-64k thin-pack no-progress ofs-delta deepen-since deepen-not agent=git/2.56.1-Linux
0032want 0e1bb9773e919207cd217304500a25add98b32c1
00000009done
```

With the patch (`logs/anatomy-fixed.log`) `~/log2` holds only the request line `git-upload-pack 3 small` and the clone finishes. On main, a failed 4 MB push leaves 3,739,577 bytes of git's pack in `~/log2` (`logs/test-stock.log`), and `~/log` grows by the same amount each time.

The log keeps working: after 30 patched clones `~/log` has exactly 30 lines, all `git-upload-pack 3 big` (`logs/loop-fixed.log`), which is what the Debian client logs on main too.

## Container matrix (supporting, not live)

`container-matrix/run.sh` runs the logging line plus the forwarding line from `git-qrexec`, with `wc -c` in place of `qrexec-client-vm`, 20 times per shell, on 108,917 bytes of input (`container-matrix/matrix.log`). Podman on the AWS lab host, `--network none`.

| Image | `/bin/sh` | main: runs that got every byte (`/bin/sh` / `bash` / `bash --posix` / `dash`) | patched |
|---|---|---|---|
| Fedora 42 | bash 5.2.37 | 2 / 5 / 4 / - of 20 | 20 of 20 for every shell |
| Fedora 43 | bash 5.3.0 | 2 / 1 / 5 / - of 20 | 20 of 20 for every shell |
| Fedora 44 | bash 5.3.9 | 3 / 1 / 0 / - of 20 | 20 of 20 for every shell |
| Debian 12 | dash (bash 5.2.15) | 20 / 2 / 2 / 20 of 20 | 20 of 20 for every shell |
| Debian 13 | dash (bash 5.2.37) | 20 / 2 / 5 / 20 of 20 | 20 of 20 for every shell |

On main, the runs that lost data passed on only 23 to 106,519 of the 108,917 bytes. So it isn't tied to one bash release: any bash, including `bash --posix`, loses data, and dash never does.

## What was not covered

- The qube was named `e2e-sg-git`, not `sys-git`, and was created with the same prefs as `git/create.sls` instead of by running `git.create` (which also prepends a global rule to `30-user.policy` on the host). Because `add-remote` hard-codes `sys-git`, the client remotes were written by hand in the same format `add-remote` uses: `ext::git-qrexec <qube> 3 <repo>`.
- The policy used `allow` instead of the README's `ask`, so no confirmation dialog was clicked.
- No Fedora 43 or Whonix client, and no client with a network connection. Only the client side changes; `qubes.Git` in the server was main's in every run.
- Other test runs on the same host restarted qubesd twice during this run. Those interrupted logs are kept in `logs/supporting/` (`test-stock-qubesd-down.log`, `test-stock-run2-qubesd-restart.log`) and are not counted. `logs/supporting/test-stock-run1.log` is an earlier full run on main with the same Fedora result (0 of 5 big clones, 1 of 5 small clones, 0 of 5 pushes); its `fsck` column is wrong (a harness bug, `git fsck -q` isn't a valid option), which was fixed before the counted runs. `logs/supporting/loop-fixed-t60.log` is the patched loop with a 60 s timeout (30 of 30).
- All test qubes, `/srv/salt/git` and the policy file were removed afterwards.
