# Opt-in `qubes-app-yubikey` PAM empty-key bypass, IPv6 link-local `qubes-firewall` RDNSS failure, `qfile-unpacker` mount hardening, `qrexec` `RemoteVM` fallback, and `u2f` `CTAPHID.CBOR` fixes (non-QSB)

> **Non-QSB scope & verification summary:** All 15 patched repositories (`21` patch bundles) in `Lane S6` were verified by three independent hostile review passes (`11-opus`, `12-opus-code`, `13-gemini`), confirming **0** default-install QSBs: `S6-09` requires installing optional `qubes-yubikey-dom0`, manually editing `/etc/pam.d/`, and leaving `yk-secret-key.hex` empty/malformed; `S6-02` requires enabling opt-in `ipv6` on a VM attached directly to `sys-net` receiving link-local RDNSS; and `S6-03` requires experimental `RemoteVM` relaying while `policy.sock` is down. Two v1 static claims (`S6-07b` swapless `/proc/meminfo` crash and `S6-05` `UINT32_MAX` overflow) were **refuted** (`fs/proc/meminfo.c` always prints `SwapTotal:`, and `qubesdb-daemon` caps `data_len` at `3072`) and visibly retracted.

In plain English: (1) if an administrator enables opt-in `qubes-yubikey-dom0` in PAM before configuring `yk-secret-key.hex`, unplugging the YubiKey unlocks `dom0` because `"x" = "x"` succeeds on empty HMAC output (and NitroKey3 errors fall back to `"00000000"`); (2) when IPv6 is enabled on `sys-net` and NetworkManager writes `nameserver fe80::1%eth0` to `/etc/resolv.conf`, `qubes-firewall` generates invalid `nft` syntax and fails to tighten IPv6 rules; (3) `qfile-unpacker` on `main` could be tricked by an unprivileged local user into unmounting a pre-existing cross-device mountpoint; and (4) `qubes-app-u2f` replied to `CTAPHID.CBOR` (`0x10`) with `CTAPHID.MSG` (`0x03`), breaking FIDO2 clients.

| | |
|---|---|
| **Classification** | **Outside QSB bar (`02-outside-threat-model-worth-fixing`, MEDIUM opt-in auth/IPv6/RemoteVM & LOW-MEDIUM IPC/app hardening)** |
| **Repositories audited** | 17/17 IPC & app repos (`1,349` tracked files; `qubes-app-thunderbird` & `qubes-app-linux-gpg-sign` verified clean: [coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s6-ipc-unpacker-usb-auth-coverage.md)) |
| **Verification** | Real Fedora 41/44 `pamtester` E2E (`19/19`), kernel `ip netns` IPv6 packet capture (`3/3` leaked pings -> `0/3`), privileged container `qfile-unpacker` E2E (`0` leaked bind mounts, trailing `/` & symlinked `~/QubesIncoming` preserved), Clang ASan/UBSan `qrexec` socket suite (`47/47`), and real `python-fido2` `2.2.1` CTAP2 checks |
| **Hostile reviews** | [`11-opus`](../../verification/verified-patches/saturation/reviews/11-opus-review-s6-ipc-unpacker-usb-auth.md), [`12-opus-code`](../../verification/verified-patches/saturation/reviews/12-opus-code-review-s6-nonpam.md), & [`13-gemini`](../../verification/verified-patches/saturation/reviews/13-gemini-review-s6-all21.md) (`claude-fable-5-2` review unavailable) |
| **Verified patches** | [`patches/verified/saturation/s6-ipc-unpacker-usb-auth/`](../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/) (`21` patch files; note `usb-proxy-main`, `split-gpg`, and `split-gpg2` stack on top of [`patches/`](../../patches/README.md) second-pass patches) |

## Summary of key verified fixes

1. **Opt-in `qubes-app-yubikey` (`S6-09`):** Validates non-empty hex `yk-secret-key.hex` (`40` hex chars) and `yk-Challenge` response before comparison, fails closed instead of emitting `"00000000"` on NitroKey3 errors, passes `--` to `qvm-run`, and tightens `/etc/qubes/yk-keys` permissions from `0664` to `0640`/`0750`.
2. **`qubes-core-agent-linux` (`S6-02` `firewall.py` & `S6-01` `qfile-unpacker.c`):** Skips `%iface`-scoped link-local nameservers when building `nft` DNS sets (so IPv6 rule tightening succeeds on `sys-net`), and hardens `qfile-unpacker.c` (`is_mounted_same_dev` from `parent_fd`, `fchdir` after `mount` before `chroot(".")`, closing parent FDs, while keeping user-owned `~/QubesIncoming` symlinks and `backup#restore/tmp1/` trailing-slash paths working).
3. **`qubes-core-qrexec` (`S6-03` & `S6-04`):** Refuses `policy.sock` -> `qrexec-policy-exec` fallback when `requested_source_domain` differs from the calling relay VM (`47/47` upstream socket tests passing) and fixes `qrexec-policy-exec --path` `AttributeError`.
4. **`qubes-app-u2f` (`S6-15`), `split-gpg2` (`S6-13`), `split-gpg` (`S6-12`), `split-ssh` (`S6-14`), `usb-proxy` (`S6-08`), `qubesdb` (`S6-05`), `vchan-xen` (`S6-06`), `linux-utils` (`S6-07a/b`), `pdf-converter` (`S6-16`), `img-converter` (`S6-17`), `snapd-helper` (`S6-11`), & `shutdown-idle` (`S6-10`):** Fixes `CTAPHID.CBOR` (`0x10`) reply framing & `>7609`-byte `AssertionError` in `u2f`, dotted VM names & `>1000`-byte `D` lines in `split-gpg2`, `0xF4` UTF-8 & negative `fd_num` in `split-gpg`, user-owned `start-forwarder` directory setup in `split-ssh` *(note: `/rw/config/split-ssh-vault` name validation refuses `@dispvm:...` targets)*, `1-1` vs `1-10` prefix match in `usb-proxy`, `qubesdb-cmd -r -e` + `qdb_multiread` error-path frees, `gptfixer` guest-initramfs `MyLBA` check (`return 0`), cross-FS `EXDEV` & GNOME OCR arg preservation in `pdf-converter`, and `vif*` idle detection in `shutdown-idle`.

## Am I affected? & Immediate workaround

```bash
# In dom0 (only relevant if you installed optional qubes-yubikey-dom0):
rpm -q qubes-yubikey-dom0 2>/dev/null && grep -v '^[[:space:]]*\(#\|$\)' /etc/qubes/yk-keys/yk-secret-key.hex | wc -c || echo "not using qubes-yubikey-dom0"
```

If `qubes-yubikey-dom0` is enabled in `/etc/pam.d/`, ensure `/etc/qubes/yk-keys/yk-secret-key.hex` contains a valid 40-hex-character HMAC-SHA1 secret (`chmod 600 /etc/qubes/yk-keys/*`) before relying on PAM lockscreen authentication.
