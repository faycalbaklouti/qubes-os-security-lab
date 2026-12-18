# Council FINDINGS-INPUT-DIV-20261218, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 29 cuts applied, 0 not found | - | - | 57 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-INPUT-DIV-20261218/round-2/cut-docs-prose.patch` (29 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This audit checked whether a qube can divert keyboard or pointer input from the window the user means." WITH "This audit checked whether a qube can divert keyboard or pointer input from the intended window."
- REPLACE "A second model family checked the window manager and dom0 tools areas. There the audit confirmed no security issue and two `bug:low` bugs." WITH "A second model family checked the window managers and dom0 tools. In these areas the audit confirmed two `bug:low` bugs and no security issue."
- REPLACE "The GUI daemon and Xorg findings are only [listed](#not-verified-by-a-second-model-family), because no second model family verified them." WITH "The [GUI daemon and Xorg findings](#not-verified-by-a-second-model-family) lack verification by a second model family."
- REPLACE "All windows of the qube point xfwm4 at that one window, but xfwm4 expects one such window per application window." WITH "All windows of the qube share it, but xfwm4 expects one per application window."
- REPLACE "But it would also push back windows that the user opens from the App Menu in a qube they haven't clicked yet, because the click in the menu is newer." WITH "But the newer App Menu click would also push back windows opened from that menu in a qube the user hasn't clicked yet."
- REPLACE "But a new window still needs a starting value, so both cases need one design." WITH "New windows still need a starting value, so both cases need one design."
- REPLACE "The name comes from the USB backend, which takes it from the device's own vendor and model strings." WITH "The USB backend gets the name from the device's own vendor and model strings."
- REPLACE "The Source and Target fields and the decision of the user stay as they were." WITH "The Source and Target fields and the user's decision stay unchanged."
- REPLACE "The second run also reviewed the link handlers of dom0." WITH "The second run also checked dom0's link handlers."
- REPLACE "An earlier source note in this tracker, [historical QSB gap components][tcb-note], had already listed this `set_markup()` call." WITH "An earlier [source note][tcb-note] listed this `set_markup()` call."
- REPLACE "The finder's notes are in the [mirror of the working data][work] in this tracker, in folders whose names contain `INPUT-DIV-GUID` and `INPUT-DIV-XORG-X11`." WITH "The [mirror of the working data][work] holds the finder's notes in folders named with `INPUT-DIV-GUID` and `INPUT-DIV-XORG-X11`."
- REPLACE "The first run reported wrongly that the prompt needs at least two running qubes with an assignment for the device." WITH "The first run wrongly reported that at least two running qubes needed an assignment for the device."
- REPLACE "The first run put its markup in the product name field. That didn't reach the prompt, because `qubes-usb-proxy-dom0` 4.3.6 stores the serial number where the name should go ([line 302 at v4.3.6][usb302])." WITH "The first run's markup in the product name didn't reach the prompt because `qubes-usb-proxy-dom0` 4.3.6 replaces that name with the serial number ([line 302 at v4.3.6][usb302])."
- REPLACE "The second run put the markup in the manufacturer field, which does reach the prompt." WITH "In the second run, markup in the manufacturer field reached the prompt."
- REPLACE "That last point is from the source, not from a run." WITH "That last point is from source only."
- REPLACE "The one-line change in `patch/` makes the prompt set the device name as plain text. It replaces `set_markup()` with `set_text()`" WITH "The one-line change in `patch/` displays the device name as plain text by replacing `set_markup()` with `set_text()`"
- REPLACE "The test rules asked about calls from the attacker qube, with and without a preselected target." WITH "The rules prompted for calls from the attacker qube with and without a preselected target."
- REPLACE "The simulated user's keys and clicks went in through `xdotool` in the real X session." WITH "`xdotool` simulated the user's keys and clicks in the real X session."
- REPLACE "The scripts of each run, in `first-run/scripts/` and `recheck/scripts/`, run every check above." WITH "The scripts in `first-run/scripts/` and `recheck/scripts/` run every check above."
- REPLACE "The journal files also hold lines of other tests that ran on the same machine, some with wrong dates." WITH "The journals also contain other tests from the same machine, some with wrong dates."
- REPLACE "The setting is off by default, so every new window gets the focus by design. So the [audit notes][notes] list this as a bug (`bug:low`), not as a security issue." WITH "The setting is off by default, so every new window gets the focus by design. The [audit notes][notes] therefore rate this `bug:low`, not a security issue."
- REPLACE "One second later the attacker qube (red label) mapped an ordinary window, and the run recorded which window then had the focus." WITH "One second later the attacker qube (red label) mapped an ordinary window, and the test recorded which window had the focus."
- REPLACE "When any one window of the qube closes, xfwm4 stops reading the time for all of them." WITH "When any window of the qube closes, xfwm4 stops reading the time for all of them."
- REPLACE "Qubes' own xfwm4 patches don't change these xfwm4 functions." WITH "Qubes' xfwm4 patches don't change these functions."
- REPLACE "The window type made no difference: dialog, utility, splash, notification, menu, toolbar and dock windows from the qube all took the focus." WITH "Dialog, utility, splash, notification, menu, toolbar and dock windows from the qube all took the focus."
- REPLACE "In each trial the dom0 terminal had the focus, the user clicked the icon, and the user pressed F12 a quarter of a second later." WITH "In each trial the dom0 terminal had the focus, and the user clicked the icon and pressed F12 a quarter of a second later."
- REPLACE "The top panel itself stayed clear, because the daemon moves popups below it." WITH "The panel stayed clear because the daemon moves popups below it."
- REPLACE "Both machines ran Qubes OS 4.3.2 with Xfce in dom0 and the user's real X session on display `:0`." WITH "Both machines ran Qubes OS 4.3.2 with Xfce in dom0 and the user's real X session on `:0`."
- REPLACE "The files are as they ran, with two kinds of change. In paths, the run folder names of the lab became `wm-first-run` and `wm-recheck`. The host name of the first machine became `host-a`." WITH "Only two names changed in the files: the run folders became `wm-first-run` and `wm-recheck`, and the first machine became `host-a`."

### Reader

1. This is an audit of whether a qube can divert keyboard or pointer input on Qubes OS 4.3.2. It confirms two low-priority bugs in Xfce and the device attachment prompt. The GUI daemon and Xorg findings still lack independent verification.

2. Users who enable Xfce's focus stealing prevention can still lose keyboard focus to a new qube window in three cases. In one test, a keystroke intended for the vault qube reached the other qube. Users with devices assigned in ask mode can see a placeholder, formatted text or a clickable link instead of the literal device name.

3. It adds an audit report and two proof pages with test results, reproduction instructions and links to evidence. It documents a tested one-line change to display device names as plain text. It doesn't change the shipped software or provide a fix for the focus problem.

4. Device names need no formatting, so displaying them as plain text avoids both parsing errors and unintended markup. The focus fix needs more design work because initializing the user timestamp could also prevent windows deliberately opened from the App Menu from getting focus.

5. I'd check the recorded keystroke and focus controls, and ask why the device link-handler review has no supporting log. I'd also ask the author to reconcile the opening count of two bugs with the three confirmed finding IDs and explain whether WM-01 and WM-02 count as one bug. The distinction between confirmed findings and unverified security leads should remain explicit.

6. I would have skimmed or skipped these sentences:

   > A separate priority review assigned the WM-01 and WM-02 tags.

   > The checkers assigned the WM-04 and INPDIV-01 tags.

   > The second run thinks that [qubes-issues#8672][i8672], where tray menus of sys-whonix close until a window of that qube opens, is WM-02 seen from the user side.

   > These held up.

   > The second run repeated it.

   > The second run spot-checked it.

   > The files are as they ran, with two kinds of change.

   > The run folder names of the lab became `dom0-tools-first-run` and `dom0-tools-recheck`.

   > The host name of the machine became `host-b`.

   > Only two names changed in the files: the run folders became `wm-first-run` and `wm-recheck`, and the first machine became `host-a`.

7. There is no collapsed “Testing and verification” section in the supplied text. I'd open the linked proof pages to check the focus controls, the single recorded diverted keystroke and the before-and-after device prompt captures. Those results matter more to my decision than the full inventory of tests.
