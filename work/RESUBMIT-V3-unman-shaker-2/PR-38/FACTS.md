# FACTS: unman/shaker#38

New title: "Sys-git - fix clone and push hanging on Fedora clients [bug:mid]" (the commit subject plus the tag). Kind
`bug:mid`: no security claim. Reader: unman, the maintainer. He writes short plain issue texts and no PR bodies of his
own. Placement per fact: V visible, T bold Testing and verification fold, F trace fold, P proof page only.

## Symptom and who hits it (V)

- `git clone`, `git pull` and `git push` through sys-git can hang or fail on client qubes whose `/bin/sh` is bash,
  which includes every Fedora template.
- Clients on Debian templates, where `/bin/sh` is dash, work.

## Cause (V)

- `git-qrexec` logs the request line with a background pipeline, `( echo ...; exec cat) | tee -a /home/user/log >
  /home/user/log2 &`, and on the next line forwards git's input to `qrexec-client-vm`.
- The logging pipeline's `exec cat` also reads input. Observed: under dash it reads `/dev/null`. Under bash it reads
  the same input as the forwarding line, so part of the data meant for sys-git ends up in `~/log2`.
- Say only what was observed. Don't state a general shell rule.

## The change (V)

- Drop the `cat` (and the subshell around it) from the logging line: `echo $GIT_EXT_SERVICE $2 $3 | tee -a
  /home/user/log > /home/user/log2 &`.
- The line then logs only the request line, such as `git-upload-pack 3 big`. That is what it already logs under dash,
  so Debian clients see no change. `~/log` still gets one line per call.
- One line in `git/git-qrexec`.

## Verification (T: three to five plain sentences)

- Ran on Qubes OS 4.3.2 on bare metal. The formula's `git.install` state was applied to a server qube on
  `debian-13-xfce`, and `git.install_client` to two clients: stock `fedora-44-xfce` (bash 5.3.9) and `debian-13-xfce`
  (dash). Three versions of `git/`: main, this PR, and this PR reverted.
- Fedora client on main: none of 5 clones of a 9.7 MB repository, 5 clones of a one-file repository or 5 pushes of a
  4 MB commit worked, the README's `git pull` flow hung, and 4 of 30 repeated clones worked. With this PR reverted,
  2 of the 16 operations and 0 of 30 repeated clones worked.
- With this PR all 16 operations worked, and so did 30 of 30 repeated clones (`git fsck` clean). After those 30
  clones `~/log` held 30 lines, all the request line.
- The Debian client passed all 16 operations with all three versions.
- Not tested: the `ask` dialog (the policy used `allow`), a qube created by `git.create` and named `sys-git`, and
  Fedora 43 or Whonix clients.
- Proof page, with all logs and scripts: PROOF_URL

## Decisive lines (F: one plain fold per run, verbatim from `rerun-d516f94/logs/` on the proof page; test qubes renamed by role: `e2e-rv3sg2-fc` -> `fedora-client`, `e2e-rv3sg2-deb` -> `debian-client`)

Commands, from `scripts/client-test.sh` (each under `timeout 60`, 5 times each; remote `ext::git-qrexec SERVER 3 REPO`):

```
git clone -q "ext::git-qrexec SERVER 3 big" big$i
git clone -q "ext::git-qrexec SERVER 3 small" small$i
git push -q sg "master:refs/heads/$L-$i"
git init -q -b master && git remote add sg 'ext::git-qrexec SERVER 3 small' && git pull -q sg master
```

Before (main), Fedora 44 client, `test-stock.log` and `loop-stock.log`:

```
client fedora-client: /bin/sh -> /usr/bin/bash (5.3.9(1)-release), git version 2.56.1
07:20:52 clone big #1           rc=124  60.0s  ~/log2=247 bytes HUNG(timeout 60s)
07:25:57 clone small #1         rc=124  60.0s  ~/log2=249 bytes HUNG(timeout 60s)
07:30:02 push 4MB #1            rc=128   0.1s  ~/log2=3805092 bytes
      | fatal: the remote end hung up unexpectedly
07:31:10 readme pull small      rc=124  60.0s  ~/log2=199 bytes HUNG(timeout 60s)
30 clones of big (timeout 15s each): 4 succeeded (git fsck clean)
```

After (this PR), Fedora 44 client, `test-fixed.log` and `loop-fixed.log`:

```
client fedora-client: /bin/sh -> /usr/bin/bash (5.3.9(1)-release), git version 2.56.1
07:38:23 clone big #1           rc=0     0.3s  ~/log2=22 bytes
07:38:24 clone small #1         rc=0     0.0s  ~/log2=24 bytes
07:38:24 push 4MB #1            rc=0     0.2s  ~/log2=24 bytes
07:38:26 readme pull small      rc=0     0.0s  ~/log2=24 bytes
30 clones of big (timeout 15s each): 30 succeeded (git fsck clean)
~/log after the loop: 30 lines, 660 bytes, 30 of them the request line 'git-upload-pack 3 big'
```

Reverted (this PR reverted, same file as main), Fedora 44 client, `test-reverted.log` and `loop-reverted-rerun.log`:

```
07:40:02 clone big #1           rc=124  60.0s  ~/log2=247 bytes HUNG(timeout 60s)
07:48:12 push 4MB #1            rc=128   0.1s  ~/log2=3805096 bytes
30 clones of big (timeout 15s each): 0 succeeded (git fsck clean)
```

Regression: Debian 13 client (dash), all three versions, `test-*.log` (16 of 16 operations rc=0 in each):

```
=== [stock] client debian-client  07:31:13 UTC
client debian-client: /bin/sh -> /usr/bin/dash (not bash), git version 2.47.3
07:31:16 readme pull small      rc=0     0.0s  ~/log2=24 bytes
=== [fixed] client debian-client  07:38:27 UTC
07:38:29 readme pull small      rc=0     0.0s  ~/log2=24 bytes
=== [reverted] client debian-client  07:48:22 UTC
07:48:25 readme pull small      rc=0     0.0s  ~/log2=24 bytes
```

## Drop (X) or proof page only (P)

- P: the run without Qubes (stdin-three-arms.log), `~/log2` contents during a hung clone, the environment table, the
  first reverted loop that dom0 policy refusals interrupted, the 12 Dec run of the PR's first version.
- X: how the bug was found, the PR's earlier version and history, our #36, lab qube names.

## References and trailer

- No issue exists for this bug, so no `Fixes` or `Related to` line.
- The trailer sentence is added by the lane after the writer, not written by the writer.
