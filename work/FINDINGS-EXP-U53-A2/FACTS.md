# Fact sheet for the Split Browser pages (audit U53), checked on 16 December 2026

Every fact below was checked against the published proof folder `proofs/rustybird__qubes-app-split-browser__planted-bookmarks/` or against upstream `3bf9c08`. The pages are tracker pages for readers of our public audit tracker, not PR or issue texts.

Kind and placement: `bug:low`, tracker only, no advisory page. No security impact was shown: the persistent qube saved the planted bookmarks, but no script probe gave a result, `chrome://` pages didn't open, and what opened were settings pages and the fresh disposable's own files. The user has to pick the bookmark. An earlier code review in this project rated it `sec:mid` after a script test (record in this project's lane notes, not linkable from the pages).

First run (Qubes OS 4.3.2 as a KVM guest, KSM on at the host, dom0 boot ID a8edcc3b-...):
- Firefox 162.0, stock 0.17.5: 23 requests in one write from `disp-stock-ascii-1` (`kvm-guest/logs/stock-ascii.log` 39-62), 22 saved (`stock-ascii-open.log` 5-27), the 400 KB request line failed with `Argument list too long` (`stock-ascii-open.log` 357). Bookmarks picked in `disp-stock-ascii-2`: four `about:` pages with the system principal, `file:` and `resource:` loaded, `chrome:`, `javascript:`, `data:` blank or no tab, probe file absent (`stock-ascii-open.log` 352-353).
- Prototype patch: picking three stored entries opened nothing; the addresses sent with `split-browser-cmd newtab` gave blank tabs with a null principal; http loaded (`patched-ascii.log` 135-165, `tabs-patched-ascii-B-after-open.json`).
- 0.17.5 reinstalled: `about:config` system principal, `file:///etc/passwd` loaded, http loaded (`tabs-revert-after-open.json`).
- ESR 153.9.0esr and Tor Browser 15.0.17: addresses sent with `newtab`; stock: `about:` pages system principal where recorded, Tor Browser error page for `/etc/passwd`; patched `sb.js`: all blank. Browser-only check with a null principal through Marionette: privileged, local and script addresses blank, the http control loaded (tabs 29 and 28 of the two engine-null dumps).
- UTF-8 mode: ESC, CR, U+202E, U+2028, U+061C, U+200F stored raw with 0.17.5 and after reinstalling it; https bookmarks saved with the prototype patch (`gap-patched-utf8.log` 28-33). Page loads in all runs were over http only.
- Regression with the patch: Ctrl-d save and reopen, UTF-8 title and space in the URL, two URLs in one newtab, download and Ctrl-Shift-s copy prompt, print to PDF, login autotype `u=alice&p=s3cr3tpass` (second login run).

Second run (Qubes OS 4.3.2 on bare metal, KSM off, boot ID 2b9452b8-...): addresses sent with `newtab` (`bare-metal/live-run.log` 53-81, 212-240, 372), same results as the first run plus `view-source:about:config` with the system principal, `jar:` error page, `mailto:` blank and no mail program in the process comparison. UTF-8 entries sent from a disposable and picked while it ran (120-163, 293-320): carriage return hides the URL column, U+202E reverses it, 30 U+3000 push a fake address into it; each pick opened the hidden address; the patch fixed CR and U+202E, not U+3000.

Code facts at `3bf9c08`: `sb.js` line 215 uses the system principal; `split-browser` lines 61-69 sanitize requests (ASCII: printable ASCII, tab, newline; UTF-8: NUL only plus UTF-8 check), line 118 starts one background process per request; `split-browser-bookmark` saves without asking and calls `notify-send ... || true` (line 29); the chooser pads titles to 70 characters (`split-browser-bookmark-pretty`); the login chooser matches the address sent by the disposable (`sb.js` 83-109, `split-browser-login` 37-74); default login delay 1 s.

Source check of 16 December: both upstream heads still `3bf9c085c87d`; the three commits give tree `18b47a002b2a`; hashes unchanged (`source-checks.log`).

Models: first run Claude Opus 5.5 and Gemini 4 Neon (fallback), prototype patch code and script test Gemini 4 Neon, second run Gemini 4 Neon, these pages Claude Opus 5.5, text review GPT 6.3 Astra.
