Clone, pull and push through sys-git can hang or fail on Fedora client qubes. The same happens on any client whose `/bin/sh` is bash. Clients on Debian templates, where `/bin/sh` is dash, work.

`git-qrexec` logs the request line with a background pipeline. On the next line it forwards git's input to `qrexec-client-vm`. The logging pipeline also runs `exec cat`, which reads input too. Under dash, I saw it read `/dev/null`. Under bash, it reads the same input as the forwarding line, so part of the data meant for sys-git ends up in `~/log2`.

Drop the `cat` from the logging line. The line then logs only the request line, such as `git-upload-pack 3 big`. That is what it already logs under dash, so Debian clients see no change. `~/log` still gets one line per call.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 on bare metal, with `git.install` on a server qube on debian-13-xfce and `git.install_client` on two clients: a stock fedora-44-xfce one and a debian-13-xfce one. On main, every one of the Fedora client's 15 clones and pushes hung or failed, the README's `git pull` hung too, and only 4 of 30 repeated clones worked. With this PR, the Fedora client completed all 16 operations and 30 of 30 repeated clones, and the Debian client passed all 16 on main, with this PR, and with this PR reverted. I didn't test the `ask` dialog, a qube created by `git.create` and named sys-git, or Fedora 43 and Whonix clients. Full logs and scripts are on the proof page: PROOF_URL

</details>

<details><summary>Commands (each under timeout 60, 5 times each)</summary>

```
git clone -q "ext::git-qrexec SERVER 3 big" big$i
git clone -q "ext::git-qrexec SERVER 3 small" small$i
git push -q sg "master:refs/heads/$L-$i"
git init -q -b master && git remote add sg 'ext::git-qrexec SERVER 3 small' && git pull -q sg master
```

</details>

<details><summary>Before (main), Fedora 44 client</summary>

```
client fedora-client: /bin/sh -> /usr/bin/bash (5.3.9(1)-release), git version 2.56.1
07:20:52 clone big #1           rc=124  60.0s  ~/log2=247 bytes HUNG(timeout 60s)
07:25:57 clone small #1         rc=124  60.0s  ~/log2=249 bytes HUNG(timeout 60s)
07:30:02 push 4MB #1            rc=128   0.1s  ~/log2=3805092 bytes
      | fatal: the remote end hung up unexpectedly
07:31:10 readme pull small      rc=124  60.0s  ~/log2=199 bytes HUNG(timeout 60s)
30 clones of big (timeout 15s each): 4 succeeded (git fsck clean)
```

</details>

<details><summary>After (this PR), Fedora 44 client</summary>

```
client fedora-client: /bin/sh -> /usr/bin/bash (5.3.9(1)-release), git version 2.56.1
07:38:23 clone big #1           rc=0     0.3s  ~/log2=22 bytes
07:38:24 clone small #1         rc=0     0.0s  ~/log2=24 bytes
07:38:24 push 4MB #1            rc=0     0.2s  ~/log2=24 bytes
07:38:26 readme pull small      rc=0     0.0s  ~/log2=24 bytes
30 clones of big (timeout 15s each): 30 succeeded (git fsck clean)
~/log after the loop: 30 lines, 660 bytes, 30 of them the request line 'git-upload-pack 3 big'
```

</details>

<details><summary>This PR reverted, Fedora 44 client</summary>

```
07:40:02 clone big #1           rc=124  60.0s  ~/log2=247 bytes HUNG(timeout 60s)
07:48:12 push 4MB #1            rc=128   0.1s  ~/log2=3805096 bytes
30 clones of big (timeout 15s each): 0 succeeded (git fsck clean)
```

</details>

<details><summary>Debian 13 client (dash), all three versions</summary>

```
=== [stock] client debian-client  07:31:13 UTC
client debian-client: /bin/sh -> /usr/bin/dash (not bash), git version 2.47.3
07:31:16 readme pull small      rc=0     0.0s  ~/log2=24 bytes
=== [fixed] client debian-client  07:38:27 UTC
07:38:29 readme pull small      rc=0     0.0s  ~/log2=24 bytes
=== [reverted] client debian-client  07:48:22 UTC
07:48:25 readme pull small      rc=0     0.0s  ~/log2=24 bytes
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch and this description, and ran the tests on Qubes OS 4.3.2, and no step was checked by hand.
