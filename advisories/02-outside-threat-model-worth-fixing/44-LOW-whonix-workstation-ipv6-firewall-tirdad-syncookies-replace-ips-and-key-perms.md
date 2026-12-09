# Whonix 18 & Kicksecure: Workstation IPv6 non-TCP firewall filter, `tirdad` TCP SYN-cookie fix, `replace-ips` `/home/user` symlink safety, `sdwdate-gui`, and `.onion` key permissions (non-QSB)

> **Non-QSB scope & verification summary:** Across all **19** Whonix 18 and Kicksecure repositories (`1,545` tracked files) audited in `Lane S8`, `sys-whonix`'s gateway `forward` chain already drops clearnet packets by default, so **0** findings leak clearnet traffic out of Qubes OS (`15-opus-review-s8`). An earlier v1 `HIGH` claim (`S8-TIR-01`, alleging `tirdad` panicked under `cfi=kcfi`) was **refuted live** by `15-opus` on a booted Clang kCFI `6.18.65` kernel (`124` TCP connections succeeded because `livepatch` redirects via `ftrace`, not an indirect call) and visibly retracted alongside `S8-SG-02`.

In plain English: (1) inside a Whonix-Workstation, `whonix-workstation-firewall` used IPv4-only `ip protocol != tcp` in its `inet` output chain, allowing non-TCP IPv6 packets to reach `sys-whonix`'s internal interface (where `sys-whonix` still drops them from reaching clearnet); (2) `tirdad`'s per-packet random `ts_off` broke TCP SYN-cookie connections (`19/40` stalled pre-fix -> `0/40` post-fix); (3) `qubes-whonix`'s `replace-ips` edited `/home/user` HexChat/XChat configs as `UID 0` without `O_NOFOLLOW`/`O_NONBLOCK` (`user-sysmaint-split` boundary); and (4) `sdwdate-gui`, `tor-ctrl`, `anon-gw-anonymizer-config`, and `qubes-core-admin-addon-kicksecure` had local socket, `0644` private-key permission, and `dom0` tag-sync bugs.

| | |
|---|---|
| **Classification** | **Outside QSB bar (`02-outside-threat-model-worth-fixing`, LOW-MEDIUM Whonix defense-in-depth, TCP reliability & intra-VM hardening)** |
| **Repositories audited** | All 19 Whonix 18 & Kicksecure repos (`1,545` files; 12 repos clean/baseline-covered, 7 patched: [coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s8-whonix-kicksecure-coverage.md)) |
| **Verification** | Live kernel `ip netns` IPv6 UDP/ICMPv6/NDP firewall tests, booted `6.18.65` SYN-cookie test (`19/40` stalled -> `0/40`) + Linux `7.0` `-Werror` Kbuild, `sudo pytest` `replace-ips` symlink/FIFO suite, real `systemd 255` `sdwdate-gui` (`3b694602`) socket test, and real `qubes-core-admin` `fire_event_async` Kicksecure tag suite (`=== ALL 7 SUITES PASSED ===`) |
| **Hostile review** | [`15-opus-review-s8-whonix-kicksecure.md`](../../verification/verified-patches/saturation/reviews/15-opus-review-s8-whonix-kicksecure.md) (`claude-fable-5-2` review unavailable) |
| **Verified patches** | [`patches/verified/saturation/s8-whonix-kicksecure/`](../../patches/verified/saturation/s8-whonix-kicksecure/) (`7` patch files; `qubes-whonix.patch` stacks on [`frontiers/qubes-whonix-main.patch`](../../patches/verified/frontiers/qubes-whonix-main.patch); the follow-up [`p6-qubesd-net-whonix/whonix-firewall.patch`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/whonix-firewall.patch) stacks on `s8`'s `whonix-firewall.patch`) |

## Summary of verified fixes

1. **`whonix-firewall` (`S8-WF-01` & `02`):** Replaces IPv4-only `ip protocol != tcp` with dual-stack `meta l4proto != tcp` in `whonix-workstation-firewall` (blocking outgoing IPv6 UDP & ICMPv6 echo at the workstation while preserving IPv6 TCP & NDP), supports IPv6 entries in `outgoing_allow_ip_list`, and scopes opt-in gateway `EXTERNAL_UDP_OPEN_PORTS` / `EXTERNAL_OPEN_ALL` to `iifname "${ext_if_item}"`.
2. **`tirdad` (`S8-TIR-02` & `03`):** Computes deterministic CSPRNG-keyed SipHash `ts_off` (keeping CSPRNG `seq`) so stateless TCP SYN cookies (`19/40` stalled -> `0/40`) and RFC 7323 PAWS work cleanly, adds header-based `<net/secure_seq.h>` API detection (covering Linux `6.1.191+`, `6.6.160+`, `6.12.94+`, `6.18.17+`, `6.19.0–6.19.6`, and `6.19.7+`), and aligns `union tcp_seq_and_ts_off` prototype hygiene *(kCFI panic claim retracted)*.
3. **`qubes-whonix` (`S8-QW-01`):** Opens `/home/user/.xchat2` and `/home/user/.config/hexchat` in `replace-ips` with `O_DIRECTORY | O_NOFOLLOW`, `O_NONBLOCK`, and dropped `euid`/`egid` (restoring `UID 0` cleanly afterward) so symlinks cannot overwrite root files under `user-sysmaint-split` and FIFOs cannot hang boot.
4. **`sdwdate-gui` (`S8-SG-01` & `03`, rebased onto `3b694602`), `tor-ctrl` (`S8-TC-01`), `anon-gw-anonymizer-config` (`S8-AG-01/02`), & `qubes-core-admin-addon-kicksecure` (`S8-KS-01`):** Replaces `/run/qubes-rpc/sdwdate-gui.Connect` -> `/run/user/1000` symlink with an unprivileged `O_NOFOLLOW` socket relay and validates dotted Qubes gateway names; enforces `0600` private-key creation & owner-only directory checks in `tor-ctrl-onion` and `anon-auth-autogen` (the companion `anon-verify` `has.bsh` / `$qubes_vm_type` fix, `S8-AG-01`, is now upstream — commit `996d805`, released in `anon-gw-anonymizer-config` `3:22.1-1` at `d498a4a` on 4 December 2026 — so the verified patch was rebased onto `d498a4a` and carries only the `anon-auth-autogen` key-permission fix, `S8-AG-02`); and syncs `kicksecure` feature changes/deletions cleanly in `dom0`.

## Am I affected? (Read-only check inside Whonix)

```bash
# In anon-whonix:
sudo nft list chain inet filter output 2>/dev/null | grep -E 'ip protocol|meta l4proto' || true
```

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 (`tirdad` kernel C module & `sclockadj.c`: `0` dynamic indirect calls) & Class A2 (Whonix Python/Bash/`yaml.safe_load`/`nf_tables`); `PC_CONTROLLED = 0` pre & post
- **What the proof shows:** In plain English: none of the Whonix or Kicksecure issues (`onion-grater`, `sdwdate`, `whonix-firewall`, `tirdad`, `replace-ips`, `qubes-core-admin-addon-whonix`) allows CPU instruction-pointer takeover or shell execution across a workstation→gateway boundary. `elf_cfg_check.py --assert-zero-indirect-calls` on Kbuild and userspace `tirdad.o` plus `sclockadj.o` proves **`0` dynamic indirect calls and `0` indirect jumps** (`livepatch` redirects via `ftrace` `RET` to immutable `.text`, matching the booted Clang kCFI `6.18.65` verification). `py_ast_boundary_check.py --assert-clean` across all 21 upstream Whonix Python files (`100%` `yaml.safe_load`, `0` `eval`/`exec`/`shell=True`) plus obscure-mechanism checks ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M10`/`M11`: `!!python/object/apply` `ConstructorError` and `replace-ips` `O_DIRECTORY | O_NOFOLLOW` / `O_NONBLOCK` `.bashrc` & `/proc/self/mem` symlink/FIFO rejection) confirm `PC_CONTROLLED = 0` and `0` command executions pre & post.
- **Proof artifacts & recorded trace:** [`lane-16-whonix-kicksecure.md`](../../verification/pc-control-proofs/proofs/lane-16-whonix-kicksecure.md) (JSON verdict: [`lane-16-whonix-kicksecure.json`](../../verification/pc-control-proofs/verdicts/lane-16-whonix-kicksecure.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-16-whonix-kicksecure/tests/run_test.py
  ```

