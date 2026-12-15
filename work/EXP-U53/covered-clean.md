# EXP-U53 covered-clean: qubes-app-split-browser 0.17.5

Surfaces checked in this lane that held up, with the guard that holds them. Line numbers refer to
`QubesOS-contrib/qubes-app-split-browser` `master` at `3bf9c085c87d`, which is also `rustybird/qubes-app-split-browser`
`main` (both checked with `git ls-remote` on 14 Dec). "Live" means seen in a nested Qubes OS 4.3.2 test lab on KVM (dom0
`qubes-core-dom0-4.3.53`, `xen-hypervisor-4.19.6-7`, KSM on at L0) with the packages built as shipped: Firefox 162.0 on
`fedora-44-xfce`, Firefox 153.9.0esr on `debian-13-xfce`, Tor Browser 140.12.0 on `whonix-workstation-18`. "Source" means
read in the code only.

## Disposable to persistent qube: the request channel

| Surface | Why it holds | Evidence |
|---|---|---|
| qrexec reach of the disposable | The persistent qube talks to its disposable only through one `qubes.VMShell+WaitForSession` call to `@dispvm` (`split-browser:102`). The default policy allows `qubes.VMShell` only to `@dispvm` and denies it otherwise (`/etc/qubes/policy.d/90-default.policy:102-103` in the lab dom0). The disposable has no qrexec path back; it can only write lines to the stdout of that call. | source, lab dom0 policy |
| Disposable stderr | Passed through `sanitize_ascii` and prefixed with `disp: ` before it reaches the persistent qube's terminal or journal (`split-browser:101-106`). | source |
| Default request sanitizing | In the default `SB_CHARSET=ascii` mode (`split-browser:57`), `sanitize_ascii` turns every byte outside printable ASCII, tab and newline into `_` (`split-browser:61-63`). Escape sequences, carriage returns, C1 controls and every non-ASCII bidi character are gone before a request is parsed. The control and bidi part of the finding needs the opt-in `20-utf-8.bash`. | live: the same spoof titles became `U53-S1 Bank_[31mLogin_FAKE___` in ASCII mode and stayed raw in UTF-8 mode |
| Request verbs | The verb field is forced to ASCII even in UTF-8 mode (`split-browser:112`), only two fields plus the two page fields of the selected charset are kept (`:113`), and only `bookmark`, `login` and `restart` are acted on (`:115-126`). `split-browser-bookmark` accepts only `get` with no argument and `add` with exactly two (`split-browser-bookmark:44,63`); `split-browser-login` only `get` with 1-2 (`split-browser-login:37`). | source, harness |
| Oversized requests | A 200 KB `bookmark add` line makes the `split-browser-bookmark` call fail with `Argument list too long`; the loop goes on and the next request in the same write was saved. | live (stock, Firefox 162) |
| Page data from an uncompromised browser | `sb.js` strips tab, newline and NUL from titles and decoded URLs (`sb.js:55-57,85,100-107`), so a web page alone cannot add fields or request lines; only code already running in the disposable can write raw lines to the FIFO. | source |
| Vault confidentiality | No request returns bookmark or login data to the disposable unless the user picks an entry in a window of the persistent qube. The bookmark chooser starts with an empty row selected, so Enter alone opens nothing (`split-browser-bookmark:55`); the login chooser waits `SB_LOGIN_SECURITY_DELAY_SECONDS` first (`split-browser-login:77-84`). | source |

## Persistent qube: bookmark and login stores

| Surface | Why it holds | Evidence |
|---|---|---|
| Concurrent bookmark writes | `add` takes `flock` on the file and re-checks that the locked file is still the current one (`split-browser-bookmark:69-74`), then writes a temporary copy and renames it (`:81-85`). Parallel `add` requests serialize and the file stays well-formed. | source; live: five requests written at once were all saved, one per line |
| Duplicate bookmarks | Matched with `grep -F` on the tab-delimited URL (`split-browser-bookmark:76`), with no regex interpretation of disposable input. | source; live: a repeated URL was not saved twice |
| Notifications | The body is XML-escaped when the server supports markup, and backslashes are escaped for `notify-send` (`split-browser-bookmark:10-30`). | source |
| Bookmark line layout | `split-browser-bookmark-pretty` pads or truncates the title by characters and `split-browser-bookmark-pretty2url` cuts the URL at the same character offset, so a long or wide title cannot shift which text is opened as the URL. A 40 KB title plus 40 KB URL round-trips exactly. | harness (gawk 5.2.1); live: the 80 KB entry was saved and listed |
| Login matching | Patterns come only from the vault's `urls.txt`; the disposable's URL is only ever the subject of `==`, prefix and anchored-regex matches (`split-browser-login:49-74`), never a pattern. New entries store it as an `=` literal (`:113`). | source |
| Login fields | Field files containing a tab are refused; newlines become CR before autotype (`split-browser-login-fields:23-24`). | source |
| Command FIFO | `split-browser-cmd` takes an exclusive `flock` and joins arguments with tabs (`split-browser-cmd:7-9`); bookmark URLs cannot contain tabs because they come from the tab-separated store. | source |

## Persistent qube to disposable

| Surface | Why it holds | Evidence |
|---|---|---|
| Disposable-side commands | `split-browser-disp` only acts on commands from the persistent qube (`setup`, `master`, `helper`, `autotype`, `newtab`, `:20-56`); preferences written into `sb.js` at `setup` come from the persistent qube's own config (`:21-29`). | source |
| `newtab` callers | The only caller is `split-browser-bookmark get` (`:60`). URLs given on the command line (`split-browser <url>`, the `Exec=split-browser %u` desktop entry) reach the browser as arguments of the `master` command (`split-browser-disp:38-43`), not through `newtab`. | source |
| `newtab` transport | URLs go over a Unix socket owned by the disposable user (`split-browser-disp:50-52`, `sb.js:192-221`); `sb.js` ignores a message without the trailing newline (`:208`). | source |
| Script addresses in planted bookmarks | Even with the stock system principal, `javascript:` and `data:text/html` bookmarks did not run: the tab stayed `about:blank`, the title probe did not change, and the `IOUtils.writeUTF8` probe file was never created. | live, all three browsers |
| `chrome://` addresses in planted bookmarks | Refused even with the stock system principal: `chrome://browser/content/places/places.xhtml` and `chrome://global/content/config.xhtml` stayed `about:blank` (`NS_ERROR_FAILURE` from `fixupAndLoadURIString`). | live, all three browsers |
| Desktop entries | `split-browser.desktop` and `split-browser-safest.desktop` only register http and https handlers for the persistent qube; nothing in the disposable can invoke them. | source |

## Related, not new

- With the packaged install, `sb.js` and `sb-load.js` load in Tor Browser under Whonix 18's AppArmor profile (live). A manual install under `/usr/local` was denied by that profile in the lab, which matches the open upstream report rustybird/qubes-app-split-browser#5 ("Whonix and AppArmor", 2021).
- Firefox opens its own bookmarks the same way stock split-browser does: `PlacesUIUtils` calls `openTrustedLinkIn`, which uses the system principal when no principal is given (`browser/modules/URILoadingHelper.sys.mjs`, `openTrustedLinkIn`, Firefox `main`, read 14 Dec). So the stock behaviour treats split-browser bookmarks as Firefox treats its own; the difference is that a compromised disposable can write to this store.
