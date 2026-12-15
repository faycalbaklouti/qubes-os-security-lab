# EXP-U15-03: `uwt` `curl.anondist` misses attached/clustered short flags and SOCKS flags, leaking `<torS0X>` proxy credentials and bypassing `-K` rejection

Whonix's `curl` wrapper (`/usr/bin/curl.anondist`) scans command-line arguments only for standalone `-x`, `-U`, `-K`, `--proxy`, `--proxy-user`, and `--config`. Standard curl forms such as `-xhttp://...`, `-sxhttp://...`, `-K<file>`, `-sK<file>`, `-Uuser:pass`, and `--socks5-hostname` bypass that scan, letting `-K<file>` skip the wrapper's explicit abort and causing curl to transmit Whonix's injected `--proxy-user <torS0X>0:curl-wrapper_<token>` header to third-party proxies.

## Affected versions and configuration

- Upstream: `Whonix/uwt` `main` at `5f4303700bd46259272b48209d696bba309513d9` (`usr/bin/curl.anondist`, lines 84-124).
- Shipped Qubes OS 4.3.2 (`whonix-gateway-18` / `whonix-workstation-18`, verified read-only in `live-sys-whonix-readonly.txt`): `uwt 3:10.2-1` ships the same exact-match loop in `/usr/bin/curl.anondist`.
- Configuration: default Whonix (`uwt` wraps `/usr/bin/curl` via `config-package-dev`), triggered when a user or script passes custom proxy or config options to `curl` using attached/clustered short options or SOCKS/preproxy flags.

## Root cause

`curl.anondist` (lines 84-124) assumes curl accepts only space-separated `-x arg` and `-K arg` and ignores SOCKS proxy flags (`--socks4`, `--socks4a`, `--socks5`, `--socks5-hostname`, `--preproxy`, `--proxy1.0`). Real `curl` (verified with `curl 8.5.0`) accepts attached short options (`-xhttp://...`, `-K<file>`, `-Uuser:pass`), clustered short options (`-sxhttp://...`, `-sK<file>`), and all six SOCKS/preproxy long options.

When those options go undetected, `curl.anondist` prepends:

```text
--proxy socks5h://127.0.0.1:9050/ --proxy-user <torS0X>0:curl-wrapper_<43-char-random> --noproxy ...
```

Because curl applies the last proxy option while retaining `--proxy-user`, curl connects to the user's specified HTTP or SOCKS proxy and sends `Proxy-Authorization: Basic ...` containing `<torS0X>0:curl-wrapper_<token>`, fingerprinting the client as a Whonix `uwt` user and breaking custom proxy authentication. Meanwhile, `-K<file>` and `-sK<file>` bypass the wrapper's intended `exit 1` rejection. Conversely, passing `-K` as an argument to another short option (such as `-H -K`) previously caused a false-positive abort.

This does not bypass Whonix-Gateway's firewall or leak clearnet traffic out of Qubes-Whonix; the impact is anonymity-set fingerprinting (`<torS0X>0:curl-wrapper_*` sent to third-party proxies) and safety-rail bypass on `-K`.

## Defensive reproduction and fix verification

Evidence tier: real `curl 8.5.0` binary and upstream `curl.anondist` executed inside an isolated Linux network namespace (`unshare -n`) against local dummy Tor-probe and custom HTTP proxy listeners (`finding-03/poc/repro_curl_uwt.py`).

| Test case | Pre-fix (`5f430370`) | Post-fix (`0001-...patch`) |
|---|---|---|
| `-xhttp://127.0.0.1:<port>` | `rc=0`, leaked `<torS0X>0:curl-wrapper_...` | `rc=0`, `leaked=None` |
| `-sxhttp://127.0.0.1:<port>` | `rc=0`, leaked `<torS0X>0:curl-wrapper_...` | `rc=0`, `leaked=None` |
| `-K<cfg>` (sets `proxy = ...`) | `rc=0` (**bypass**), leaked `<torS0X>0:...` | `rc=1` (rejected), `leaked=None` |
| `-sK<cfg>` (sets `proxy = ...`) | `rc=0` (**bypass**), leaked `<torS0X>0:...` | `rc=1` (rejected), `leaked=None` |
| `--socks5-hostname`, `--socks5`, `--socks4`, `--socks4a`, `--preproxy`, `--proxy1.0`, `-Uuser:pass` | All 7 injected `<torS0X>0:` (`True`) | All 7 disabled injection (`False`) |
| Normal `curl https://example.invalid/` | `socks5h://127.0.0.1:9050/` + `<torS0X>0:` injected | `socks5h://127.0.0.1:9050/` + `<torS0X>0:` injected |
| No false positives (`-ofooKbar`, `-H -K`, `-- https://.../-K`) | `-H -K` falsely aborted (`rc=1`) | All 3 succeeded (`rc=0`) with Tor isolation |

The patch (`finding-03/patch/0001-curl.anondist-parse-attached-short-flags-and-socks-p.patch`) scans short-option clusters respecting curl's argument-taking short options, stops at `--`, and handles all curl proxy flags. `git apply --check`, `bash -n`, and `shellcheck` (0 warnings; only expected `SC1091` on external `helper-scripts` paths) pass cleanly.

### Verbatim pre-fix output (`finding-03/poc/before.txt`)

```text
=== [PRE-FIX] Wrapper: /srv/qubes-lab/runs/completion-20261212/EXP-U15/src/uwt/usr/bin/curl.anondist ===
  Test 1 (-xhttp://...): rc=0 leaked_Proxy-Authorization='<torS0X>0:curl-wrapper_TESTTOKEN1234567890123456789012345678901234'
  Test 2 (-sxhttp://...): rc=0 leaked_Proxy-Authorization='<torS0X>0:curl-wrapper_TESTTOKEN1234567890123456789012345678901234'
  Test 3 (-K<file>): rc=0 leaked_Proxy-Authorization='<torS0X>0:curl-wrapper_TESTTOKEN1234567890123456789012345678901234'
  Test 4 (-sK<file>): rc=0 leaked_Proxy-Authorization='<torS0X>0:curl-wrapper_TESTTOKEN1234567890123456789012345678901234'
  Test 5 (SOCKS/preproxy/-U* injected_tor_proxy_user): {'--socks5-hostname': True, '--socks5': True, '--socks4': True, '--socks4a': True, '--preproxy': True, '--proxy1.0': True, '-Uuser:pass': True}
  Test 6 (normal curl regression): socks5h_and_torS0X_injected=True
  Test 7 (no false positives on -ofooKbar / -H -K / --): ok=False (rcs=0,1,0)
RESULT: FAIL - curl.anondist leaked Whonix <torS0X> proxy-user creds or bypassed -K rejection!
```

### Verbatim post-fix output (`finding-03/poc/after.txt`)

```text
=== [POST-FIX] Wrapper: /srv/qubes-lab/runs/completion-20261212/EXP-U15/work/patched/uwt/usr/bin/curl.anondist ===
  Test 1 (-xhttp://...): rc=0 leaked_Proxy-Authorization=None
  Test 2 (-sxhttp://...): rc=0 leaked_Proxy-Authorization=None
  Test 3 (-K<file>): rc=1 leaked_Proxy-Authorization=None
  Test 4 (-sK<file>): rc=1 leaked_Proxy-Authorization=None
  Test 5 (SOCKS/preproxy/-U* injected_tor_proxy_user): {'--socks5-hostname': False, '--socks5': False, '--socks4': False, '--socks4a': False, '--preproxy': False, '--proxy1.0': False, '-Uuser:pass': False}
  Test 6 (normal curl regression): socks5h_and_torS0X_injected=True
  Test 7 (no false positives on -ofooKbar / -H -K / --): ok=True (rcs=0,0,0)
RESULT: PASS - attached/clustered/SOCKS proxy flags and -K* handled cleanly; zero credential leak; normal Tor isolation preserved.
```
