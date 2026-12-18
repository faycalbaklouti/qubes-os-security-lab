# Council FINDINGS-INPUT-DIV-20261218, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 30 cuts applied, 4 not found | - | - | 64 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-INPUT-DIV-20261218/round-3/cut-docs-prose.patch` (30 cuts applied, 4 not found in the text).

### Cuts

- REPLACE "In these areas the audit confirmed two `bug:low` bugs and no security issue." WITH "It confirmed two `bug:low` findings and no security issue in those areas."
- REPLACE "With the prevention on, a new window of a qube that has had no click or key press yet takes the focus" WITH "With prevention on, a qube's new window takes the focus before its first click or key press"
- REPLACE "A separate priority review assigned the WM-01 and WM-02 tags. The checkers assigned the WM-04 and INPDIV-01 tags." WITH "A separate priority review tagged WM-01 and WM-02. The checkers tagged WM-04 and INPDIV-01."
- REPLACE "It then refreshes the time of only the first window, and it stops reading the time for all of them once any window closes." WITH "xfwm4 updates only the first window's time and stops reading all their times when any window closes."
- REPLACE "That is the problem maintainers described in xfwm4 PR #20." WITH "Maintainers described this in xfwm4 PR #20."
- REPLACE "The second run thinks that [qubes-issues#8672][i8672], where tray menus of sys-whonix close until a window of that qube opens, is WM-02 seen from the user side. That wasn't tested." WITH "The second run linked [qubes-issues#8672][i8672] to WM-02 but didn't test the connection. There, sys-whonix tray menus close until a sys-whonix window opens."
- REPLACE "The second run made two corrections:" WITH "The second run corrected two claims:"
- REPLACE "The audit requires verification by another model family before describing them." WITH "A second model family must verify them before publication of details."
- DELETE "No second model family has reviewed them."
- REPLACE "each was dropped, rewritten or had no effect, and none of them moved the focus from dom0" WITH "each was dropped, rewritten or ineffective; none moved the focus from dom0"
- REPLACE "A name with markup tags was drawn as markup: large red text, and a link that opened a file manager on dom0's `/tmp` when clicked." WITH "Markup produced large red text and a link that opened a file manager on dom0's `/tmp` when clicked."
- REPLACE "With the name set as plain text, a copy of the prompt showed both names as they are." WITH "A plain-text copy of the prompt showed both names literally."
- REPLACE "That last point comes from the source only." WITH "Only the source confirms that last point."
- REPLACE "The first run edited the installed file for one step, then restored it." WITH "The first run changed the installed file for one step and restored it."
- REPLACE "The first run's test of two prompts at once was mistimed: its first Enter came 1.83 seconds after the second prompt took the focus, after the guard." WITH "The first run mistimed the two-prompt test: the first Enter came 1.83 seconds after the second prompt took focus, past the guard."
- REPLACE "The second run's first tablet test used the wrong size for the name field and got no axes." WITH "The second run's first tablet test got no axes because the name field had the wrong size."
- REPLACE "The first run's `rpm -V` of the tested packages was clean at the end." WITH "The first run ended with `rpm -V` clean for the tested packages."
- REPLACE "The host name of the machine became `host-b`." WITH "The host name became `host-b`."
- REPLACE "The lines of these runs are dated 18 December and name the test qubes of this audit." WITH "These runs' lines are dated 18 December and name the test qubes."
- REPLACE "In the first, the qube hadn't had a click or key press yet. In the second, the user worked in the second window of another qube. In the third, that other qube had closed one of its windows." WITH "The new qube window took focus before its qube's first click or key press, while the user worked in another qube's second window, or after that other qube closed a window."
- REPLACE "In the one trial that checked, a key typed after the new window appeared reached the qube." WITH "In the only key trial, a key typed after the new window appeared reached the qube."
- REPLACE "In 31 of 31 trials of the second run, the user's window was active just before the new window appeared." WITH "In 31 of 31 second-run trials, the user's window was active just before the new window appeared."
- REPLACE "In the key trial, the probe in the attacker qube logged key 113, the `q` typed for the vault window. That trial is in `recheck/results.json`." WITH "In the key trial (`recheck/results.json`), the attacker qube's probe logged key 113, the `q` typed for the vault window."
- REPLACE "So the focused window loses the comparison when its cached time is stale, as in the two-window and closed-window rows." WITH "A stale cached time makes the focused window lose the comparison in the two-window and closed-window cases."
- REPLACE "A qube that has had no click or key yet has no user time, so its new window gets the focus without a check." WITH "Before its first click or key press, a qube has no user time, so its new window gets focus unchecked."
- REPLACE "The code is the same in the tested 4.3.20 and on `main` at [cd07ead][gd-main]." WITH "The tested 4.3.20 and `main` at [cd07ead][gd-main] have the same code."
- REPLACE "The first run also reported that `xfwm4.xml` in xfce4-settings-qubes names the wrong channel, `xfwm`." WITH "The first run flagged `xfwm` as the wrong channel in xfce4-settings-qubes' `xfwm4.xml`."
- REPLACE "Only the first run's third attempt got the icon into the panel. The first two gave no result, because the icon window was off screen or not found." WITH "The first run got the icon into the panel on its third attempt. The first two were inconclusive: the icon was off screen or missing."
- REPLACE "Both runs put the xfwm4 settings back afterwards." WITH "Both runs restored the xfwm4 settings."
- REPLACE "The host name of the first machine became `host-a`." WITH "The first machine's host name became `host-a`."

### Reader

1. This audit checks whether a qube can divert keyboard or pointer input in Qubes OS 4.3.2. It confirms two low-priority bugs involving Xfce focus handling and device names in attachment prompts. The GUI daemon and Xorg findings still lack independent verification.

2. Users who enable Xfce's focus stealing prevention can still have a new qube window take focus in three cases. In one trial, a keystroke intended for the vault qube reached another qube. Users who assign USB devices in ask mode can also see a placeholder instead of the device name, or formatted text and a clickable link supplied by the device.

3. The change adds an audit report and two proof pages with results, reproduction instructions and links to the evidence. It documents a tested one-line change that displays device names literally. It doesn't change the shipped software or provide a fix for the focus problem.

4. The report separates independently confirmed findings from existing reports, intended behavior and unverified observations. Displaying device names as plain text preserves the supplied name without interpreting it as formatting. The focus fix needs more design work because initializing the timestamp could prevent windows launched from the App Menu from getting focus.

5. Before merging, I'd check:

   - Does the threat-model explanation account for the observed keystroke reaching another qube? The setting being off by default doesn't by itself explain that classification.
   - What evidence supports the claims about dom0's link handlers? The report says that review isn't in the logs.
   - Does the linked working-data mirror already expose the details the report says are awaiting verification?
   - Do the linked logs, screenshots and patch match the reported results, particularly the distinction between testing the installed prompt and testing a copy?
   - Does the existing i3 tray issue establish that the Xfce result has the same cause?

6. I would have skimmed these sentences:

   - “A separate priority review tagged WM-01 and WM-02.”
   - “The checkers tagged WM-04 and INPDIV-01.”
   - “The second run linked [qubes-issues#8672][i8672] to WM-02 but didn't test the connection.”
   - “There, sys-whonix tray menus close until a sys-whonix window opens.”
   - “These held up.”
   - “The second run repeated it.”
   - “The second run's first tablet test got no axes because the name field had the wrong size.”
   - “The first run got the icon into the panel on its third attempt.”
   - “The first two were inconclusive: the icon was off screen or missing.”
   - “The files are as they ran, with two kinds of change.” (Both proof pages.)
   - “KSM merges identical memory pages and can change timing, so both machines had it off.” (Already explained in the audit.)

7. Yes, particularly to check the keystroke trial, its controls and the device prompt's before-and-after screenshots. There is no collapsed “Testing and verification” section in the supplied text; the proof pages already present those results directly.
