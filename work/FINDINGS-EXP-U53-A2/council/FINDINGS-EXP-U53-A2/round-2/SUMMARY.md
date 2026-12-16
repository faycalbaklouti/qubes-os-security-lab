# Council FINDINGS-EXP-U53-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut exp-u53-2026-12-14.md: openai/gpt-6.3-astra | 47 cuts applied, 0 not found | - | - | 59 s |
| reader exp-u53-2026-12-14.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut README.md: openai/gpt-6.3-astra | 29 cuts applied, 0 not found | - | - | 50 s |
| reader README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut screenshots-section.md: openai/gpt-6.3-astra | 8 cuts applied, 1 not found | - | - | 30 s |
| reader screenshots-section.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |
| cut marionette-snippets.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 22 s |
| reader marionette-snippets.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## exp-u53-2026-12-14.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U53-A2/round-2/cut-exp-u53-2026-12-14.md` (47 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The first of two live runs on Qubes OS 4.3.2 showed this in Split Browser 0.17.5, and the second confirmed how Firefox handles such addresses." WITH "The first live run showed this in Split Browser 0.17.5 on Qubes OS 4.3.2. The second confirmed how Firefox handles these addresses."
- REPLACE "Neither run showed a security impact, so it stays in this tracker as hardening, `bug:low`." WITH "Neither run showed a security impact. This stays in the tracker as hardening, `bug:low`."
- REPLACE "An earlier code review in this project rated it a medium security issue after a script test and held it for a live check in Firefox ([coverage page][coverage])." WITH "An earlier review rated it a medium security issue pending a live Firefox check after a script test ([coverage page][coverage])."
- REPLACE "The opt-in UTF-8 mode also lets such a disposable make a bookmark show one address and open another, which is hardening as well." WITH "In opt-in UTF-8 mode, the disposable can also make a bookmark show one address and open another."
- REPLACE "Verdict, kind and where it went" WITH "Verdict and placement"
- REPLACE "The earlier code review made these claims:" WITH "Earlier review claims:"
- REPLACE "Refuted. The tested `chrome://` pages didn't open, even with the system principal, in all three browsers." WITH "Refuted. None of the three browsers opened the tested `chrome://` pages, even with the system principal."
- REPLACE "Confirmed, for the opt-in mode only. The default ASCII mode replaces them with `_` in new requests." WITH "Confirmed only in opt-in UTF-8 mode. Default ASCII mode replaces them with `_` in new requests."
- REPLACE "Downgraded to `bug:low`, for the reasons under finding 1." WITH "Downgraded to `bug:low`. See finding 1."
- REPLACE "Split Browser is a contrib package that a user installs by choice. It keeps bookmarks and logins in a persistent qube and runs the browser in disposables." WITH "Split Browser is an optional contrib package. It stores bookmarks and logins in a persistent qube and runs the browser in disposables."
- REPLACE "The request channel from the disposable to the persistent qube, the bookmark and login stores with their choosers, and the commands that go back to the disposable." WITH "Requests from the disposable to the persistent qube, bookmark and login stores and choosers, and commands back to the disposable."
- DELETE " as the disposable browsers"
- REPLACE "Every script and configuration file under `vm/` of the package was read at that commit." WITH "Every script and configuration file under `vm/` was read at that commit."
- REPLACE "A first live run used Qubes OS 4.3.2 as a KVM guest, with KSM on at the host." WITH "The first run used Qubes OS 4.3.2 in KVM with host KSM on."
- REPLACE "A second live run used Qubes OS 4.3.2 on bare metal with KSM off and Firefox 162.0." WITH "The second run used Qubes OS 4.3.2 on bare metal with KSM off and Firefox 162.0."
- REPLACE "A script test ran the persistent-side scripts and checked the source of `sb.js` on the stock, patched and reverted trees, and the second run repeated it." WITH "Both runs tested the persistent-side scripts and checked the `sb.js` source on the stock, patched and reverted trees."
- REPLACE "Firefox's own code was read to see how Firefox opens its bookmarks." WITH "Firefox's bookmark loading code was also reviewed."
- REPLACE "A compromised disposable can write any request line to the persistent qube. That includes `bookmark add` with any address." WITH "A compromised disposable can send the persistent qube any request line, including `bookmark add` with any address."
- REPLACE "Firefox ESR and Tor Browser behaved the same where the runs recorded it, except that Tor Browser showed an error page for `/etc/passwd`." WITH "Where recorded, Firefox ESR and Tor Browser behaved the same, except Tor Browser showed an error page for `/etc/passwd`."
- REPLACE "Split Browser's own preferences turn off the warning page of `about:config` ([`14-no-nags.js`][nags]), so that page opens without the warning." WITH "Split Browser disables the `about:config` warning ([`14-no-nags.js`][nags])."
- REPLACE "The persistent qube saved the planted bookmarks, but in all three browsers the script probes produced neither their title change nor their test file, and the tested `chrome://` pages didn't open." WITH "The persistent qube saved the bookmarks, but in all three browsers the probes changed no title and wrote no file. The tested `chrome://` pages didn't open."
- REPLACE "The pages that did open show browser settings and the fresh disposable's own files to whoever uses it, and the user has to pick the planted bookmark first." WITH "The user must pick the planted bookmark first. The pages that open show only browser settings and the fresh disposable's own files."
- REPLACE "And Firefox's own bookmark code also uses the system principal to load a bookmark: it calls [`openTrustedLinkIn`][ff-places], which uses the [system principal][ff-trusted] when no other principal is given." WITH "Firefox itself opens bookmarks through [`openTrustedLinkIn`][ff-places], which uses the [system principal][ff-trusted] unless given another."
- REPLACE "Naming an entry there would store a login entry for that address." WITH "Naming it would store a login for that address."
- REPLACE "The prototype patch in the proof folder has that change and two more. It was written to test the finding, and nothing was sent upstream." WITH "The prototype patch in the proof folder includes this change and two others for testing. Nothing was sent upstream."
- REPLACE "The default ASCII mode turns every byte other than printable ASCII, tab and newline into `_` before the persistent qube reads a request." WITH "Before the persistent qube reads a request, default ASCII mode replaces all but printable ASCII, tab and newline with `_`."
- REPLACE "In the chooser of the second run, a carriage return hid the URL column and left a fake address from the title in view." WITH "In the second run, a carriage return hid the chooser's URL column and left a fake address from the title visible."
- REPLACE "A right-to-left override drew the URL column reversed." WITH "A right-to-left override reversed the URL column."
- REPLACE "And 30 wide spaces pushed a fake address into the URL column and the real one past the edge, because the chooser pads titles by characters, not by display width." WITH "Thirty wide spaces pushed a fake address into the URL column and the real one offscreen. The chooser pads titles by character count, not display width."
- REPLACE "ASCII mode filters new requests, so only entries saved while the UTF-8 mode was on can look like this. Switching back to ASCII doesn't rewrite them." WITH "Only entries saved in UTF-8 mode can look like this. Switching back to ASCII filters new requests but doesn't rewrite stored entries."
- REPLACE "A compromised disposable could bookmark the address that opens by design anyway." WITH "A compromised disposable can already bookmark that address by design."
- REPLACE "The tab that opens shows that address, and the user has to pick the entry." WITH "The user must pick the entry, and the tab shows the real address."
- REPLACE "The third commit of the prototype patch replaces control characters and bidi marks with `_`, but not wide characters, so the wide-space entry kept its fake address." WITH "The prototype's third commit replaces control characters and bidi marks with `_`, but misses wide characters. The wide-space entry kept its fake address."
- REPLACE "From the code, the title of an ordinary web page can bring bidi marks and wide spaces into a bookmark that the user saves with Ctrl-d in UTF-8 mode ([`sb.js` line 57][badbyte]). That wasn't run." WITH "Code review only: Ctrl-d in UTF-8 mode can save bidi marks and wide spaces from an ordinary page title ([`sb.js` line 57][badbyte])."
- REPLACE "The second run was part of an independent check, which also read the code again. Where it measured more than the first run, these pages give its result:" WITH "The independent check repeated the code review and added a second live run. These pages use its additional results:"
- DELETE "No other problem was found on the paths below. "
- REPLACE "The persistent qube talks to its disposable through a single `qubes.VMShell` call to a new disposable ([code][vmshell]). The disposable can answer Split Browser only by writing lines to the output of that call." WITH "The persistent qube makes one `qubes.VMShell` call to a new disposable ([code][vmshell]). The disposable can reply only through that call's output, one line per request."
- REPLACE "What the disposable writes to its error output is cut down to printable ASCII and marked `disp: ` before the persistent qube shows or logs it (lines 101-106)." WITH "The persistent qube filters the disposable's error output to printable ASCII and prefixes it with `disp: ` before displaying or logging it (lines 101-106)."
- REPLACE "The verb of a request is cut down to ASCII also in UTF-8 mode." WITH "Even in UTF-8 mode, request verbs are filtered to ASCII."
- REPLACE "Live: one bookmark request of 400 KB carried an address of about 200 KB in each of its two address fields. That one call failed with `Argument list too long`, and the next request in the same write was still saved." WITH "Live: a 400 KB bookmark request with about 200 KB in each address field failed with `Argument list too long`. The next request in the same write was saved."
- REPLACE "Before it shows matching logins, the login chooser waits one second by default." WITH "The login chooser waits one second by default before showing matches."
- REPLACE "An address that is already saved isn't saved again." WITH "Duplicate addresses aren't saved."
- REPLACE "Live: two requests for addresses that were already saved left the file at 24 lines." WITH "Live: two duplicate requests left the file at 24 lines."
- REPLACE "A login field file that contains a tab is refused, and newlines become carriage returns before autotype." WITH "Login field files containing tabs are refused. Newlines become carriage returns before autotype."
- REPLACE "The disposable side acts only on the five commands that the persistent qube sends, from setting up the browser to opening a tab." WITH "The disposable accepts only five commands from the persistent qube, from browser setup to opening a tab."
- REPLACE "The browser preferences that `setup` writes come from the persistent qube's own configuration." WITH "`setup` writes browser preferences from the persistent qube's configuration."
- REPLACE "Addresses given to `split-browser` on the command line reach the browser as its arguments." WITH "`split-browser` passes command-line addresses as browser arguments."

### Reader

1. The audit found that a compromised Split Browser disposable can plant bookmarks that open privileged browser pages or local files in a later disposable. With UTF-8 enabled, it can also disguise a bookmark's destination in the chooser. Two live runs confirmed the behavior but showed no security impact, so the findings stay in the tracker as low-priority hardening.

2. Split Browser users who select a planted bookmark can open browser settings or files belonging to the new disposable. Users who enable UTF-8 can also see a different address from the one they open. Switching back to ASCII doesn't repair existing entries. A compromised disposable can also trigger a login database prompt in the persistent qube.

3. The audit revises the earlier security assessment and documents the live results. A prototype opens bookmarks with a null principal and filters control characters and bidi marks. It still allows wide spaces to disguise addresses. Nothing was submitted upstream.

4. The null principal blocked the tested privileged and local addresses while ordinary HTTP bookmarks still worked. Filtering titles addresses the misleading display, although the prototype doesn't cover differences in character width. The downgrade reflects the lack of demonstrated harm beyond the observed behavior.

5. I'd check whether the proof supports the claims across all three browsers, particularly where stock runs missed pages. I'd also ask whether the misleading destination changes the security assessment when someone uses the login chooser afterward. That scenario remains untested. Before merging the prototype itself, I'd want the wide-character case resolved and ordinary HTTPS bookmarks tested.

6. I would have skimmed these sentences because they repeat earlier findings or describe the review process:

   > An earlier review rated it a medium security issue pending a live Firefox check after a script test ([coverage page][coverage]).

   > The independent check repeated the code review and added a second live run.

   > These pages use its additional results:

   > The five requests of the concurrency check were all saved, so many requests at once are no problem.

   > A long or wide title can't change which part of a chooser line is the URL.

   > Models used: finding by an earlier code review (its model is not recorded), first run by Claude Opus 5.5 and Gemini 4 Neon, prototype patch code and script test by Gemini 4 Neon, second run by Gemini 4 Neon, source and log re-checks and text by Claude Opus 5.5, text review by GPT 6.3 Astra.

7. There's no collapsed “Testing and verification” section in the rendered text. I'd open the linked proof folder to check the browser results and the remaining UTF-8 display problem. The visible text already tells me what was tested and where the evidence stops.

## README.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U53-A2/round-2/cut-README.md` (29 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "With the prototype patch below, which opens bookmarks with a null principal, Firefox left every one of these addresses blank." WITH "With the prototype patch's null principal, Firefox left all these addresses blank."
- REPLACE "The persistent qube saved the planted bookmarks, but the script probes among them produced neither their title change nor their test file, and the tested `chrome://` pages didn't open." WITH "The script probes neither changed the title nor created the test file, and the tested `chrome://` pages didn't open."
- DELETE "The user has to pick the bookmark."
- REPLACE "A compromised disposable can plant ordinary web bookmarks by design anyway, and Firefox's own bookmark code also uses the system principal to load a bookmark" WITH "Split Browser allows disposables to save web bookmarks by design. Firefox also loads bookmarks with the system principal"
- REPLACE "In the bookmark chooser, a carriage return, a right-to-left override or a row of wide spaces in a title made an entry show one address while it opened another." WITH "A carriage return, right-to-left override or row of wide spaces in a title made the chooser show one address but open another."
- REPLACE "The first run sent the planted bookmarks from one disposable and picked them in the chooser of a fresh one, in Firefox 162.0 with 0.17.5. After 0.17.5 was reinstalled, it picked two of them again." WITH "The first run planted bookmarks in one disposable and picked them in a fresh one with Firefox 162.0 and Split Browser 0.17.5. It picked two again after reinstalling 0.17.5."
- REPLACE "The second run, on bare metal, sent its addresses to Firefox 162.0 the same way, with 0.17.5, with the prototype patch, and three of them with 0.17.5 again. It picked no stored bookmarks for this part, and its results match the first run's." WITH "The bare-metal run sent addresses directly to Firefox 162.0 without picking stored bookmarks. Results matched the first run with 0.17.5, the prototype patch and three addresses after reinstalling 0.17.5."
- DELETE "The local files are those of the fresh disposable itself."
- REPLACE "The preferences that Split Browser installs turn off the warning page of `about:config` ([preference file][nags]), and the second run logged that setting in the disposable. So a planted bookmark for that page opens it without the warning." WITH "Split Browser [disables the `about:config` warning][nags], so a planted bookmark opens that page without warning. The second run logged this setting in the disposable."
- REPLACE "The second run sent three spoofed entries and a normal one from a disposable. Then it picked each spoofed entry in the chooser while that disposable was still running:" WITH "The second run sent three spoofed entries and one normal entry from a disposable, then picked each spoofed entry while that disposable was still running:"
- DELETE "In each case the tab that opened had the hidden address."
- REPLACE "The prototype patch doesn't replace wide characters, so that entry kept its fake address, and no fix for it was written or tested." WITH "The prototype patch leaves wide characters unchanged."
- REPLACE "The second run's store dump shows no character for a carriage return at the end of a title. The first run's dumps above show one stored inside a title, and the chooser hid the URL column of the entry in both runs." WITH "The second run's dump doesn't show the trailing carriage return. The first run's dumps show one inside a title. The chooser hid the URL column in both runs."
- REPLACE "The Debian template had the stock package, and for the patched run the patched `sb.js` was copied to `/usr/local`." WITH "The Debian template kept the stock package, with the patched `sb.js` copied to `/usr/local` for the patched run."
- DELETE "In the stock ESR and Tor Browser runs, it opened the same addresses with a null principal as a check of the browser alone."
- REPLACE "The package check `rpm -V` was clean after every swap" WITH "`rpm -V` passed after every swap"
- REPLACE "In the persistent qube, the first command lists bookmarks that aren't web addresses, with their line numbers." WITH "In the persistent qube, the first command lists non-web bookmarks by line number."
- REPLACE "Both show control characters as visible text instead of printing them." WITH "Both display control characters as visible text."
- REPLACE "In the default ASCII mode, new requests can't add the second kind, but entries already in the file stay as they are." WITH "Default ASCII mode blocks these characters in new requests but leaves existing entries unchanged."
- REPLACE "## Must keep working, checked with the prototype patch" WITH "## Regression checks with the prototype patch"
- DELETE "The login check has two runs."
- REPLACE "The prototype patch has three commits on `3bf9c08` ([patch folder](patch/)), and the patched tree is `18b47a002b2a`. It was written to test the finding, it is not a finished fix, and it wasn't sent upstream:" WITH "The [three prototype commits](patch/) on `3bf9c08` give tree `18b47a002b2a`. They test the finding, aren't a finished fix and weren't sent upstream:"
- REPLACE "Its commit messages date from the first run and overstate two things." WITH "The first run's commit messages overstate two things."
- REPLACE "It fails 5 of its 7 checks on `3bf9c08`, passes all 7 with the patch, and fails the same 5 again after a revert." WITH "Five of seven checks fail on `3bf9c08`, all pass with the patch, and the same five fail after reverting."
- DELETE "A login after picking a misleading entry."
- REPLACE "Four runs stopped before they recorded a result and were run again." WITH "Four runs stopped without a result and were repeated."
- REPLACE "The named qubes in the logs have role names." WITH "The logs name qubes by role."
- REPLACE "In the two logs with a restart, `-1` is the disposable that sent the requests and `-2` the fresh one in which the bookmarks were picked." WITH "In both restart logs, `-1` sent the requests and `-2` was the fresh disposable where the bookmarks were picked."
- REPLACE "The run logs show the commands those scripts ran in the qubes, with long inputs shortened, on lines that start with the role of the qube and a dollar sign, such as `persist$`." WITH "The run logs show commands with long inputs shortened. Each command starts with the qube's role and a dollar sign, such as `persist$`."

### Reader

1. A compromised disposable can leave bookmarks that open privileged browser pages or local files when the user selects them in a fresh disposable. In the optional UTF-8 mode, a misleading bookmark title can also make the chooser display a different address from the one it opens. The README documents both behaviors and tests a prototype fix.

2. Split Browser 0.17.5 users can unknowingly open browser settings or files belonging to a fresh disposable by selecting a planted bookmark. Users who enable UTF-8 can also be misled about the destination. The tests showed no script execution, access to another qube's files or credential theft.

3. The prototype opens bookmarks with a null principal, restricts bookmark and login requests to HTTP and HTTPS, and replaces control characters and bidi marks with `_` in UTF-8 mode. It leaves the wide-space spoofing case unresolved. The patch hasn't been submitted upstream.

4. The null principal prevents the tested privileged and local addresses from loading, even when the persistent qube still runs the original software. Restricting accepted addresses also prevents new non-web bookmarks from being saved, at the cost of rejecting legitimate ones. The text doesn't explain why both restrictions are necessary for a finished fix.

5. I'd ask whether the blanket statement “No security impact was shown” is meant to cover the demonstrated chooser deception as well as the privileged page loads. I'd also check whether the chooser can keep the real address visible regardless of title width, whether HTTPS pages actually load with the patch, and whether restricting login requests is necessary. The sentence “Split Browser saves it without asking” needs a clear antecedent, and there's an empty bullet under “Not tested.”

6. I would have skimmed these sentences:

   > KSM can change timing and memory use, but not which principal a page loads with.

   > The first run also used it to select tabs for screenshots, to print the PDF and to wait for the browser window.

   > These four scripts are in [`marionette-snippets.md`](harness/marionette-snippets.md).

   > The files under test had these SHA-256 hashes in both runs.

   > The other two sections only checked this tracker's own records.

   > The logs name qubes by role.

   > The persistent qube is `persist`, or `persist2` in one stopped run.

   > Each disposable template is named after its system, such as `fedora-dvm`.

   > Each disposable of the first run is named after the log in which it first appears, such as `disp-gap-stock-utf8`.

   > In both restart logs, `-1` sent the requests and `-2` was the fresh disposable where the bookmarks were picked.

   > The second run's disposables are named after its arms, such as `disp-arm1b`.

   > Test entries keep labels such as `U53-A1`, which tie the logs and tab dumps together.

   > Each command starts with the qube's role and a dollar sign, such as `persist$`.

   > The setup and swap logs show output only.

7. There is no collapsed section titled “Testing and verification.” The visible tables already tell me what worked and what didn't. I'd open the UTF-8 results to check the difference between what the chooser displayed and what actually opened, and the first Firefox run to distinguish results obtained through the chooser from addresses sent directly to the browser.

## screenshots-section.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U53-A2/round-2/cut-screenshots-section.md` (8 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "The names of the persistent qube and of the disposables are covered in the window title bars, and the name of the disposable in the Source field of the copy prompt. Nothing else in the images was changed." WITH "The only edits cover the persistent qube’s and disposables’ names in window title bars and the disposable’s name in the copy prompt’s Source field."
- REPLACE "The chooser of 0.17.5 after the planted requests, in ASCII mode. The planted entries for browser pages, local files and script addresses are listed next to the test entries." WITH "In ASCII mode, the 0.17.5 chooser lists planted browser pages, local files and script addresses alongside the test entries."
- REPLACE "A planted `about:config` bookmark, picked after 0.17.5 was reinstalled. The page opens without its warning." WITH "After reinstalling 0.17.5, picking the planted `about:config` bookmark opens the page without its warning."
- REPLACE "The chooser of 0.17.5 in UTF-8 mode with the three spoofed entries and a normal one." WITH "The 0.17.5 UTF-8 chooser shows three spoofed entries and one normal entry."
- REPLACE "The carriage-return entry shows a fake address and no URL column, the override entry shows a reversed URL column, and the wide-space entry shows a fake address where the URL column is." WITH "The carriage-return entry shows a fake address and hides the URL column. The override reverses that column. The wide-space entry puts a fake address in it."
- REPLACE "At this width of 1024 pixels, even the normal entry shows only the start of its URL." WITH "At 1024 pixels wide, even the normal entry shows only the start of its URL."
- REPLACE "After the carriage-return entry was picked, the address bar shows the hidden address." WITH "Picking the carriage-return entry reveals the hidden address in the address bar."
- REPLACE "With the prototype patch, the carriage return and the override became `_`, and the start of the real address shows." WITH "The prototype patch replaces the carriage return and override with `_`, revealing the start of the real address."

### Reader

1. The screenshots show how planted bookmarks can mislead someone choosing a page to open in a disposable qube. They also show which misleading entries a prototype patch fixes and which it leaves intact.

2. Users of the 0.17.5 bookmark chooser can see a fake or reversed address and open a different destination than they expect. A planted `about:config` bookmark also opens without the usual warning.

3. The prototype replaces carriage returns and directional overrides with `_`, exposing the beginning of the real address. The wide-space entry still displays a fake address.

4. Replacing those characters makes the real address visible again. Why the patch leaves the wide-space case unresolved is not stated.

5. Who can plant these bookmarks? Is the remaining spoof intentional scope, and does the patch address the missing `about:config` warning? Did the login check ultimately pass?

6. I would have skimmed these two sentences:

   > The only edits cover the persistent qube’s and disposables’ names in window title bars and the disposable’s name in the copy prompt’s Source field.

   > The script had stopped waiting for the "Log into" chooser of the login check, and this later screenshot shows that chooser open behind the prompt.

7. Yes. I'd look for the test conditions, the remaining limitations and the login check result. The screenshots alone don't establish those, and there's no “Testing and verification” section visible in this excerpt.

## marionette-snippets.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U53-A2/round-2/cut-marionette-snippets.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These four small scripts let the first run select tabs, print, wait for the browser window and open addresses with a null principal in Firefox. The driver sent them through Marionette ([`mn.py`](mn.py)), and they are copied from it without changes." WITH "These four Firefox scripts are copied verbatim from the driver ([`mn.py`](mn.py)), which sent them through Marionette."
- REPLACE "Marionette runs each one as the body of a function, and the driver replaced each `%s` before it sent the script." WITH "Marionette runs each script as a function body. The driver replaced each `%s` before sending it."
- REPLACE "`SELECT_TAB_JS` selects the tab whose address starts with `%s`, for a screenshot." WITH "`SELECT_TAB_JS` selects a tab by URL prefix `%s` for a screenshot."
- REPLACE "`ENGINE_NULL_JS` opens each address of the JSON list `%s` with a null principal, as a check of the browser alone." WITH "`ENGINE_NULL_JS` tests the browser alone by opening each URL in the JSON list `%s` with a null principal."
- REPLACE "`print_js` prints the selected tab to a PDF file, for the print check in" WITH "`print_js` prints the selected tab to PDF, as logged in"

### Reader

1. This documents four scripts the test driver sent to Firefox through Marionette during the first run. They select a tab for screenshots, open URLs with a null principal, print a tab to PDF, and check whether the browser has its first tab.

2. Not stated.

3. It publishes the four scripts verbatim alongside references to the driver and the recorded test runs. No change to browser behavior is described.

4. Not stated.

5. I'd check that the snippets match `mn.py` and that the linked records correspond to the runs described. I'd also ask what the first run was testing and where to find its results.

6. “Models used: code of the first run's driver by Claude Opus 5.5 and Gemini 4 Neon, text by Claude Opus 5.5.”

   “Written with AI assistance.”

7. There is no “Testing and verification” section here. I'd open one if available to understand what the scripts were meant to establish and what the runs showed.
