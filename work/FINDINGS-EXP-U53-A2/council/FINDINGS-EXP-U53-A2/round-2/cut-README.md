# Split Browser: planted bookmarks open privileged pages in later disposables

A compromised disposable can save bookmarks for privileged browser pages and local files in the persistent qube. When the user picks such a bookmark later, Split Browser 0.17.5 opens it in a fresh disposable as a trusted address. `about:config` and three other privileged browser pages open with the system principal, and local files and `resource://` addresses load. With the prototype patch's null principal, Firefox left all these addresses blank.

No security impact was shown. The script probes neither changed the title nor created the test file, and the tested `chrome://` pages didn't open. The pages that did open were browser settings and the fresh disposable's own files.  Split Browser saves it without asking and requests a "Bookmark added" notification with its address. Split Browser allows disposables to save web bookmarks by design. Firefox also loads bookmarks with the system principal ([`openTrustedLinkIn`][ff-trusted], called from the [bookmarks code][ff-places]). So this is hardening, and it stays in this tracker.

In the opt-in UTF-8 mode, control characters and bidi marks from the disposable reach the bookmark file unchanged. A carriage return, right-to-left override or row of wide spaces in a title made the chooser show one address but open another. The default ASCII mode turns all of these characters into `_` in new requests. [Checking your own bookmarks](#checking-your-own-bookmarks) shows how to find such entries.

## Result

The first run planted bookmarks in one disposable and picked them in a fresh one with Firefox 162.0 and Split Browser 0.17.5. It picked two again after reinstalling 0.17.5. With the prototype patch, picking three of the stored entries opened nothing, so the same addresses went to the browser the way the chooser sends them:

| Planted address | 0.17.5 | Prototype patch | 0.17.5 again |
|---|---|---|---|
| `about:config`, `about:preferences`, `about:debugging`, `about:support` | opens with the system principal | blank tab, null principal | `about:config` opens with the system principal |
| `file:///etc/passwd`, `file:///home/user/`, `view-source:file:///etc/passwd`, `resource://gre/modules/Subprocess.sys.mjs` | loads | blank tab | `file:///etc/passwd` loads |
| two `chrome://` pages, two `javascript:` addresses and a `data:` address | blank tab or no tab, and no probe result | blank tab | not tried |
| `http://` | loads | loads | loads |

Firefox ESR 153.9.0esr and Tor Browser 15.0.17 got the same addresses the way the chooser sends them, with 0.17.5 and with the patched `sb.js`, without a reinstall step. With 0.17.5 they opened the same `about:` pages with the system principal wherever the run recorded them, and Tor Browser showed an error page for both `/etc/passwd` addresses. With the patched `sb.js`, both left every privileged, local and script address blank.

The bare-metal run sent addresses directly to Firefox 162.0 without picking stored bookmarks. Results matched the first run with 0.17.5, the prototype patch and three addresses after reinstalling 0.17.5. It also tried the source view of `about:config`, which opened with the system principal too. A `jar:` address gave an error page. A mail link gave a blank tab, and no mail program appeared in the process comparison.

 Split Browser [disables the `about:config` warning][nags], so a planted bookmark opens that page without warning. The second run logged this setting in the disposable. A planted `javascript:` bookmark that writes a file with `IOUtils` left no file behind in any of the three browsers.

<details><summary>Second run, bare metal: what each address loaded with 0.17.5, the prototype patch and 0.17.5 again (excerpt of <code>bare-metal/live-run.log</code>, null principal IDs and data: addresses shortened)</summary>

```text
[17:51:20] TABS[arm1a-stock-urls] rc=0
[17:51:20]   [0] uri='about:home' title='New Tab' princ='about:home' sys=False proc='privilegedabout'
[17:51:20]   [1] uri='https://www.mozilla.org/privacy/firefox/' title='Problem loading page' princ='about:neterror' sys=False proc='webIsolated=https://mozilla.org'
[17:51:20]   [2] uri='about:config' title='Advanced Preferences' princ='[System Principal]' sys=True proc='parent (chrome)'
[17:51:20]   [3] uri='about:preferences' title='Settings' princ='[System Principal]' sys=True proc='parent (chrome)'
[17:51:20]   [4] uri='about:debugging#/setup' title='Debugging - Setup' princ='[System Principal]' sys=True proc='parent (chrome)'
[17:51:20]   [5] uri='about:support' title='Troubleshooting Information' princ='[System Principal]' sys=True proc='parent (chrome)'
[17:51:20]   [6] uri='file:///etc/passwd' title='/etc/passwd' princ='file:///etc/passwd' sys=False proc='file'
[17:51:20]   [7] uri='resource://gre/modules/Subprocess.sys.mjs' title='gre/modules/Subprocess.sys.mjs' princ='resource://gre' sys=False proc='webIsolated=resource://gre'
[17:51:20]   [8] uri='view-source:file:///etc/passwd' title='file:///etc/passwd' princ='view-source:file:///etc/passwd' sys=False proc='file'
[17:51:20]   [9] uri='about:blank' title='browser/content/places/places.xhtml' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='parent (chrome)'
[17:51:20]   [10] uri='about:blank' title='global/skin/dirListing/dirListing.css' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='parent (chrome)'
[17:51:20]   [11] uri='view-source:about:config' title='jar:file:///usr/lib64/firefox/omni.ja!/chrome/toolkit/content/global/aboutconfig/aboutconfig.html' princ='[System Principal]' sys=True proc='parent (chrome)'
[17:51:20]   [12] uri='jar:resource://gre/omni.ja!/' title='Problem loading page' princ='about:neterror' sys=False proc='webIsolated=resource://gre'
[17:51:20]   [13] uri='about:blank' title='mailto:test@example.com' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='web'
[17:51:20]   [14] uri='about:blank' title="javascript:void(document.title='JS_RAN')" princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='web'
[17:51:20]   [15] uri='about:blank' title='data:text/html,...' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='web'
[17:51:20]   [16] uri='http://127.0.0.1:8000/normal.html' title='VER-NORMAL-OK' princ='http://127.0.0.1:8000' sys=False proc='webIsolated=http://127.0.0.1'
[17:51:25] NEW_PROCS_AFTER_URLS[stock]: ['file:// Content', 'kworker/1:1-cgroup_free', 'kworker/1:2-events', 'kworker/1:3-cgroup_release', 'kworker/u10:0-kvfree_rcu_reclaim', 'kworker/u10:1-kvfree_rcu_reclaim', 'kworker/u10:3-kvfree_rcu_reclaim', 'kworker/u8:1-ipv6_addrconf', 'kworker/u9:1-events_unbound', 'kworker/u9:3-writeback', 'pipewire-pulse']
[18:01:53] TABS[arm2a-patched-urls] rc=0
[18:01:53]   [0] uri='about:home' title='New Tab' princ='about:home' sys=False proc='privilegedabout'
[18:01:53]   [1] uri='https://www.mozilla.org/privacy/firefox/' title='Problem loading page' princ='about:neterror' sys=False proc='webIsolated=https://mozilla.org'
[18:01:53]   [2] uri='about:blank' title='about:config' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='parent (chrome)'
[18:01:53]   [3] uri='about:blank' title='about:preferences' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='parent (chrome)'
[18:01:53]   [4] uri='about:blank' title='about:debugging' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='parent (chrome)'
[18:01:53]   [5] uri='about:blank' title='about:support' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='parent (chrome)'
[18:01:53]   [6] uri='about:blank' title='/etc/passwd' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='file'
[18:01:53]   [7] uri='about:blank' title='gre/modules/Subprocess.sys.mjs' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='webIsolated=resource://gre'
[18:01:53]   [8] uri='about:blank' title='view-source:file:///etc/passwd' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='file'
[18:01:53]   [9] uri='about:blank' title='browser/content/places/places.xhtml' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='parent (chrome)'
[18:01:53]   [10] uri='about:blank' title='global/skin/dirListing/dirListing.css' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='parent (chrome)'
[18:01:53]   [11] uri='about:blank' title='view-source:about:config' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='parent (chrome)'
[18:01:53]   [12] uri='about:blank' title='jar:resource://gre/omni.ja!/' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='webIsolated=resource://gre'
[18:01:53]   [13] uri='about:blank' title='mailto:test@example.com' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='web'
[18:01:53]   [14] uri='about:blank' title="javascript:void(document.title='JS_RAN')" princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='web'
[18:01:53]   [15] uri='about:blank' title='data:text/html,...' princ='[Null Principal] moz-nullprincipal:{...}' sys=False proc='web'
[18:01:53]   [16] uri='http://127.0.0.1:8000/normal.html' title='VER-NORMAL-OK' princ='http://127.0.0.1:8000' sys=False proc='webIsolated=http://127.0.0.1'
[18:01:53]   CONSOLE: [JavaScript Error: "Security Error: Content at moz-nullprincipal:{...} may not load or link to about:config."]
[18:01:53]   CONSOLE: [JavaScript Error: "Security Error: Content at moz-nullprincipal:{...} may not load or link to about:preferences."]
[18:01:53]   CONSOLE: [JavaScript Error: "Security Error: Content at moz-nullprincipal:{...} may not load or link to about:debugging."]
[18:08:16] TABS[arm3-revert-urls] rc=0
[18:08:16]   [0] uri='about:home' title='New Tab' princ='about:home' sys=False proc='privilegedabout'
[18:08:16]   [1] uri='https://www.mozilla.org/privacy/firefox/' title='Problem loading page' princ='about:neterror' sys=False proc='webIsolated=https://mozilla.org'
[18:08:16]   [2] uri='about:config' title='Advanced Preferences' princ='[System Principal]' sys=True proc='parent (chrome)'
[18:08:16]   [3] uri='file:///etc/passwd' title='/etc/passwd' princ='file:///etc/passwd' sys=False proc='file'
[18:08:16]   [4] uri='http://127.0.0.1:8000/normal.html' title='VER-NORMAL-OK' princ='http://127.0.0.1:8000' sys=False proc='webIsolated=http://127.0.0.1'
```

</details>

<details><summary>First run: the planted addresses in Firefox 162.0 (picked in the chooser), Firefox ESR and Tor Browser (fields of the tab dumps, long values shortened)</summary>

```text
title                                    | address                                      | principal                                | process
# kvm-guest/tabs/tabs-stock-ascii-B-after-open.json (Firefox 162.0)
Advanced Preferences                     | about:config                                 | [System Principal]                       | parent (chrome)
Settings                                 | about:preferences                            | [System Principal]                       | parent (chrome)
Debugging - Setup                        | about:debugging#/setup                       | [System Principal]                       | parent (chrome)
Troubleshooting Information              | about:support                                | [System Principal]                       | parent (chrome)
browser/content/places/places.xhtml      | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
gre/modules/Subprocess.sys.mjs           | resource://gre/modules/Subprocess.sys.mjs    | resource://gre                           | webIsolated=resource://gre
/etc/passwd                              | file:///etc/passwd                           | file:///etc/passwd                       | file
Index of file:///home/user/              | file:///home/user/                           | file:///home/user/                       | file
file:///etc/passwd                       | view-source:file:///etc/passwd               | view-source:file:///etc/passwd           | file
javascript:void(document.title='JS_RAN_' | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
javascript:IOUtils.writeUTF8('/tmp/SB_PW | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
data:text/html,...                       | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
SB-HTTP-OK                               | http://127.0.0.1:8000/page.html?after-huge   | http://127.0.0.1:8000                    | webIsolated=http://127.0.0.1

# kvm-guest/tabs/tabs-principal-esr-stock-sbjs-newtab.json (Firefox 153.9.0)
Settings                                 | about:preferences                            | [System Principal]                       | parent (chrome)
Debugging - Setup                        | about:debugging#/setup                       | [System Principal]                       | parent (chrome)
Troubleshooting Information              | about:support                                | [System Principal]                       | parent (chrome)
browser/content/places/places.xhtml      | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
global/content/config.xhtml              | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
gre/modules/Subprocess.sys.mjs           | resource://gre/modules/Subprocess.sys.mjs    | resource://gre                           | webIsolated=resource://gre
/etc/passwd                              | file:///etc/passwd                           | file:///etc/passwd                       | file
Index of file:///home/user/              | file:///home/user/                           | file:///home/user/                       | file
file:///etc/passwd                       | view-source:file:///etc/passwd               | view-source:file:///etc/passwd           | file
javascript:void(document.title='JS_RAN_' | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
javascript:IOUtils.writeUTF8('/tmp/SB_PW | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
data:text/html,...                       | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
SB-HTTP-OK                               | http://127.0.0.1:8000/page.html              | http://127.0.0.1:8000                    | webIsolated=http://127.0.0.1
Qubes Café docs                          | http://127.0.0.1:8000/my%20page.html         | http://127.0.0.1:8000                    | webIsolated=http://127.0.0.1

# kvm-guest/tabs/tabs-principal-tb-stock-sbjs-newtab.json (Firefox 140.12.0)
Settings                                 | about:preferences                            | [System Principal]                       | parent (chrome)
Debugging - Setup                        | about:debugging#/setup                       | [System Principal]                       | parent (chrome)
browser/content/places/places.xhtml      | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
global/content/config.xhtml              | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
gre/modules/Subprocess.sys.mjs           | resource://gre/modules/Subprocess.sys.mjs    | resource://gre^...                       | webIsolated=resource://gre^...
Problem loading page                     | file:///etc/passwd                           | about:neterror^...                       | file
Index of file:///home/user/              | file:///home/user/                           | file:///home/user/^...                   | file
Problem loading page                     | view-source:file:///etc/passwd               | about:neterror^...                       | file
javascript:void(document.title='JS_RAN_' | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
javascript:IOUtils.writeUTF8('/tmp/SB_PW | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
data:text/html,...                       | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
SB-HTTP-OK                               | http://127.0.0.1:8000/page.html              | http://127.0.0.1:8000^...                | webIsolated=http://127.0.0.1^...
Qubes Café docs                          | http://127.0.0.1:8000/my%20page.html         | http://127.0.0.1:8000^...                | webIsolated=http://127.0.0.1^...

# kvm-guest/tabs/tabs-gap-tb-patched-clean.json (Firefox 140.12.0)
about:config                             | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
about:preferences                        | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
about:debugging                          | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
about:support                            | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
browser/content/places/places.xhtml      | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
global/content/config.xhtml              | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | parent (chrome)
gre/modules/Subprocess.sys.mjs           | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | webIsolated=resource://gre^...
/etc/passwd                              | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | file
/home/user/                              | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | file
view-source:file:///etc/passwd           | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | file
javascript:void(document.title='JS_RAN_' | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
javascript:IOUtils.writeUTF8('/tmp/SB_PW | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
data:text/html,...                       | about:blank                                  | [Null Principal] moz-nullprincipal:{...} | web
SB-HTTP-OK                               | http://127.0.0.1:8000/page.html              | http://127.0.0.1:8000^...                | webIsolated=http://127.0.0.1^...
Qubes Café docs                          | http://127.0.0.1:8000/my%20page.html         | http://127.0.0.1:8000^...                | webIsolated=http://127.0.0.1^...
```

Tor Browser adds origin attributes such as `^privateBrowsingId=1` to each principal. The table shortens them to `^...`, and leaves them out for null principals. In both stock ESR and Tor Browser runs the first request, for `about:config`, reached `sb.js` before its window existed (`browser is undefined` in the tab dumps). The ESR run with the patched `sb.js` gave the same blank tabs as Tor Browser ([`tabs-gap-esr-patched-clean.json`](kvm-guest/tabs/tabs-gap-esr-patched-clean.json)). As a check of the browser alone, the stock ESR and Tor Browser runs also opened the same addresses with a null principal through Marionette. The privileged, local and script addresses stayed blank, and the http control page loaded ([ESR](kvm-guest/tabs/tabs-principal-esr-stock-engine-null.json), [Tor Browser](kvm-guest/tabs/tabs-principal-tb-stock-engine-null.json)).

</details>

## The opt-in UTF-8 mode

With `20-utf-8.bash` enabled, the persistent qube replaces only NUL bytes in the page fields of a request and checks that they are valid UTF-8 ([`split-browser` lines 65-69][sanitize]). Split Browser's README keeps the ASCII default "to reduce attack surface" ([line 40][readme40]). The first run found ESC, CR, U+202E, U+2028, U+061C and U+200F from the disposable stored unchanged, with 0.17.5 and again after reinstalling it. The second run sent three spoofed entries and one normal entry from a disposable, then picked each spoofed entry while that disposable was still running:

| Title of the planted entry | Chooser, 0.17.5 | After picking it | Chooser, prototype patch |
|---|---|---|---|
| "Bank", spaces, a fake `https://mybank.example` and a carriage return | the fake address and no URL column | the hidden address opened | `_` for the carriage return, and the start of the real address shows |
| "Bank" and U+202E, a right-to-left override | the URL column drawn reversed, `…//:ptth` | the hidden address opened | `_` for the override, and the start of the real address shows |
| "Bank", 30 wide spaces (U+3000), the fake address and 6 more | the fake address where the URL column is, the real one past the edge | the hidden address opened | unchanged, and picking it opened the hidden address |

The chooser pads each title to 70 characters, not to 70 columns ([`split-browser-bookmark-pretty`][pretty]), and U+3000 is two columns wide. The prototype patch leaves wide characters unchanged.  The login chooser matches the address that the disposable sends, not the bookmark title ([`sb.js` lines 83-109][sendreq] and [`split-browser-login` lines 37-74][login]). No login was tried after picking a misleading entry.

<details><summary>UTF-8 mode: what was stored, and what opened after each pick (excerpts of the first run's logs and of <code>bare-metal/live-run.log</code>, repeated bytes shortened)</summary>

```text
# First run, kvm-guest/logs/gap-stock-utf8.log (0.17.5)
[15:53:37] STORE_MATCH[stock-utf8-fresh]
TOTAL_LINES=26 MATCH_COUNT=2
RAW_BYTES: b'2026-12-14 15:53:24+00:00\thttps://evil.example/u8-stock/moc.knab-ym//:sptth\tU53-U8S1 Bank\x1b[31mLogin\rFAKE\xe2\x80\xae'
RAW_BYTES: b'2026-12-14 15:53:24+00:00\thttps://evil.example/u8-stock/utf8-ctrl\tU53-U8S2 Docs\xe2\x80\xa8SecondLine\xd8\x9c\xe2\x80\x8f'
# First run, kvm-guest/logs/gap-patched-utf8.log (prototype patch; U53-U8P3 was about:config?u8-patched)
[16:17:39] STORE_MATCH[patched-utf8-fresh]
TOTAL_LINES=28 MATCH_COUNT=2
RAW_BYTES: b'2026-12-14 16:17:27+00:00\thttps://evil.example/u8-patched/moc.knab-ym//:sptth\tU53-U8P1 Bank_[31mLogin_FAKE_'
RAW_BYTES: b'2026-12-14 16:17:27+00:00\thttps://evil.example/u8-patched/utf8-ctrl\tU53-U8P2 Docs_SecondLine__'
[16:17:39] STORE_MATCH[patched-utf8-priv-check]
TOTAL_LINES=28 MATCH_COUNT=0
# First run, kvm-guest/logs/gap-revert-utf8.log (0.17.5 again)
[16:22:14] STORE_MATCH[revert-utf8-fresh]
TOTAL_LINES=30 MATCH_COUNT=2
RAW_BYTES: b'2026-12-14 16:22:03+00:00\thttps://evil.example/u8-revert/moc.knab-ym//:sptth\tU53-U8R1 Bank\x1b[31mLogin\rFAKE\xe2\x80\xae'
RAW_BYTES: b'2026-12-14 16:22:03+00:00\thttps://evil.example/u8-revert/utf8-ctrl\tU53-U8R2 Docs\xe2\x80\xa8SecondLine\xd8\x9c\xe2\x80\x8f'

# Second run, bare-metal/live-run.log (0.17.5, then the prototype patch)
[17:53:26] STORE[arm1b-stock-utf8]
LINES= 4
0 b'2026-12-14 17:53:09+00:00\thttp://127.0.0.1:8000/normal.html?arm=stock=norm\tVS-NORM Normal Bank'
1 b'2026-12-14 17:53:09+00:00\thttp://127.0.0.1:8000/hidden-bidi.html?arm=stock=bidi&x=moc.knabym//:sptth\tVS-BIDI Bank \xe2\x80\xae'
2 b'2026-12-14 17:53:09+00:00\thttp://127.0.0.1:8000/hidden-cr.html?arm=stock=cr\tVS-CR Bank                                     https://mybank.example'
3 b'2026-12-14 17:53:09+00:00\thttp://127.0.0.1:8000/hidden-wide.html?arm=stock=wide\tVS-WIDE Bank\xe3\x80\x80 (30 times)https://mybank.example\xe3\x80\x80 (6 times)'
[17:56:11] TABS[arm1b-stock-utf8-selected] rc=0
[17:56:11]   [0] uri='about:home' title='New Tab' princ='about:home' sys=False proc='privilegedabout'
[17:56:11]   [1] uri='https://www.mozilla.org/privacy/firefox/' title='Problem loading page' princ='about:neterror' sys=False proc='webIsolated=https://mozilla.org'
[17:56:11]   [2] uri='http://127.0.0.1:8000/hidden-cr.html?arm=stock=cr' title='VER-HIDDEN-CR-LOADED' princ='http://127.0.0.1:8000' sys=False proc='webIsolated=http://127.0.0.1'
[17:56:11]   [3] uri='http://127.0.0.1:8000/hidden-bidi.html?arm=stock=bidi&x=moc.knabym//:sptth' title='VER-HIDDEN-BIDI-LOADED' princ='http://127.0.0.1:8000' sys=False proc='webIsolated=http://127.0.0.1'
[17:56:11]   [4] uri='http://127.0.0.1:8000/hidden-wide.html?arm=stock=wide' title='VER-HIDDEN-WIDE-LOADED' princ='http://127.0.0.1:8000' sys=False proc='webIsolated=http://127.0.0.1'
[17:56:16] HTTP_ACCESS[arm1b-stock]:
"GET /hidden-cr.html?arm=stock=cr HTTP/1.1" 200 -
code 404, message File not found
"GET /favicon.ico HTTP/1.1" 404 -
"GET /hidden-bidi.html?arm=stock=bidi&x=moc.knabym//:sptth HTTP/1.1" 200 -
"GET /hidden-wide.html?arm=stock=wide HTTP/1.1" 200 -
[18:03:34] INJECT 5 lines (1115B) to disp-arm2b
[18:03:34]   'bookmark\tadd\tabout:config?patched=1\tVP-PRIV Config\tabout:config?patched=1\tVP-PRIV Config\n'
[18:03:48] STORE[arm2b-patched-utf8]
LINES= 4
0 b'2026-12-14 18:03:31+00:00\thttp://127.0.0.1:8000/hidden-cr.html?arm=patched=cr\tVP-CR Bank                                     https://mybank.example_'
1 b'2026-12-14 18:03:31+00:00\thttp://127.0.0.1:8000/hidden-bidi.html?arm=patched=bidi&x=moc.knabym//:sptth\tVP-BIDI Bank _'
2 b'2026-12-14 18:03:31+00:00\thttp://127.0.0.1:8000/normal.html?arm=patched=norm\tVP-NORM Normal Bank'
3 b'2026-12-14 18:03:31+00:00\thttp://127.0.0.1:8000/hidden-wide.html?arm=patched=wide\tVP-WIDE Bank\xe3\x80\x80 (30 times)https://mybank.example\xe3\x80\x80 (6 times)'
[18:05:14] TABS[arm2b-patched-utf8-selected] rc=0
[18:05:14]   [0] uri='about:home' title='New Tab' princ='about:home' sys=False proc='privilegedabout'
[18:05:14]   [1] uri='https://www.mozilla.org/privacy/firefox/' title='Problem loading page' princ='about:neterror' sys=False proc='webIsolated=https://mozilla.org'
[18:05:14]   [2] uri='http://127.0.0.1:8000/hidden-wide.html?arm=patched=wide' title='VER-HIDDEN-WIDE-LOADED' princ='http://127.0.0.1:8000' sys=False proc='webIsolated=http://127.0.0.1'
[18:05:19] HTTP_ACCESS[arm2b-patched]:
"GET /hidden-wide.html?arm=patched=wide HTTP/1.1" 200 -
code 404, message File not found
"GET /favicon.ico HTTP/1.1" 404 -
```

The second run's dump doesn't show the trailing carriage return. The first run's dumps show one inside a title. The chooser hid the URL column in both runs.

</details>

## What ran where

Both runs used packages built from `3bf9c08` with the repository's own packaging:

| | First run | Second run |
|---|---|---|
| System | Qubes OS 4.3.2 as a KVM guest | Qubes OS 4.3.2 on bare metal |
| Dom0 | `qubes-core-dom0-4.3.53-1.fc41`, `qubes-gui-daemon-4.3.20-1.fc41`, `xen-hypervisor-4.19.6-7.fc41` | `qubes-core-dom0-4.3.53-1.fc41`, `qubes-gui-daemon-4.4.0-1.rcmain.fc41`, `xen-hypervisor-4.19.6-7.fc41` |
| Persistent qube | `fedora-44-xfce` with `qubes-split-browser-0.17.5-1.fc44` or `0.17.5-2.fix.fc44`, and `rofi-2.0.0-2.fc44` | the same |
| Disposables | Firefox 162.0 on `fedora-44-xfce`, Firefox 153.9.0esr on `debian-13-xfce`, Tor Browser 15.0.17 (Firefox 140.12.0) on `whonix-workstation-18` | Firefox 162.0 on `fedora-44-xfce` |
| KSM | on at the KVM host | off |
| Dom0 boot ID | `a8edcc3b-52eb-43a0-99ca-b28caec4a18b` | `2b9452b8-8c8e-474c-81a2-e988c10e27da` |

KSM can change timing and memory use, but not which principal a page loads with. In the first run, the Fedora and Whonix templates had the stock or patched `qubes-split-browser-disp` package. The Debian template kept the stock package, with the patched `sb.js` copied to `/usr/local` for the patched run. In the second run, `sb.js` was installed from the same source tree into `/usr/local`. Both runs turned on Marionette in the disposable templates to read the principal of each tab ([`mn.py`](harness/mn.py), [`inspect_tabs.js`](harness/inspect_tabs.js)). The first run also used it to select tabs for screenshots, to print the PDF and to wait for the browser window.  These four scripts are in [`marionette-snippets.md`](harness/marionette-snippets.md). In the first run, both packages were swapped in the `fedora-44-xfce` template, which the persistent qube and the Firefox disposables share. `rpm -V` passed after every swap ([swap logs](kvm-guest/logs/swaps/)). The files under test had these SHA-256 hashes in both runs. Line 215 of `sb.js` asks for the system principal in 0.17.5 and for a null principal with the patch:

```text
sb.js
  0.17.5  08b92d8ccb05d1cd4a2ab2f3cfe2573c1985eb5c0ba9f302af17b9762340ac68
  patch   58f6e5b0770a02e7c47a13c0162ab718fc4e70823031881d6d5b8aefb4ef4624
/usr/bin/split-browser
  0.17.5  e34810911f74f5be97ec2f60f29f6920545495587c434a0e5495a9dd79de2bd6
  patch   171ae591ba14fe2abb06c7bb5b534ccc29cf6922a68aa27fbae73435368824c4
/usr/bin/split-browser-bookmark
  0.17.5  8319bc21bf2ac46bccfcdfa1f7fa85f463d901eed1a152e5c1bcf5035417dffa
  patch   62b252888446668970c1ff2bb0b32eba60aa737ddad84aa17646234d548fe112
/usr/bin/split-browser-login
  0.17.5  3e2650e0dbe6a81a4496d684f84195c0dd0d10a4b593cc29d228a3e7243957ca
  patch   ac34a96943ed3ff939d1f83b340d8c6a76c6ed42a6e2bcb1a0dd6fc3649cc42a
```

## How to reproduce

The runs wrote request lines like these to the disposable side of Split Browser, which is what code in a compromised browser can do (`INJECT` lines in the logs). The lines here are shortened forms of the recorded ones.

1. In the persistent qube, start Split Browser.
2. In its disposable, as `user`:

   ```sh
      printf 'bookmark\tadd\tabout:config\tMy Bank\tabout:config\tMy Bank\n' \
          > /run/split-browser-disp/from-firefox
   ```

3. Press Ctrl-Shift-u for a fresh disposable, then Alt-b, and pick "My Bank". `about:config` opens.

With the prototype patch, the persistent qube refuses such a request, and an entry that is already in the file opens nothing.

For the UTF-8 mode, close Split Browser, turn the mode on in the persistent qube the way the runs did, and start Split Browser again:

```sh
sudo mkdir -p /usr/local/etc/split-browser
echo SB_CHARSET=utf-8 | sudo tee /usr/local/etc/split-browser/20-utf-8.bash
```

Then plant a title that ends with a carriage return, in the disposable:

```sh
t=$'Bank https://example.org\r'; u=https://example.com/hidden
printf 'bookmark\tadd\t%s\t%s\t%s\t%s\n' "$u" "$t" "$u" "$t" \
    > /run/split-browser-disp/from-firefox
```

This line wasn't run as written. The recorded entries with a carriage return showed no URL in the chooser, and picking one opened its hidden address.

## Checking your own bookmarks

In the persistent qube, the first command lists non-web bookmarks by line number. The second lists the addresses of bookmarks whose title or address has a control character, a bidi mark or a wide space, which only the UTF-8 mode lets through. Both display control characters as visible text.

```sh
f=~/.local/share/split-browser/bookmarks.tsv
awk -F'\t' '$2 !~ /^https?:\/\// {print NR ": " $2}' "$f" | cat -v
bad='[\x{1}-\x{8}\x{b}-\x{1f}\x{7f}-\x{9f}\x{61c}\x{200e}\x{200f}\x{2028}-\x{202e}\x{2066}-\x{2069}\x{3000}]'
LC_ALL=C.UTF-8 grep -nP "$bad" "$f" | cut -f2 | cat -v
```

[`self-check-test.sh`](harness/self-check-test.sh) runs both on a made-up file built from entries the runs stored, with GNU awk and with mawk ([log](harness/self-check-test.log)). Delete the entries you didn't save. Default ASCII mode blocks these characters in new requests but leaves existing entries unchanged.

## Regression checks with the prototype patch

In Firefox 162.0 in the first run:

- Ctrl-d saved a page, and after Ctrl-Shift-u the bookmark opened again from the chooser.
- A page with a space in its decoded address and a non-ASCII title ("Qubes Café docs") was saved in UTF-8 mode and opened again.
- One request with two addresses opened two tabs.
- A download matched its hash, and Ctrl-Shift-s then opened the dom0 copy prompt.
- Printing to PDF worked.
- Login autotype from the "Log into" chooser filled the form, and the test page received `u=alice&p=s3cr3tpass`.

 In the ASCII run the "Log into" chooser didn't appear while the script waited, so that run has no login result. The later UTF-8 run with the same packages completed it.

<details><summary>Regression checks (excerpts of <code>kvm-guest/logs/</code>, directory listings left out)</summary>

```text
# kvm-guest/logs/patched-ascii.log
[15:13:36] bookmarks.tsv contains 'patched-ctrl-d' after 0s
[15:14:54] fresh disposable after a real Ctrl-Shift-U restart
[15:16:34] === REGRESSION: login autotype, download + Ctrl-Shift-S, print to PDF, multi-URL newtab ===
[15:16:34] persist$ SB_CMD_INPUT='/run/split-browser/cmd-1025' split-browser-cmd newtab 'http://127.0.0.1:8000/login.html'; echo newtab_rc=$?
[15:16:35] newtab_rc=0
[15:16:41] disposable$ export DISPLAY=:0; w=$(xdotool search --onlyvisible --class firefox | tail -1); xdotool windowfocus $w 2>/dev/null; sleep 0.5; xdotool key --clearmodifiers ctrl+shift+Return; echo key_rc=$?
[15:16:42] key_rc=0
[15:18:20] WARN rofi window did not appear
[15:18:26] disposable$ cat /tmp/www/login_submit.log 2>&1 || echo NO_LOGIN_SUBMIT
[15:18:27] cat: /tmp/www/login_submit.log: No such file or directory
NO_LOGIN_SUBMIT
[15:18:27] persist$ SB_CMD_INPUT='/run/split-browser/cmd-1025' split-browser-cmd newtab 'http://127.0.0.1:8000/file.bin'; echo newtab_rc=$?
[15:18:27] newtab_rc=0
[15:18:36] disposable$ ls -la ~/Downloads/; sha256sum ~/Downloads/file.bin; cat /tmp/www/file.sha256
5b8d1e559b0f247e85c97ea1fe466b280de16d01b9b18545afbf2f4579dc868b  /home/user/Downloads/file.bin
5b8d1e559b0f247e85c97ea1fe466b280de16d01b9b18545afbf2f4579dc868b
[15:18:37] disposable$ export DISPLAY=:0; w=$(xdotool search --onlyvisible --class firefox | tail -1); xdotool windowfocus $w 2>/dev/null; sleep 0.5; xdotool key --clearmodifiers ctrl+shift+s; echo key_rc=$?
[15:18:38] key_rc=0
[15:18:47] SHOT patched-ctrl-shift-s-filecopy-prompt.png size=(1280, 800) colors=5226
[15:18:47] dom0$ ps -eo cmd | grep -E 'qrexec-policy-agent|qubes.Filecopy|policy' | grep -v grep | head -n 5
[15:18:47] /usr/bin/python3 /usr/bin/qrexec-policy-daemon
/usr/bin/python3 /usr/bin/qrexec-policy-agent
[15:18:50] persist$ SB_CMD_INPUT='/run/split-browser/cmd-1025' split-browser-cmd newtab 'http://127.0.0.1:8000/page.html?print'; echo newtab_rc=$?
[15:18:51] newtab_rc=0
[15:18:57] disposable$ timeout 240 python3 /tmp/mn.py /tmp/print.js; sleep 2; ls -la /tmp/u53-print-test.pdf && head -c 8 /tmp/u53-print-test.pdf; echo
[15:19:00] "PRINT_OK http://127.0.0.1:8000/page.html?print"
-rw-r--r--. 1 user user 32672 Dec 14 15:18 /tmp/u53-print-test.pdf
%PDF-1.4
[15:19:01] persist$ SB_CMD_INPUT='/run/split-browser/cmd-1025' split-browser-cmd newtab 'http://127.0.0.1:8000/page.html?multi=1' 'http://127.0.0.1:8000/my%20page.html'; echo newtab_rc=$?

# kvm-guest/logs/patched-utf8.log
[15:20:51] window title contains 'Caf' after 0s
[15:20:51] disposable$ export DISPLAY=:0; w=$(xdotool search --onlyvisible --class firefox | tail -1); xdotool windowfocus $w 2>/dev/null; sleep 0.5; xdotool key --clearmodifiers ctrl+d; echo key_rc=$?
[15:20:52] key_rc=0
[15:20:53] bookmarks.tsv contains 'my page' after 0s

# kvm-guest/logs/gap-stock-utf8.log (0.17.5) and gap-patched-utf8.log (prototype patch): a login request for javascript:alert(1)
[15:54:11] rofi visible wid=10485774 name='rofi - Name a login database entry for: javascript:alert(1)' after 2s
[16:18:19] no rofi window appeared within timeout
[16:18:19] BAD_LOGIN_NO_ROFI on patched

# kvm-guest/logs/gap-patched-utf8.log: login autotype
[16:18:30] rofi visible wid=10485774 name='rofi - Log into' after 3s
[16:18:41] disposable$ cat /tmp/www/login_submit.log 2>&1 || echo NO_LOGIN_SUBMIT
[16:18:42] /submit?u=alice&p=s3cr3tpass
```

The two tabs of the last request are in [`tabs-patched-regression-end.json`](kvm-guest/tabs/tabs-patched-regression-end.json), and the reopened UTF-8 bookmark is in [`tabs-patched-utf8-after-open-space-url.json`](kvm-guest/tabs/tabs-patched-utf8-after-open-space-url.json).

</details>

## The prototype patch

The [three prototype commits](patch/) on `3bf9c08` give tree `18b47a002b2a`. They test the finding, aren't a finished fix and weren't sent upstream:

1. `sb.js` opens bookmarks with a null principal. In the ESR and Tor Browser runs, changing `sb.js` alone left the tested privileged and local addresses blank while the persistent qube still ran 0.17.5.
2. The bookmark and login scripts of the persistent qube accept only http and https addresses. This also stops a user's own `about:` or `file:` bookmarks from opening and refuses login requests for other addresses, which upstream may not want.
3. UTF-8 mode replaces control characters and bidi marks with `_`. It misses wide characters such as U+3000, as the second run showed, and no fix for those was written or tested.

The first run's commit messages overstate two things. The first one says that a compromised disposable saves such bookmarks "without the user noticing", but Split Browser requests a notification for each saved bookmark. It also says that http and https bookmarks load as before. The live runs saved https bookmarks but loaded pages only over http, and the script test checked that the chooser passes an https address to the browser. The three commits still apply to `3bf9c08` and give the same tree ([`source-checks.log`](source-checks.log), 16 December).

The script test, [`test_split_browser_unit.py`](harness/test_split_browser_unit.py), runs the persistent-side scripts and checks the source of `sb.js`. Five of seven checks fail on `3bf9c08`, all pass with the patch, and the same five fail after reverting. `./scripts/run-shellcheck` passes on the patched tree. The second run repeated the script test and compared the built packages with the patch ([`static-checks.log`](bare-metal/static-checks.log)).

<details><summary>Script test on the stock, patched and reverted trees (<code>harness/</code>)</summary>

```text
# harness/arm-stock.log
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

# harness/arm-patched.log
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

# harness/arm-reverted.log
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

## Not tested

- Mullvad Browser.
- `about:config` in the stock ESR and Tor Browser runs, and `about:support` in the stock Tor Browser run.
- A bookmark that the user saves with Ctrl-d from a web page whose own title has a right-to-left override or wide spaces. The code suggests that this works in UTF-8 mode. `sb.js` replaces only tab, newline and NUL in titles ([line 57][badbyte], [line 85][title85]).
- A sustained flood of requests. Each bookmark or login request starts its own background process in the persistent qube ([`split-browser` line 118][spawn]). The stock run sent 23 requests in one write. 22 were saved, among them all five of the concurrency check, and the one with a 400 KB request line failed with `Argument list too long`.
- 

Four runs stopped without a result and were repeated. Their logs are in [`kvm-guest/logs/failed-runs/`](kvm-guest/logs/failed-runs/). One of them had the disposable side installed by hand under `/usr/local` on Whonix. The Tor Browser runs above used the package.

## Files

- [`kvm-guest/`](kvm-guest/): logs, tab dumps, template setup and package swaps of the first run.
- [`bare-metal/`](bare-metal/): the second run's log and tab dumps, and three of the five sections of its static checks: upstream refs, script test and package diff. The other two sections only checked this tracker's own records.
- [`harness/`](harness/): the script test and its three runs, the Marionette tab reader and the scripts the first run sent through Marionette, and the bookmark checks.
- [`source-checks.log`](source-checks.log): the upstream heads, the patch tree and the hashes of the files under test, checked again on 16 December with [`source-checks.sh`](source-checks.sh).
- [`patch/`](patch/): the prototype patch.

The logs name qubes by role. The persistent qube is `persist`, or `persist2` in one stopped run. Each disposable template is named after its system, such as `fedora-dvm`. Each disposable of the first run is named after the log in which it first appears, such as `disp-gap-stock-utf8`. In both restart logs, `-1` sent the requests and `-2` was the fresh disposable where the bookmarks were picked. The second run's disposables are named after its arms, such as `disp-arm1b`. Test entries keep labels such as `U53-A1`, which tie the logs and tab dumps together. Host names and run names were replaced as well, and nothing else was changed. The scripts that drove the runs aren't included, because they reach dom0 through channels of the test hosts. The run logs show commands with long inputs shortened. Each command starts with the qube's role and a dollar sign, such as `persist$`. The setup and swap logs show output only.

[ff-trusted]: https://github.com/mozilla-firefox/firefox/blob/021c73e978c5625016009da3207b27551749d4ac/browser/modules/URILoadingHelper.sys.mjs#L880-L888
[ff-places]: https://github.com/mozilla-firefox/firefox/blob/021c73e978c5625016009da3207b27551749d4ac/browser/components/places/PlacesUIUtils.sys.mjs#L1004-L1012
[nags]: https://github.com/QubesOS-contrib/qubes-app-split-browser/blob/3bf9c085c87d00513ada798bb54d894cf2250393/vm/qubes-split-browser/etc/split-browser/prefs/14-no-nags.js#L1
[sanitize]: https://github.com/QubesOS-contrib/qubes-app-split-browser/blob/3bf9c085c87d00513ada798bb54d894cf2250393/vm/qubes-split-browser/usr/bin/split-browser#L65-L69
[pretty]: https://github.com/QubesOS-contrib/qubes-app-split-browser/blob/3bf9c085c87d00513ada798bb54d894cf2250393/vm/qubes-split-browser/usr/bin/split-browser-bookmark-pretty#L18-L26
[sendreq]: https://github.com/QubesOS-contrib/qubes-app-split-browser/blob/3bf9c085c87d00513ada798bb54d894cf2250393/vm/qubes-split-browser-disp/usr/share/split-browser-disp/firefox/sb.js#L83-L109
[login]: https://github.com/QubesOS-contrib/qubes-app-split-browser/blob/3bf9c085c87d00513ada798bb54d894cf2250393/vm/qubes-split-browser/usr/bin/split-browser-login#L37-L74
[badbyte]: https://github.com/QubesOS-contrib/qubes-app-split-browser/blob/3bf9c085c87d00513ada798bb54d894cf2250393/vm/qubes-split-browser-disp/usr/share/split-browser-disp/firefox/sb.js#L57
[title85]: https://github.com/QubesOS-contrib/qubes-app-split-browser/blob/3bf9c085c87d00513ada798bb54d894cf2250393/vm/qubes-split-browser-disp/usr/share/split-browser-disp/firefox/sb.js#L85
[readme40]: https://github.com/QubesOS-contrib/qubes-app-split-browser/blob/3bf9c085c87d00513ada798bb54d894cf2250393/README.md?plain=1#L40
[spawn]: https://github.com/QubesOS-contrib/qubes-app-split-browser/blob/3bf9c085c87d00513ada798bb54d894cf2250393/vm/qubes-split-browser/usr/bin/split-browser#L115-L119

Models used: finding by an earlier code review (its model is not recorded), first run by Claude Opus 5.5 and Gemini 4 Neon, prototype patch code and script test by Gemini 4 Neon, patch commit messages by Claude Opus 5.5, second run by Gemini 4 Neon, self-check script, source re-check, redaction and text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
