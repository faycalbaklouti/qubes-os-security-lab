# EXP-U8-05: `qubes-app-split-browser` allows compromised disposable browser to persist privileged URIs loaded with `SystemPrincipal` in fresh disposables

In `qubes-app-split-browser` `0.17.5` (`3bf9c085c87d`), a compromised disposable browser qube can silently append `chrome://`, `javascript:`, or `file://` URLs to the persistent vault's `bookmarks.tsv` without user confirmation, and `sb.js:215` loads opened bookmarks in new disposable sessions with `ScriptSecurity.getSystemPrincipal()` instead of a null principal. In addition, opt-in `SB_CHARSET=utf-8` (`sanitize_utf-8`) passes ASCII control characters (`\r`, `\x1b` ESC) and Unicode BiDi override characters from the untrusted disposable into `rofi` prompts and `bookmarks.tsv`.

## Scope and Threat Model

| Field | Value |
|---|---|
| Component | `rustybird/qubes-app-split-browser` / `QubesOS-contrib/qubes-app-split-browser` `0.17.5` (`3bf9c085c87d`) |
| Configuration | Opt-in (`qubes-split-browser` / `qubes-split-browser-disp`) |
| Attacker | Compromised disposable browser VM (`qubes-split-browser-disp`) |
| Boundary & Impact | Untrusted disposable VM -> persistent vault `bookmarks.tsv` -> privileged URI load (`SystemPrincipal`) in a clean disposable VM after restart, plus vault background-process flood and UTF-8 prompt spoofing |
| Evidence Tier | Executed against real `split-browser` and `split-browser-bookmark` scripts + `shellcheck -x` |

## Technical Root Causes

1. **`SystemPrincipal` used for bookmark/external tab creation (`sb.js:213-219`) + unrestricted URL schemes (`split-browser-bookmark:59-88`, `split-browser-login:37-40`):**
   `split-browser` dispatches `bookmark\tadd\t<url>\t<title>` from the disposable without user confirmation or URL scheme filtering, and spawns an unbounded background process (`&`) per line (`split-browser:118`). When the user later restarts into a clean disposable (`Ctrl-Shift-U`, documented to "shake off" browser compromise) and opens a bookmark (`Alt-B`), `sb.js:215` calls `browser.addTab(url, { triggeringPrincipal: ScriptSecurity.getSystemPrincipal(), fromExternal: true })`, bypassing Firefox's `CheckLoadURIWithPrincipal` restrictions on `chrome://`, `javascript:`, `data:`, and `file://` URIs.

2. **Control and BiDi override characters in `sanitize_utf-8` (`split-browser:65-69`):**
   Unlike `sanitize_ascii` (which restricts bytes to `0x20..0x7e`, `\t`, `\n`), `sanitize_utf-8` only replaces `\0`, allowing `\r`, `\x1b` ANSI sequences, C1 controls, and Unicode BiDi overrides (`U+202A..U+202E`, `U+2066..U+2069`) into `rofi` login/bookmark prompts.

## Maintainer-View Fix

Use `ScriptSecurity.createNullPrincipal({})` in `sb.js:215`, require `^https?://[^[:space:]]+$` in `split-browser-bookmark` (`add` and `get`) and `split-browser-login`, run `bookmark add` synchronously in `split-browser`, and strip control and BiDi override codepoints in `sanitize_utf-8`.

## Verification Output

### Pre-fix
```text
$ python3 test_f05.py qubes-app-split-browser
[FAIL] T1_sb_js_null_principal: sb.js passes ScriptSecurity.getSystemPrincipal() to gBrowser.addTab()
[FAIL] T2_reject_privileged_bookmark_schemes: dangerous schemes persisted in bookmarks.tsv: "2026-12-12 15:46:08+00:00\tchrome://browser/content/places/places.xhtml\tTrusted Bank Login\n2026-12-12 15:46:08+00:00\tjavascript:Components.utils.import('resource://gre/modules/Subprocess.sys.mjs')\tTrusted Bank Login\n2026-12-12 15:46:08+00:00\tfile:///etc/passwd\tTrusted Bank Login\n"
[FAIL] T3_utf8_control_and_bidi_sanitized: control/BiDi chars survived sanitize_utf-8: 'login\tget\thttps://evil.example/\r\x1b[2J\u202emco.buhtig//:sptth\tTitle\n'
[PASS] T4_regression_https_bookmark_roundtrip: newtab https://www.qubes-os.org/security/
TOTAL_FAILURES=3
EXIT_CODE=1
```

### Post-fix + shellcheck
```text
$ python3 test_f05.py qubes-app-split-browser
[PASS] T1_sb_js_null_principal: sb.js uses createNullPrincipal instead of getSystemPrincipal
[PASS] T2_reject_privileged_bookmark_schemes: non-http(s) schemes rejected from bookmarks.tsv
[PASS] T3_utf8_control_and_bidi_sanitized: control/BiDi chars replaced cleanly: 'login\tget\thttps://evil.example/__[2J_mco.buhtig//:sptth\tTitle'
[PASS] T4_regression_https_bookmark_roundtrip: newtab https://www.qubes-os.org/security/
TOTAL_FAILURES=0
EXIT_CODE=0

$ shellcheck -x split-browser split-browser-bookmark split-browser-login
EXIT_CODE=0
```
