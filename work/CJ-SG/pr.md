On client qubes whose `/bin/sh` is bash, which includes every Fedora template, `git clone`, `git pull` and `git push` through sys-git usually hang or fail. Debian clients (dash) work. This PR adds `</dev/null` to the background logging line in `git/git-qrexec`:

```sh
( echo $GIT_EXT_SERVICE $2 $3; exec cat)| tee -a  /home/user/log > /home/user/log2 &
```

With job control off, POSIX gives a background command `/dev/null` as stdin. dash does that, but bash doesn't for this pipeline. So this `cat` and the `cat` on the next line both read git's stdin, and whatever the logging one gets never reaches `qrexec-client-vm`. During a hung clone on Fedora, `~/log2` should hold only the request line, but it holds git's request:

```
git-upload-pack 3 small
00a2want 0e1bb9773e919207cd217304500a25add98b32c1 multi_ack_detailed side-band-64k thin-pack no-progress ofs-delta deepen-since deepen-not agent=git/2.56.1-Linux
0032want 0e1bb9773e919207cd217304500a25add98b32c1
00000009done
```

Tested on Qubes OS 4.3.2 (bare metal): `git.install` applied with `qubesctl` in a `debian-13-xfce` server, `git.install_client` in a stock `fedora-44-xfce` client (bash 5.3.9) and a `debian-13-xfce` client (dash).

| Fedora 44 client | main `963a992` | this PR |
|---|---|---|
| `git clone` of a 9.7 MB repo, 30 times | 2 ok, 28 failed | 30 ok, `git fsck` clean |
| `git clone` of a one-file repo, 5 times | 1 ok, 4 hung | 5 ok |
| `git push` of a 4 MB commit, 5 times | 0 ok, nothing reached the server | 5 ok, all refs on the server |
| README flow: `git init`, remote, `git pull sg master` | hung | ok |

The Debian client passed all 16 operations on both. With the patch, `~/log` still gets one request line per call (`git-upload-pack 3 big`), as on Debian today.

To see it without Qubes, every run below should print 108896. bash 5.3.9 printed `108896 2 108896 108896 2`; with `dash -c` every run prints 108896.

```sh
seq 1 20000 > in.txt
for i in 1 2 3 4 5; do bash -c '( echo x; exec cat) | tee /tmp/l > /dev/null & (echo x; exec cat) | wc -c' < in.txt; done
```

Not tested: the `ask` confirmation dialog (the policy used `allow`), a qube actually named `sys-git` created by `git.create` (the server was a throwaway qube with the same prefs, and the remotes used the `ext::git-qrexec <qube> 3 <repo>` format that `add-remote` writes), and Fedora 43 or Whonix client qubes (Fedora 43 was only run in a container, see below). This is the separate problem mentioned in #36; the two PRs change different files.

Full record with all logs and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1e962be50bee3cad66823695f76baa5c30553251/proofs/unman__shaker__git-qrexec-stdin/README.md

<details><summary>Before (main): Fedora 44 client, bash 5.3.9</summary>

```
=== [stock] client e2e-sg-fc  12:59:23 UTC
client e2e-sg-fc: /bin/sh -> /usr/bin/bash (5.3.9(1)-release), git version 2.56.1
git-qrexec sha256 d5dea509c0dbb992
13:00:23 clone big #1           rc=124  60.0s  ~/log2=247 bytes HUNG(timeout 60s)
13:01:24 clone big #2           rc=124  60.0s  ~/log2=247 bytes HUNG(timeout 60s)
13:02:25 clone big #3           rc=124  60.0s  ~/log2=247 bytes HUNG(timeout 60s)
13:02:26 clone big #4           rc=0     0.2s  ~/log2=22 bytes
      ok: cd45ee3, 101 files, git fsck rc=0
13:03:27 clone big #5           rc=124  60.0s  ~/log2=247 bytes HUNG(timeout 60s)
13:03:28 clone small #1         rc=0     0.0s  ~/log2=24 bytes
      ok: small
13:04:28 clone small #2         rc=124  60.0s  ~/log2=249 bytes HUNG(timeout 60s)
13:05:29 clone small #3         rc=124  60.0s  ~/log2=249 bytes HUNG(timeout 60s)
13:06:30 clone small #4         rc=124  60.0s  ~/log2=249 bytes HUNG(timeout 60s)
13:07:31 clone small #5         rc=124  60.0s  ~/log2=249 bytes HUNG(timeout 60s)
13:07:32 push 4MB #1            rc=128   0.1s  ~/log2=3739577 bytes
      | send-pack: unexpected disconnect while reading sideband packet
      | fatal: the remote end hung up unexpectedly
13:07:33 push 4MB #2            rc=128   0.2s  ~/log2=7872053 bytes
      | send-pack: unexpected disconnect while reading sideband packet
      | fatal: the remote end hung up unexpectedly
13:07:35 push 4MB #3            rc=128   0.3s  ~/log2=11742437 bytes
      | send-pack: unexpected disconnect while reading sideband packet
      | fatal: the remote end hung up unexpectedly
13:07:37 push 4MB #4            rc=128   0.9s  ~/log2=15612818 bytes
      | send-pack: unexpected disconnect while reading sideband packet
      | fatal: the remote end hung up unexpectedly
13:07:39 push 4MB #5            rc=1     0.9s  ~/log2=19614040 bytes
      |  ! [remote rejected] master -> stock-fc-5 (unpacker error)
      | error: failed to push some refs to 'ext::git-qrexec e2e-sg-git 3 push'
13:08:40 readme pull small      rc=124  60.0s  ~/log2=199 bytes HUNG(timeout 60s)
=== [stock] server view of pushes from e2e-sg-fc
+ [e2e-sg-git] git -C ~/repos/push for-each-ref --format='%(refname:short) %(objectname:short)' refs/heads/stock-fc-*
  (rc=0)

=== [stock] e2e-sg-fc 13:14:12 UTC
30 clones of big (timeout 15s each): 2 succeeded (git fsck clean)
~/log after the loop: 112 lines, 6942 bytes, 29 of them the request line 'git-upload-pack 3 big'
```
</details>

<details><summary>After (this PR): Fedora 44 client, bash 5.3.9</summary>

```
=== [fixed] client e2e-sg-fc  13:12:34 UTC
client e2e-sg-fc: /bin/sh -> /usr/bin/bash (5.3.9(1)-release), git version 2.56.1
git-qrexec sha256 21437f180087a89e
13:12:34 clone big #1           rc=0     0.2s  ~/log2=22 bytes
      ok: cd45ee3, 101 files, git fsck rc=0
13:12:34 clone big #2           rc=0     0.1s  ~/log2=22 bytes
      ok: cd45ee3, 101 files, git fsck rc=0
13:12:35 clone big #3           rc=0     0.1s  ~/log2=22 bytes
      ok: cd45ee3, 101 files, git fsck rc=0
13:12:35 clone big #4           rc=0     0.1s  ~/log2=22 bytes
      ok: cd45ee3, 101 files, git fsck rc=0
13:12:35 clone big #5           rc=0     0.1s  ~/log2=22 bytes
      ok: cd45ee3, 101 files, git fsck rc=0
13:12:35 clone small #1         rc=0     0.0s  ~/log2=24 bytes
      ok: small
13:12:35 clone small #2         rc=0     0.0s  ~/log2=24 bytes
      ok: small
13:12:35 clone small #3         rc=0     0.1s  ~/log2=24 bytes
      ok: small
13:12:35 clone small #4         rc=0     0.1s  ~/log2=24 bytes
      ok: small
13:12:35 clone small #5         rc=0     0.1s  ~/log2=24 bytes
      ok: small
13:12:36 push 4MB #1            rc=0     0.3s  ~/log2=24 bytes
      ok: pushed 977f239
13:12:36 push 4MB #2            rc=0     0.4s  ~/log2=24 bytes
      ok: pushed 39a7d86
13:12:37 push 4MB #3            rc=0     0.2s  ~/log2=24 bytes
      ok: pushed 2ea03d9
13:12:37 push 4MB #4            rc=0     0.2s  ~/log2=24 bytes
      ok: pushed 673bace
13:12:37 push 4MB #5            rc=0     0.2s  ~/log2=24 bytes
      ok: pushed bc19e05
13:12:37 readme pull small      rc=0     0.0s  ~/log2=24 bytes
      ok: small
=== [fixed] server view of pushes from e2e-sg-fc
+ [e2e-sg-git] git -C ~/repos/push for-each-ref --format='%(refname:short) %(objectname:short)' refs/heads/fixed-fc-*
fixed-fc-1 977f239
fixed-fc-2 39a7d86
fixed-fc-3 2ea03d9
fixed-fc-4 673bace
fixed-fc-5 bc19e05
  (rc=0)

=== [fixed] e2e-sg-fc 13:21:51 UTC
30 clones of big (timeout 15s each): 30 succeeded (git fsck clean)
~/log after the loop: 30 lines, 660 bytes, 30 of them the request line 'git-upload-pack 3 big'
```

The Debian 13 (dash) client passed all 16 operations on main and with this PR: `logs/test-stock.log` and `logs/test-fixed.log` in the record.
</details>

<details><summary>Same logging line in containers: bash loses data on every version, dash never does</summary>

`git-qrexec`'s two lines, with `wc -c` in place of `qrexec-client-vm`, run 20 times per shell on 108,917 bytes of input. The table shows how many runs got every byte.

| Image | `/bin/sh` | main: `/bin/sh` / `bash` / `bash --posix` / `dash` | this PR |
|---|---|---|---|
| Fedora 42 | bash 5.2.37 | 2 / 5 / 4 / - | 20 of 20 for every shell |
| Fedora 43 | bash 5.3.0 | 2 / 1 / 5 / - | 20 of 20 for every shell |
| Fedora 44 | bash 5.3.9 | 3 / 1 / 0 / - | 20 of 20 for every shell |
| Debian 12 | dash (bash 5.2.15) | 20 / 2 / 2 / 20 | 20 of 20 for every shell |
| Debian 13 | dash (bash 5.2.37) | 20 / 2 / 5 / 20 | 20 of 20 for every shell |

Script and raw output: `container-matrix/` in the record.
</details>

Written with AI assistance.
