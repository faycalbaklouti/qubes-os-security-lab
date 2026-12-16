# Council FINDINGS-EXP-U53-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut exp-u53-2026-12-14.md: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 37 s |
| reader exp-u53-2026-12-14.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |
| cut README.md: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 48 s |
| reader README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |
| cut screenshots-section.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 23 s |
| reader screenshots-section.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |
| cut marionette-snippets.md: openai/gpt-6.3-astra | 2 cuts applied, 0 not found | - | - | 28 s |
| reader marionette-snippets.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 95 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## exp-u53-2026-12-14.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U53-A2/round-3/cut-exp-u53-2026-12-14.md` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The first live run showed this in Split Browser 0.17.5 on Qubes OS 4.3.2. The second confirmed how Firefox handles these addresses. Neither run showed a security impact." WITH "Neither live run with Split Browser 0.17.5 on Qubes OS 4.3.2 showed a security impact."
- REPLACE "Bookmarks that a compromised disposable plants open privileged browser pages and local files in later disposables" WITH "Planted bookmarks open privileged browser pages and local files in later disposables"
- REPLACE "In the opt-in UTF-8 mode, control characters, bidi marks and wide spaces in a title make a bookmark show one address and open another" WITH "In opt-in UTF-8 mode, control characters, bidi marks and wide spaces in titles can disguise a bookmark's address"
- REPLACE "The stock run sent 23 requests in one write, five of them for this check. 22 were saved, one per line, and only the oversized one failed." WITH "Of 23 requests in one write, only the oversized one failed."
- REPLACE "Each request still starts its own background process, and a sustained flood wasn't tested." WITH "Each request starts a background process. A sustained flood wasn't tested."
- DELETE "It stores bookmarks and logins in a persistent qube and runs the browser in disposables."
- REPLACE "Every script and configuration file under `vm/` was read at that commit." WITH "The review covered every script and configuration file under `vm/`."
- REPLACE "A script test ran the persistent-side scripts and checked the `sb.js` source on the stock, patched and reverted trees, and the second run repeated it." WITH "Both runs tested the persistent-side scripts and checked the `sb.js` source on the stock, patched and reverted trees."
- REPLACE "The persistent qube saved the bookmarks, but in all three browsers the probes changed no title and wrote no file." WITH "In all three browsers the probes changed no title and wrote no file."
- REPLACE "The prototype patch in the proof folder includes this change and two others for testing." WITH "The prototype includes this change and two others for testing."
- REPLACE "Before the persistent qube reads a request, default ASCII mode replaces all but printable ASCII, tab and newline with `_`." WITH "Default ASCII mode replaces all but printable ASCII, tab and newline with `_` before the persistent qube reads the request."
- DELETE "Only entries saved in UTF-8 mode can look like this."
- DELETE "The wide-space entry kept its fake address."
- DELETE "Where the independent check corrected the first run, these pages give its result:"
- REPLACE "A title with a carriage return hides that entry's URL in the chooser. Picking such an entry wasn't tried." WITH "A carriage return hid the URL in the chooser. The entry wasn't picked."
- REPLACE "A visible bidi reversal wasn't shown, because a carriage return came first in that title." WITH "A preceding carriage return hid the bidi reversal."
- REPLACE "A right-to-left override alone drew the URL column reversed, and picking the entry opened the hidden address." WITH "A right-to-left override alone reversed the URL column. Picking the entry opened the hidden address."
- REPLACE "The five requests of the concurrency check were all saved, so many requests at once are no problem." WITH "All five requests were saved, so concurrent requests are no problem."
- REPLACE "The address of the page is only matched against them, never used as a pattern, and a new entry stores it as a literal." WITH "The page address is matched against them, never used as a pattern. New entries store it literally."

### Reader

1. This is an audit of how Split Browser handles bookmarks saved by a compromised disposable. It confirms that planted bookmarks can open privileged browser pages and that UTF-8 titles can disguise their destinations. Neither live test demonstrated a security breach.

2. Split Browser users who select a planted bookmark can open browser settings or local files in a fresh disposable. Users who enable UTF-8 mode can also be misled into opening an address different from the one they see in the chooser. A compromised disposable can also trigger a login prompt in the persistent qube.

3. The document records the findings, corrects earlier claims and classifies them as low-priority hardening. A prototype opens bookmarks with a null principal and filters control characters and bidi marks. It still misses wide characters. No upstream fix was submitted.

4. The null principal prevented the tested privileged and local addresses from loading while ordinary HTTP bookmarks still worked. The findings stay in the tracker because the user must select the bookmark and neither run demonstrated a security impact beyond the misleading display.

5. I'd check whether the proof supports the distinction between pages that loaded with the system principal and those that loaded with their own principals. I'd also ask what the prototype's second commit does, since the text mentions three changes but explains only two. The untested login scenario matters when assessing the consequences of a misleading bookmark.

6. I would have skimmed these sentences:

   - “Split Browser is an optional contrib package.”
   - “KSM can change timing and memory use, not which principal a page loads with.”
   - “The packages were built as shipped.”
   - “Both runs tested the persistent-side scripts and checked the `sb.js` source on the stock, patched and reverted trees.”
   - “Firefox's bookmark loading code was also reviewed.”
   - “Nothing was fuzzed.”
   - “The user can close it.”
   - “A compromised disposable can already bookmark that address by design.”
   - “The login chooser waits one second by default before showing matches.”
   - “Login field files containing tabs are refused.”
   - “Newlines become carriage returns before autotype.”
   - “`split-browser-cmd` takes an exclusive lock on the command pipe and joins its arguments with tabs.”
   - “Split Browser's desktop entries register only `http` and `https` handlers in the persistent qube.”

7. There is no collapsed “Testing and verification” section in this rendering. I would open one to check the evidence behind the downgrade and the differences between the two live runs. The current “How” and “Checked and found clean” sections contain more detail than I need on a first read.

## README.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U53-A2/round-3/cut-README.md` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The persistent qube saved the planted bookmarks, but the script probes neither changed the title nor created the test file, and the tested `chrome://` pages didn't open." WITH "The script probes neither changed the title nor created the test file, and the tested `chrome://` pages didn't open."
- DELETE "The user has to pick it before anything opens."
- REPLACE "So this is hardening, and it stays in this tracker." WITH "This is tracker-only hardening."
- REPLACE "[Checking your own bookmarks](#checking-your-own-bookmarks) shows how to find such entries." WITH "See [Checking your own bookmarks](#checking-your-own-bookmarks)."
- REPLACE "It picked two again after reinstalling 0.17.5." WITH "It picked two again after reinstalling it."
- REPLACE "It also tried the source view of `about:config`, which opened with the system principal too." WITH "`view-source:about:config` also opened with the system principal."
- REPLACE "Tor Browser adds origin attributes such as `^privateBrowsingId=1` to each principal. The table shortens them to `^...`, and leaves them out for null principals." WITH "The table shortens Tor Browser's origin attributes, such as `^privateBrowsingId=1`, to `^...` and omits them for null principals."
- REPLACE "As a check of the browser alone, the stock ESR and Tor Browser runs also opened the same addresses with a null principal through Marionette." WITH "A browser-only check opened the same addresses through Marionette with a null principal in stock ESR and Tor Browser."
- REPLACE "The second run sent three spoofed entries and one normal entry from a disposable, then picked each spoofed entry while that disposable was still running:" WITH "The second run sent three spoofed entries and one normal entry from a disposable, then picked the three while it still ran:"
- REPLACE "The prototype patch leaves wide characters unchanged, and no fix for them was written or tested." WITH "The prototype patch leaves wide characters unchanged."
- REPLACE "The files under test had these SHA-256 hashes in both runs." WITH "SHA-256 hashes were identical in both runs."
- REPLACE "In Firefox 162.0 in the first run:" WITH "First run, Firefox 162.0:"
- REPLACE "One request with two addresses opened two tabs." WITH "Two addresses in one request opened two tabs."
- REPLACE "The [three prototype commits](patch/) on `3bf9c08` give tree `18b47a002b2a`. They test the finding, aren't a finished fix and weren't sent upstream:" WITH "The [three prototype commits](patch/) test the finding, aren't a finished fix and weren't sent upstream:"
- REPLACE "The first run's commit messages overstate two things. The first one says" WITH "The first commit message says"
- REPLACE "Five of seven checks fail on `3bf9c08`, all pass with the patch, and the same five fail after reverting." WITH "Five of seven checks fail on `3bf9c08`, none with the patch, and the same five after reverting."
- DELETE "- A login after picking a misleading entry."
- REPLACE "Four runs stopped without a result and were repeated. Their logs are in [`kvm-guest/logs/failed-runs/`](kvm-guest/logs/failed-runs/)." WITH "Four runs stopped without a result and were repeated ([logs](kvm-guest/logs/failed-runs/))."
- REPLACE "The scripts that drove the runs aren't included, because they reach dom0 through channels of the test hosts." WITH "The run scripts aren't included because they use the test hosts' dom0 channels."

### Reader

1. A compromised Split Browser disposable can leave bookmarks that open privileged browser pages or local files when the user selects them in a fresh disposable. In the optional UTF-8 mode, a misleading bookmark title can also make the chooser display a different address from the one it opens. Neither finding demonstrated a security impact.

2. Split Browser 0.17.5 users can unknowingly select a planted bookmark that Firefox opens with browser privileges. The local files belong to the fresh disposable. Users who enable UTF-8 mode can also be misled about the destination of a bookmark. The default ASCII mode prevents the tested title characters from entering new bookmarks.

3. The prototype opens bookmarks with a null principal, restricts bookmark and login requests to HTTP and HTTPS, and replaces control characters and bidirectional marks with underscores in UTF-8 mode. Wide spaces can still mislead the chooser. The patch is experimental and hasn't been submitted upstream.

4. The null principal prevented the tested privileged and local addresses from loading even without changes to the persistent qube. Restricting accepted addresses also prevents those bookmarks from being saved. The text doesn't explain why the additional restriction on login requests is necessary or why losing legitimate non-web bookmarks is preferable.

5. I'd check whether the null principal alone is sufficient, whether existing non-web bookmarks should remain usable, and whether ordinary HTTPS bookmarks actually load with the patch. I'd also want the remaining wide-space problem addressed and the ASCII login regression check completed before treating the prototype as a finished fix.

6. I skimmed these sentences:

   > KSM can change timing and memory use, but not which principal a page loads with.

   > SHA-256 hashes were identical in both runs.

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

7. There is no collapsed section titled “Testing and verification.” I'd open the first-run results and regression checks to distinguish what was tested through the actual bookmark chooser from what was sent directly to the browser. The visible tables already give me enough to understand the findings.

## screenshots-section.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U53-A2/round-3/cut-screenshots-section.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Only the names of the persistent qube and of the disposables are covered, in the window title bars and in the Source field of the copy prompt." WITH "Only the persistent qube and disposable names are covered in window title bars and the copy prompt's Source field."
- REPLACE "In ASCII mode, the 0.17.5 chooser lists" WITH "The 0.17.5 ASCII chooser lists"
- REPLACE "The 0.17.5 UTF-8 chooser shows three spoofed entries and one normal entry." WITH "The 0.17.5 UTF-8 chooser shows three spoofed entries and one normal one."
- REPLACE "Picking the carriage-return entry reveals the hidden address in the address bar." WITH "Picking the carriage-return entry reveals the hidden URL in the address bar."
- REPLACE "The chooser in front is filtered for the override entry." WITH "The foreground chooser is filtered for the override entry."

### Reader

1. The screenshots show how misleading bookmarks appear in the 0.17.5 chooser and what happens when someone selects them. A prototype patch makes two spoofed entries easier to recognize but leaves a third misleading.

2. Someone choosing a bookmark can see a fake address and open a different one. A planted `about:config` bookmark also opens without the usual warning. Who can plant these bookmarks and under what conditions is not stated.

3. The prototype replaces carriage returns and directional overrides with `_`, revealing the beginning of the real address. It doesn't fix the wide-space case.

4. Replacing those characters stops them from hiding or reversing the URL column. Why the patch leaves the wide-space case unresolved is not stated.

5. I'd ask whether the wide-space case and the warning bypass are in scope. I'd also check whether users can distinguish destinations at 1024 pixels and whether the login check passed when given enough time.

6. I would have skimmed these sentences:
   - “Only the persistent qube and disposable names are covered in window title bars and the copy prompt's Source field.”
   - “The foreground chooser is filtered for the override entry.”

7. Yes, if available. I'd look for the test results covering the remaining spoofed entry and the delayed login chooser. There's no “Testing and verification” fold in this excerpt.

## marionette-snippets.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U53-A2/round-3/cut-marionette-snippets.md` (2 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These four Firefox scripts are copied without changes from the first run's driver, which sent them through Marionette. Its client for that was [`mn.py`](mn.py)." WITH "These four Firefox scripts come verbatim from the first run's driver, which sent them through the Marionette client [`mn.py`](mn.py)."
- REPLACE "The stock ESR and Tor Browser runs used it ([ESR](../kvm-guest/tabs/tabs-principal-esr-stock-engine-null.json), [Tor Browser](../kvm-guest/tabs/tabs-principal-tb-stock-engine-null.json))." WITH "The stock [ESR](../kvm-guest/tabs/tabs-principal-esr-stock-engine-null.json) and [Tor Browser](../kvm-guest/tabs/tabs-principal-tb-stock-engine-null.json) runs used it."

### Reader

1. This documents four JavaScript snippets used to drive Firefox through Marionette during the first test run. They select tabs for screenshots, open URLs with a null principal, print to PDF, and check whether the browser is ready.

2. Not stated.

3. It records the original scripts verbatim and links them to the test logs. No change to browser behavior is described.

4. Using the original scripts lets readers check exactly what the driver ran. The null-principal test isolates browser behavior, but the text doesn't explain why that distinction matters.

5. I'd check that the snippets match the original driver and that the linked logs identify the actual values substituted for `%s`. Where is the parent report explaining what these tests were intended to establish?

6. I skimmed the two disclosure sentences:
   - “Models used: code of the first run's driver by Claude Opus 5.5 and Gemini 4 Neon, text by Claude Opus 5.5.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section in the rendered text. I'd open the linked test results to see what the scripts actually demonstrated.
