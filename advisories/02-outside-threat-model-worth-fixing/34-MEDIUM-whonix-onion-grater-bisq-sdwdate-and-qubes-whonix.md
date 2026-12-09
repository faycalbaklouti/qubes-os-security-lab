# Whonix `onion-grater` opt-in profile & multi-line event filtering, `sdwdate` response streaming, and `qubes-whonix` hardening (non-QSB)

> **Non-QSB scope & verification summary:** Default `sys-whonix` (`30_whonix-default.yml`) is **not** affected by the `onion-grater` profile/regex findings (`02-opus` confirmed `OG-01` requires enabling opt-in `40_bisq`/`40_cwtch`/`40_haveno`, and `OG-02`/`OG-03` affect custom rewrite/alternation profiles). An earlier static-audit claim (`SDW-02`, alleging `sdwdate-clock-jump` failed under `root` via `privleap` after Qubes resume) was **REFUTED** by source audit (`02-opus`) and in a `privleapd 7.1` Debian container (`root` exits `0`), and is **not** claimed or patched.

In plain English: (1) inside `sys-whonix`, enabling the optional `40_bisq` `onion-grater` profile lets one workstation turn off Tor for all workstations on that gateway (`SETCONF DisableNetwork=1`) or observe `.onion` addresses fetched by other workstations (`HS_DESC RECEIVED`), and custom `onion-grater` profiles have multi-line event, `|`-regex, and `None`-key `onion-grater-merger` (`40_wahay` or empty `.yml`) bugs; (2) `sdwdate`'s `url_to_unixtime` helper buffers entire HTTP response bodies and follows redirects even though it only reads the `Date` header; and (3) `qubes-whonix`'s `replace-ips` can corrupt partial IPv4/IPv6 matches in `torrc`, while opt-in `qubes-remote-support-provider` lacks archive/SSH input checks.

| | |
|---|---|
| **Finding IDs** | `OG-01`..`03`, `OG-05`, `OG-06`, `SDW-01`, `QW-01`, `QW-02` *(refuted & excluded: `SDW-02`, `QW-03`)* |
| **Classification** | **Outside QSB bar (`02-outside-threat-model-worth-fixing`, MEDIUM opt-in Whonix privacy/DoS & defense-in-depth)** |
| **Sources tested** | Upstream `HEAD`s in Debian `trixie` containers: `onion-grater` `83b5829` (`3:14.4-1`), `sdwdate` `3587cf4` (`3:29.6-1`), and `qubes-whonix` `a5f1775` (`1:25.8-1`) *(not live-tested in the lab's `sys-whonix`, which carried older `3:14.1-1` / `3:28.5-1` / `1:25.0-1` packages)*. |
| **Verification** | Real `tor 0.4.9.15` + `python3-stem 1.8.2` + `requests 2.32.3` + `mount --bind` + OpenSSH 10.0 container suites (`28/28` `onion-grater` + `30/30` adapted hostile checks, `6/6` `sdwdate`, `28/28` `qubes-whonix`: [build summary](../../verification/verified-patches/frontiers/build-whonix-frontier-SUMMARY.md)). |
| **Hostile reviews** | [`02-opus`](../../verification/verified-patches/frontiers/02-opus-hostile-verdict-lanes-5-6.md), [`04-gemini`](../../verification/verified-patches/frontiers/04-gemini-hostile-review-whonix-frontier.md) (all 8 round-1 review findings fixed in v2), & [`11-opus`](../../verification/verified-patches/frontiers/11-opus-hostile-review-qmgr-and-advisories-32-36.md) (`claude-fable-5-2` review unavailable). |
| **Verified patches** | [`onion-grater-main.patch`](../../patches/verified/frontiers/onion-grater-main.patch), [`sdwdate-main.patch`](../../patches/verified/frontiers/sdwdate-main.patch), [`qubes-whonix-main.patch`](../../patches/verified/frontiers/qubes-whonix-main.patch) (the `onion-grater` and `qubes-whonix` files were rebased in place on 5 December 2026; the follow-up [`p6-qubesd-net-whonix/onion-grater-main.patch`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/onion-grater-main.patch) stacks on the frontier `onion-grater` patch — [Advisory 49 §5](49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md#5-whonix-hardening-non-default-modes-and-example-profiles)) |

## Verified findings & fixes

1. **`onion-grater` (`OG-01`, `OG-02`, `OG-03`, `OG-05`, `OG-06`):**
   - **Opt-in `40_bisq.yml` (`OG-01`):** Upstream commit `a0bc80d` intentionally left `SETCONF DisableNetwork=[01]` open for legacy Bisq compatibility; because Bisq 2 only sends `DisableNetwork=0` and allowing `=1` lets one workstation disable Tor across a shared gateway, the patch restricts `SETCONF DisableNetwork` to `=0` and adds `own-onions-only` session tracking (`ADD_ONION`/`HSFETCH`) so `40_bisq.yml` no longer broadcasts other workstations' `HS_DESC RECEIVED` `.onion` lookups. *(**5 December 2026 update:** The same cross-workstation `HS_DESC` `.onion` exposure in opt-in `40_cwtch`, `40_haveno`, and `40_onionshare` is now fixed by adding `own-onions-only: true` in commit `4/4` of [`p6-qubesd-net-whonix/onion-grater-main.patch`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/onion-grater-main.patch) — see [Advisory 49 §5](49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md#5-whonix-hardening-non-default-modes-and-example-profiles); until patched, use dedicated Whonix-Gateway qubes when enabling those profiles.)*
   - **Multi-line events & regex alternation (`OG-02`, `OG-03`):** Rewrites multi-line `650-`/`650+` events line-by-line while preserving `650+` `.` data terminators and dropping incomplete/unmatched events fail-closed; wraps rule patterns in `re.fullmatch` `(?:...)` with scoped `(?i:...)` flag conversion while keeping bare-`\n` client compatibility.
   - **Merger & unsubscription (`OG-05`, `OG-06`):** Fixes `onion-grater-merger` `TypeError` crash when merging `None`-valued keys (e.g. `40_wahay.yml` or an empty `.yml` file over `30_whonix-default.yml`) while preserving `STREAM:` `suppress: true`, writes `30_autogenerated.yml` atomically, and iterates a copy when unsubscribing event listeners.
2. **`sdwdate` (`SDW-01`, `usr/bin/url_to_unixtime:120`):**
   - Replaces `requests.get(url, proxies=proxies)` with `with requests.get(url, proxies=proxies, stream=True, allow_redirects=False, timeout=(125, 125)) as data:` so only HTTP response headers are read (`255 KB` gzip payload memory reduced from `797 MiB` to `32 MiB`), `.onion` -> plaintext `http://` redirects are not followed, and `remote_times.py`'s 120-second `.onion` timeout budget + `general_timeout_error()` remain intact.
3. **`qubes-whonix` (`QW-01`, `QW-02`):**
   - `replace-ips`: Enforces left/right IPv4 & IPv6 token boundaries (`210.137.0.8` and IPv6 hex digits are no longer corrupted when replacing `10.137.0.8`), preserves `surrogateescape` bytes, and falls back cleanly to in-place `fsync` writes when `os.replace()` hits `EBUSY` on Qubes `bind-dirs`-mounted `/etc/tor/torrc` without advancing `whonix-ip-*` on error.
   - `qubes-remote-support-provider` (disabled by default): Validates archive member names/types/sizes (`<= 4096` bytes, blocking sparse bombs and symlinks), enforces `--no-same-owner --no-same-permissions`, validates single-line SSH key format before writing `known_hosts`, and rejects leading `-` hostnames + passes `--` to `ssh`.

## Am I affected? & Immediate workaround

Run inside **`sys-whonix`** (and any custom Whonix-Gateway qube):

```bash
ls -la /etc/onion-grater-merger.d/ /usr/local/etc/onion-grater-merger.d/ 2>/dev/null
grep -nE 'DisableNetwork(=\[01\]|\.\*)' /etc/onion-grater.d/30_autogenerated.yml 2>/dev/null && echo "AFFECTED (opt-in DisableNetwork=1 active)" || echo "not affected"
systemctl is-active onion-grater
```

If `/etc/onion-grater-merger.d/` and `/usr/local/etc/onion-grater-merger.d/` contain no optional `40_*` symlinks and the `grep` prints `not affected`, `OG-01` is not active. If you enable optional `onion-grater` profiles (`onion-grater-add 40_bisq` / `40_cwtch` / `40_haveno` / `40_onionshare`), isolate each such workstation behind its own dedicated Whonix-Gateway qube rather than sharing `sys-whonix` across unrelated workstations, and verify with `qvm-prefs <workstation> netvm`.

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 (`tirdad` kernel C module & `sclockadj.c`: `0` dynamic indirect calls) & Class A2 (Whonix Python/Bash/`yaml.safe_load`/`nf_tables`); `PC_CONTROLLED = 0` pre & post
- **What the proof shows:** In plain English: none of the Whonix or Kicksecure issues (`onion-grater`, `sdwdate`, `whonix-firewall`, `tirdad`, `replace-ips`, `qubes-core-admin-addon-whonix`) allows CPU instruction-pointer takeover or shell execution across a workstation→gateway boundary. `elf_cfg_check.py --assert-zero-indirect-calls` on Kbuild and userspace `tirdad.o` plus `sclockadj.o` proves **`0` dynamic indirect calls and `0` indirect jumps** (`livepatch` redirects via `ftrace` `RET` to immutable `.text`, matching the booted Clang kCFI `6.18.65` verification). `py_ast_boundary_check.py --assert-clean` across all 21 upstream Whonix Python files (`100%` `yaml.safe_load`, `0` `eval`/`exec`/`shell=True`) plus obscure-mechanism checks ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M10`/`M11`: `!!python/object/apply` `ConstructorError` and `replace-ips` `O_DIRECTORY | O_NOFOLLOW` / `O_NONBLOCK` `.bashrc` & `/proc/self/mem` symlink/FIFO rejection) confirm `PC_CONTROLLED = 0` and `0` command executions pre & post.
- **Proof artifacts & recorded trace:** [`lane-16-whonix-kicksecure.md`](../../verification/pc-control-proofs/proofs/lane-16-whonix-kicksecure.md) (JSON verdict: [`lane-16-whonix-kicksecure.json`](../../verification/pc-control-proofs/verdicts/lane-16-whonix-kicksecure.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-16-whonix-kicksecure/tests/run_test.py
  ```

