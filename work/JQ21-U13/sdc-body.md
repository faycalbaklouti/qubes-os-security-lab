When `qvm-block-split attach` fails during the unlock (for example with a wrong key file), the script exits but leaves both disposables running. The header disposable keeps the LUKS header and the copied key file in `/run/split-dm-crypt/`, although the README describes it as short-lived, and the encrypted device stays attached read-write to the device disposable. `qvm-block-split detach` can't clean this up, so the user has to find and `qvm-kill` both `dm-*-disp*` qubes by hand.

Steps (Qubes OS 4.3.2, `main` at cd18d42, source qube with a LUKS2 loop device):

```
qvm-block-split attach --key-file=/root/wrong.key src-vm:loop0
qvm-ls --running | grep '^dm-'
qvm-block-split detach src-vm:loop0
```

Observed:

```
No key available with this passphrase.
split-dm-crypt.Map: error: did not receive acceptable cipher/key/offset/sector_size
exit status: 1
dm-device-disp7245|DispVM|Running
dm-header-disp3614|DispVM|Running
$ qvm-run -p -u root dm-header-disp3614 'ls -l /run/split-dm-crypt/'
-rw------- 27262976 Dec 12 20:50 header+
-rw-------       13 Dec 12 20:50 keyfile
$ qvm-block-split detach src-vm:loop0
qvm-block-split: error: could not find dm device in dm-device-disp7245
exit status: 1
```

In the same setup, an attach with the right key file followed by `detach` works and leaves no `dm-*` qubes running.

From the source: `header_disp()` runs `qvm-kill "$HEADER_DISP"` only after `"$@"` returns, and with `set -e` a failing step in `open` exits before that; nothing stops `DEV_DISP` on that path either. `double_detach()` exits at `find_dm_dev` before it reaches `qvm-block detach` and `qvm-kill`, so it can't handle a device disposable that has no mapping. An `EXIT` trap in the attach path that kills `HEADER_DISP` (and `DEV_DISP` until the attach has succeeded), plus letting `detach` skip the unmap step when there is no `dm-*` device, would cover both. I haven't written a patch, since you may prefer a different structure.

Tested in a nested Qubes OS 4.3.2 lab (qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36), with the `vm/` part installed under `/usr/local` in a Fedora 44 disposable template. Only the wrong-key-file case was run; I didn't try a mistyped passphrase or Ctrl-C at the prompt. Proof and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4d7914ce43197ac4257ba45940d5f390ad83c14e/proofs/rustybird__qubes-split-dm-crypt__cleanup-and-detach/README.md

<details>
<summary>Full trace: working attach/detach, then the failed attach and detach</summary>

```text
=== dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a; qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch ; qvm-block-split sha256 5e31e7b94dd13f3c (rustybird/qubes-split-dm-crypt cd18d423); Sat Dec 12 08:43:07 PM UTC 2026
--- sanity: correct key file attaches and detaches cleanly
$ qvm-block-split attach --key-file=/root/right.key src-vm:loop0
qvm-block-split: launching dm-device-disp1292
qvm-block-split: in dm-device-disp1292: disabling block device content parsing
qvm-block-split: attaching src-vm:loop0 to dm-device-disp1292
qvm-block-split: in dm-device-disp1292: checking device content is unparsed
qvm-block-split: launching dm-header-disp2893
qvm-block-split: sending header from dm-device-disp1292 to dm-header-disp2893
qvm-block-split: sending key file from dom0 to dm-header-disp2893
qvm-block-split: sending key from dm-header-disp2893 to dm-device-disp1292
qvm-block-split: in dm-device-disp1292: checking dm device content is unparsed
qvm-block-split: stopping dm-header-disp2893
qvm-block-split: launching dm-destination-disp5005
qvm-block-split: attaching dm-device-disp1292:dm-0 to dm-destination-disp5005
qvm-block-split: done
exit status: 0
dm-destination-disp5005|DispVM|Running
dm-device-disp1292|DispVM|Running
$ qvm-block-split detach src-vm:loop0
qvm-block-split: detaching dm-device-disp1292:dm-0 from dm-destination-disp5005
qvm-block-split: in dm-device-disp1292: unmapping
qvm-block-split: detaching src-vm:loop0 from dm-device-disp1292
qvm-block-split: stopping dm-device-disp1292
qvm-block-split: done
exit status: 0
running dm-* qubes after detach: 0
--- abort: wrong key file
$ qvm-block-split attach --key-file=/root/wrong.key src-vm:loop0
qvm-block-split: launching dm-device-disp7245
qvm-block-split: in dm-device-disp7245: disabling block device content parsing
qvm-block-split: attaching src-vm:loop0 to dm-device-disp7245
qvm-block-split: in dm-device-disp7245: checking device content is unparsed
qvm-block-split: launching dm-header-disp3614
qvm-block-split: sending header from dm-device-disp7245 to dm-header-disp3614
qvm-block-split: sending key file from dom0 to dm-header-disp3614
qvm-block-split: sending key from dm-header-disp3614 to dm-device-disp7245
No key available with this passphrase.
split-dm-crypt.Map: error: did not receive acceptable cipher/key/offset/sector_size
exit status: 1
$ qvm-ls --running | grep dm-
dm-device-disp7245|DispVM|Running
dm-header-disp3614|DispVM|Running
$ qvm-run -p -u root dm-header-disp3614 'ls -l /run/split-dm-crypt/'
-rw------- 27262976 Dec 12 20:50 header+
-rw-------       13 Dec 12 20:50 keyfile
$ qvm-block list src-vm
src-vm:loop0  Block_Storage: hosted by src-vm /root/disk.img  dm-device-disp7245 (attached: read-only=no, frontend-dev=xvds)
$ qvm-block-split detach src-vm:loop0
qvm-block-split: error: could not find dm device in dm-device-disp7245
exit status: 1
$ qvm-ls --running | grep dm-   # after detach
dm-device-disp7245|DispVM|Running
dm-header-disp3614|DispVM|Running
```

</details>

Written with AI assistance.
