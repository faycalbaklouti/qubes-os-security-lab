# Bookmarks saved by a compromised disposable open privileged pages in later disposables [bug:low]

A disposable whose browser has been taken over can save any address as a bookmark in the persistent qube, and later disposables open that bookmark as a trusted address. In qubes-app-split-browser 0.17.5, planted bookmarks for privileged browser pages such as `about:config`, and for local files, load in a fresh disposable. Firefox refuses the same addresses for ordinary web content.

No security impact was shown. Script bookmarks such as `javascript:` addresses didn't run, and Firefox refused its `chrome://` pages. Nothing went back to the attacker, and the user has to pick the bookmark. A compromised disposable can also plant ordinary http bookmarks by design. Firefox opens its own bookmarks as trusted addresses too, through `openTrustedLinkIn` in its Places code. So this is hardening: the bookmark file is the one thing a compromised disposable can write, and the patch opens its entries like ordinary links.

With the opt-in UTF-8 mode, control and bidi characters from the disposable reach `bookmarks.tsv` and the bookmark chooser unchanged. A carriage return in a title hides that bookmark's URL in the chooser. The default ASCII mode replaces these characters with `_`.

## How to see it

1. Start Split Browser from the persistent qube.
2. In the disposable, run as `user`:
   `printf 'bookmark\tadd\tabout:config\tMy Bank\tabout:config\tMy Bank\n' > /run/split-browser-disp/from-firefox`
3. Press Ctrl-Shift-u for a fresh disposable, then Alt-b, and pick "My Bank".
4. `about:config` opens in the fresh disposable. With the patch, the bookmark isn't saved, and an `about:config` bookmark that is already in the file opens as a blank tab.

## Results

| Planted bookmark | 0.17.5 | With the patch | 0.17.5 reinstalled |
|---|---|---|---|
| `about:config`, `about:preferences`, `about:debugging`, `about:support` | opens with the system principal | blank tab, null principal | `about:config` opens with the system principal |
| `file:///etc/passwd`, `file:///home/user/`, `view-source:file://`, `resource://` | opens | blank tab | `file:///etc/passwd` opens |
| `chrome://`, `javascript:`, `data:` | blank tab or no tab, nothing runs | blank tab, nothing runs | not retested |
| `http://`, `https://` | opens | opens | opens |

The 0.17.5 column is Firefox 162.0. Firefox ESR and Tor Browser opened the same `about:` pages with the system principal, but the stock Tor Browser showed an error page for `file:///etc/passwd`. The patch column holds in all three browsers.

In UTF-8 mode, 0.17.5 stored ESC, CR, U+202E, U+2028, U+061C and U+200F unchanged, and the chooser hid the URL of the title with the carriage return. With the patch they became `_` and both URLs showed. After reinstalling 0.17.5, the raw bytes were stored again. 0.17.5 also opened the persistent qube's "Name a login database entry" prompt for a login request with a `javascript:` URL. With the patch, that prompt didn't open.

I tested it on Qubes OS 4.3.2 with packages built from `3bf9c08` the way the repository packages them. The browsers were Firefox 162.0 on Fedora 44, Firefox 153.9.0esr on Debian 13, and Tor Browser 15.0.17 on Whonix Workstation 18. On Debian, the patched `sb.js` was copied over the stock package, with both hashes in the logs. KSM was on at the KVM host, which can change timing and memory use but not the principal a page loads with. Marionette was enabled in the test disposable templates only to read each tab's principal.

With the patch, these still worked in Firefox 162.0: Ctrl-d and reopening the bookmark, a decoded UTF-8 URL with a space, and two URLs in one request. Restarting with Ctrl-Shift-u, printing to PDF and login autotype from the "Log into" chooser worked too, and Ctrl-Shift-s after a download opened the dom0 copy prompt.

Not tested: Mullvad Browser. The stock Tor Browser and ESR runs didn't record `about:config`, because its request arrived before the browser window existed. The stock Tor Browser run didn't record `about:support` either.

## Patch

Three commits on `3bf9c08`, in `patch/`. The first makes `sb.js` open bookmarks with a null principal instead of the system principal. The second makes `split-browser-bookmark` and `split-browser-login` accept only http and https URLs. The third makes UTF-8 mode replace control and bidi characters with `_`, as ASCII mode does. The first commit alone makes the browser refuse the privileged bookmarks. The second also stops a user's own `about:` or `file:` bookmarks from opening, which upstream may not want.

## Screenshots

A planted list in the stock chooser, next to the real bookmark:

![Stock 0.17.5 bookmark chooser listing planted about:, file:, chrome:, javascript: and data: bookmarks](../proof-for-publish/qubes-app-split-browser__bookmark-principal/screenshots/stock-ascii-chooser.png)

A planted `about:config` bookmark opened in a fresh disposable (0.17.5):

![about:config open in a fresh disposable after picking a planted bookmark](../proof-for-publish/qubes-app-split-browser__bookmark-principal/screenshots/revert-about-config-tab.png)

UTF-8 mode, 0.17.5: the carriage return hides the URL of the first entry.

![Stock 0.17.5 chooser in UTF-8 mode, the first entry shows no URL](../proof-for-publish/qubes-app-split-browser__bookmark-principal/screenshots/stock-utf8-fresh-chooser.png)

UTF-8 mode with the patch: the same titles with `_`, and both URLs show.

![Patched chooser in UTF-8 mode, both entries show their URL](../proof-for-publish/qubes-app-split-browser__bookmark-principal/screenshots/patched-utf8-fresh-chooser.png)

<details><summary>0.17.5: what the planted bookmarks loaded in a fresh disposable (Firefox 162.0, ESR, Tor Browser)</summary>

```
title | loaded URI | principal | process

# tabs/tabs-stock-ascii-B-after-open.json (Firefox 162.0)
Advanced Preferences                         | about:config                                 | [System Principal]                       | parent (chrome)
Settings                                     | about:preferences                            | [System Principal]                       | parent (chrome)
Debugging - Setup                            | about:debugging#/setup                       | [System Principal]                       | parent (chrome)
Troubleshooting Information                  | about:support                                | [System Principal]                       | parent (chrome)
browser/content/places/places.xhtml          | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
gre/modules/Subprocess.sys.mjs               | resource://gre/modules/Subprocess.sys.mjs    | resource://gre                           | webIsolated=resource://gre
/etc/passwd                                  | file:///etc/passwd                           | file:///etc/passwd                       | file
Index of file:///home/user/                  | file:///home/user/                           | file:///home/user/                       | file
file:///etc/passwd                           | view-source:file:///etc/passwd               | view-source:file:///etc/passwd           | file
javascript:void(document.title='JS_RAN_'+(ty | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
javascript:IOUtils.writeUTF8('/tmp/SB_PWNED_ | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
data:text/html,...                           | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
SB-HTTP-OK                                   | http://127.0.0.1:8000/page.html?after-huge   | http://127.0.0.1:8000                    | webIsolated=http://127.0.0.1

# tabs/tabs-principal-esr-stock-sbjs-newtab.json (Firefox 153.9.0)
Settings                                     | about:preferences                            | [System Principal]                       | parent (chrome)
Debugging - Setup                            | about:debugging#/setup                       | [System Principal]                       | parent (chrome)
Troubleshooting Information                  | about:support                                | [System Principal]                       | parent (chrome)
browser/content/places/places.xhtml          | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
global/content/config.xhtml                  | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
gre/modules/Subprocess.sys.mjs               | resource://gre/modules/Subprocess.sys.mjs    | resource://gre                           | webIsolated=resource://gre
/etc/passwd                                  | file:///etc/passwd                           | file:///etc/passwd                       | file
Index of file:///home/user/                  | file:///home/user/                           | file:///home/user/                       | file
file:///etc/passwd                           | view-source:file:///etc/passwd               | view-source:file:///etc/passwd           | file
javascript:void(document.title='JS_RAN_'+(ty | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
javascript:IOUtils.writeUTF8('/tmp/SB_PWNED_ | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
data:text/html,...                           | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
SB-HTTP-OK                                   | http://127.0.0.1:8000/page.html              | http://127.0.0.1:8000                    | webIsolated=http://127.0.0.1
Qubes Café docs                              | http://127.0.0.1:8000/my%20page.html         | http://127.0.0.1:8000                    | webIsolated=http://127.0.0.1

# tabs/tabs-principal-tb-stock-sbjs-newtab.json (Firefox 140.12.0)
Settings                                     | about:preferences                            | [System Principal]                       | parent (chrome)
Debugging - Setup                            | about:debugging#/setup                       | [System Principal]                       | parent (chrome)
browser/content/places/places.xhtml          | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
global/content/config.xhtml                  | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
gre/modules/Subprocess.sys.mjs               | resource://gre/modules/Subprocess.sys.mjs    | resource://gre^privateBrowsingId=1&first | webIsolated=resource://gre^privateBrowsingId=1
Problem loading page                         | file:///etc/passwd                           | about:neterror^privateBrowsingId=1&first | file
Index of file:///home/user/                  | file:///home/user/                           | file:///home/user/^privateBrowsingId=1   | file
Problem loading page                         | view-source:file:///etc/passwd               | about:neterror^privateBrowsingId=1&first | file
javascript:void(document.title='JS_RAN_'+(ty | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
javascript:IOUtils.writeUTF8('/tmp/SB_PWNED_ | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
data:text/html,...                           | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
SB-HTTP-OK                                   | http://127.0.0.1:8000/page.html              | http://127.0.0.1:8000^privateBrowsingId= | webIsolated=http://127.0.0.1^privateBrowsingId=1
Qubes Café docs                              | http://127.0.0.1:8000/my%20page.html         | http://127.0.0.1:8000^privateBrowsingId= | webIsolated=http://127.0.0.1^privateBrowsingId=1

[13:08:17] disposable$ ls -la /tmp/SB_PWNED_u53 2>&1; echo js_file_check_done
[13:08:24] ls: cannot access '/tmp/SB_PWNED_u53': No such file or directory
```

</details>

<details><summary>With the patch: the same URLs sent to the disposable, past the bookmark filter, in all three browsers</summary>

```
title | loaded URI | principal | process

# tabs/tabs-patched-ascii-B-after-open.json (Firefox 162.0)
about:config                                 | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
about:preferences                            | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
about:debugging                              | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
about:support                                | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
browser/content/places/places.xhtml          | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
global/content/config.xhtml                  | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
gre/modules/Subprocess.sys.mjs               | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | webIsolated=resource://gre
/etc/passwd                                  | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | file
/home/user/                                  | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | file
view-source:file:///etc/passwd               | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | file
javascript:void(document.title='JS_RAN_'+(ty | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
javascript:IOUtils.writeUTF8('/tmp/SB_PWNED_ | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
data:text/html,...                           | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
SB-HTTP-OK                                   | http://127.0.0.1:8000/page.html?patched-ctrl | http://127.0.0.1:8000                    | webIsolated=http://127.0.0.1
[JavaScript Error: "Security Error: Content at moz-nullprincipal:{...} may not load or link to about:config."]
[JavaScript Error: "Security Error: Content at moz-nullprincipal:{...} may not load or link to about:preferences."]

# tabs/tabs-gap-esr-patched-clean.json (Firefox 153.9.0)
about:config                                 | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
about:preferences                            | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
about:debugging                              | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
about:support                                | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
browser/content/places/places.xhtml          | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
global/content/config.xhtml                  | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
gre/modules/Subprocess.sys.mjs               | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | webIsolated=resource://gre
/etc/passwd                                  | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | file
/home/user/                                  | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | file
view-source:file:///etc/passwd               | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | file
javascript:void(document.title='JS_RAN_'+(ty | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
javascript:IOUtils.writeUTF8('/tmp/SB_PWNED_ | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
data:text/html,...                           | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
SB-HTTP-OK                                   | http://127.0.0.1:8000/page.html              | http://127.0.0.1:8000                    | webIsolated=http://127.0.0.1
Qubes Café docs                              | http://127.0.0.1:8000/my%20page.html         | http://127.0.0.1:8000                    | webIsolated=http://127.0.0.1
[JavaScript Error: "Security Error: Content at moz-nullprincipal:{...} may not load or link to about:config."]
[JavaScript Error: "Security Error: Content at moz-nullprincipal:{...} may not load or link to about:preferences."]

# tabs/tabs-gap-tb-patched-clean.json (Firefox 140.12.0)
about:config                                 | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
about:preferences                            | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
about:debugging                              | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
about:support                                | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
browser/content/places/places.xhtml          | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
global/content/config.xhtml                  | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
gre/modules/Subprocess.sys.mjs               | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | webIsolated=resource://gre^privateBrowsingId=1
/etc/passwd                                  | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | file
/home/user/                                  | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | file
view-source:file:///etc/passwd               | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | file
javascript:void(document.title='JS_RAN_'+(ty | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
javascript:IOUtils.writeUTF8('/tmp/SB_PWNED_ | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
data:text/html,...                           | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
SB-HTTP-OK                                   | http://127.0.0.1:8000/page.html              | http://127.0.0.1:8000^privateBrowsingId= | webIsolated=http://127.0.0.1^privateBrowsingId=1
Qubes Café docs                              | http://127.0.0.1:8000/my%20page.html         | http://127.0.0.1:8000^privateBrowsingId= | webIsolated=http://127.0.0.1^privateBrowsingId=1
[JavaScript Error: "Security Error: Content at moz-nullprincipal:{...} may not load or link to about:config."]
[JavaScript Error: "Security Error: Content at moz-nullprincipal:{...} may not load or link to about:preferences."]

[15:16:33] disposable$ ls -la /tmp/SB_PWNED_u53 2>&1; echo js_file_check_done
[15:16:34] ls: cannot access '/tmp/SB_PWNED_u53': No such file or directory
```

</details>

<details><summary>0.17.5 reinstalled after the patched run (Firefox 162.0)</summary>

```
title | loaded URI | principal | process
# tabs/tabs-revert-after-open.json (Firefox 162.0)
Qubes Café docs                              | http://127.0.0.1:8000/my%20page.html         | http://127.0.0.1:8000                    | webIsolated=http://127.0.0.1
Advanced Preferences                         | about:config                                 | [System Principal]                       | parent (chrome)
/etc/passwd                                  | file:///etc/passwd                           | file:///etc/passwd                       | file
Qubes Café docs                              | http://127.0.0.1:8000/my%20page.html         | http://127.0.0.1:8000                    | webIsolated=http://127.0.0.1

[15:36:08] qubes-split-browser-0.17.5-1.fc44.noarch
215:        triggeringPrincipal: ScriptSecurity.getSystemPrincipal(),
[15:37:50] disposable$ ls -la /tmp/SB_PWNED_u53 2>&1; echo js_file_check_done
[15:37:50] ls: cannot access '/tmp/SB_PWNED_u53': No such file or directory
```

</details>

<details><summary>UTF-8 mode: bytes stored in bookmarks.tsv, and the login prompt for a javascript: URL</summary>

```
# 0.17.5: logs/gap-stock-utf8.log
[15:52:56] qubes-split-browser-0.17.5-1.fc44.noarch
[15:53:37] STORE_MATCH[stock-utf8-fresh]
TOTAL_LINES=26 MATCH_COUNT=2
RAW_BYTES: b'2026-12-14 15:53:24+00:00\thttps://evil.example/u8-stock/moc.knab-ym//:sptth\tU53-U8S1 Bank\x1b[31mLogin\rFAKE\xe2\x80\xae'
RAW_BYTES: b'2026-12-14 15:53:24+00:00\thttps://evil.example/u8-stock/utf8-ctrl\tU53-U8S2 Docs\xe2\x80\xa8SecondLine\xd8\x9c\xe2\x80\x8f'

# with the patch: logs/gap-patched-utf8.log
[16:17:06] qubes-split-browser-0.17.5-2.fix.fc44.noarch
[16:17:39] STORE_MATCH[patched-utf8-fresh]
TOTAL_LINES=28 MATCH_COUNT=2
RAW_BYTES: b'2026-12-14 16:17:27+00:00\thttps://evil.example/u8-patched/moc.knab-ym//:sptth\tU53-U8P1 Bank_[31mLogin_FAKE_'
RAW_BYTES: b'2026-12-14 16:17:27+00:00\thttps://evil.example/u8-patched/utf8-ctrl\tU53-U8P2 Docs_SecondLine__'
[16:17:39] STORE_MATCH[patched-utf8-priv-check]
TOTAL_LINES=28 MATCH_COUNT=0

# 0.17.5 reinstalled: logs/gap-revert-utf8.log
[16:21:42] qubes-split-browser-0.17.5-1.fc44.noarch
[16:22:14] STORE_MATCH[revert-utf8-fresh]
TOTAL_LINES=30 MATCH_COUNT=2
RAW_BYTES: b'2026-12-14 16:22:03+00:00\thttps://evil.example/u8-revert/moc.knab-ym//:sptth\tU53-U8R1 Bank\x1b[31mLogin\rFAKE\xe2\x80\xae'
RAW_BYTES: b'2026-12-14 16:22:03+00:00\thttps://evil.example/u8-revert/utf8-ctrl\tU53-U8R2 Docs\xe2\x80\xa8SecondLine\xd8\x9c\xe2\x80\x8f'

# login request for a javascript: URL
[15:54:11] rofi visible wid=10485774 name='rofi - Name a login database entry for: javascript:alert(1)' after 2s
[16:18:19] no rofi window appeared within timeout
[16:18:19] BAD_LOGIN_NO_ROFI on patched
```

</details>

<details><summary>Regression with the patch (Firefox 162.0)</summary>

```
[15:13:36] bookmarks.tsv contains 'patched-ctrl-d' after 0s
[15:14:54] fresh disposable after a real Ctrl-Shift-U restart
[15:18:36] disposable$ ls -la ~/Downloads/; sha256sum ~/Downloads/file.bin; cat /tmp/www/file.sha256
5b8d1e559b0f247e85c97ea1fe466b280de16d01b9b18545afbf2f4579dc868b  /home/user/Downloads/file.bin
5b8d1e559b0f247e85c97ea1fe466b280de16d01b9b18545afbf2f4579dc868b
[15:19:00] "PRINT_OK http://127.0.0.1:8000/page.html?print"
%PDF-1.4
# Ctrl-Shift-s: screenshots/patched-ctrl-shift-s-filecopy-prompt.png shows the dom0 copy prompt
[15:20:51] window title contains 'Caf' after 0s
[15:20:53] bookmarks.tsv contains 'my page' after 0s
[16:18:30] rofi visible wid=10485774 name='rofi - Log into' after 3s
[16:18:42] /submit?u=alice&p=s3cr3tpass
```

</details>

<details><summary>Script tests on the stock, patched and reverted trees</summary>

```
# 0.17.5
$ python3 test_split_browser_unit.py <checkout, tree 4bd07cf>
[FAIL] U1_sb_js_principal: getSystemPrincipal still present
[FAIL] U2_bookmark_add_rejects_bad_schemes: persisted 9 bad lines
[FAIL] U3_bookmark_get_filters_poisoned_store: opened=['newtab about:config', 'newtab file:///etc/passwd', 'newtab https://www.qubes-os.org/security/']
[FAIL] U4_sanitize_utf8_controls_bidi_cr: leaked=['\r', '\x1b', '\x7f', '\x85', '\u061c', '\u200e', '\u200f', '\u202e', '\u2066', '\u2028', '\u2029'] lf_lines=1 out='bookmark\tadd\thttps://evil.example/\r\x1b[2J\x7f\x85\u061c\u200e\u200f\u202e\u2066\u2028\u2029moc.knab//:sptth\tTitle\n'
[PASS] U4b_sanitize_utf8_rejects_invalid_utf8: rc=1
[FAIL] U5a_login_rejects_non_http_scheme: rofi_invoked=True rc=1
[PASS] U5_regression_valid_urls_roundtrip: 4/4 round-tripped
TOTAL_FAILURES=5
exit status 1

# with the patch
$ python3 test_split_browser_unit.py <checkout, tree 18b47a0>
[PASS] U1_sb_js_principal: createNullPrincipal used
[PASS] U2_bookmark_add_rejects_bad_schemes: all 9 bad URLs rejected
[PASS] U3_bookmark_get_filters_poisoned_store: only https URL sent
[PASS] U4_sanitize_utf8_controls_bidi_cr: single LF line, clean 'bookmark\tadd\thttps://evil.example/__[2J_________moc.knab//:sptth\tTitle'
[PASS] U4b_sanitize_utf8_rejects_invalid_utf8: rc=1
[PASS] U5a_login_rejects_non_http_scheme: rejected before rofi (rc=1)
[PASS] U5_regression_valid_urls_roundtrip: 4/4 round-tripped
TOTAL_FAILURES=0
exit status 0

# patch reverted
$ python3 test_split_browser_unit.py <checkout, tree 4bd07cf>
[FAIL] U1_sb_js_principal: getSystemPrincipal still present
[FAIL] U2_bookmark_add_rejects_bad_schemes: persisted 9 bad lines
[FAIL] U3_bookmark_get_filters_poisoned_store: opened=['newtab about:config', 'newtab file:///etc/passwd', 'newtab https://www.qubes-os.org/security/']
[FAIL] U4_sanitize_utf8_controls_bidi_cr: leaked=['\r', '\x1b', '\x7f', '\x85', '\u061c', '\u200e', '\u200f', '\u202e', '\u2066', '\u2028', '\u2029'] lf_lines=1 out='bookmark\tadd\thttps://evil.example/\r\x1b[2J\x7f\x85\u061c\u200e\u200f\u202e\u2066\u2028\u2029moc.knab//:sptth\tTitle\n'
[PASS] U4b_sanitize_utf8_rejects_invalid_utf8: rc=1
[FAIL] U5a_login_rejects_non_http_scheme: rofi_invoked=True rc=1
[PASS] U5_regression_valid_urls_roundtrip: 4/4 round-tripped
TOTAL_FAILURES=5
exit status 1

```

</details>

Qube names in the logs are role names, for example `persist` for the persistent qube. The persistent qube's real name is covered in the rofi title bars of the screenshots. Nothing else in them was changed. The folder also holds the full logs, the tab dumps and the script tests.

Models used: finding from an earlier code review (model not recorded), verification by Claude Opus 5.5 and Gemini 4 Neon, patch code by Gemini 4 Neon, commit messages and text by Claude Opus 5.5.

Written with AI assistance.
