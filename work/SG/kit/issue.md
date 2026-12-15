Title: git: clone, pull and push hang on clients where /bin/sh is bash (Fedora)

On a client qube whose `/bin/sh` is bash, which includes every Fedora template, `git clone`, `git pull` and `git push` through sys-git usually hang or fail. Debian clients (dash) work.

The cause is the logging line in `git/git-qrexec`:

```sh
( echo $GIT_EXT_SERVICE $2 $3; exec cat)| tee -a  /home/user/log > /home/user/log2 &
```

With job control off, POSIX gives a background command `/dev/null` as stdin. dash does that. bash doesn't for this pipeline, so this `cat` and the `cat` on the next line both read git's stdin, and whatever the first one gets never reaches `qrexec-client-vm`. During a hung clone, `~/log2` holds git's request lines:

```
$ cat ~/log2
git-upload-pack 3 small
00a2want 0e1bb9773e919207cd217304500a25add98b32c1 multi_ack_detailed side-band-64k thin-pack no-progress ofs-delta deepen-since deepen-not agent=git/2.56.1-Linux
0032want 0e1bb9773e919207cd217304500a25add98b32c1
00000009done
```

Shell-only reproducer (no Qubes needed). Every run should print 108896:

```sh
seq 1 20000 > in.txt
for i in 1 2 3 4 5; do bash -c '( echo x; exec cat) | tee /tmp/l > /dev/null & (echo x; exec cat) | wc -c' < in.txt; done
```

bash 5.3.9 printed `108896 2 108896 108896 2`. With `dash -c` every run prints 108896.

On Qubes OS 4.3.2 with `git.install` in a `debian-13-xfce` server and `git.install_client` in a stock `fedora-44-xfce` client (main `963a992`), the Fedora client got 2 of 30 clones and 0 of 5 pushes through. The other clones hung, and the pushes failed with `fatal: the remote end hung up unexpectedly` or `unpacker error`. A Debian 13 client got every operation through. I tested the same logging line in containers with bash 5.2.15, 5.2.37, 5.3.0 and 5.3.9, with and without `--posix`, and every one of them loses data.

The full record (commands, versions, logs) is here: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1e962be50bee3cad66823695f76baa5c30553251/proofs/unman__shaker__git-qrexec-stdin/README.md

I'll open a one-line PR that adds `</dev/null` to the logging pipeline.

Written with AI assistance.
