# Verification record: `rustybird/qubes-split-dm-crypt` (`dom0/bin/qvm-block-split`)

- **Upstream base:** `rustybird/qubes-split-dm-crypt` `main` `cd18d4232742de016c8f4bd89a6171192b247479`
- **Environment:** Live Qubes OS 4.3.2 nested KVM lab (`qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`) + deterministic bash harness
- **Raw trace:** [`live-qvm-block-4.3.2.log`](live-qvm-block-4.3.2.log)

## Confirmed vs. Refuted Claims

1. **Confirmed (`dom0/bin/qvm-block-split:94-118`):** `header_disp()` only calls `qvm-kill "$HEADER_DISP"` after `"$@"` succeeds. Under `set -e`, a wrong passphrase, `Ctrl-C`, or failed `CheckDeviceUnparsed` exits after `transfer_keyfile` has copied `--key-file` into `HEADER_DISP:/run/split-dm-crypt/keyfile`, leaving both `HEADER_DISP` (with the keyfile in RAM) and `DEV_DISP` (with `$BLOCK_DEV` still attached) running.
2. **Confirmed (`dom0/bin/qvm-block-split:210-238`):** `double_detach()` exits with `error: could not find dm device in ...` when `DEV_DISP` has no mapped `dm-*` device (so `qvm-block-split detach` cannot clean up a stranded `dm-device-disp*`), and does not verify that `dev_disp` is a `dm-device-disp*` `DispVM` before calling `split-dm-crypt.Unmap` and `qvm-kill`.
3. **Refuted on live Qubes 4.3.2:** Multi-VM `--ro` block attachment is rejected by Qubes 4.3.2 (`Device ... already attached to ...`), and unattached rows in `qvm-block list` carry trailing spaces so descriptions ending in `)` do not match `sed "/^$1 .*)$/!d"`.

## Scope not covered

- Full `qvm-block-split` LUKS attach/detach with installed `split-dm-crypt` RPC services was not executed on a live host; the live test verified Qubes 4.3.2 `qvm-block` semantics and `qubesadmin` block device APIs, while the abort-cleanup and unmapped-detach paths were verified by source inspection and bash harness.
