# Council FINDINGS-EXP-U65, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author ai-gateway-anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 51 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 50 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U65/round-2/cut-docs.patch` (15 cuts applied, 0 not found in the text).

### Cuts

- DELETE " Other versions were not tested."
- DELETE "No run tested a call from `sys-usb` or from a Whonix qube."
- REPLACE "The first two stopped it in tests with the real prompt. The third was tested only with test windows." WITH "Only the first two worked in tests with real prompts. The third was tested only with test windows."
- REPLACE "No fix exists. [qubes-issues#6768][i6768] asks for the general protection, that qube windows never cover trusted dom0 windows, so nothing was filed again." WITH "[qubes-issues#6768][i6768] asks that qube windows never cover trusted dom0 windows."
- REPLACE "The checks of title bars, window titles, stacking, the lock screen, the clipboard and notifications found nothing to report." WITH "The other checks found no security issue."
- REPLACE "The grouped task manager entry still lists each window with its `[qube]` prefix and the mark of its qube." WITH "The grouped entry still shows each window's `[qube]` prefix and qube mark."
- REPLACE "The second run repeated the focus and stacking questions on another test system with X11, GTK3 and KWin diagnostics, read the source, and audited the first run's logs and captured frames." WITH "The second run checked focus and stacking on another system with X11, GTK3 and KWin diagnostics, reviewed the source and audited the first run's logs and frames."
- REPLACE "The table covers all 33 runs, in five rounds under `logs/prompt-trials/`." WITH "All 33 runs are in five rounds under `logs/prompt-trials/`."
- REPLACE "In each of the 16 approved runs, the 10 hidden approvals and the 6 with the prompt in view, the copied file arrived in `vault`, and the dom0 journal lines of the run say `allowed to vault`." WITH "In all 16 approvals (10 hidden, 6 visible), the file reached `vault` and the dom0 journal says `allowed to vault`."
- REPLACE "KSM was on at the host, which can shift timing measurements such as the cover and drawing times here, and off in dom0." WITH "KSM was on at the host and off in dom0. It can affect cover and drawing times."
- REPLACE "In the prompt and title runs, the keys and clicks of the simulated user went through XTEST in dom0." WITH "The prompt and title runs simulated keys and clicks through XTEST in dom0."
- REPLACE "The X11 window tree from the second run shows why." WITH "The second run's X11 window tree shows why."
- REPLACE "In both cases the X clipboard of dom0 had no owner, and the clipboard history of Plasma stayed empty." WITH "In both cases dom0's X clipboard had no owner and Plasma's clipboard history stayed empty."
- REPLACE "The refused paste in the clipboard check showed no notice." WITH "The refused paste showed no notice."
- REPLACE "One host-side script of the second run, which only set up access to its lab, is left out." WITH "One host script from the second run is omitted. It only set up lab access."

### Reader

1. This documents a security issue with KDE Plasma on Qubes OS. A user can unknowingly approve a hidden confirmation prompt. The advisory explains the impact, and the accompanying audit and proof pages document the evidence and its limits.

2. Users running KDE Plasma on X11 in dom0 can approve a request they never saw when they press Enter intending to interact with a qube. The demonstrated consequence was an unintended file transfer into another qube. The default Xfce desktop was outside this audit's scope.

3. It adds an advisory, an audit report and a proof page with supporting evidence. It documents workarounds but doesn't fix the underlying problem.

4. The existing upstream feature request already covers the design problem. The separate advisory gives affected users guidance while the proof page preserves the detailed evidence for reviewers.

5. I'd ask how the 16 approvals mentioned on the proof page correspond to the results table, which explicitly accounts for 10 hidden approvals and one visible approval. I'd also ask why the advisory says “Only override-redirect windows hide the prompt” rather than limiting that conclusion to the window types tested.

6. I skimmed or would have skipped these sentences because they repeat information or describe the review history:

   - “That defeats the prompt, which is how dom0 asks the user whether one qube may use a service in another.”
   - “The second run widened the trigger and raised the rating from `sec:low` to `sec:mid`.”
   - “The other checks found no security issue.”
   - “Three other observations had no security impact.”
   - “Where the two runs differ, the second run stands.”
   - “These have no security impact.”
   - “Where the two runs differ, the second run stands, as the [audit notes][notes] record.”

7. Yes. I'd want to distinguish the results obtained with actual confirmation prompts from those inferred from test windows. There is no collapsed “Testing and verification” section in the supplied text, so I'd follow the proof link instead.
