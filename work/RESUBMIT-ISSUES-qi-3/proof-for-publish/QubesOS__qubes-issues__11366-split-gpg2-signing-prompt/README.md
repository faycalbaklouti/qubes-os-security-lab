# QubesOS/qubes-issues#11366: split-gpg2 returns a signature for a decryption request, without the signing prompt

This is the record of two runs of the steps in [QubesOS/qubes-issues#11366](https://github.com/QubesOS/qubes-issues/issues/11366) on Qubes OS 4.3.2 with `split-gpg2` 1.1.16-1 from the Qubes repository, on 14 Dec 2026.

## Result

The server qube held an RSA key with separate signing and encryption subkeys. It was set to ask before signing and to decrypt without asking. A client qube sent two requests for the signing subkey over qrexec.

| Request from the client qube | Reply | Prompt in the server |
|---|---|---|
| 1: sign (`SIGKEY`, `SETHASH`, `PKSIGN`) | `ERR 67109888 Command filtered by split-gpg2.` | asked, answered no |
| 2: decrypt (`SETKEY`, `PKDECRYPT`) with a padded SHA-256 digest as the ciphertext | 256 bytes that are a valid PKCS#1 v1.5 signature by the signing subkey | none, only the notice `command PKDECRYPT automatically allowed` |

So the client got a signature through the decryption request after the server had refused the same key for signing.

## What ran

- `steps.sh` runs in dom0. It creates the two qubes, installs `split-gpg2` in the server, sets the policy, runs the other two scripts and removes everything at the end.
- `server-setup.sh` runs in the server qube. It creates the test key, writes the configuration and puts stand-ins for `zenity` and `notify-send` in `/usr/local/bin`. The stand-ins write each prompt to `prompts.log`, and the one for `zenity` answers no. The test qubes have no display, so real prompts could not be shown.
- `probe.py` runs in the client qube. It speaks the Assuan protocol to `qrexec-client-vm gpg-server qubes.Gpg2`, which is the path that `gpg` uses through split-gpg2. For request 2 it checks the reply with the public key of the signing subkey.
- `run.log` is the complete output of the second run, written by `steps.sh`. `run-first-buffered.log` is the first run, with the same result. There the probe's own output was buffered, so the server's error output appears before it.

The test system runs Qubes OS in a virtual machine. Qubes need five settings to start there: no GUI qube, less memory, a longer qrexec timeout and two kernel options. `steps.sh` sets them after each `qvm-create`. The last two commands count leftover qubes and policy files. Each prints 0, and `grep -c` then exits with status 1, which the log shows as `[rc=1]`.

## Environment

- Qubes OS 4.3.2 (R4.3), `qubes-core-dom0` 4.3.53-1, `qubes-core-qrexec-dom0` 4.3.15-1.
- Both qubes: Fedora 44, `split-gpg2` 1.1.16-1 installed with `dnf` in the server qube, GnuPG 2.4.9.
- KSM (kernel samepage merging of memory) was off in dom0 and on in the host that runs the virtual machine. This result doesn't depend on memory sharing or timing.

## Not covered

- The default setting, where the server asks before every request.
- Keys other than RSA, and one RSA key used for both signing and encryption.
- Real prompt dialogs.

Models used: testing by Claude Fable 5.2, text by Claude Fable 5.2.
