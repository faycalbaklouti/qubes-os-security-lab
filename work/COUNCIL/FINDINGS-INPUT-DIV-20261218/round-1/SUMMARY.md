# Council FINDINGS-INPUT-DIV-20261218, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 37 cuts applied, 0 not found | - | - | 63 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 50 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-INPUT-DIV-20261218/round-1/cut-docs-prose.patch` (37 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This audit asked whether a qube can steer the user's keyboard or pointer input away from the window the user means." WITH "We checked whether a qube can divert keyboard or pointer input from the intended window."
- REPLACE "It confirmed no security issue. It confirmed two bugs, both `bug:low`:" WITH "It confirmed no security issue and two `bug:low` bugs:"
- REPLACE "The findings of the GUI daemon and Xorg areas couldn't be checked by a second model family, so they are only [listed](#not-verified-by-a-second-model-family) here." WITH "GUI daemon and Xorg findings are only [listed](#not-verified-by-a-second-model-family) because no second model family verified them."
- REPLACE "In the window manager and dom0 tools areas, a model of another family than the finder's checked every finding." WITH "A different model family checked each window manager and dom0 tools finding."
- DELETE "The model line at the end names them."
- REPLACE "The tags of WM-01 and WM-02 come from a separate priority review, and those of WM-04 and INPDIV-01 from their checkers." WITH "A separate priority review assigned the WM-01 and WM-02 tags. The checkers assigned the WM-04 and INPDIV-01 tags."
- REPLACE "The GUI daemon gives each qube one hidden window that records when the user last pressed a key or a button in that qube." WITH "Each qube has one hidden window where the GUI daemon records its last key or button press."
- REPLACE "A qube that hasn't had a click or a key press yet has no time at all, so xfwm4 skips the check." WITH "Until the first click or key press, the qube has no user time, so xfwm4 skips the check."
- REPLACE "So only users who turned the setting on lose a protection they may rely on." WITH "Only users who enabled the setting lose that protection."
- REPLACE "But a new window still needs a starting value, so both cases need one design." WITH "Both cases still need a starting value for new windows."
- REPLACE "The second run rated it `bug:low` and not a security issue." WITH "The second run rated it `bug:low`, not a security issue."
- REPLACE "The second run corrected the first in two points:" WITH "The second run made two corrections:"
- REPLACE "One finder model found the results below in the GUI daemon and Xorg areas. The audit rules need a model of another family to check each finding before it is described. That check didn't happen. The safety filters of the two other providers declined or stopped every verifier before it gave a verdict. So this page doesn't describe these findings or claim any impact." WITH "One model reported the GUI daemon and Xorg findings below. The audit requires verification by another model family before describing them. Both other providers' safety filters declined or stopped every verifier before a verdict, so we give no details or impact claims."
- DELETE "The model line at the end names the models."
- REPLACE "The notes of the finder for both areas are in this tracker, in the [mirror of the working data of the lab][work], under the folders whose names contain `INPUT-DIV-GUID` and `INPUT-DIV-XORG-X11`." WITH "The finder's notes are in the [lab data mirror][work], in folders containing `INPUT-DIV-GUID` and `INPUT-DIV-XORG-X11` in their names."
- DELETE "They are working material that no second model family has reviewed."
- REPLACE "The GUI daemon and Xorg tracks ran on bare metal as well, by their finder's account." WITH "The finder also reported bare-metal runs for the GUI daemon and Xorg."
- REPLACE "The markup made the dialog 273 pixels high instead of 241 (`recheck/run.log`)." WITH "Markup increased the dialog height from 241 to 273 pixels (`recheck/run.log`)."
- REPLACE "The link opened a folder that already existed in dom0." WITH "The folder already existed in dom0."
- REPLACE "The first run thought the prompt opens only when two or more running qubes have an assignment for the device." WITH "The first run incorrectly reported that the prompt requires at least two running qubes assigned the device."
- REPLACE "The first run tested it by editing the installed file for one step and putting it back. The second run tested it as a copy in `/tmp` and changed no installed file." WITH "The first run edited the installed file for one step, then restored it. The second tested only a copy in `/tmp`."
- REPLACE "That was found in the source and wasn't tested." WITH "That was checked only in the source."
- DELETE "These held up."
- REPLACE "A prompt covered by a qube's popup is a different case, covered by [advisory 91][adv91]." WITH "[Advisory 91][adv91] covers prompts hidden by a qube's popup."
- REPLACE "The second run's first tablet try used the wrong size for the device name in the protocol and got no axes." WITH "The second run's first tablet test used the wrong device name length and got no axes."
- REPLACE "Both runs were on the same machine and boot." WITH "Both runs used the same machine and boot."
- REPLACE "In the logs and scripts, each test qube has a longer lab name that ends in a short form of its role, such as `-att` for the attacker." WITH "Test qube names in the logs and scripts end with an abbreviated role, such as `-att` for the attacker."
- REPLACE "In the first, the qube hadn't had a click or key press yet. In the second, the user worked in the second window of another qube. In the third, that other qube had closed one of its windows." WITH "The new qube window took focus before its qube's first click or key press, while the user worked in another qube's second window, or after that other qube closed a window."
- REPLACE "The setting is off by default, and with the default settings every new window gets the focus by design." WITH "The setting is off by default, so every new window gets focus by design."
- REPLACE "In the second run, the window the user worked in was the active window right before the map in 31 of 31 trials." WITH "In 31 of 31 second-run trials, the user's window was active just before the new window appeared."
- REPLACE "A fix needs a design choice, which the [audit notes][notes-fix] describe." WITH "The [audit notes][notes-fix] explain the design choice for a fix."
- REPLACE "These results are from the first run, except where marked." WITH "Results are from the first run unless marked otherwise."
- REPLACE "Only the first run's third attempt got the icon into the panel. In the two earlier attempts the icon window was off screen or wasn't found, so they have no result." WITH "Only the first run's third attempt got the icon into the panel. The first two gave no result because the icon was off screen or missing."
- REPLACE "This is the case that the open feature request [qubes-issues#6768][i6768], "Forbid qube windows from overlaying trusted menus", is about." WITH "The open feature request [qubes-issues#6768][i6768] covers this behavior."
- REPLACE "The first run ran these checks once each on its machine. The second run didn't repeat them." WITH "Only the first run performed these checks, once each."
- REPLACE "The logs and scripts give the test qubes longer lab names that end in `-att` and `-vault`." WITH "Test qube names in the logs and scripts end in `-att` and `-vault`."
- REPLACE "The simulated user's clicks and keys went in through `xdotool` in dom0." WITH "`xdotool` in dom0 simulated the user's clicks and keys."

### Reader

1. This documents an audit of whether a qube can divert keyboard or pointer input in Qubes OS 4.3.2. It reports two confirmed low-priority bugs, explains which behaviors are intentional or already known, and lists five findings that still lack independent verification. The audit confirmed no security issue.

2. Users who enable Xfce's focus stealing prevention can still lose keyboard focus to a new qube window in three cases. In one test, a keystroke intended for the vault reached the other qube. Users assigning USB devices in ask mode can see a placeholder instead of the device name, or formatted text and a clickable link supplied by the device.

3. The change adds an audit report and two proof pages with results, reproduction instructions, and links to supporting evidence. It documents a tested one-line change that displays device names as plain text. It doesn't change the shipped software or provide a fix for the focus problem.

4. The report separates confirmed bugs from intended behavior, duplicates, and findings that haven't had an independent check. Plain text preserves the device name without interpreting markup. The focus fix needs a design decision because initializing the timestamp too early could prevent windows deliberately launched from the App Menu from getting focus.

5. Before merging, I'd check the following:

   - Can I follow the proof links to the logs and screenshots that establish both bugs and their controls?
   - Does the opening make sufficiently clear that the security conclusion excludes the five unverified findings?
   - What evidence supports the conclusion about available link handlers in dom0? The report says that review isn't in the logs.
   - Why does the audit say Wayland wasn't covered when the proof page describes a source review of the Wayland code? Does that exclusion mean live testing only?
   - Does the changed mode on `/var/run/qubes` need an explanation?

6. I would have skimmed these sentences:

   > A different model family checked each window manager and dom0 tools finding.

   > A separate priority review assigned the WM-01 and WM-02 tags.

   > The checkers assigned the WM-04 and INPDIV-01 tags.

   > The finder also reported bare-metal runs for the GUI daemon and Xorg.

   > The second run's first tablet test used the wrong device name length and got no axes.

   > Its corrected run is `recheck/run_vh2b.log`.

   > Test qube names in the logs and scripts end with an abbreviated role, such as `-att` for the attacker.

   > The files are as they ran, with two kinds of change.

   > The run folder names of the lab became `dom0-tools-first-run` and `dom0-tools-recheck`.

   > The host name of the machine became `host-b`.

   > Test qube names in the logs and scripts end in `-att` and `-vault`.

   > KSM merges identical memory pages and can change timing, so both machines had it off.

   > In paths, the run folder names of the lab became `wm-first-run` and `wm-recheck`.

   > The host name of the first machine became `host-a`.

   > Models used: window manager finding by Gemini 4 Neon with Gemini 4 Carbon for some scripts, its verification by Claude Opus 5.5, its priority review by Gemini 4 Neon, dom0 tools finding by Claude Opus 5.5, its verification by Gemini 4 Neon with Gemini 4 Carbon, GUI daemon and Xorg findings by Gemini 4 Neon, their verification declined for Claude Opus 5.5 and stopped for GPT 6.3 Astra, this text by Claude Opus 5.5.

   > Models used: first run, the one-line change and its tests by Claude Opus 5.5, second run by Gemini 4 Neon with two turns of Gemini 4 Carbon, this page by Claude Opus 5.5.

   > Models used: first run by Gemini 4 Neon, with Gemini 4 Carbon for some script drafts, second run and source review by Claude Opus 5.5, this page by Claude Opus 5.5.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section in the supplied text. I would open one if it linked directly to the decisive evidence, particularly the keystroke reaching the other qube and the comparison between the shipped and plain-text prompts. The visible results already give me the test counts and conditions.
