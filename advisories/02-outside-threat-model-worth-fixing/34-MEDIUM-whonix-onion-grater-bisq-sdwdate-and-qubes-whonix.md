# <a name="whonix-onion-grater-opt-in-profile--multi-line-event-filtering-sdwdate-response-streaming-and-qubes-whonix-hardening-non-qsb"></a>Opt-in onion-grater profiles let a workstation watch other workstations' onion services or switch off their Tor, plus sdwdate and qubes-whonix fixes

On a shared Whonix-Gateway with an optional control-port profile enabled, a workstation can see which onion services the other workstations publish and which onion addresses they look up. With the Bisq profile it can also switch off Tor for all of them. The default `sys-whonix` is not affected. If you enable `40_bisq`, `40_cwtch`, `40_haveno` or `40_onionshare`, give that workstation its own Whonix-Gateway.

This audit reports the onion-service leak upstream as a security issue: [Whonix/onion-grater#15][og15] and its fix [#16][og16] have carried the tag `[sec:mid]` since 14 December 2026, and no maintainer has answered yet. The attacker is a compromised workstation with command access to the gateway's control port. It sees which onion services other workstations publish and which addresses they look up, breaking isolation between workstations sharing a gateway such as `sys-whonix`. This needs one of the four opt-in profiles that allow `HS_DESC` events, and the default profile allows none. On Qubes-Whonix 18 (Qubes OS 4.3.2), with onion-grater `3:14.4-1` from the template and `40_bisq`, workstation A received all 39 `HS_DESC` events caused by the new onion service and the lookup of workstation B.

The page is in this folder because these profiles are opt-in. The other findings are not security vulnerabilities under the Qubes threat model. Switching off Tor for the other workstations only denies service, the event, regex and merger bugs affect custom profiles, and the sdwdate and qubes-whonix items are defence in depth. They are still worth fixing, because they weaken the isolation and privacy that Whonix exists to give.

| Status | 20 December 2026 |
|---|---|
| Severity | MEDIUM: opt-in Whonix privacy and denial of service, and defence in depth |
| Tag of this audit | `[sec:mid]` on onion-grater#15 and #16 |
| Threat model | The onion-service leak breaks the isolation between workstations in opt-in setups. The rest is outside the QSB bar. |
| Shown by | The onion-service leak live on Qubes-Whonix 18; the rest in container suites with real Tor |
| Upstream | onion-grater#15 and #16 open, with no answer (20 December 2026). The other findings are not reported. Kicksecure fixed the sdwdate finding on its own in `master` on 20 December 2026. No release has the fix yet. |
| Fix | Patches in this repository, and pull request #16 for the leak |
| Workaround | A dedicated Whonix-Gateway for each workstation that needs an opt-in profile |

## <a name="verified-findings--fixes"></a>What goes wrong

### Opt-in profiles pass other workstations' onion events, and Bisq's lets a workstation stop Tor

Upstream commit `a0bc80d` intentionally left `SETCONF DisableNetwork=[01]` open in `40_bisq.yml` for legacy Bisq compatibility. Bisq 2 only sends `DisableNetwork=0`. Allowing `SETCONF DisableNetwork=1` lets one workstation switch off Tor for everyone sharing the gateway.

The profile also lets a workstation subscribe to `HS_DESC` events, and onion-grater then forwards every such event on the gateway's Tor. A workstation sees the onion services that other workstations add and the lookups they make. The same exposure exists in the opt-in `40_cwtch`, `40_haveno` and `40_onionshare` profiles.

### Custom profiles mishandle multi-line events, alternation and merging

Rules mishandle multi-line events and regex alternation (`|`). The `onion-grater-merger` crashes with a `TypeError` on keys whose value is `None`, such as in `40_wahay` or an empty `.yml` file. These bugs affect custom profiles, not the default `30_whonix-default.yml`.

### sdwdate reads whole responses and follows redirects

The sdwdate helper `url_to_unixtime` needs only the `Date` header, but it buffers the entire HTTP response body and follows redirects.

### qubes-whonix corrupts partial address matches and trusts remote-support input

`replace-ips` can corrupt partial IPv4 and IPv6 matches in `torrc`. The opt-in `qubes-remote-support-provider` lacks archive and SSH input checks.

An earlier claim said that `sdwdate-clock-jump` failed under `root` through `privleap` after a Qubes resume. A source audit and a `privleapd 7.1` Debian container, where `root` exits `0`, **REFUTED** it. It is not claimed or patched.

<details>
<summary>What each patch changes</summary>

For Bisq and `HS_DESC`, the patch restricts `SETCONF DisableNetwork` to `=0` and adds `own-onions-only` session tracking (`ADD_ONION`/`HSFETCH`), so `40_bisq.yml` no longer broadcasts other workstations' `HS_DESC RECEIVED` `.onion` lookups. On 5 December 2026 the same exposure in `40_cwtch`, `40_haveno` and `40_onionshare` was fixed by adding `own-onions-only: true` in commit `4/4` of [`p6-qubesd-net-whonix/onion-grater-main.patch`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/onion-grater-main.patch). See [Advisory 49 §5](49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md#5-whonix-hardening-non-default-modes-and-example-profiles).

For multi-line events and regex alternation, the patch rewrites multi-line `650-`/`650+` events line by line, keeps `650+` `.` data terminators, and drops incomplete or unmatched events fail-closed. It wraps rule patterns in `re.fullmatch` `(?:...)` with a scoped `(?i:...)` flag conversion, and keeps bare-`\n` client compatibility.

For the merger, the patch fixes the crash on `None`-valued keys, such as an empty `.yml` file merged over `30_whonix-default.yml`, while keeping `STREAM:` `suppress: true`. It writes `30_autogenerated.yml` atomically and iterates over a copy when it unsubscribes event listeners.

sdwdate (`usr/bin/url_to_unixtime:120`): the patch replaces `requests.get(url, proxies=proxies)` with `with requests.get(url, proxies=proxies, stream=True, allow_redirects=False, timeout=(125, 125)) as data:`. Reading only the HTTP response headers cut memory use for a `255 KB` gzip payload from `797 MiB` to `32 MiB`. Redirects from `.onion` to plaintext `http://` are not followed, and the 120-second `.onion` timeout budget of `remote_times.py` and `general_timeout_error()` stay intact.

For `replace-ips`, the patch enforces token boundaries on both sides for IPv4 and IPv6, so replacing `10.137.0.8` no longer corrupts a longer address that contains it, or IPv6 hex digits around it. It keeps `surrogateescape` bytes. It falls back cleanly to in-place `fsync` writes when `os.replace()` hits `EBUSY` on the `bind-dirs`-mounted `/etc/tor/torrc`, without advancing `whonix-ip-*` on error.

`qubes-remote-support-provider`: the patch validates archive member names, types and sizes (`<= 4096` bytes, blocking sparse bombs and symlinks), and enforces `--no-same-owner --no-same-permissions`. It validates the single-line SSH key format before writing `known_hosts`, rejects host names that start with `-`, and passes `--` to `ssh`.

</details>

## <a name="am-i-affected--immediate-workaround"></a>Am I affected?

Run this in **`sys-whonix`** and in any custom Whonix-Gateway qube:

```bash
ls -la /etc/onion-grater-merger.d/ /usr/local/etc/onion-grater-merger.d/ 2>/dev/null
grep -nE 'DisableNetwork(=\[01\]|\.\*)' /etc/onion-grater.d/30_autogenerated.yml 2>/dev/null && echo "AFFECTED (opt-in DisableNetwork=1 active)" || echo "not affected"
systemctl is-active onion-grater
```

A `40_bisq`, `40_cwtch`, `40_haveno` or `40_onionshare` symlink in either directory means that a workstation on this gateway can see the other workstations' onion events. `AFFECTED` from the `grep` means that it can also switch off their Tor. If the directories contain no optional `40_*` symlinks and the `grep` prints `not affected`, the opt-in profile items are not active.

## Workaround

If you enable optional onion-grater profiles (`onion-grater-add 40_bisq`, `40_cwtch`, `40_haveno` or `40_onionshare`), give each workstation that needs one its own Whonix-Gateway qube. Check the result with `qvm-prefs <workstation> netvm`.

## Fix and how it was tested

The patches are [`onion-grater-main.patch`](../../patches/verified/frontiers/onion-grater-main.patch), [`sdwdate-main.patch`](../../patches/verified/frontiers/sdwdate-main.patch) and [`qubes-whonix-main.patch`](../../patches/verified/frontiers/qubes-whonix-main.patch). The onion-grater and qubes-whonix files were rebased in place on 5 December 2026. The follow-up [`p6-qubesd-net-whonix/onion-grater-main.patch`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/onion-grater-main.patch) stacks on the frontier onion-grater patch.

The patches were tested on upstream `HEAD`s in Debian `trixie` containers: onion-grater `83b5829` (`3:14.4-1`), sdwdate `3587cf4` (`3:29.6-1`) and qubes-whonix `a5f1775` (`1:25.8-1`). They were not live-tested in the lab's `sys-whonix`, which carried the older `3:14.1-1`, `3:28.5-1` and `1:25.0-1` packages.

The container suites used real `tor 0.4.9.15`, `python3-stem 1.8.2`, `requests 2.32.3`, `mount --bind` and OpenSSH 10.0. They passed `28/28` onion-grater tests and `30/30` adapted hostile checks, `6/6` sdwdate tests and `28/28` qubes-whonix tests ([build summary](../../verification/verified-patches/frontiers/build-whonix-frontier-SUMMARY.md)).

Unlike this repository's patch, the upstream pull request [#16][og16] has no profile option: each remote client gets upload events only for the onion services it added, and lookup events only for the addresses it looked up. Tor doesn't say which connection caused a lookup, so a workstation that looked up an address still sees later lookups of the same address by other workstations.

## Upstream

[Whonix/onion-grater#15][og15] reports the `HS_DESC` part of the Bisq finding for all four opt-in profiles that allow it, and [Whonix/onion-grater#16][og16] is its open fix.

Kicksecure fixed the sdwdate finding on its own. Since 20 December 2026, the helper on `master` reads only the response headers and doesn't follow redirects, as in this audit's patch ([code][sdw-master]). No sdwdate release has the fix yet: the newest tag, `29.7-1`, doesn't contain it.

No upstream issue or pull request covers the other findings.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

No tested Whonix or Kicksecure issue gave a workstation control of its gateway's instruction pointer (`RIP`) or shell execution there, before or after the fixes (`PC_CONTROLLED = 0`). The check covered onion-grater, sdwdate, `whonix-firewall`, `tirdad`, `replace-ips` and `qubes-core-admin-addon-whonix`, with static analysis of the code and binaries.

<details>
<summary>What the check found, the proof files and the command to re-run it</summary>

The proof index files the C code (the `tirdad` kernel module and `sclockadj.c`) as Class A1, with `0` dynamic indirect calls, and the Whonix Python, Bash, `yaml.safe_load` and `nf_tables` code as Class A2.

`elf_cfg_check.py --assert-zero-indirect-calls` on the Kbuild and userspace `tirdad.o` and on `sclockadj.o` found `0` dynamic indirect calls and `0` indirect jumps. `livepatch` redirects through `ftrace` `RET` to immutable `.text`, which matches the booted Clang kCFI `6.18.65` check.

`py_ast_boundary_check.py --assert-clean` across all 21 upstream Whonix Python files found `100%` `yaml.safe_load` and `0` `eval`/`exec`/`shell=True`. The mechanism checks ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M10`/`M11`) confirm a `ConstructorError` on `!!python/object/apply`, and that `replace-ips` rejects `.bashrc` and `/proc/self/mem` symlinks and FIFOs through `O_DIRECTORY | O_NOFOLLOW` and `O_NONBLOCK`. They found `PC_CONTROLLED = 0` and `0` command executions before and after.

The proof is [`lane-16-whonix-kicksecure.md`](../../verification/pc-control-proofs/proofs/lane-16-whonix-kicksecure.md), with its JSON verdict [`lane-16-whonix-kicksecure.json`](../../verification/pc-control-proofs/verdicts/lane-16-whonix-kicksecure.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-16-whonix-kicksecure/tests/run_test.py
```

</details>

## Corrections to this page

The earlier claim about `sdwdate-clock-jump` under `privleap` is **REFUTED**, as [What goes wrong](#verified-findings--fixes) explains. A second claim, about qubes-whonix, is refuted and excluded too, because a hostile review found that its failure paths can't be reached in supported setups.

On 17 December 2026 the page got its upstream status: `onion-grater#15` and `#16`.

## Review records

<details>
<summary>Finding IDs and the hostile reviews (links)</summary>

The finding IDs are `OG-01` (the opt-in profiles), `OG-02` and `OG-03` (multi-line events and alternation), `OG-05` and `OG-06` (merger and unsubscription), `SDW-01` (sdwdate) and `QW-01` and `QW-02` (qubes-whonix). The refuted and excluded items are `SDW-02` and `QW-03`.

The hostile reviews are [`02-opus`](../../verification/verified-patches/frontiers/02-opus-hostile-verdict-lanes-5-6.md), which confirmed that `OG-01` needs an opt-in profile and that `OG-02`/`OG-03` affect custom rewrite and alternation profiles, [`04-gemini`](../../verification/verified-patches/frontiers/04-gemini-hostile-review-whonix-frontier.md), whose 8 round-1 findings were all fixed in v2, and [`11-opus`](../../verification/verified-patches/frontiers/11-opus-hostile-review-qmgr-and-advisories-32-36.md). The `claude-fable-5-2` review was unavailable.

</details>

[og15]: https://github.com/Whonix/onion-grater/issues/15
[og16]: https://github.com/Whonix/onion-grater/pull/16
[sdw-master]: https://github.com/Kicksecure/sdwdate/blob/631d765a8027c694c247765c777d57f79eb6a239/usr/bin/url_to_unixtime#L119-L124

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon and Claude Opus 5.5, patches by a model the records don't name, text by Claude Opus 5.5, text review by GPT 6.3 Astra.