# Whonix frontier fixes: onion-grater, sdwdate, qubes-whonix (v2)

> **5 December 2026 status note:** [`patches/verified/frontiers/onion-grater-main.patch`](../../../patches/verified/frontiers/onion-grater-main.patch) (`grouped_pattern()` / `40_bisq` check, `0` new `pylint` warnings) and [`qubes-whonix-main.patch`](../../../patches/verified/frontiers/qubes-whonix-main.patch) (`origin/master` rebase) were refreshed in place on 5 December 2026 ([`SHA256SUMS.txt`](../../../patches/verified/frontiers/SHA256SUMS.txt)), and follow-on Whonix `onion-grater` (`40_cwtch`/`40_haveno`/`40_onionshare` `own-onions-only` + control-byte/tokenization hardening) and `whonix-firewall` (`timesync-fail-closed` `oifname "lo"`) patches are in [`patches/verified/post-saturation/p6-qubesd-net-whonix/README.md`](../../../patches/verified/post-saturation/p6-qubesd-net-whonix/README.md).

Date: 2026-12-03. Input: `../lane6-whonix-frontier/report.md`, then the
hostile review `../verify-gemini-whonix/report.md` (gemini-4-carbon) and the
verification ledger `../verify-opus-56/report.md`. This is **v2**, after the
review. The reviewed version is kept as git tag `v1-review` in each
`src/<repo>`, and its patches are in `patches/v1/`.

Everything was built and tested on the AWS lab host in this directory.
Nothing in `/srv/qubes-lab/repos/`, dom0 or the Qubes lab VMs was changed.
**None of this meets the QSB bar** (see "Threat model"). A Fable review
of v2 is still pending.

"Real daemons" means real `tor` 0.4.9.15 and the real onion-grater code
in a Debian trixie container with no network, addressed like Qubes
(workstation `10.137.0.20` -> gateway `10.137.0.1:9051`). That is **not** a
live test on Qubes `sys-whonix`. "Source-bound test" means the real
upstream or patched code with only Tor, Qubes tools or the network replaced.

## Results, most important first

| # | Issue | How it was proven | Plain-English impact | Fix (commit) |
|---|---|---|---|---|
| 1 | **HS_DESC events of other workstations** (OG-01 part 3; the "real privacy nuance" in verify-opus-56) | Source-bound test: real onion-grater code and real stem events. The reviewer's corrected check `[5b]` shows upstream and v1 forwarding them. | With the optional Bisq, Cwtch, Haveno or OnionShare profile enabled, any Whonix-Workstation can watch, in real time, which onion services the **other** workstations on the same gateway visit or publish, with the onion address. Not shown live. | onion-grater `dba9368` (new event option `own-onions-only`), `d40afeb` (enabled for `40_bisq.yml`) |
| 2 | **OG-01**: `40_bisq.yml` lets a workstation run `SETCONF DisableNetwork=1` | Real daemons, shipped profile: Tor's `DisableNetwork` went `0` -> `1` (upstream); stays `0` with `510 Command filtered` (patched) | With the Bisq profile enabled, one compromised workstation can switch off Tor for every workstation on that gateway until Tor restarts. Outage only. | onion-grater `66a1107` |
| 3 | **SDW-01**: `url_to_unixtime` downloads the whole body and follows redirects | Real script and requests/urllib3/PySocks, local SOCKS5 proxy, local servers | One bad time server can push sdwdate to ~800 MiB with a 255 KB answer, or make it take the time from another (e.g. clearnet) server by redirecting. One server cannot set the clock alone (median of 3). No out-of-memory kill of `sys-whonix` shown. | sdwdate `1de8f54` |
| 4 | **QW-01**: `qubes-remote-support-provider` trusts the received archive | Real script; only wormhole, qvm-copy, ssh, qubesdb-read stubbed | A malicious remote party can add `@cert-authority *` lines to `~/.ssh/known_hosts`, copy local files into `~/.ssh` through symlinks, make `qvm-copy` send 10 GiB into `sys-whonix` with a 741 byte archive, or break `~/.ssh` with a mode-0000 file. | qubes-whonix `8daab48` |
| 5 | **OG-02**: multi-line events skip the redaction rules | Real daemons with a custom profile; stem parses every rewritten event | Only custom profiles that redact multi-line events. Upstream forwarded them unredacted; v1 could corrupt the protocol stream; v2 keeps it valid or drops the event. | onion-grater `022e6dc` |
| 6 | **OG-03**: patterns with a top-level `\|` are not anchored | Real daemons with a custom profile: `GETINFO version config-text` returned Tor's whole config (upstream) | Only custom profiles. v2 also keeps `(?i)` inline flags and clients ending lines with a bare `\n` working. | onion-grater `e1170fa` |
| 7 | **OG-06**: `onion-grater-merger` crashes and writes non-atomically | Real merger with Whonix's real default profile | With `40_wahay` added, or an empty `.yml` file, onion-grater did not start at all. An interrupted merge left a half-written rules file. | onion-grater `7324388`, `df5aa55` |
| 8 | **QW-02**: `replace-ips` rewrites parts of other addresses, can empty files | Real `replace-ips` code, real `mount --bind` | `210.137.0.8` became another address; a `torrc` with one non-UTF-8 byte was left empty. No security impact demonstrated. | qubes-whonix `7152e86`, `e421e6f`, `aa8a19c` |
| 9 | **OG-05**: `SETEVENTS` keeps one listener; lower-case commands crash rewrite rules | Source-bound tests | Correctness only (events that were allowed anyway; the client's own session). | onion-grater `b60fcc0`, `7de8e63` |

## How each review finding was resolved

Every row has a test in `tests/` that fails on v1 and passes on v2.

| Finding | Problem in v1 | Resolution in v2 |
|---|---|---|
| OG-REV-01 | Event rewriting stripped lines, dropped the `.` that ends `650+` data, and could drop the final `650 ` line, so stem read later replies as part of the event | Lines are no longer stripped; the `.` of a data block is kept; if the rewritten lines are not a complete event any more, the event is dropped (fail closed). Tests parse the output with `stem.socket.recv_message()`. |
| OG-REV-02 | `(?:` + pattern moved `(?i)` away from the start (`re.PatternError` in Python 3.11+) | Leading inline flags become flags of the group: `(?i)newnym` -> `(?i:newnym)`. Also: a bare `\n` line ending is handled again (regression noted by verify-opus-56). |
| OG-REV-03 (merger) | A comment-only `.yml` crashed the merger | Files without filters are skipped. See the deliberate choice below for `STREAM:`. |
| OG-REV-03 (40_bisq) | `HSDIR_INDEX=\S+` dropped UPLOAD if Tor adds fields; cross-workstation `HS_DESC RECEIVED` forwarded and not mentioned | Pattern accepts more `KEY=VALUE` fields; `HS_DESC` is scoped with the new `own-onions-only` option (finding #1 above). |
| QW-REV-01 | `os.replace()` fails with `EBUSY` on files persisted with Qubes bind-dirs, and the new IP was still saved, so `torrc` kept the old address for good | On `EBUSY`/`EXDEV` the file is written in place (still with `surrogateescape`). The last known IP is kept if any file could not be written. Tested with a real `mount --bind` and a read-only bind mount. |
| QW-REV-02 | 741 byte GNU sparse archive delivered a 10 GiB `1.auth_private` to `qvm-copy`; archive modes kept (0000, setuid) | Before extracting: only the receiver's 7 members, regular files at most 4096 bytes by their listed (full) size; `--no-same-owner --no-same-permissions`; `chmod -R u=rwX,go=`; readable, small regular files checked before `~/.ssh` is created. |
| QW-REV-03 | `10.137.0.8.9`, `10.137.0.8.example.onion`, `10.137.0.0.1` still rewritten; unbracketed `IPv6:PORT` no longer rewritten | IPv4: no digit, and no `.` followed by a digit or letter, after the address. IPv6: no hex digit and no further `:group:` after it, so `fd19:c33d:88bc::10:9050` is replaced again but `...::10:5:6` is not. |
| SDW-REV-01 | `timeout=(30, 30)` cut the 120 s onion budget of `remote_times.py` and turned `timeout` into `error`, so `general_timeout_error()` never fired | `timeout=(125, 125)`: `remote_times.py`'s 120 s kill fires first again (status `timeout`). Tested with the real `run_command()`, `check_remote()` and `general_timeout_error()`. |
| SDW-REV-02 | SUMMARY claimed `url_to_unixtime` bounds slow servers | Corrected: a server sending its headers slowly is still bounded only by `remote_times.py`'s 120 s, as upstream. stream=True still means the body is never awaited. |

### Deliberate choice: `STREAM:` without options does not lift `suppress: true`

OG-REV-03 suggested that a higher-priority file with `STREAM:` (no options)
should win over Whonix's `STREAM: {suppress: true}`. **v2 does not do
that.** An empty value now merges like an empty dictionary, so Whonix's
`suppress: true` still applies. STREAM events carry the destination of
every connection of every workstation on the gateway, and `40_wahay.yml`
only lists `STREAM:`. With the suggested rule, `sudo onion-grater-add 40_wahay`
would send all of that to every workstation. The review itself calls the
kept suppression "as intended on a shared Whonix-Gateway" for 40_wahay
(section 1.4). A profile can still lift it explicitly with `suppress: false`
(tested). This is the only reviewer expectation that v2 does not follow.

### a0bc80d and `DisableNetwork=1` (checked, as asked)

verify-opus-56 reads upstream `a0bc80d` as keeping `=1` on purpose, and the
request mentions a Bisq "emergency shutdown button". I found no evidence
for either:

- The `a0bc80d` message only fixes `DisableNetwork.*` letting other options
  through; it does not mention `=1` or an emergency feature.
- Bisq 2 sends `SETCONF DisableNetwork=0` only (bisq-network/tor
  `BootstrapService`), and no SETCONF when it detects Whonix
  (`TorServiceWhonixTest`). Its only `=1` was `TorController.shutdown()`,
  paired with `SIGNAL TERM` to stop the Tor that Bisq itself had started,
  and removed in 2023 (bisq2 `0c9708a8`), before Bisq 2 supported Whonix.
- Bisq 1 (netlayer) sends `=1` only when stopping its own Tor; with an
  external Tor, `ExternalTor.shutdown()` only removes its onion services.
  Current Bisq 1 uses the Bisq 2 Tor library.

So v2 still refuses `=1`, now in its own commit (`66a1107`) so upstream can
drop that one hunk if they know of a use.

## The reviewer's adversarial tests

I ran the reviewer's 5 scripts **unmodified** (mounted read-only) against
upstream, v1 and v2: `logs/gemini-adv/`. Four harness defects affect some
checks the same way on every tree. They are shown in the logs and fixed in
adapted copies, `tests/gemini-adapted/` (each change marked `# ADAPTED:`,
diff in `ADAPTATIONS.diff`):

1. Script 1 builds `650 STREAM 1 ` for check `[4c]`, which stem itself
   rejects ("STREAM event didn't have a target"), so the script stops
   before onion-grater runs and `[4c]`..`[6]` never execute (all trees).
   Adapted: the `650 WARN ` event of part 2.
2. `[2a]` and `[5b]` replace `h.wfile` after the session was created, but
   the session keeps the old buffer, so both always print `''`. With that
   fixed, `[5b]` shows upstream **and v1 forwarding** the other
   workstation's `HS_DESC RECEIVED`.
3. sdwdate `[3]` uses the real 120 s `run_command()` only for `TARGET=src`
   (a 5 s wait for any other tree name), and its "hanging" proxy gives up
   after 60 s, so `url_to_unixtime` always ends with a connection error at
   60 s. Adapted: real `run_command()` for every tree, proxy hangs 600 s.
4. `[5a]` sends an UPLOAD for an onion the session never created, which v2
   now correctly drops as another workstation's. Added `[5a']`: the same
   event after the session's own `ADD_ONION` (the original stays).

`tests/gemini-adapted/evaluate.py` applies a written pass criterion to each
of the 30 checks (`logs/gemini-adapted/EVALUATION.txt`):

| Harness | upstream | v1 | v2 |
|---|---|---|---|
| Unmodified scripts | 10/30 | 11/30 | 23/30 (the 7 others are the 4 defects above) |
| Adapted scripts | 11/30 | 11/30 | **30/30** |

Check `[6]`/`[6a]` is scored with my criterion (see "Deliberate choice").
The reviewer's own `[1]` PAX archive is 961-980 bytes, close to the
provider's 1000 byte limit, so it can fail at random on any tree; my test
uses fixed tar metadata (about 666 bytes).

## Test evidence

Container: Debian trixie, Python 3.13.5, pytest 8.3.5, stem 1.8.2, requests
2.32.3, urllib3 2.3.0, PySocks 1.7.1, tor 0.4.9.15, GNU tar 1.35, OpenSSH
10.0p1, bash 5.2.37, shellcheck 0.10.0 (`logs/container-versions.txt`).
`--network=none`; `--cap-add=SYS_ADMIN` only for `mount --bind`.

| Suite | upstream | v1 (reviewed) | v2 | Logs |
|---|---|---|---|---|
| onion-grater (28 tests) | 19 failed, 9 passed | 12 failed (the review findings), 16 passed | **28 passed** | `logs/onion-grater-{baseline,v1,src}.log` |
| sdwdate (6 tests) | 4 failed, 2 passed | 3 failed (SDW-REV-01), 3 passed | **6 passed** | `logs/sdwdate-*.log` |
| qubes-whonix (28 tests) | 18 failed, 10 passed | 10 failed (QW-REV-01..03), 18 passed | **28 passed** | `logs/qubes-whonix-*.log` |
| Per commit (15 commits) | each commit's tests fail at its parent | | and pass at the commit; all regression guards pass at every commit | `logs/percommit/SUMMARY.txt` |
| Real daemons, onion-grater | OG-01, OG-02, OG-03 "VULNERABLE" | | all "NOT AFFECTED" | `logs/live-onion-grater-{baseline,src}.log` |
| sdwdate transcript | redirect followed, 5.6 s stall, 797 MiB | | no redirect, 0.1 s, 32 MiB | `logs/live-sdw01-{baseline,src}.log` |
| SDW-02 premise | root `leaprun` works: refuted | | not patched | `logs/live-sdw02-privleap-baseline.log` |
| Static | `bash -n` OK; shellcheck only the pre-existing SC1091 note | | same | `logs/static-checks.log` |

Tests whose name contains `regression` pass on upstream too: they guard
behavior that must not change (the reviewed v1 broke several of them).

## Retracted or downgraded claims

- **SDW-02 is refuted (not patched).** With the real privleapd 7.1 and
  upstream sdwdate, root running `sdwdate-clock-jump` (as `suspend-post`
  does) exits 0, creates `/run/sdwdate/clock_jump_do_once` owned by
  `sdwdate` and restarts sdwdate; the nested `leaprun` case also works,
  and an unauthorized account is refused (control). Root has been a
  persistent, fully authorized privleap user since privleap 1.0.
- **QW-01:** `qvm-copy` sends a symlink as a symlink (`pack.c` uses
  `lstat`), so there is no file disclosure through it; `..` members were
  already refused by GNU tar.
- **OG-01, `HS_DESC UPLOAD` fields:** computable from the onion address
  and the public consensus; redacted for consistency only.
- **SDW-01:** an out-of-memory kill of `sys-whonix` was not shown, only the
  memory use of `url_to_unixtime`. The 30 s timeout of v1 is withdrawn
  (SDW-REV-01/02).

## Threat model

None of this meets the QSB bar: optional Whonix profiles, custom
profiles, a malicious time source or remote-support peer, availability, or
data inside one qube. Suggested folder:
`advisories/02-outside-threat-model-worth-fixing/`. Finding #1 is a
credible Whonix privacy report; verify-opus-56 describes the live test
that would demonstrate it (two workstations on an updated
whonix-gateway-18, `SETEVENTS HS_DESC` on one, visit an onion on the
other).

## Am I affected? Workarounds and checks (in sys-whonix)

**HS_DESC of other workstations (#1).** Affected if the merged rules allow
HS_DESC events: `grep -n 'HS_DESC:' /etc/onion-grater.d/30_autogenerated.yml`.
After the update, `grep -n 'own-onions-only' /etc/onion-grater.d/30_autogenerated.yml`
shows the scoping. Without the update the only workaround is to remove
the profile (`sudo onion-grater-remove 40_bisq`, likewise `40_cwtch`,
`40_haveno`, `40_onionshare`). v2 only scopes `40_bisq.yml`, whose
HS_DESC use was checked in Bisq's code. When `40_bisq` is merged with
another of these profiles the option applies to the merged rules as well.

**OG-01 (`DisableNetwork=1`).**

    grep -nE 'DisableNetwork(=\[01\]|\.\*)' /etc/onion-grater.d/30_autogenerated.yml && echo AFFECTED || echo "not affected"

Workaround until the update:

    sudo cp --remove-destination /usr/share/doc/onion-grater-merger/examples/40_bisq.yml /usr/local/etc/onion-grater-merger.d/40_bisq.yml
    sudo sed -i -e 's/DisableNetwork=\[01\]/DisableNetwork=0/' -e 's/DisableNetwork\.\*/DisableNetwork=0/' /usr/local/etc/onion-grater-merger.d/40_bisq.yml
    sudo systemctl restart onion-grater

Verify: the `grep` prints "not affected" (tested on both profile versions,
`logs/og01-workaround-check.log`). After updating, run
`sudo onion-grater-add 40_bisq` again to restore the symlink.

**OG-06.** Affected if `systemctl status onion-grater` shows the merger
failing with `TypeError`. Workaround: remove `40_wahay` and any empty
`.yml` from `/etc/onion-grater-merger.d/` and `/usr/local/etc/onion-grater-merger.d/`.

**OG-02 / OG-03.** Only custom profiles: write `(a|b)` instead of a
top-level `a|b`, and use `suppress: true` instead of `response:` rules for
multi-line events (`CONF_CHANGED`, `NS`).

**SDW-01.** Affected if `grep -n "requests.get(url, proxies=proxies)" /usr/bin/url_to_unixtime`
matches. No configuration workaround.

**QW-01 (provider qube).** Affected if
`grep -n 'ssh "${hostname}"' /usr/bin/qubes-remote-support-provider`
matches. Only accept codes from people you trust, use a disposable qube,
and check afterwards that `~/.ssh/known_hosts` has one line without
`@cert-authority` or `*`.

**QW-02.** Check that no address in `/etc/tor/torrc` or
`/usr/local/etc/torrc.d/50_user.conf` contains the address in
`/var/cache/qubes-whonix/whonix-ip-gateway` as part of a longer address,
and that the files are valid UTF-8 (`iconv -f utf-8 -t utf-8 FILE >/dev/null`).

## The patches

Branch `fix/security-hardening` in `src/<repo>` on upstream `master`
(onion-grater `83b5829`, sdwdate `3587cf4`, qubes-whonix `a5f1775`, all
current upstream heads). Every commit has
`Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`.
`patches/<repo>/000N-*.patch` and `patches/<repo>.patch`, also copied to
`/srv/qubes-lab/patches/<repo>.patch` (they still held my v1 exports).
`git am` of each onto a fresh upstream clone gives a tree identical to the
tested `src/<repo>`.

- onion-grater (10): `e1170fa` whole-string patterns (+ inline flags,
  bare `\n`) · `022e6dc` events line by line, fail closed, valid framing ·
  `b60fcc0` unsubscribe all · `7de8e63` lower-case commands ·
  `dba9368` option `own-onions-only` · `66a1107` no `DisableNetwork=1` ·
  `3b60618` redact UPLOAD · `d40afeb` scope HS_DESC in `40_bisq.yml` ·
  `7324388` merger: empty values and files · `df5aa55` merger: atomic write
- sdwdate (1): `1de8f54` headers only, no redirects, `timeout=(125, 125)`
- qubes-whonix (4): `7152e86` address boundaries · `e421e6f` atomic
  rewrite with bind-dirs fallback · `aa8a19c` keep last IP on failed write ·
  `8daab48` validate the remote-support archive

## Not done

- No live test on the Qubes lab `sys-whonix` (dom0 out of scope); its
  template has older packages (onion-grater 14.1, sdwdate 28.5,
  qubes-whonix 25.0) and freshness is unverified.
- Fable review of v2: pending.
- `own-onions-only` is not enabled for `40_cwtch`, `40_haveno`,
  `40_onionshare`: their use of HS_DESC was not checked.
- OG-04, the rest of OG-05/OG-06, SDW-03..05, QW-03 were not in scope.
