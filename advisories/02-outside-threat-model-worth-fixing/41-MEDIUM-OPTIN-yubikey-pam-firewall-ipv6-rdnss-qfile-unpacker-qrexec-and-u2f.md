# <a name="opt-in-qubes-app-yubikey-pam-empty-key-bypass-ipv6-link-local-qubes-firewall-rdnss-failure-qfile-unpacker-mount-hardening-qrexec-remotevm-fallback-and-u2f-ctaphidcbor-fixes-non-qsb"></a>Opt-in YubiKey login skips the key when its secret file is empty or malformed, an IPv6 firewall change fails open, and smaller IPC fixes

With YubiKey login enabled in dom0, an empty, malformed or CRLF-edited secret file silently bypasses the PAM key check. If set, the YubiKey login password is still required. Otherwise, any password works. When IPv6 is on in `sys-net` and NetworkManager writes a link-local nameserver, changing a qube's IPv6 firewall rules from `accept` to `drop` fails open: the old rules stay in force while `qvm-firewall` shows `drop`. If you use `qubes-yubikey-dom0`, make sure its key file holds a valid 40-character hex secret ([Workaround](#workaround)).

None of these was shown to be a security vulnerability under the Qubes threat model. Three hostile reviews found no default-install QSB among them. The YubiKey bug needs the optional `qubes-yubikey-dom0` package, a manual change in `/etc/pam.d/`, and an empty or malformed `yk-secret-key.hex`, which only dom0 root can write. It was tested with `pamtester`, not on a live lock screen. Qubes treated an `xfce4-screensaver` login bypass that needs keyboard access as a security issue in [QSB-111](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-111-2026.txt), but that one needed no opt-in package. The IPv6 bug needs opt-in `ipv6` on a qube attached directly to `sys-net` that receives a link-local RDNSS, and the `RemoteVM` item needs experimental `RemoteVM` relaying while `policy.sock` is down.

They are still worth fixing: the YubiKey bug silently drops the second factor that the user set up, and the IPv6 bug keeps old `accept` rules working while dom0 shows `drop`.

| Status | 18 December 2026 |
|---|---|
| Severity | HIGH for the skipped YubiKey factor in affected opt-in setups (a configured login password is still required), MEDIUM for the IPv6 fail-open and `RemoteVM`, LOW to MEDIUM for IPC and app hardening |
| Threat model | Outside the QSB bar: the main items need an opt-in package or setting, and the rest are hardening |
| Shown by | `pamtester` on bare-metal Qubes OS 4.3.2 and on Fedora, an IPv6 packet capture in a network namespace, and container and sanitizer tests |
| Upstream | YubiKey fix: pull request open. The rest not sent. |
| Fix | Patches in this repository |
| Workaround | A valid 40-character hex secret in the YubiKey key file |

## <a name="summary-of-key-verified-fixes"></a>What goes wrong

### The YubiKey check passes without the key

The shipped comment-only `yk-secret-key.hex` and **any malformed file, including invalid hex (`0xINVALIDHEX`), odd lengths (`abc`) or CRLF edits,** made `openssl dgst` fail with empty output, so the comparison became `"x" = "x"`. PAM then accepted the login **without the YubiKey**. A configured YubiKey login password (`login-pass`) is still required. Otherwise, any password is accepted (`pamtester` `19/19`: `T1`, `T1u`, `T2`, `T2b`, `T7d`).

`pamtester` showed the bypass in the dom0 PAM stack ([proof][yk-proof]). Neither the screen locker nor `lightdm` was tested. Only dom0 root can write the key file, so this needs the file to be left as shipped or mistyped by the user.

For NitroKey3, an invalid secret let a compromised `sys-usb` that replies `00000000` unlock dom0 (`T8b`). Upstream also ignored `sudo tee` failures and granted the login without incrementing the HOTP counter, which allows OTP replay.

Before comparing, the fix requires 40 hex digits in `yk-secret-key.hex` and a valid `yk-Challenge` response. It fails closed instead of emitting `"00000000"` on NitroKey3 errors, verifies that the counter was saved, passes `--` to `qvm-run`, and tightens the permissions of `/etc/qubes/yk-keys` from `0664` to `0640`/`0750`.

### Tightening IPv6 firewall rules fails open

`qubes-firewall` (`firewall.py` in `qubes-core-agent-linux`) included `%iface`-scoped link-local nameservers in its `nft` DNS sets, such as the `nameserver fe80::1%eth0` that NetworkManager writes to `/etc/resolv.conf`. With IPv6 on in `sys-net`, tightening a qube's IPv6 rules then failed and left the old `accept` rules in force, while `qvm-firewall` in dom0 showed `drop`. Freshly started qubes fail closed. In a kernel `ip netns` packet capture, `3/3` IPv6 pings leaked before the fix and `0/3` after it. The fix skips those nameservers.

### qfile-unpacker on main

A local user could trick `qfile-unpacker` (`qfile-unpacker.c`) on `main` into unmounting a cross-device mountpoint. It also ran `chroot(".")` underneath the bind mount. The fix checks `is_mounted_same_dev` from `parent_fd` before `umount2`, re-opens the bind mount and `fchdir()`s onto it before `chroot(".")`, and closes the parent file descriptors. User-owned `~/QubesIncoming` symlinks and `backup#restore/tmp1/` paths with a trailing slash keep working.

### qrexec falls back to the policy tool for a relayed call

With experimental `RemoteVM` relaying and `policy.sock` down, `qubes-core-qrexec` fell back to `qrexec-policy-exec` even when `requested_source_domain` differed from the calling relay VM. The fix refuses that fallback. It also fixes an `AttributeError` in `qrexec-policy-exec --path`.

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

The count includes newlines but excludes comments: `41` for a 40-character secret on its own line, `0` for the shipped comment-only file. It doesn't validate hex digits. Run it with `sudo` if the file is readable only by root; otherwise an unreadable file also gives `0`.

For the IPv6 bug, `grep 'fe80::.*%' /etc/resolv.conf` in `sys-net` checks for scoped link-local nameservers.

## Workaround

If `qubes-yubikey-dom0` is enabled in `/etc/pam.d/`, make sure that `/etc/qubes/yk-keys/yk-secret-key.hex` contains a valid 40-hex-character HMAC-SHA1 secret (`chmod 600 /etc/qubes/yk-keys/*`) before you rely on PAM lock-screen authentication.

## Fix and how it was tested

The `22` patches are in [`patches/verified/saturation/s6-ipc-unpacker-usb-auth/`](../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/), including `qubes-core-qubesdb-r43-v434.patch`, added on 8 December 2026. `usb-proxy-main`, `split-gpg` and `split-gpg2` stack on top of the second-pass patches in [`patches/`](../../patches/README.md).

The audit covered all 17 IPC and app repositories (`1,349` tracked files), and found `qubes-app-thunderbird` and `qubes-app-linux-gpg-sign` clean ([coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s6-ipc-unpacker-usb-auth-coverage.md)). Three independent hostile reviews checked all 15 patched repositories (`21` patch bundles).

Tests included Fedora 41/44 `pamtester` end-to-end runs (`19/19`), a kernel `ip netns` IPv6 packet capture (`3/3` leaked pings -> `0/3`), an end-to-end `qfile-unpacker` run in a privileged container (`0` leaked bind mounts, with the trailing `/` and the symlinked `~/QubesIncoming` preserved), the Clang ASan/UBSan `qrexec` socket suite (`47/47`), and real `python-fido2` `2.2.1` CTAP2 checks. The YubiKey fix also passed end-to-end `pamtester` checks on bare-metal Qubes OS 4.3.2 before submission ([proof][yk-proof]).

## Upstream

| Finding | State on 17 December 2026 |
|---|---|
| YubiKey login | [qubes-app-yubikey#25][yk25] is open. It went out on 12 December 2026, with no qubes-issues ticket. |
| `u2f` second key | Already reported by someone else, so not sent |
| Older `u2f` patches | Not sent: they duplicate [qubes-issues#10981][i10981], [#11131][i11131], [qubes-app-u2f#42][u2f42] and [#44][u2f44], and affect only the same qube |
| The rest | No submission recorded |

`qubes-ctap` 2.0.8 (`0df9e9b`) broke sign-in with a second registered key through the CTAP proxy: only the key that holds the first listed credential works. This audit's harness reproduces it with python-fido2 2.2.1. Someone else reported it with a fix in a comment on [qubes-app-u2f#43][u2f43] on 25 November. The maintainer acknowledged it.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

Three checks tested whether input from another qube could hijack the instruction pointer (`RIP`) or run hidden shell or delegate code. None did, before or after the fixes (`PC_CONTROLLED = 0`). The firewall, `conntrack`, IPv6 RDNSS and VPN kill-switch bugs can let unwanted packets through while unpatched, but the check found no way for them to run attacker code: the firewall is memory-safe Python that emits declarative `nf_tables` rules.

<details>
<summary>Results, proof files and rerun commands</summary>

**qubesdb and the unpacker** (`lane-11-11322-qubesdb-unpacker-p5`, Class A1 / Class B: `0` dynamic indirect calls across 13 compiled `.o` objects, and `72/72` runs with `PC_CONTROLLED = 0` before and after the fixes). `#11322` only copied 35–45 unzeroed stack and padding bytes out of a fixed 72-byte `struct qdb_hdr`, a read-only disclosure. The unpacker, UTF-8, GPT, `parse_socket_ident`, `input-proxy` and `#![forbid(unsafe_code)]` `qubes-rpm-oxide` bugs never divert `RIP`.

`elf_cfg_check.py` across `qubesdb-daemon`, `libqubesdb.so` and 15 compiled `.o` objects confirms `0` dynamic indirect calls in `qdb-client.o`, `db-cmds.o`, `unpack.o`, `qfile-unpacker.o`, `qfile-dom0-unpacker.o`, `unicode.o`, `gptfixer.o`, `input-proxy-{sender,receiver}.o` and `qrexec-agent.o`. The mechanism suites ([Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M2`/`M8`, [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M9`/`M11`) also confirm `0` `%n` format strings, `AT_SECURE=1` `LD_PRELOAD` scrubbing, and `O_CREAT | O_EXCL | O_NOFOLLOW` rejection of `.bashrc` and `/proc/self/mem` symlinks (`72/72` `pc_guard` runs with `PC_CONTROLLED = 0`).

**The firewall** (`lane-14-firewall-nft-vpn`, Class A2: memory-safe Python 3, fixed-argv scripts and declarative kernel `nf_tables` virtual registers, so `PC_CONTROLLED = 0` by structure, before and after). `py_ast_boundary_check.py --assert-clean` on `qubesagent/firewall.py` and `qubes-setup-dnat-to-ns` confirms `0` `ctypes`/`eval`/`exec` and `0` `shell=True` calls. `nft` receives rules only over `stdin` with `shell=False`, and `conntrack` receives discrete argument arrays. An isolated-namespace `nft --debug=netlink -c` check against Linux 6.18 `nft_do_chain()` shows that all emitted rules write only to the virtual registers `NFT_REG_VERDICT` and `NFT_REG_1..4`, with bounded `NF_ACCEPT`/`NF_DROP`/`NFT_JUMP` verdicts (`43/43` tests pass with `0` shell executions and `PC_CONTROLLED = 0`).

**qrexec, U2F and the other components** (`lane-15-qrexec-u2f-gpg2-frontiers`, Class A1 / Class A2: `0` indirect calls across 11 C boundary functions, `0` `eval` across 24 shell scripts, and `0` dynamic-code sinks across 249 Python files / 91,373 LOC, with `PC_CONTROLLED = 0` before and after). The check covers `qrexec` policy, U2F/CTAP, the USB proxy, Split-GPG2 and `gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, the PDF and image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`), and Salt/Ansible/AEM. `elf_cfg_check.py --assert-zero-indirect-calls` found `0` dynamic indirect calls or jumps across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`). `py_ast_boundary_check.py` scanned 249 Python files (`91,373` LOC) and found `0` `eval`/`exec`/`pickle` and `0` `CFUNCTYPE` callbacks.  In [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) (`M9`/`M10`), none of the tested Shellshock, `LD_PRELOAD`, GraphicsMagick `msl:`/`ephemeral:`/`-write`, `-oProxyCommand=`, `--checkpoint-action=` or Qt/GTK markup-link inputs had an effect (`22/22` `pytest` and `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`).

The proofs are [`lane-11-11322-qubesdb-unpacker-p5.md`](../../verification/pc-control-proofs/proofs/lane-11-11322-qubesdb-unpacker-p5.md), [`lane-14-firewall-nft-vpn.md`](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md) and [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md), with their JSON verdicts [`lane-11-11322-qubesdb-unpacker-p5.json`](../../verification/pc-control-proofs/verdicts/lane-11-11322-qubesdb-unpacker-p5.json), [`lane-14-firewall-nft-vpn.json`](../../verification/pc-control-proofs/verdicts/lane-14-firewall-nft-vpn.json) and [`lane-15-qrexec-u2f-gpg2-frontiers.json`](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run them from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-11-11322-qubesdb-unpacker-p5/tests/run_test.py
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
```

</details>

## Corrections to this page

Two static claims were **refuted** and retracted: a crash on a swapless `/proc/meminfo` (`S6-07b`), because `fs/proc/meminfo.c` always prints `SwapTotal:`, and a `UINT32_MAX` overflow (`S6-05`), because `qubesdb-daemon` caps `data_len` at `3072`.

Corrections on 12 December 2026: The YubiKey fix was sent as qubes-app-yubikey#25. The bypass was shown with `pamtester` through the dom0 PAM stack, not on the screen locker or `lightdm`. Earlier text wrongly said a configured `login-pass` was unnecessary.

## Review records

<details>
<summary>Finding IDs and hostile reviews</summary>

| Finding | ID |
|---|---|
| YubiKey login | `S6-09` |
| IPv6 RDNSS | `S6-02` |
| `qfile-unpacker` | `S6-01` |
| qrexec fallback and `--path` | `S6-03` and `S6-04` |
| Smaller fixes | `S6-05`, `S6-06`, `S6-07a/b`, `S6-08`, `S6-10`–`S6-17` |

The hostile reviews are [`11-opus`](../../verification/verified-patches/saturation/reviews/11-opus-review-s6-ipc-unpacker-usb-auth.md), [`12-opus-code`](../../verification/verified-patches/saturation/reviews/12-opus-code-review-s6-nonpam.md) and [`13-gemini`](../../verification/verified-patches/saturation/reviews/13-gemini-review-s6-all21.md).  A `claude-fable-5-2` review was unavailable.

The `u2f` item is a compatibility fix in the component of [QSB-120](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-120-2026.txt), with no security impact demonstrated. No bulletin matches the IPv6 RDNSS, `qfile-unpacker` or `RemoteVM` items.

</details>

[yk25]: https://github.com/QubesOS/qubes-app-yubikey/pull/25
[yk-proof]: ../../proofs/QubesOS__qubes-app-yubikey__empty-key-login/README.md
[u2f42]: https://github.com/QubesOS/qubes-app-u2f/issues/42
[u2f43]: https://github.com/QubesOS/qubes-app-u2f/issues/43
[u2f44]: https://github.com/QubesOS/qubes-app-u2f/issues/44
[i10981]: https://github.com/QubesOS/qubes-issues/issues/10981
[i11131]: https://github.com/QubesOS/qubes-issues/issues/11131

Models used: finding and patches by models the records don't name, review by Claude Opus 5.5 and Gemini 4 Carbon, text by Claude Opus 5.5, text review by GPT 6.3 Astra.