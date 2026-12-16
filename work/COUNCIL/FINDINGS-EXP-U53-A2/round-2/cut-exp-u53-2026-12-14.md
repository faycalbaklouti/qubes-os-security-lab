# Audit notes: Split Browser bookmarks and its UTF-8 mode (14 December 2026)

A compromised disposable can save bookmarks that open privileged browser pages or local files when the user picks them in a later disposable. The first live run showed this in Split Browser 0.17.5 on Qubes OS 4.3.2. The second confirmed how Firefox handles these addresses. Neither run showed a security impact. This stays in the tracker as hardening, `bug:low`. An earlier review rated it a medium security issue pending a live Firefox check after a script test ([coverage page][coverage]). In opt-in UTF-8 mode, the disposable can also make a bookmark show one address and open another.

## Findings

| Finding | Verdict and placement |
|---|---|
| 1. Bookmarks that a compromised disposable plants open privileged browser pages and local files in later disposables | Confirmed, no security impact shown, `bug:low`. This tracker only: [proof][proof]. |
| 2. In the opt-in UTF-8 mode, control characters, bidi marks and wide spaces in a title make a bookmark show one address and open another | Confirmed, no security impact shown, `bug:low`. This tracker only: [proof][proof]. |
| 3. A login request for a `javascript:` address opens the "Name a login database entry" prompt in the persistent qube | Confirmed, no impact beyond the prompt, `bug:low`. Recorded with finding 1. |

Earlier review claims:

| Claim | Result |
|---|---|
| Planted bookmarks load with the system principal | Confirmed for `about:config`, `about:preferences`, `about:debugging`, `about:support` and `view-source:about:config`. `file:`, `view-source:file:` and `resource:` addresses load with their own principals. |
| Planted `chrome://` bookmarks load | Refuted. None of the three browsers opened the tested `chrome://` pages, even with the system principal. |
| A planted `javascript:` bookmark runs script | Refuted. `javascript:` and `data:` bookmarks stayed blank in all three browsers, and the probes changed no title and wrote no file. |
| The disposable adds such bookmarks silently | Partly. Split Browser saves them without asking, but it requests a "Bookmark added" notification with the address. The runs didn't record whether the notification appeared. |
| The UTF-8 mode lets ESC, CR and bidi characters through | Confirmed only in opt-in UTF-8 mode. Default ASCII mode replaces them with `_` in new requests. |
| Many `bookmark add` requests at once flood the persistent qube with background processes | Not confirmed. The stock run sent 23 requests in one write, five of them for this check. 22 were saved, one per line, and only the oversized one failed. Each request still starts its own background process, and a sustained flood wasn't tested. |
| Medium, security | Downgraded to `bug:low`. See finding 1. |

## What was audited

- qubes-app-split-browser 0.17.5 at `3bf9c085c87d` (25 February 2026). This is `main` of [rustybird/qubes-app-split-browser][upstream] and `master` of [QubesOS-contrib/qubes-app-split-browser][contrib], and both still pointed there on 16 December ([check][srccheck]). Split Browser is an optional contrib package. It stores bookmarks and logins in a persistent qube and runs the browser in disposables.
- Requests from the disposable to the persistent qube, bookmark and login stores and choosers, and commands back to the disposable.
- Firefox 162.0, Firefox ESR 153.9.0esr and Tor Browser 15.0.17.

## How

- Every script and configuration file under `vm/` was read at that commit.
- The first run used Qubes OS 4.3.2 in KVM with host KSM on. KSM can change timing and memory use, not which principal a page loads with. The packages were built as shipped. In Firefox 162.0 it picked the planted bookmarks in the chooser of a later disposable, with 0.17.5, a prototype patch and 0.17.5 again. Firefox ESR and Tor Browser got the same addresses the way the chooser sends them, with 0.17.5 and the patched `sb.js`.
- The second run used Qubes OS 4.3.2 on bare metal with KSM off and Firefox 162.0. It sent the addresses the way the chooser does, with 0.17.5, the prototype patch and 0.17.5 again. It also picked spoofed UTF-8 entries in the chooser while the disposable that sent them was running.
- Both runs tested the persistent-side scripts and checked the `sb.js` source on the stock, patched and reverted trees.
- Firefox's bookmark loading code was also reviewed.
- Nothing was fuzzed.

The [proof folder][proof] has the published logs and tab dumps, the script test and the prototype patch.

## Finding 1: planted bookmarks open as trusted addresses

A compromised disposable can send the persistent qube any request line, including `bookmark add` with any address. The persistent qube saves it without asking and requests a "Bookmark added" notification with the address. When the user later picks the bookmark, `sb.js` in the new disposable opens it with the system principal ([line 215][sbjs215]). In Firefox 162.0 the four privileged pages opened with the system principal in the parent process, and the local files and a `resource://` address loaded. Where recorded, Firefox ESR and Tor Browser behaved the same, except Tor Browser showed an error page for `/etc/passwd`. Split Browser disables the `about:config` warning ([`14-no-nags.js`][nags]).

No security impact was shown. The persistent qube saved the bookmarks, but in all three browsers the probes changed no title and wrote no file. The tested `chrome://` pages didn't open. The user must pick the planted bookmark first. The pages that open show only browser settings and the fresh disposable's own files. A compromised disposable can also plant ordinary web bookmarks by design, which lead to pages it controls anyway. Firefox itself opens bookmarks through [`openTrustedLinkIn`][ff-places], which uses the [system principal][ff-trusted] unless given another.

A login request for `javascript:alert(1)` opened the "Name a login database entry for: javascript:alert(1)" prompt of the persistent qube. The user can close it. Naming it would store a login for that address.

Opening bookmarks with a null principal, a one-line change in `sb.js`, left every planted privileged and local address blank in all three browsers, while `http` bookmarks kept working. The prototype patch in the proof folder includes this change and two others for testing. Nothing was sent upstream.

## Finding 2: UTF-8 titles can make a bookmark show the wrong address

Before the persistent qube reads a request, default ASCII mode replaces all but printable ASCII, tab and newline with `_`. The opt-in UTF-8 mode only replaces NUL and checks that the text is valid UTF-8 ([`split-browser` lines 65-69][sanitize]). So a compromised disposable can store titles with carriage returns, escape sequences, bidi overrides and line separators. In the second run, a carriage return hid the chooser's URL column and left a fake address from the title visible. A right-to-left override reversed the URL column. Thirty wide spaces pushed a fake address into the URL column and the real one offscreen. The chooser pads titles by character count, not display width. Picking each of these entries opened the hidden address.

Only entries saved in UTF-8 mode can look like this. Switching back to ASCII filters new requests but doesn't rewrite stored entries. Split Browser's README keeps ASCII as the default "to reduce attack surface" ([line 40][readme40]). No security impact was shown beyond the misleading entry. A compromised disposable can already bookmark that address by design. The user must pick the entry, and the tab shows the real address. The login chooser matches the address that the disposable sends, not the bookmark title. No login was tried after picking a misleading entry.

The prototype's third commit replaces control characters and bidi marks with `_`, but misses wide characters. The wide-space entry kept its fake address. No fix for wide characters was written or tested. Code review only: Ctrl-d in UTF-8 mode can save bidi marks and wide spaces from an ordinary page title ([`sb.js` line 57][badbyte]).

## What the independent check changed

The independent check repeated the code review and added a second live run. These pages use its additional results:

| First run | Independent check |
|---|---|
| A title with a carriage return hides that entry's URL in the chooser. Picking such an entry wasn't tried. | Picking it opened the hidden address. |
| A visible bidi reversal wasn't shown, because a carriage return came first in that title. | A right-to-left override alone drew the URL column reversed, and picking the entry opened the hidden address. |
| The prototype patch fixes the display in UTF-8 mode. | It misses wide characters. The entry with U+3000 spaces still showed a fake address and opened the hidden one. |
| The five requests of the concurrency check were all saved, so many requests at once are no problem. | Writes stay serialized and the file stays well-formed, but each request starts its own process. A sustained flood wasn't tested. |
| A long or wide title can't change which part of a chooser line is the URL. | That holds for what opens. In UTF-8 mode, wide characters change what the chooser shows. |

## Checked and found clean

"Live" means seen in one of the two runs. Everything else was read in the code at `3bf9c085c87d`.

### Requests from the disposable

- The persistent qube makes one `qubes.VMShell` call to a new disposable ([code][vmshell]). The disposable can reply only through that call's output, one line per request.
- The persistent qube filters the disposable's error output to printable ASCII and prefixes it with `disp: ` before displaying or logging it (lines 101-106).
- In the default ASCII mode, every byte outside printable ASCII, tab and newline becomes `_` (lines 61-63). Live: in both test titles, the control characters and bidi marks were stored as `_` ([store dump][asciistore], lines 13 and 25).
- Even in UTF-8 mode, request verbs are filtered to ASCII. Only the fields of the chosen character set are kept, and only bookmark, login and restart requests are acted on. The bookmark script accepts only a bare `get` and an `add` with an address and a title. The login script accepts only a `get` with an address and an optional title.
- Live: a 400 KB bookmark request with about 200 KB in each address field failed with `Argument list too long`. The next request in the same write was saved. An 80 KB entry was saved.
- `sb.js` replaces tab, newline and NUL in titles with spaces, and sends the encoded form of an address whose decoded form would contain them. So an ordinary web page can't add fields or request lines by itself.
- No request gives bookmark or login data to the disposable unless the user picks an entry in a window of the persistent qube. The bookmark chooser starts on an empty row, so Enter alone opens nothing. The login chooser waits one second by default before showing matches.

### Bookmark and login stores

- `bookmark add` locks the file, checks that the locked file is still the current one, writes a copy and renames it into place. Live: the stock run's 23 requests in one write gave 22 entries, one per line, including all five of the concurrency check.
- Duplicate addresses aren't saved. The check uses `grep -F` on the tab-delimited address, so nothing from the disposable is read as a pattern. Live: two duplicate requests left the file at 24 lines.
- Notifications escape the title and address for the notification server and for `notify-send`.
- The chooser cuts each line at a fixed character offset to get the address, so what opens is always the stored address.
- Login patterns come only from the `urls.txt` files of the login store. The address of the page is only matched against them, never used as a pattern, and a new entry stores it as a literal.
- Login field files containing tabs are refused. Newlines become carriage returns before autotype.
- `split-browser-cmd` takes an exclusive lock on the command pipe and joins its arguments with tabs.

### Commands to the disposable

- The disposable accepts only five commands from the persistent qube, from browser setup to opening a tab. `setup` writes browser preferences from the persistent qube's configuration.
- Only the bookmark chooser sends `newtab`. `split-browser` passes command-line addresses as browser arguments.
- `newtab` goes over a Unix socket owned by the user of the disposable, and `sb.js` ignores a message without its final newline.
- Split Browser's desktop entries register only `http` and `https` handlers in the persistent qube.

## Not assessed

- Mullvad Browser.
- `about:config` in the stock ESR and Tor Browser runs, and `about:support` in the stock Tor Browser run. The first request reached `sb.js` before its browser window existed.
- A web page whose own title carries bidi marks or wide spaces, saved with Ctrl-d in UTF-8 mode.
- A sustained flood of requests from the disposable.
- A login after picking a misleading entry.
- The Arch Linux package. Only the Fedora and Debian packages were built.

[proof]: ../../proofs/rustybird__qubes-app-split-browser__planted-bookmarks/README.md
[srccheck]: ../../proofs/rustybird__qubes-app-split-browser__planted-bookmarks/source-checks.log
[asciistore]: ../../proofs/rustybird__qubes-app-split-browser__planted-bookmarks/kvm-guest/logs/stock-ascii-open.log
[coverage]: ../uncovered-territories-coverage-2026-12-12.md
[upstream]: https://github.com/rustybird/qubes-app-split-browser
[contrib]: https://github.com/QubesOS-contrib/qubes-app-split-browser
[sbjs215]: https://github.com/QubesOS-contrib/qubes-app-split-browser/blob/3bf9c085c87d00513ada798bb54d894cf2250393/vm/qubes-split-browser-disp/usr/share/split-browser-disp/firefox/sb.js#L213-L219
[nags]: https://github.com/QubesOS-contrib/qubes-app-split-browser/blob/3bf9c085c87d00513ada798bb54d894cf2250393/vm/qubes-split-browser/etc/split-browser/prefs/14-no-nags.js#L1
[sanitize]: https://github.com/QubesOS-contrib/qubes-app-split-browser/blob/3bf9c085c87d00513ada798bb54d894cf2250393/vm/qubes-split-browser/usr/bin/split-browser#L61-L69
[vmshell]: https://github.com/QubesOS-contrib/qubes-app-split-browser/blob/3bf9c085c87d00513ada798bb54d894cf2250393/vm/qubes-split-browser/usr/bin/split-browser#L101-L127
[readme40]: https://github.com/QubesOS-contrib/qubes-app-split-browser/blob/3bf9c085c87d00513ada798bb54d894cf2250393/README.md?plain=1#L40
[badbyte]: https://github.com/QubesOS-contrib/qubes-app-split-browser/blob/3bf9c085c87d00513ada798bb54d894cf2250393/vm/qubes-split-browser-disp/usr/share/split-browser-disp/firefox/sb.js#L55-L57
[ff-trusted]: https://github.com/mozilla-firefox/firefox/blob/021c73e978c5625016009da3207b27551749d4ac/browser/modules/URILoadingHelper.sys.mjs#L880-L888
[ff-places]: https://github.com/mozilla-firefox/firefox/blob/021c73e978c5625016009da3207b27551749d4ac/browser/components/places/PlacesUIUtils.sys.mjs#L1004-L1012

Models used: finding by an earlier code review (its model is not recorded), first run by Claude Opus 5.5 and Gemini 4 Neon, prototype patch code and script test by Gemini 4 Neon, second run by Gemini 4 Neon, source and log re-checks and text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
