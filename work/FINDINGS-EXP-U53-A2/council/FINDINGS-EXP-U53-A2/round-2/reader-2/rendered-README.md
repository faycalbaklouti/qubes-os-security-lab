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

[collapsed: Second run, bare metal: what each address loaded with 0.17.5, the prototype patch and 0.17.5 again (excerpt of bare-metal/live-run.log, null principal IDs and data: addresses shortened)]

[collapsed: First run: the planted addresses in Firefox 162.0 (picked in the chooser), Firefox ESR and Tor Browser (fields of the tab dumps, long values shortened)]

## The opt-in UTF-8 mode

With `20-utf-8.bash` enabled, the persistent qube replaces only NUL bytes in the page fields of a request and checks that they are valid UTF-8 ([`split-browser` lines 65-69][sanitize]). Split Browser's README keeps the ASCII default "to reduce attack surface" ([line 40][readme40]). The first run found ESC, CR, U+202E, U+2028, U+061C and U+200F from the disposable stored unchanged, with 0.17.5 and again after reinstalling it. The second run sent three spoofed entries and one normal entry from a disposable, then picked each spoofed entry while that disposable was still running:

| Title of the planted entry | Chooser, 0.17.5 | After picking it | Chooser, prototype patch |
|---|---|---|---|
| "Bank", spaces, a fake `https://mybank.example` and a carriage return | the fake address and no URL column | the hidden address opened | `_` for the carriage return, and the start of the real address shows |
| "Bank" and U+202E, a right-to-left override | the URL column drawn reversed, `…//:ptth` | the hidden address opened | `_` for the override, and the start of the real address shows |
| "Bank", 30 wide spaces (U+3000), the fake address and 6 more | the fake address where the URL column is, the real one past the edge | the hidden address opened | unchanged, and picking it opened the hidden address |

The chooser pads each title to 70 characters, not to 70 columns ([`split-browser-bookmark-pretty`][pretty]), and U+3000 is two columns wide. The prototype patch leaves wide characters unchanged.  The login chooser matches the address that the disposable sends, not the bookmark title ([`sb.js` lines 83-109][sendreq] and [`split-browser-login` lines 37-74][login]). No login was tried after picking a misleading entry.

[collapsed: UTF-8 mode: what was stored, and what opened after each pick (excerpts of the first run's logs and of bare-metal/live-run.log, repeated bytes shortened)]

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

[collapsed: Regression checks (excerpts of kvm-guest/logs/, directory listings left out)]

## The prototype patch

The [three prototype commits](patch/) on `3bf9c08` give tree `18b47a002b2a`. They test the finding, aren't a finished fix and weren't sent upstream:

1. `sb.js` opens bookmarks with a null principal. In the ESR and Tor Browser runs, changing `sb.js` alone left the tested privileged and local addresses blank while the persistent qube still ran 0.17.5.
2. The bookmark and login scripts of the persistent qube accept only http and https addresses. This also stops a user's own `about:` or `file:` bookmarks from opening and refuses login requests for other addresses, which upstream may not want.
3. UTF-8 mode replaces control characters and bidi marks with `_`. It misses wide characters such as U+3000, as the second run showed, and no fix for those was written or tested.

The first run's commit messages overstate two things. The first one says that a compromised disposable saves such bookmarks "without the user noticing", but Split Browser requests a notification for each saved bookmark. It also says that http and https bookmarks load as before. The live runs saved https bookmarks but loaded pages only over http, and the script test checked that the chooser passes an https address to the browser. The three commits still apply to `3bf9c08` and give the same tree ([`source-checks.log`](source-checks.log), 16 December).

The script test, [`test_split_browser_unit.py`](harness/test_split_browser_unit.py), runs the persistent-side scripts and checks the source of `sb.js`. Five of seven checks fail on `3bf9c08`, all pass with the patch, and the same five fail after reverting. `./scripts/run-shellcheck` passes on the patched tree. The second run repeated the script test and compared the built packages with the patch ([`static-checks.log`](bare-metal/static-checks.log)).

[collapsed: Script test on the stock, patched and reverted trees (harness/)]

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
