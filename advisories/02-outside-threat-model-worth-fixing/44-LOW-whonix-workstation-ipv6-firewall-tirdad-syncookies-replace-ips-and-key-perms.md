# <a name="whonix-18--kicksecure-workstation-ipv6-non-tcp-firewall-filter-tirdad-tcp-syn-cookie-fix-replace-ips-homeuser-symlink-safety-sdwdate-gui-and-onion-key-permissions-non-qsb"></a>Whonix-Workstation lets IPv6 UDP and ICMPv6 out, tirdad breaks SYN cookies, and replace-ips follows a user's symlinks as root

In its default full mode, the workstation firewall rejects non-TCP IPv4 traffic but lets IPv6 UDP and ICMPv6 out. The packets reach the internal interface of `sys-whonix`, which drops them before they reach the clearnet.  The firewall fix is an open pull request, and no workaround is needed for the IPv6 packets.

None of these is a security vulnerability under the Qubes threat model. The gateway's `forward` chain in `sys-whonix` already drops clearnet packets by default, so no finding leaks clearnet traffic out of Qubes OS, as the hostile review found. `replace-ips` crosses only the `user-sysmaint-split` boundary inside one workstation, and the other items are local socket, key-permission and dom0 tag-sync bugs. They are still worth fixing: the workstation firewall should reject what it means to reject, a FIFO can stop a workstation from booting, and `tirdad` stalled 19 of 40 SYN-cookie connections.

| Status | 18 December 2026 |
|---|---|
| Severity | LOW to MEDIUM: Whonix defence in depth, TCP reliability, hardening inside one qube, and dom0 correctness |
| Threat model | Outside the QSB bar: `sys-whonix` blocks clearnet access, and the other bugs are confined to one qube or dom0 |
| Shown by | The firewall and `replace-ips` fixes live in Qubes-Whonix 18 on Qubes OS 4.3.2, a booted `6.18.65` SYN-cookie test, and container and `pytest` suites |
| Upstream | Firewall and `replace-ips`: issues and pull requests open. Most of the rest went to the Whonix and Kicksecure lead developer by mail. |
| Fix | Patches in this repository |
| Workaround | None needed for the IPv6 packets, which `sys-whonix` drops |

## <a name="summary-of-verified-fixes"></a>What goes wrong

### The workstation firewall lets IPv6 UDP and ICMPv6 out

`whonix-workstation-firewall` used the IPv4-only rule `ip protocol != tcp` in its `inet` output chain. Qubes-Whonix 18 has a link-local IPv6 address on `eth0` by default.

The fix uses the dual-stack `meta l4proto != tcp`, which blocks outgoing IPv6 UDP and ICMPv6 echo at the workstation while keeping IPv6 TCP and NDP working. It also supports IPv6 entries in `outgoing_allow_ip_list`, and scopes the opt-in gateway options `EXTERNAL_UDP_OPEN_PORTS` and `EXTERNAL_OPEN_ALL` to `iifname "${ext_if_item}"`.

On Qubes OS 4.3.2, with the stock `3:19.6-1` package in a `whonix-workstation-18` qube behind `whonix-gateway-18`, IPv6 UDP datagrams and ICMPv6 echo requests arrived on the gateway's interface to the workstation. With the package from the pull request, the sends failed locally with `Operation not permitted`, and only neighbor solicitations and TCP arrived ([whonix-firewall#22][wf22]). The workstation still reached check.torproject.org over Tor.

### tirdad breaks TCP SYN cookies

On a booted `6.18.65` kernel, `19/40` SYN-cookie connections stalled when `tirdad` randomised `ts_off` per packet, versus `0/40` after the fix. The fix computes a deterministic, CSPRNG-keyed SipHash `ts_off` and keeps the CSPRNG `seq`, so stateless SYN cookies and RFC 7323 PAWS work.

It also detects the `<net/secure_seq.h>` API from the header, covering Linux `6.1.191+`, `6.6.160+`, `6.12.94+`, `6.18.17+`, `6.19.0–6.19.6` and `6.19.7+`, and aligns the prototype of `union tcp_seq_and_ts_off`.

### replace-ips follows a user's symlinks as root

`replace-ips` in `qubes-whonix` edited the HexChat and XChat configs under `/home/user` as `UID 0` without `O_NOFOLLOW` or `O_NONBLOCK`. An unprivileged workstation user could make root rewrite matching IP addresses in a root-owned file at boot. A FIFO in place of a config file hung the service and blocked boot. This crosses the `user-sysmaint-split` boundary inside one workstation.

The fix drops `euid`/`egid`, opens `/home/user/.xchat2` and `/home/user/.config/hexchat` with `O_DIRECTORY | O_NOFOLLOW` and `O_NONBLOCK`, then restores `UID 0`.

In a Whonix-Workstation 18 template on Qubes OS 4.3.2, a symlink to a root-owned file at `~/.xchat2/xchat.conf` and a FIFO at `~/.config/hexchat/hexchat.conf` made the unfixed package rewrite the root file, and boot didn't finish within 240 s. With the fix, both files were skipped, the root file stayed unchanged, and the service finished ([qubes-whonix#11][qw11]). In normal use, a regular `~/.xchat2/xchat.conf` and `/etc/resolv.conf` still got the new addresses.

### sdwdate-gui, tor-ctrl, the anonymizer config and the Kicksecure add-on

| Component | Fix |
|---|---|
| `sdwdate-gui` (rebased onto `3b694602`) | Replaces the `/run/qubes-rpc/sdwdate-gui.Connect` -> `/run/user/1000` symlink with an unprivileged `O_NOFOLLOW` socket relay, and validates dotted Qubes gateway names |
| `tor-ctrl` | Creates `.onion` private keys with mode `0600` instead of `0644`, and checks for owner-only directories in `tor-ctrl-onion` |
| `anon-gw-anonymizer-config` | The same key-permission fix, in `anon-auth-autogen` |
| `qubes-core-admin-addon-kicksecure` | Syncs `kicksecure` feature changes and deletions in dom0 |

## <a name="am-i-affected-read-only-check-inside-whonix"></a>Am I affected?

Run this read-only check inside the workstation. It covers the firewall item only.

```bash
# In anon-whonix:
sudo nft list chain inet filter output 2>/dev/null | grep -E 'ip protocol|meta l4proto' || true
```

`ip protocol != tcp` in the output means the IPv4-only rule is still in place.

## Fix and how it was tested

The seven patches are in [`patches/verified/saturation/s8-whonix-kicksecure/`](../../patches/verified/saturation/s8-whonix-kicksecure/). `qubes-whonix.patch` stacks on [`frontiers/qubes-whonix-main.patch`](../../patches/verified/frontiers/qubes-whonix-main.patch), and the follow-up [`p6-qubesd-net-whonix/whonix-firewall.patch`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/whonix-firewall.patch) stacks on the `whonix-firewall.patch` here. Of the 19 Whonix 18 and Kicksecure repositories audited (`1,545` files), 12 were clean or covered by the baseline and 7 needed patches ([coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s8-whonix-kicksecure-coverage.md)).

The tests were live kernel `ip netns` firewall tests for IPv6 UDP, ICMPv6 and NDP, the booted `6.18.65` SYN-cookie test with a Linux `7.0` `-Werror` Kbuild, a `sudo pytest` suite for `replace-ips` with symlinks and FIFOs, a socket test of `sdwdate-gui` (`3b694602`) under real `systemd 255`, and the Kicksecure tag suite of the real `qubes-core-admin` `fire_event_async` (`=== ALL 7 SUITES PASSED ===`).

## Upstream

| Finding | State on 17 December 2026 |
|---|---|
| Workstation firewall | [whonix-firewall#21][wf21] and the pull request [#22][wf22] are open |
| `replace-ips` | [qubes-whonix#10][qw10] and the pull request [#11][qw11] are open |
| `anon-verify` | The `has.bsh` / `$qubes_vm_type` fix is upstream in commit `996d805`, released in `anon-gw-anonymizer-config` `3:22.1-1` at `d498a4a` on 4 December 2026. The patch here was rebased onto `d498a4a` and carries only the key-permission fix in `anon-auth-autogen`. |
| `tirdad`, `sdwdate-gui`, `tor-ctrl` and the Kicksecure add-on | Reported in an OpenPGP mail to the Whonix and Kicksecure lead developer on 10 December 2026. They are hardening with no cross-qube impact shown, so no public issue was opened. |
| `anon-auth-autogen` key permissions | No submission recorded |

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

None of the issues let a workstation control the gateway's instruction pointer or run shell commands there, before or after the fixes (`PC_CONTROLLED = 0`).

<details>
<summary>Results, proof files and rerun command</summary>

Class A1 covers the `tirdad` kernel C module and `sclockadj.c`. Class A2 covers Whonix Python, Bash, `yaml.safe_load` and `nf_tables`. The check covered `onion-grater`, `sdwdate`, `whonix-firewall`, `tirdad`, `replace-ips` and `qubes-core-admin-addon-whonix`.

`elf_cfg_check.py --assert-zero-indirect-calls` on the Kbuild and userspace `tirdad.o` and on `sclockadj.o` found `0` dynamic indirect calls and `0` indirect jumps. `livepatch` redirects through an `ftrace` `RET` to immutable `.text`, which matches the booted Clang kCFI `6.18.65` check. `py_ast_boundary_check.py --assert-clean` across all 21 upstream Whonix Python files found `100%` `yaml.safe_load` and `0` `eval`/`exec`/`shell=True`.

The mechanism checks of [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) (`M10`/`M11`) found that `!!python/object/apply` raises `ConstructorError`, and that `replace-ips` with `O_DIRECTORY | O_NOFOLLOW` / `O_NONBLOCK` rejects the `.bashrc` and `/proc/self/mem` symlinks and the FIFO. They confirm `PC_CONTROLLED = 0` and `0` command executions, before and after the fixes.

The proof is [`lane-16-whonix-kicksecure.md`](../../verification/pc-control-proofs/proofs/lane-16-whonix-kicksecure.md), with its JSON verdict [`lane-16-whonix-kicksecure.json`](../../verification/pc-control-proofs/verdicts/lane-16-whonix-kicksecure.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-16-whonix-kicksecure/tests/run_test.py
```

</details>

## Corrections to this page

A live Clang kCFI `6.18.65` test **refuted** the HIGH claim (`S8-TIR-01`) that `tirdad` panicked under `cfi=kcfi`. All `124` TCP connections succeeded because `livepatch` redirects through `ftrace`, not an indirect call. Both that claim and `S8-SG-02` were retracted. The `0666` `sdwdate-gui` socket was not exposed: Qubes creates its parent `/run/user/<uid>/` with mode `0700` and the user as owner.

## Review records

<details>
<summary>Finding IDs and the hostile review (links)</summary>

| Finding | ID |
|---|---|
| Workstation firewall | `S8-WF-01` and `02` |
| `tirdad` | `S8-TIR-02` and `03` |
| `replace-ips` | `S8-QW-01` |
| `sdwdate-gui` | `S8-SG-01` and `03` |
| `tor-ctrl` | `S8-TC-01` |
| `anon-gw-anonymizer-config` | `S8-AG-01` (fixed upstream) and `S8-AG-02` |
| Kicksecure add-on | `S8-KS-01` |

The hostile review is [`15-opus-review-s8-whonix-kicksecure.md`](../../verification/verified-patches/saturation/reviews/15-opus-review-s8-whonix-kicksecure.md). It found that the gateway's `forward` chain already drops clearnet packets by default, and refuted the `tirdad` kCFI claim live. A `claude-fable-5-2` review was unavailable.

</details>

[wf21]: https://github.com/Whonix/whonix-firewall/issues/21
[wf22]: https://github.com/Whonix/whonix-firewall/pull/22
[qw10]: https://github.com/Whonix/qubes-whonix/issues/10
[qw11]: https://github.com/Whonix/qubes-whonix/pull/11

Models used: finding and patches by models the records don't name, review by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.