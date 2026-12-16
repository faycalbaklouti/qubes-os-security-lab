# FACTS: rustybird/qubes-split-dm-crypt#6 (existing issue, body rewritten in place; title kept: "qvm-block-split: a failed unlock leaves the device and header disposables running [bug:low]")

Kind: bug, priority low. No security claim, no security-grounds paragraph.
Audience: rustybird (the author and only maintainer). Repository issues are short plain prose; no templates.

- What the user sees: when `qvm-block-split attach` fails during the unlock (for example with a wrong key file), the command exits with an error but both disposables it started keep running.
- What stays behind: the header disposable still holds the LUKS header and a copy of the (wrong) key file in `/run/split-dm-crypt/` (`header+` and a 13-byte `keyfile` in the run), although the README calls the header DisposableVM short-lived ("(short-lived) offline header DisposableVM": https://github.com/rustybird/qubes-split-dm-crypt/blob/cd18d4232742de016c8f4bd89a6171192b247479/README.md?plain=1#L16-L17 ); the encrypted device stays attached read-write to the device disposable.
- And: `qvm-block-split detach` on the same device fails with "could not find dm device in dm-device-disp7245" and leaves both running, so the user has to find and `qvm-kill` both `dm-*-disp*` qubes by hand.
- Who hits it and when: a user whose attach fails at the unlock. The test covered a wrong key file, not a mistyped passphrase or Ctrl-C.
- Steps (dom0, source qube `src-vm` exposing a LUKS2 device `loop0`):
```
qvm-block-split attach --key-file=/root/wrong.key src-vm:loop0
qvm-ls --running | grep '^dm-'
qvm-block-split detach src-vm:loop0
```
- Expected: after the failed attach no `dm-*` disposable is left running (as after a successful attach plus detach, which in the same setup leaves none running).
- Actual: state it in prose in the visible text; put these decisive lines (verbatim from the raw log, in run order) in ONE fold:
```
$ qvm-block-split attach --key-file=/root/wrong.key src-vm:loop0
...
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
- Cause (from the source, main cd18d42): `header_disp()` runs `qvm-kill "$HEADER_DISP"` only after `"$@"` returns, and with `set -e` a failing step in `open` exits before that; nothing stops the device disposable on that path either: https://github.com/rustybird/qubes-split-dm-crypt/blob/cd18d4232742de016c8f4bd89a6171192b247479/dom0/bin/qvm-block-split#L111-L118 . `double_detach()` exits at `find_dm_dev` before it reaches `qvm-block detach` and `qvm-kill`, so it can't handle a device disposable that has no mapping: https://github.com/rustybird/qubes-split-dm-crypt/blob/cd18d4232742de016c8f4bd89a6171192b247479/dom0/bin/qvm-block-split#L210-L238
- Wanted behaviour (one sentence; no implementation prescribed, no patch from us): a failed attach should release the device and stop both disposables, and `detach` should be able to clean up after such a half-done attach.
- Workaround: run `qvm-kill` on the device and header disposables named in the failed attach output.
- Affected: main at cd18d42 (still the head on 16 Dec 2026).
- Where it ran (one clause): Qubes OS 4.3.2 test install, `vm/` part installed under `/usr/local` in a Fedora 44 disposable template.
- Proof page with run script and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/714d2dbd0b3e6f7779bdd43cdb80812e223c4570/proofs/rustybird__qubes-split-dm-crypt__cleanup-and-detach/README.md
- Last line, exactly: Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
