Title: qvm-block-split: aborted unlock leaks header/device DispVMs (with keyfile in RAM), and detach does not verify DispVM or handle unmapped device DispVMs [bug:low]

Two issues in `dom0/bin/qvm-block-split` (`cd18d4232742`):

1. **Aborted `attach` or header operations leave `HEADER_DISP` and `DEV_DISP` running.**
   In `header_disp()` (`dom0/bin/qvm-block-split:111-118`), `qvm-kill "$HEADER_DISP"` only runs after `"$@"` returns 0. Because `set -e` is active, a wrong passphrase, `Ctrl-C`, or a failed `CheckDeviceUnparsed` exits immediately after `transfer_keyfile` has copied `--key-file` into `HEADER_DISP:/run/split-dm-crypt/keyfile`. Both `dm-header-disp*` (still holding the keyfile in RAM) and `dm-device-disp*` (with `$BLOCK_DEV` still attached) stay running.

2. **`double_detach()` cannot clean up an unmapped `dm-device-disp*` and does not verify `dev_disp`.**
   When a `dm-device-disp*` is left stranded without a mapped `dm-*` device (for example after an aborted unlock above), `qvm-block-split detach` exits at `find_dm_dev` (`could not find dm device in ...`) without detaching `$BLOCK_DEV` or stopping `dev_disp`. In addition, `double_detach()` does not check that `dev_disp` is actually a `dm-device-disp*` `DispVM` before running `split-dm-crypt.Unmap` and `qvm-kill` on it (if a user runs `qvm-block-split detach` against a block device directly attached to a persistent VM that exposes a `dm-*` named `split-dm-crypt`, it would stop that VM).

Adding an `EXIT` trap that cleans up `HEADER_DISP` and (until `attach` succeeds) `DEV_DISP`, checking `^dm-device-disp[0-9]+$` and `qvm-prefs "$dev_disp" klass == DispVM` in `double_detach()`, and still detaching `$BLOCK_DEV` and killing `dev_disp` when `find_dm_dev` finds no mapped device would address both cases cleanly in bash.

Verified by source inspection against `cd18d4232742` and Qubes OS 4.3.2 `qvm-block` (`qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`). Full notes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bd48df67085cce92cd8df3aef7db705be2f1247/proofs/rustybird__qubes-split-dm-crypt__cleanup-and-detach/README.md

Written with AI assistance.
