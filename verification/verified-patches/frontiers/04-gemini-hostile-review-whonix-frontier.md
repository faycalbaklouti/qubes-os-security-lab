# Hostile Opposite-Model-Family Patch & Regression Review — Whonix / Kicksecure Frontier (`onion-grater`, `sdwdate`, `qubes-whonix`)

- **Reviewer Model:** `gemini/gemini-4-carbon`
- **Date:** 2026-12-03
- **Audited Build Directory:** `/srv/qubes-lab/runs/frontiers-20261203/build-whonix-frontier/` (`patches/{onion-grater,sdwdate,qubes-whonix}.patch`, `SUMMARY.md`, `tests/`)
- **Audited Upstream Baseline Repos (`/srv/qubes-lab/repos/`):**
  - `onion-grater` @ `83b58299ff12da860cb88c40fccc92eadeeb59dd`
  - `sdwdate` @ `3587cf463a49f55219c000c6d3a736db57ca3061`
  - `qubes-whonix` @ `a5f177505bf505ccdc07c8a177b2572800af1503`
- **Execution Environment:** `localhost/whonix-frontier-test:trixie` (`--network=none`, read-only mount `-v .../build-whonix-frontier:/w:ro`, logs & harnesses saved in `/srv/qubes-lab/runs/frontiers-20261203/verify-gemini-whonix/`). `dom0`, `/srv/qubes-lab/vm`, `/srv/qubes-lab/repos`, local `/tmp`, and `virtgpu*` were never touched.

---

## Executive Verdict: **HOLD — REVISIONS REQUIRED IN ALL THREE PATCHES**

All three patch series apply cleanly via `git am` onto their respective upstream `master` heads (producing trees byte-identical to `src/<repo>`) and pass the build lane's existing pytest suites (`14/14` in `onion-grater`, `4/4` in `sdwdate`, `13/13` in `qubes-whonix`). Threat-model placement in `SUMMARY.md` (**non-QSB**, `advisories/02-outside-threat-model-worth-fixing/`) and the retractions of `SDW-02` (`privleapd` root authorization) and `QW-01`'s `qvm-copy` symlink claim (`lstat` in `pack.c`) are **verified accurate**.

However, hostile adversarial testing in `localhost/whonix-frontier-test:trixie` uncovered **four concrete regressions / protocol bugs** and **three security bypasses / incomplete fixes** introduced or left open by the patches that **must be fixed before publishing or submitting upstream**:

| Rank | ID | Severity | Patch & Commit | What Breaks or Bypasses the Patch (Plain English) | How Proven (`verify-gemini-whonix/`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | **OG-REV-01** | **HIGH (Regression / Protocol Corruption)** | `onion-grater.patch` (`c917404`, `usr/lib/onion-grater:406-421`) | `rewrite_event_lines()` strips the mandatory `.\r\n` terminator from `650+` data events (like `NS`, explicitly cited in `c917404` and `SUMMARY.md`) and can drop the final `650 ` end-line of `650-` events via catch-all `.* -> ''`, causing `stem`/ControlPort clients to swallow subsequent `250 OK` command replies or deadlock forever; `lines.strip()` also strips trailing spaces before regex matching (`"650 WARN \r\n"` dropped). | Container test with real `stem.socket.recv_message()`: `baseline` parses cleanly; `src` swallows `250-version=0.4.9.15\r\n250 OK\r\n` into the `650` event (`4a`) or raises `ProtocolError` / hangs (`4b`), and drops `"650 WARN \r\n"` (`4c`). (`adv-onion-grater-src.log`, `adv-onion-grater-part2-src.log`) |
| 2 | **QW-REV-01** | **HIGH (Regression + State Poisoning)** | `qubes-whonix.patch` (`0284952`, `usr/lib/qubes-whonix/replace-ips:205-237,315-335`) | `write_file_atomic()` calls `os.replace()` over `/etc/tor/torrc` or `/etc/resolv.conf.whonix`. If an admin persists that file with Qubes `bind-dirs` or `custom-persist` (`mount --bind`), the kernel rejects `rename(2)` with `EBUSY`. `replace_ip()` catches `IOError`, leaves the stale IP in `torrc`, **and still writes the new IP to `/var/cache/qubes-whonix/whonix-ip-gateway`** (because earlier files succeeded), permanently wedging `torrc` on the old IP across reboots. | Container test with real `mount --bind`: `baseline` updates `etc_torrc` to `10.138.5.1`; `src` logs `ERROR`, leaves `10.137.0.8` in `etc_torrc`, and writes `10.138.5.1` to `whonix-ip-gateway`. (`adv-qubes-whonix-{baseline,src}.log`) |
| 3 | **SDW-REV-01** | **HIGH (Regression)** | `sdwdate.patch` (`c58584d`, `usr/bin/url_to_unixtime:120-137`) | Adding `timeout=(30, 30)` + `sys.exit(5)` inside `url_to_unixtime` (1) cuts Tor's v3 `.onion` 6-hop rendezvous budget by **4x** (from `remote_times.py`'s 120s down to 30s, breaking slow `.onion` circuits), and (2) makes `url_to_unixtime` exit `5` (`status='error'`) before `remote_times.py`'s 120s `TimeoutExpired` (`status='timeout'`), turning `SdwdateClass.general_timeout_error()` (`sdwdate.py:290,752`) into **unreachable dead code** when the internet is down. | Container test with real `SOCKS5` proxy + `remote_times.py` + `SdwdateClass`: 31.5s `.onion` connect -> `baseline` `exit=0` (`1796299200`), `src` `exit=5`; hung network -> `baseline` `general_timeout_error=True`, `src` `general_timeout_error=False`. (`adv-sdwdate-{baseline,src}.log`) |
| 4 | **QW-REV-02** | **HIGH (Security Bypass)** | `qubes-whonix.patch` (`399811a`, `usr/bin/qubes-remote-support-provider:136-175,180-227,273`) | A **741-byte** GNU sparse `.tar.gz` (`--format=gnu --sparse`) passes `file_size < 1000` and `tar --list --verbose` (which prints `-rw-r--r--`, matching `-*`) with **`exit 0`**, extracting a **10 GiB** `1.auth_private` passed directly to `qvm-copy` (which streams all 10 GiB of zeros over qrexec into `sys-whonix`'s `/rw` `~/QubesIncoming`, filling disk). Also omits `--no-same-owner --no-same-permissions` (preserving `04755` SUID when run as root, and wedging `~/.ssh` on `0000`-mode `id_ed25519`). | Container test: 741-byte sparse `.tar.gz` -> `provider_exit=0`, `qvm-copy` receives `10,737,418,240`-byte regular file (`adv-sparse-pass-src.log`); `0000`-mode `id_ed25519` wedges `~/.ssh` (`adv-qubes-whonix-src.log`). |
| 5 | **SDW-REV-02** | **MEDIUM (Incomplete Fix / Overclaim)** | `sdwdate.patch` (`c58584d`, `usr/bin/url_to_unixtime:125`) & `SUMMARY.md` | `timeout=(30, 30)` is a per-`recv()` idle timeout, **not** a total header deadline. A malicious `.onion` server dripping 1 HTTP header byte every 6s for 36s (`> 30s`) does not time out at 30s; it stalls up to `remote_times.py`'s 120s limit and skews `half_took_time` by up to ~59.5s. | Container test: 6 header bytes x 6s (36s total) -> `src` `exit=0`, `elapsed=36.11s`, `half_took_time skew=18.1s`. (`adv-sdwdate-src.log`) |
| 6 | **OG-REV-02** | **MEDIUM (Regression on Custom Profiles)** | `onion-grater.patch` (`640428e`, `usr/lib/onion-grater:338,378`) | Wrapping `"(?:" + pattern + ")"` shifts leading Python inline regex flags (e.g. `(?i)newnym`) from index 0 to index 3, crashing the client session thread in Python 3.11+ (Debian trixie Python 3.13.5) with uncaught `re.PatternError`. | Container test: `pattern: '(?i)newnym'` -> `baseline` `OK` (`['SIGNAL newnym']`); `src` crashes with `PatternError: global flags not at the start of the expression at position 3`. (`adv-onion-grater-{baseline,src}.log`) |
| 7 | **QW-REV-03** | **LOW (Incomplete Fix + Edge-Case Regression)** | `qubes-whonix.patch` (`e97f06f`, `usr/lib/qubes-whonix/replace-ips:173-198`) | (1) IPv4 `after = r"(?![0-9])"` omits `.` (unlike `before = r"(?<![0-9.])"`), so `10.137.0.8.9`, `10.137.0.8.example.onion`, and `10.137.0.0.1` are still rewritten; (2) IPv6 `after = r"(?![0-9a-fA-F:])"` forbids `:`, breaking replacement on unbracketed `IPv6:PORT` strings (e.g. `Proxy=fd19:c33d:88bc::10:9050`). | Container test (`adv-qubes-whonix-{baseline,src}.log`). Standard bracketed Tor `tor-service-defaults-torrc.anondist.base` (`[IPv6]:PORT`) verified unaffected across 2 boots. |
| 8 | **OG-REV-03** | **LOW (Edge Case + Unmentioned Scope)** | `onion-grater.patch` (`7e5a879`, `be85d9d`) & `SUMMARY.md` | (1) In `onion-grater-merger`, `if final_obj is None: return parsing_obj` lets lower-priority `30_whonix-default.yml` (`STREAM: {suppress: true}`) overwrite higher-priority `50_custom.yml` (`STREAM:` / `None`); comment-only `.yml` files still crash with `TypeError`. (2) `40_bisq.yml` (`be85d9d`) still forwards cross-qube `HS_DESC RECEIVED` `.onion` lookups (unmentioned in `SUMMARY.md`), and `HSDIR_INDEX=\S+` drops `HS_DESC UPLOAD` if future Tor appends optional `KEY=VAL` tokens. | Container tests (`adv-onion-grater-part2-src.log`). |

---

## 1. Detailed Review of `patches/onion-grater.patch`

### 1.1 Per-Commit Audit Against `/srv/qubes-lab/repos/onion-grater` (`83b5829`)

| Commit | Subject | Verdict | Notes |
| :--- | :--- | :--- | :--- |
| `640428e` | `onion-grater: match rule patterns against the whole string` | **Revise (`OG-REV-02`)** | Fixes top-level `\|` alternation smuggling and trailing `\n` `$` edge case, and properly `re.escape`s `prefix` in `_args_rewriter`. Crashes on leading inline flags `(?i)` in Python 3.13. |
| `c917404` | `onion-grater: rewrite events line by line and fail closed` | **Block / Revise (`OG-REV-01`)** | Breaks Tor ControlPort multi-line framing for `650+` data events (`.\r\n` stripped) and `650-` events missing an explicit `650 ` rule, and strips trailing spaces before matching via `lines.strip()`. |
| `aefd026` | `onion-grater: unsubscribe from all events that are no longer wanted` | **Pass** | Clean, minimal `list(self.subscribed_event_listeners)` copy fix. |
| `be85d9d` | `40_bisq.yml: do not allow SETCONF DisableNetwork=1, redact HS_DESC UPLOAD` | **Pass (with scope note `OG-REV-03`)** | Blocks `SETCONF DisableNetwork=1` while preserving `DisableNetwork=0` and `HSDIR_INDEX=redacted` for Bisq 2. Cross-qube `HS_DESC RECEIVED` `.onion` leak remains open and unnoted in `SUMMARY.md`; `HSDIR_INDEX=\S+` could add `(?: \S+)*` for Tor spec forward-compatibility. |
| `7e5a879` | `onion-grater-merger: handle empty YAML values` | **Pass with minor note (`OG-REV-03`)** | Fixes `40_wahay.yml` crash (`TypeError: 'NoneType' object is not iterable`). Overwrites higher-priority `None` with lower-priority dict when `50_*.yml` precedes `30_whonix-default.yml`. |
| `d9a3af2` | `onion-grater-merger: replace the merged file atomically` | **Pass** | Hidden dotfile `.30_autogenerated.yml.*.tmp` avoids `*.yml` globbing, `fsync` + `0o644` + `os.replace` + cleanup on `BaseException` is clean and safe (`30_autogenerated.yml` is not in Qubes `bind-dirs`). |

### 1.2 Proof of `[OG-REV-01]` — ControlPort Protocol Framing Corruption in `c917404`

In `usr/lib/onion-grater` (`c917404`, lines 406–421):
```python
    def rewrite_event_lines(self, replacers, lines):
        rewritten_lines = []
        for line in lines.strip().split("\r\n"):
            try:
                rewritten_line = self.rewrite_line(replacers, line)
            except NoRewriteMatch:
                return ""
            if rewritten_line != "":
                rewritten_lines.append(rewritten_line)
        if not rewritten_lines:
            return ""
        return "\r\n".join(rewritten_lines) + "\r\n"
```

Tor's ControlPort wire framing (`control-spec.txt` §2.3 & §4.1) requires:
1. Every `650+` `DataReplyLine` block to terminate its data body with a solo `.\r\n` line followed by a `650 SP ...` `EndReplyLine` (commonly `650 OK\r\n`).
2. Every `650-` `MidReplyLine` sequence to end with a `650 SP ...` `EndReplyLine` (space after `650`, **not** `-`).

When a custom profile uses the standard catch-all rule (`- pattern: '.*'` / `replacement: ''`) demonstrated in `test_onion_grater.py` (`CONF_CHANGED_RULES`) and recommended in `c917404` for multi-line events like `CONF_CHANGED` or `NS`:
- **On any `650+` event (such as `NS`):** `rewrite_event_lines` feeds the mandatory `.` terminator line into `rewrite_line()`, where it matches `.* -> ''` and is deleted! The client receives `650+NS\r\n...\r\n650 OK\r\n` without `.\r\n`, causing `stem` (and any spec-compliant Tor controller) to read `650 OK\r\n` **and all subsequent `250 ...` command responses** as body lines of the unclosed `650+` block, deadlocking the session.
- **On any `650-` event whose final `650 ...` line matches `.* -> ''`:** `rewrite_event_lines` emits `650-...` lines with no concluding `650 ` line, causing `stem.socket.recv_message()` to absorb the next command's `250 ...` reply into the `650` event.
- **On any event ending with a trailing space (`"650 WARN \r\n"`):** `lines.strip()` strips `' '` before `split("\r\n")`, breaking regexes like `'650 WARN (.*)'` that matched on `baseline`.

**Verbatim container trace (`adv-onion-grater-src.log` & `adv-onion-grater-part2-{baseline,src}.log`):**
```text
[4] OG-ADV-02: Multi-line event framing in rewrite_event_lines:
    4a wire bytes sent to client: b'650-CONF_CHANGED\r\n650-DisableNetwork=0\r\n250-version=0.4.9.15\r\n250 OK\r\n'
    4a stem recv_message #1: '650-CONF_CHANGED\r\n650-DisableNetwork=0\r\n250-version=0.4.9.15\r\n250 OK\r\n'
    4b wire bytes sent to client: b'650+NS\r\nr MyRelay redacted\r\n650 OK\r\n250-version=0.4.9.15\r\n250 OK\r\n'
    4b stem recv_message RAISED ProtocolError: All lines should end with CRLF

# Baseline vs src on trailing-space event:
baseline: [4c] '650 WARN \r\n' matched against '650 WARN (.*)': b'650 WARN \r\n'
src:      [4c] '650 WARN \r\n' matched against '650 WARN (.*)': b''
```

**Minimal Fix for `OG-REV-01`:**
1. Replace `lines.strip().split("\r\n")` with `lines.removesuffix("\r\n").split("\r\n")` (and also fix `rewrite_matched_lines` consistently if desired).
2. Track `in_data_block = False`: when an input line starts with `"650+"`, set `in_data_block = True` (only if the `650+` header line itself was not dropped; if the `650+` header line is dropped to `""`, fail closed or skip until `.\r\n`); when `in_data_block` is `True` and `line == "."`, preserve `"."` directly without passing it to `rewrite_line()`, and reset `in_data_block = False`.
3. Before returning `rewritten_lines`, verify protocol framing: `not in_data_block` and `rewritten_lines[-1].startswith("650 ")` (and all preceding non-data lines start with `"650-"` or `"650+"`). If framing is incomplete (e.g. only `650-` lines remain with no `650 ` `EndReplyLine`), fail closed (`return ""`) rather than corrupting the TCP stream.

### 1.3 Proof of `[OG-REV-02]` — Python 3.13 `re.PatternError` on Inline Flags in `640428e`

**Verbatim container trace (`adv-onion-grater-{baseline,src}.log`):**
```text
# baseline:
[3] OG-ADV-01: Custom profile with leading inline regex flag '(?i)newnym':
    (?i)newnym result: OK -> ['SIGNAL newnym']

# src:
[3] OG-ADV-01: Custom profile with leading inline regex flag '(?i)newnym':
    (?i)newnym CRASHED: PatternError: global flags not at the start of the expression at position 3
```

**Minimal Fix for `OG-REV-02`:**
Add a 4-line helper `_grouped_pattern(pat: str) -> str` that converts leading global flags `r"\A\(\?([aiLmsux]+)\)(.*)\Z"` into scoped group `rf"(?{m.group(1)}:{m.group(2)})"` and otherwise returns `f"(?:{pat})"`. Scoped `(?i:...)` works identically inside `re.fullmatch()` and inside `_args_rewriter`'s prefixed pattern (`re.escape(prefix) + _grouped_pattern(rule["pattern"])`) without shifting capture-group numbers.

### 1.4 Legitimate Application Workflow Verification (`onion-grater`)

All 10 shipped example profiles (`40_bisq`, `40_bitcoind`, `40_cwtch`, `40_haveno`, `40_lnd`, `40_onion_authentication`, `40_onionshare`, `40_ricochet`, `40_wahay`, `40_zeronet`) were merged with Whonix's real `30_whonix-default.yml` on `src` and tested with representative ControlPort sessions (`adv-onion-grater-src.log`):
- **All 10 profiles merge without error** on `src` (`40_wahay.yml` crashed on `baseline` and succeeds on `src`).
- **Tor Browser (`tor-browser-mode: True`):** `PROTOCOLINFO 1`, `AUTHENTICATE`, `SETEVENTS STREAM CIRC`, `SIGNAL NEWNYM`, `GETINFO circuit-status`, own-stream forwarding, foreign-stream dropping, and `CIRC CLOSED` relay-fingerprint stripping behave identically to `baseline`.
- **OnionShare 2.6 (`40_onionshare.yml` + `30_whonix-default.yml`):** `GETINFO version`, `GETINFO status/bootstrap-phase` spoofing, `SETEVENTS`, unauthenticated & `V3Auth` `ADD_ONION` rewrites (`10.137.0.20:17635`, `10.137.0.20:17646`), and `DEL_ONION` all succeed.
- **Bisq 1 & Bisq 2 (`40_bisq.yml` + `30_whonix-default.yml`):** `TAKEOWNERSHIP`, `RESETCONF __OwningControllerProcess`, `GETINFO status/bootstrap-phase`, `SETCONF DisableNetwork=0`, `SETEVENTS`, `ADD_ONION` port rewrites, `HSFETCH`, and `HS_DESC UPLOAD` (`HSDIR_INDEX=redacted`) all succeed while `SETCONF DisableNetwork=1` is rejected with `510 Command filtered`. *(Note: `/usr/bin/tor` 0.4.9.15 binary format string was verified as `'650 HS_DESC UPLOAD %s UNKNOWN %s %s%s\r\n'`, matching the 5-arg `HSDIR_INDEX=` layout today, though changing `HSDIR_INDEX=\S+` to `HSDIR_INDEX=\S+(?: \S+)*` is safer against future Tor optional `KEY=VAL` additions.)*
- **Wahay (`40_wahay.yml` + `30_whonix-default.yml`):** `GETINFO version`, `SETEVENTS STREAM`, `ADD_ONION` dual-port rewrite with `Flags=DiscardPK`, and `DEL_ONION` all succeed. *(Note: when merged with `30_whonix-default.yml`, `STREAM` retains `{'suppress': True}`, so `SETEVENTS STREAM` returns `250 OK` while raw `STREAM` events stay suppressed as intended on a shared Whonix-Gateway.)*

---

## 2. Detailed Review of `patches/sdwdate.patch`

### 2.1 Audit of Commit `c58584d` Against `/srv/qubes-lab/repos/sdwdate` (`3587cf4`)

```python
    try:
        with requests.get(
            url,
            proxies=proxies,
            stream=True,
            allow_redirects=False,
            timeout=(30, 30),
        ) as data:
            return data
```

- **Verified working & regression-free:**
  - `stream=True` + context-manager `Response.close()` completely prevents response-body downloading and `Content-Encoding: gzip/deflate` memory exhaustion while keeping `data.headers["Date"]` and `<Response [200]>` intact after exit.
  - `allow_redirects=False` blocks cross-origin HTTP `301`/`302` redirects while still extracting the `Date` header directly from any standard `301`/`302` response sent by the configured `.onion` server itself.
  - `verbosity="true"` (always used by `remote_times.py:359`) produces 92 bytes on `stderr` (well below `remote_times.py`'s 500-byte error cap), with zero `urllib3`/`ResourceWarning` noise.
  - `.onion` URLs use `SOCKS5` `ATYP=3` domain-name resolution (`socks5h://`, zero local DNS leaks); IPv6 target URLs (`http://[::1]:port/`) work via bracketed `[::1]` SOCKS proxy (`ATYP=4`); all documented exit codes (`0, 2, 3, 4, 5, 6, 7`) match `baseline`.

### 2.2 Proof of `[SDW-REV-01]` & `[SDW-REV-02]` — `.onion` Timeout Regression, Dead `general_timeout_error()`, and Slowloris Header Stall

1. **4x reduction of `.onion` rendezvous window (`120s` -> `30s`):** Every default time source in `/etc/sdwdate.d/30_default.conf` is a v3 `.onion` service accessed via `socks5h://`. During `SOCKS5` `CONNECT`, PySocks waits for Tor to fetch the HSDir descriptor and build a 6-hop rendezvous circuit under `connect_timeout=30`, whereas `remote_times.py:30` explicitly budgets `timeout_seconds = 120`.
2. **`SdwdateClass.general_timeout_error()` broken (`sdwdate.py:290,752`):** `sdwdate` detects an offline network on iteration >= 2 by checking `pools == ["timeout", "timeout", "timeout"]`, which is set **only** when `remote_times.run_command()` catches `subprocess.TimeoutExpired`. Because `url_to_unixtime` now times out internally at 30s and exits with code `5`, `run_command()` sees normal process termination (`returncode=5`) and `check_remote()` records `status = "error"` instead of `"timeout"`, so `general_timeout_error()` **always returns `False`**.
3. **Slowloris header drip still stalls up to 120s (`SDW-REV-02`):** `timeout=(30, 30)` resets on each `recv()` call; dripping 1 header byte every 6s for 36s (`> 30s`) does not trigger the 30s timeout and still skews `half_took_time` (`remote_times.py:233`).

**Verbatim container trace (`adv-sdwdate-{baseline,src}.log`):**
```text
# === TARGET=baseline ===
[2] SDW-ADV-02: Slow .onion circuit rendezvous (31.5s < remote_times.py 120s budget):
    31.5s .onion rendezvous: exit=0 elapsed=31.65s stdout='1796299200'
[3] SDW-ADV-01: Sdwdate.general_timeout_error() when all 3 pools time out (network down / hung Tor):
    run_command status='timeout', returncode=-9, took=5.0s -> check_remote status='timeout' -> general_timeout_error=True

# === TARGET=src ===
[2] SDW-ADV-02: Slow .onion circuit rendezvous (31.5s < remote_times.py 120s budget):
    31.5s .onion rendezvous: exit=5 elapsed=30.14s stdout=''
    stderr: connect error: SOCKSHTTPConnectionPool(host='2gzyxa5ihm7nsggfxnu52rck2vv4rvmdlkiu3zzui5du4xyclen53wid.onion', port=80): Max retries exceeded with url: / (Caused by ConnectTimeoutError(<urllib3.contrib.socks.SOCKSConnection object at 0x7155ad835fd0>, 'Connection to 2gzyxa5ihm7nsggfxnu52rck2vv4rvmdlkiu3zzui5du4xyclen53wid.onion timed out. (connect timeout=30)'))
[3] SDW-ADV-01: Sdwdate.general_timeout_error() when all 3 pools time out (network down / hung Tor):
    run_command status='done', returncode=5, took=30.13s -> check_remote status='error' -> general_timeout_error=False
[4] SDW-ADV-03: Slowloris HTTP header drip (6 chunks x 6s = 36s > 30s timeout):
    36s Slowloris header drip: exit=0 elapsed=36.11s stdout='1796299200' (half_took_time skew=18.1s)
```

**Minimal Fix for `SDW-REV-01` & `SDW-REV-02`:**
- Set `timeout=(125, 125)` (slightly above `remote_times.py`'s `timeout_seconds = 120`) **or** catch `requests.exceptions.Timeout` separately in `url_to_unixtime` and map it to `"timeout"` in `remote_times.py` while keeping `connect_timeout >= 120` for v3 `.onion` circuit construction. Setting `timeout=(125, 125)` requires changing only two numbers in `url_to_unixtime`: `remote_times.py`'s 120s wall-clock `Popen.wait(120)` then fires first on daemon runs (preserving `general_timeout_error()`, the 120s `.onion` rendezvous budget, **and** wall-clock bounding of Slowloris header drips), while standalone CLI invocations of `url_to_unixtime` still have a finite 125s socket timeout instead of hanging indefinitely.
- Update `SUMMARY.md` to avoid claiming that `url_to_unixtime` itself bounds slow-header stalls before `remote_times.py`'s 120s timeout (unless a wall-clock `signal.alarm` is added).

---

## 3. Detailed Review of `patches/qubes-whonix.patch`

### 3.1 Per-Commit Audit Against `/srv/qubes-lab/repos/qubes-whonix` (`a5f1775`)

| Commit | Subject | Verdict | Notes |
| :--- | :--- | :--- | :--- |
| `e97f06f` | `replace-ips: only replace complete IP addresses` | **Revise (`QW-REV-03`)** | Fixes `210.137.0.8` bridge corruption and `fd19:c33d:88bc::10a` hex corruption; verified identical to `baseline` on real 640-line `tor-service-defaults-torrc.anondist.base` across 2 boots. However, IPv4 `after` omits `.` (`10.137.0.8.9` still rewritten) and IPv6 `after` forbids `:` (breaks unbracketed `IPv6:PORT`). |
| `0284952` | `replace-ips: replace updated files atomically` | **Block / Revise (`QW-REV-01`)** | Fixes `UnicodeEncodeError` file truncation via `errors="surrogateescape"`, preserves symlinks/modes/owners, but **breaks with `EBUSY` on Qubes `bind-dirs` / `custom-persist` single-file bind mounts** and poisons `whonix-ip-*` cache even when a file write fails. |
| `399811a` | `qubes-remote-support-provider: validate the received archive` | **Block / Revise (`QW-REV-02`)** | Blocks symlinks, hardlinks, `..`, leading-`-` hostnames (`--` added to `ssh`), and multi-line `known_hosts` injection, and accepts GNU/PAX/ustar/`./keys` archives. **Bypassed by a 741-byte GNU sparse `.tar.gz` delivering a 10 GiB file to `qvm-copy` / `~/.ssh`**, and lacks `--no-same-owner --no-same-permissions`. |

### 3.2 Proof of `[QW-REV-01]` — `replace-ips` `EBUSY` Failure + Cache Poisoning on Bind-Mounted Config Files

In Qubes TemplateBasedVMs (`sys-whonix`, `anon-whonix`), `/usr/lib/qubes/init/bind-dirs.sh` (line 134: `mount --bind -o x-gvfs-hide "$fso_rw" "$fso_ro"`) and Qubes `custom-persist` (`file:...:/etc/tor/torrc`) persist individual files in `/etc` via single-file bind mounts. Because Linux `vfs_rename` forbids `rename(2)` onto a mountpoint (`EBUSY`), `write_file_atomic()` fails on any bind-mounted file in `SEARCH_AND_REPLACE_FILE_LIST`, and `replace_ip()` still advances `/var/cache/qubes-whonix/whonix-ip-*` to `current_ip` if any other file in the list succeeded:

**Verbatim container trace (`adv-qubes-whonix-{baseline,src}.log`):**
```text
# === TARGET=baseline ===
INFO: 'IPv4': filename from filelist updated  : '/tmp/qw-adv-wrbuo3px/bind_test/network_internal_ip.txt' 'None' 'None' '10.138.5.1'
INFO: 'IPv4': filename from filelist updated  : '/tmp/qw-adv-wrbuo3px/bind_test/etc_torrc' 'None' 'None' '10.138.5.1'
INFO: 'IPv4': ip_file updated: 'None' '/tmp/qw-adv-wrbuo3px/bind_test/whonix-ip-gateway' 'None' '10.138.5.1'
    bind-mounted etc_torrc after:  'SocksPort 10.138.5.1:9050'
    whonix-ip-gateway save after:  '10.138.5.1'

# === TARGET=src ===
INFO: 'IPv4': filename from filelist updated  : '/tmp/qw-adv-k6fcri4n/bind_test/network_internal_ip.txt' 'None' 'None' '10.138.5.1'
ERROR: 'IPv4': filename from filelist existing but failed to open filename for writing: '/tmp/qw-adv-k6fcri4n/bind_test/etc_torrc'
INFO: 'IPv4': ip_file updated: 'None' '/tmp/qw-adv-k6fcri4n/bind_test/whonix-ip-gateway' 'None' '10.138.5.1'
    bind-mounted etc_torrc after:  'SocksPort 10.137.0.8:9050'
    whonix-ip-gateway save after:  '10.138.5.1'
```

**Minimal Fix for `QW-REV-01`:**
1. In `write_file_atomic()`, wrap `os.replace(temp_filename, target)` to catch `OSError as exc` when `exc.errno in (errno.EBUSY, errno.EXDEV)`: unlink `temp_filename` and write `text` to `target` with `encoding="utf-8", errors="surrogateescape"` + `flush()` + `os.fsync()` (still fixing the non-UTF-8 truncation bug on bind-mounted files!).
2. In `replace_ip()`, track `write_failed = False` inside `except OSError:` and only update `ip_file` (`if replaced and not write_failed:`) so a failed write never poisons the cached `last_ip`.

### 3.3 Proof of `[QW-REV-02]` — 741-Byte GNU Sparse Archive Bypass (`10 GiB` -> `qvm-copy` / `sys-whonix`) & Permission Gaps in `399811a`

GNU `tar --list --verbose` prints `-rw-r--r--` (leading `-`, identical to a regular file) for `--format=gnu --sparse` members. Because `399811a` checks only the compressed `.tar.gz` size (`< 1000` bytes) and leading `[-d]` type character—and never checks extracted file sizes—a **741-byte** archive passes every check and delivers a **10 GiB** sparse `1.auth_private` to `qvm-copy` (which reads sparse holes as literal zero bytes via `read(2)` and writes 10 GiB into `sys-whonix`'s `/rw` volume):

**Verbatim container trace (`adv-sparse-pass-src.log` & `adv-qubes-whonix-src.log`):**
```text
# 741-byte GNU sparse archive with 10 GiB keys/1.auth_private:
TARGET=src: tgz_size=741B provider_exit=0 qvm_copy_target_size=10737418240B (10 GiB = 10737418240B)

# Missing --no-same-permissions / --no-same-owner & unreadable member checks:
3b mode-0000 id_ed25519 as unprivileged user: exit=1, ~/.ssh left behind=True
3c setuid 04755 member extracted as root: size=656B exit=0 extracted_mode=0o4755
```

**Minimal Fix for `QW-REV-02`:**
1. Pass `--no-same-owner --no-same-permissions` to `tar` during extraction (prevents `04755` SUID restoration if run as root and prevents `0000` directory/file permission tricks).
2. Restrict `archive_member_list` to the exact expected paths (`keys`, `keys/`, `./keys/`, and the 6 files under `keys/`), rejecting unexpected extra files.
3. In the post-extraction loop over `hostname ssh_algorithm ssh_fingerprint id_ed25519 id_ed25519.pub 1.auth_private` (**before** `mkdir -p ~/.ssh`!), check `test -r ...` and `[ "$(stat --printf="%s" "${temp_dir}/qubes-remote-support/keys/${keys_file}")" -le 4096 ]` (exiting `103` if any extracted file is unreadable or exceeds 4096 bytes). This single check defeats both GNU/PAX sparse files and gzip zero-bombs without extra dependencies.

### 3.4 Proof of `[QW-REV-03]` — `replace-ips` Boundary Asymmetry (`e97f06f`)

**Verbatim container trace (`adv-qubes-whonix-src.log`):**
```text
IPv4 followed by dot+octet (10.137.0.8.9)    : 'Server 10.137.0.8.9' -> 'Server 10.138.5.1.9'
IPv4 followed by domain (.in-addr)           : 'Host 10.137.0.8.example.onion' -> 'Host 10.138.5.1.example.onion'
IPv4 .0 followed by .1 (10.137.0.0.1)        : 'Addr 10.137.0.0.1' -> 'Addr 10.138.5.0.1'
IPv6 unbracketed with port (kioslaverc/custom): 'Proxy=fd19:c33d:88bc::10:9050' -> 'Proxy=fd19:c33d:88bc::10:9050'
```
- **Minimal Fix:** For IPv4, use `after = r"(?![0-9.])"` (or `r"(?!(?:\.[0-9]|[0-9]))"` if preserving trailing sentence periods `. ` is desired while blocking `10.137.0.8.9` and `10.137.0.0.1`).

---

## 4. Audit of `SUMMARY.md` & `tests/`

1. **Threat-model sorting & claim discipline (`SUMMARY.md`):**
   - Correctly classifies all items as **non-QSB** (`advisories/02-outside-threat-model-worth-fixing/`), clearly labels container daemon tests as non-`sys-whonix` tests, and accurately retracts `SDW-02` (`privleapd` `uid=0` socket verified in `logs/live-sdw02-privleap-baseline.log`) and `QW-01`'s `qvm-copy` symlink disclosure claim.
   - **Omission to correct in `SUMMARY.md`:** `lane6` (`OG-01` part 3) reported that `40_bisq.yml`, `40_cwtch.yml`, and `40_haveno.yml` forward `650 HS_DESC RECEIVED <onion> NO_AUTH redacted redacted` across all workstations sharing `sys-whonix`, leaking sibling workstations' visited `.onion` addresses in real time. `SUMMARY.md` neither fixed this nor listed it under "Not done by this lane".
   - **Overclaim to correct in `SUMMARY.md`:** `SDW-01` claims `url_to_unixtime` now bounds slow servers at 30s instead of waiting for `remote_times.py`; as shown in `SDW-REV-02`, Slowloris header drips still bypass `timeout=(30, 30)` up to `remote_times.py`'s 120s kill.
2. **Test suite gaps (`tests/`):**
   - `tests/onion-grater/test_onion_grater.py` never parsed rewritten multi-line events back through `stem.socket.recv_message()`, which is why `OG-REV-01` (`650+` missing `.\r\n` and `650-` missing `650 `) went undetected; add `stem.socket.recv_message()` round-trip assertions for both `650-` and `650+` (`NS`) events, plus a `(?i)` inline-flag regression test.
   - `tests/sdwdate/test_url_to_unixtime.py` tested `url_to_unixtime` only in isolation with `verbosity="false"` and 0ms proxy latency; add tests for `remote_times.py` + `SdwdateClass.general_timeout_error()`, `verbosity="true"`, and >30s `.onion` SOCKS5 connect latency.
   - `tests/qubes-whonix/test_replace_ips.py` and `test_remote_support_provider.py` missed bind-mounted target files (`EBUSY`), IPv4 trailing `.1`/`.9` octets, GNU `--sparse` archives (`< 1000` bytes -> `10 GiB`), and `0000`-mode archive members.

---

## 5. Artifacts Saved in `/srv/qubes-lab/runs/frontiers-20261203/verify-gemini-whonix/`

- `report.md` — This hostile review report.
- `retest-{onion-grater,sdwdate,qubes-whonix}-{baseline,src}.log` — Clean re-execution of the build lane's pytest suites against read-only `/w`.
- `test_adv_onion_grater.py`, `test_adv_onion_grater_part2.py` & `adv-onion-grater-*.log` — Adversarial & legitimate-client (`Tor Browser`, `OnionShare`, `Bisq`, `Wahay`, all 10 `40_*.yml` profiles, `stem` framing, `(?i)` flags) test suite and verbatim logs.
- `test_adv_sdwdate.py` & `adv-sdwdate-{baseline,src}.log` — Adversarial & regression test suite (`.onion`, IPv6, `verbosity=true`, exit codes, 31.5s `.onion` rendezvous, `general_timeout_error`, 36s Slowloris header drip) and verbatim logs.
- `test_adv_qubes_whonix.py`, `test_adv_sparse_pass.py` & `adv-qubes-whonix-{baseline,src}.log`, `adv-sparse-pass-src.log` — Adversarial & regression test suite (GNU/PAX/ustar/`./keys` archives, 741B -> 10 GiB sparse tar bomb, `0000`-mode DoS, `04755` SUID extraction, `mount --bind` `EBUSY` + cache poisoning, IPv4/IPv6 boundary tests) and verbatim logs.
