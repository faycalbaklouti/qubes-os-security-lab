# <a name="opt-in-qubes-app-yubikey-pam-empty-key-bypass-ipv6-link-local-qubes-firewall-rdnss-failure-qfile-unpacker-mount-hardening-qrexec-remotevm-fallback-and-u2f-ctaphidcbor-fixes-non-qsb"></a>Opt-in YubiKey login skips the key when its secret file is empty or malformed, an IPv6 firewall change fails open, and smaller IPC fixes

With optional YubiKey login enabled in dom0, an empty, malformed or CRLF-edited secret file lets users log in without the key. A configured YubiKey login password is still required. Otherwise, any password works. When IPv6 is on in `sys-net` and NetworkManager writes a link-local nameserver, changing a qube's IPv6 firewall rules from `accept` to `drop` fails open: the old rules stay in force while `qvm-firewall` shows `drop`. If you use `qubes-yubikey-dom0`, make sure its key file holds a valid 40-character hex secret ([Workaround](#workaround)).

None of these is a security vulnerability under the Qubes threat model, and three hostile reviews found no default-install QSB among them. The YubiKey bug needs the optional `qubes-yubikey-dom0` package, a manual change in `/etc/pam.d/`, and an empty or malformed `yk-secret-key.hex`, which only dom0 root can write.  Qubes treated an `xfce4-screensaver` login bypass that needs keyboard access as a security issue in [QSB-111](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-111-2026.txt), but that one needed no opt-in package. The IPv6 bug needs opt-in `ipv6` on a qube attached directly to `sys-net` that receives a link-local RDNSS, and the `RemoteVM` item needs experimental `RemoteVM` relaying while `policy.sock` is down.

| Status | 18 December 2026 |
|---|---|
| Severity | HIGH for the skipped YubiKey factor in affected opt-in setups (not a complete bypass: a set login password is still needed), MEDIUM for the IPv6 fail-open and `RemoteVM`, LOW to MEDIUM for IPC and app hardening |
| Threat model | Outside the QSB bar: each item needs an opt-in package or setting |
| Shown by | `pamtester` on bare-metal Qubes OS 4.3.2 and on Fedora, an IPv6 packet capture in a network namespace, and container and sanitizer tests |
| Upstream | YubiKey fix: pull request open. The rest not sent. |
| Fix | Patches in this repository |
| Workaround | A valid 40-character hex secret in the YubiKey key file |

## <a name="summary-of-key-verified-fixes"></a>What goes wrong

### The YubiKey check passes without the key

The shipped comment-only `yk-secret-key.hex` and **any malformed version, including invalid hex, odd-length or CRLF-edited files**, made `openssl dgst` fail with empty output, so the comparison became `"x" = "x"`. The dom0 PAM stack then accepted the login with **no YubiKey**. A configured YubiKey login password (`login-pass`) is still required. Otherwise, any password is accepted (`pamtester` `19/19`: `T1`, `T1u`, `T2`, `T2b`, `T7d`).

`pamtester` showed the bypass in the dom0 PAM stack ([proof][yk-proof]). Neither the screen locker nor `lightdm` was tested. Only dom0 root can write the file, so it must be left as shipped or mistyped.

For NitroKey3, an invalid secret let a compromised `sys-usb` that replies `00000000` unlock dom0 (`T8b`). Upstream also ignored `sudo tee` failures and granted the login without incrementing the HOTP counter, which allows OTP replay.

The fix requires a non-empty 40-hex-character `yk-secret-key.hex` and a valid `yk-Challenge` response before the comparison. It fails closed instead of emitting `"00000000"` on NitroKey3 errors, verifies that the counter was saved, passes `--` to `qvm-run`, and tightens the permissions of `/etc/qubes/yk-keys` from `0664` to `0640`/`0750`.

### Tightening IPv6 firewall rules fails open

When it built the `nft` DNS sets, `qubes-firewall` (`firewall.py` in `qubes-core-agent-linux`) didn't skip `%iface`-scoped link-local nameservers, such as the `nameserver fe80::1%eth0` that NetworkManager writes to `/etc/resolv.conf`. With IPv6 on in `sys-net`, tightening a qube's IPv6 rules then failed and left the old `accept` rules in force, while `qvm-firewall` in dom0 showed `drop`. Freshly started qubes fail closed.  The fix skips those nameservers.

### qfile-unpacker on main

A local user could trick `qfile-unpacker` on `main` into unmounting a cross-device mountpoint. It also ran `chroot(".")` underneath the bind mount. The fix checks `is_mounted_same_dev` from `parent_fd` before `umount2`, re-opens the bind mount and `fchdir()`s onto it before `chroot(".")`, and closes the parent file descriptors. User-owned `~/QubesIncoming` symlinks and `backup#restore/tmp1/` paths with a trailing slash keep working.

### qrexec falls back to the policy tool for a relayed call

With experimental `RemoteVM` relaying, while `policy.sock` was down, `qubes-core-qrexec` fell back to `qrexec-policy-exec` even when `requested_source_domain` differed from the calling relay VM. The fix refuses that fallback. It also fixes an `AttributeError` in `qrexec-policy-exec --path`.

### Smaller fixes

| Component | Fix |
|---|---|
| `qubes-app-u2f` | `CTAPHID.CBOR` (`0x10`) requests got a `CTAPHID.MSG` (`0x03`) reply, which breaks FIDO2 clients; also an `AssertionError` above `7609` bytes |
| `split-gpg2` | Dotted VM names, and `D` lines over `1000` bytes |
| `split-gpg` | `0xF4` UTF-8, and a negative `fd_num` |
| `split-ssh` | The `start-forwarder` directory is set up as the user. Name validation of `/rw/config/split-ssh-vault` refuses `@dispvm:...` targets. |
| `usb-proxy` | `1-1` matched `1-10` as a prefix |
| `qubesdb` | `qubesdb-cmd -r -e`, and frees on the `qdb_multiread` error path |
| `linux-utils` | `gptfixer` checks `MyLBA` in the guest initramfs (`return 0`) |
| `pdf-converter` | Cross-filesystem `EXDEV`, and the GNOME OCR arguments are kept |
| `shutdown-idle` | `vif*` idle detection |

The patch folder also has fixes for `vchan-xen`, `img-converter` and `snapd-helper`.

## <a name="am-i-affected--immediate-workaround"></a>Am I affected?

```bash
# In dom0 (only relevant if you installed optional qubes-yubikey-dom0):
rpm -q qubes-yubikey-dom0 2>/dev/null && grep -v '^[[:space:]]*\(#\|$\)' /etc/qubes/yk-keys/yk-secret-key.hex | wc -c || echo "not using qubes-yubikey-dom0"
```

The command counts characters in non-comment lines, including newlines. One 40-character secret on its own line gives `41`, and the shipped comment-only file gives `0`.

## Workaround

If `qubes-yubikey-dom0` is enabled in `/etc/pam.d/`, make sure that `/etc/qubes/yk-keys/yk-secret-key.hex` contains a valid 40-hex-character HMAC-SHA1 secret (`chmod 600 /etc/qubes/yk-keys/*`) before you rely on PAM lock-screen authentication.

## Fix and how it was tested

The `22` patches are in [`patches/verified/saturation/s6-ipc-unpacker-usb-auth/`](../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/), including `qubes-core-qubesdb-r43-v434.patch`, added on 8 December 2026. `usb-proxy-main`, `split-gpg` and `split-gpg2` stack on top of the second-pass patches in [`patches/`](../../patches/README.md).

The audit covered all 17 IPC and app repositories (`1,349` tracked files), and found `qubes-app-thunderbird` and `qubes-app-linux-gpg-sign` clean ([coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s6-ipc-unpacker-usb-auth-coverage.md)). Three independent hostile reviews checked all 15 patched repositories (`21` patch bundles).

The tests were real Fedora 41/44 `pamtester` end-to-end runs (`19/19`), a kernel `ip netns` IPv6 packet capture (`3/3` leaked pings -> `0/3`), an end-to-end `qfile-unpacker` run in a privileged container (`0` leaked bind mounts, with the trailing `/` and the symlinked `~/QubesIncoming` preserved), the Clang ASan/UBSan `qrexec` socket suite (`47/47`), and real `python-fido2` `2.2.1` CTAP2 checks. The YubiKey fix was also run end to end with `pamtester` on bare-metal Qubes OS 4.3.2 before it was sent ([proof][yk-proof]).

## Upstream

| Finding | State on 17 December 2026 |
|---|---|
| YubiKey login | [qubes-app-yubikey#25][yk25] is open. It went out on 12 December 2026, with no qubes-issues ticket. |
| `u2f` second key | Already reported by someone else, so not sent |
| Older `u2f` patches | Not sent: they duplicate [qubes-issues#10981][i10981], [#11131][i11131], [qubes-app-u2f#42][u2f42] and [#44][u2f44], and affect only the same qube |
| The rest | No submission recorded |

`qubes-ctap` 2.0.8 (`0df9e9b`) broke sign-in with a second registered key through the CTAP proxy: only the key that holds the first listed credential works. This audit's harness with python-fido2 2.2.1 reproduces it. Someone else already reported it with a fix in a comment on [qubes-app-u2f#43][u2f43] on 25 November, and the maintainer acknowledged it, so this audit did not send it.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

Three checks tested whether input from another qube could hijack the instruction pointer (`RIP`) or run hidden shell or delegate code. None did, before or after the fixes (`PC_CONTROLLED = 0`). The firewall, `conntrack`, IPv6 RDNSS and VPN kill-switch bugs can let unwanted packets through while unpatched, but they never run attacker code.

[collapsed: Results, proof files and rerun commands]

## Corrections to this page

Two earlier static claims were **refuted** and retracted: a crash on a swapless `/proc/meminfo` (`S6-07b`), because `fs/proc/meminfo.c` always prints `SwapTotal:`, and a `UINT32_MAX` overflow (`S6-05`), because `qubesdb-daemon` caps `data_len` at `3072`.

Corrections on 12 December 2026: The YubiKey fix was sent as qubes-app-yubikey#25. The bypass was shown with `pamtester` through the dom0 PAM stack, not on the screen locker or `lightdm`. Earlier text wrongly said a configured `login-pass` was unnecessary.

## Review records

[collapsed: Finding IDs and the hostile reviews (links)]

[yk25]: https://github.com/QubesOS/qubes-app-yubikey/pull/25
[yk-proof]: ../../proofs/QubesOS__qubes-app-yubikey__empty-key-login/README.md
[u2f42]: https://github.com/QubesOS/qubes-app-u2f/issues/42
[u2f43]: https://github.com/QubesOS/qubes-app-u2f/issues/43
[u2f44]: https://github.com/QubesOS/qubes-app-u2f/issues/44
[i10981]: https://github.com/QubesOS/qubes-issues/issues/10981
[i11131]: https://github.com/QubesOS/qubes-issues/issues/11131

Models used: finding and patches by models the records don't name, review by Claude Opus 5.5 and Gemini 4 Carbon, text by Claude Opus 5.5.
