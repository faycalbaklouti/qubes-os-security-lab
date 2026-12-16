If unlocking fails during attach, Split dm-crypt exits with an error but leaves both disposables running. The header disposable still holds the LUKS header and a copy of the key file in `/run/split-dm-crypt/`, although the README calls it [short-lived](https://github.com/rustybird/qubes-split-dm-crypt/blob/cd18d4232742de016c8f4bd89a6171192b247479/README.md?plain=1#L16-L17). The encrypted device also stays attached read-write to the device disposable. A later `qvm-block-split detach` on the same device fails with "could not find dm device" and leaves both running. 

I reproduced this on Qubes OS 4.3.2 with main at cd18d42 and `vm/` installed under `/usr/local` in a Fedora 44 disposable template. In dom0, with a source qube `src-vm` exposing a LUKS2 device `loop0`:

```
qvm-block-split attach --key-file=/root/wrong.key src-vm:loop0
qvm-ls --running | grep '^dm-'
qvm-block-split detach src-vm:loop0
```

I expected both disposables to stop, as they did after a successful attach and detach in the same setup. 

 `header_disp()` stops the header disposable after the attach steps return, but a failed unlock makes `set -e` exit the script first ([qvm-block-split#L111-L118](https://github.com/rustybird/qubes-split-dm-crypt/blob/cd18d4232742de016c8f4bd89a6171192b247479/dom0/bin/qvm-block-split#L111-L118)). Nothing stops the device disposable on that path either. Without a dm device, `double_detach()` exits before detaching the device or stopping the disposable ([qvm-block-split#L210-L238](https://github.com/rustybird/qubes-split-dm-crypt/blob/cd18d4232742de016c8f4bd89a6171192b247479/dom0/bin/qvm-block-split#L210-L238)).

A failed attach should release the device and stop both disposables. `detach` should also handle an incomplete attach. Until then, running `qvm-kill` on the device and header disposables named in the failed attach output works.

I tested a wrong key file only, not a mistyped passphrase or Ctrl-C. Run script and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/714d2dbd0b3e6f7779bdd43cdb80812e223c4570/proofs/rustybird__qubes-split-dm-crypt__cleanup-and-detach/README.md

[collapsed: Decisive lines from the log]

Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
