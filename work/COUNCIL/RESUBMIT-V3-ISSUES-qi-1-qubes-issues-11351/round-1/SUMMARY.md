# Council RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11351, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 29 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 38 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11351/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised qube controls its own GUI agent, and it can use that to cover the title bar and coloured frame that dom0 draws around its window." WITH "A compromised qube can use its GUI agent to cover the title bar and coloured frame dom0 draws around its window."
- REPLACE "That decoration tells the user which qube a window belongs to, so a qube must not be able to draw over it." WITH "Users rely on those decorations to identify the qube, so it must not be able to cover them."
- REPLACE "I tested on Qubes OS 4.3.2 with the default configuration, using a test client in place of the GUI agent." WITH "I tested on a default Qubes OS 4.3.2 installation with a test client replacing the GUI agent."
- DELETE "Its window was mapped as override-redirect inside the window manager's frame."
- REPLACE "The window then covered the title text and three sides of the frame. Only a thin band in the qube's colour stayed visible on top." WITH "The window covered the title text and three sides of the frame, leaving only a thin band in the qube's colour on top."
- REPLACE "You need a test client in place of the qube's GUI agent. The client and the dom0 scripts are in the" WITH "Replace the qube's GUI agent with the test client. Find it and the dom0 scripts in the"
- REPLACE "With the fix, it worked 0 times in each case." WITH "Neither case reproduced with the fix."
- REPLACE "has the dom0 screenshots, logs and the kit." WITH "contains the dom0 screenshots, logs and kit."

### Reader

1. A compromised qube can obscure the trusted window decorations that identify it. The GUI daemon allows a window to switch to override-redirect while the window manager still has it inside a frame.

2. Users of Qubes OS 4.3 with Xfce or i3 can lose the title text and three sides of the coloured frame around a compromised qube's window. A thin strip of the qube's colour remains visible. A fake title bar was not demonstrated.

3. Not stated. The issue links to qubes-gui-daemon#193 and reports that neither case reproduced with the fix, but doesn't describe the change.

4. Not stated. The issue explains why the existing check fails, but not how the proposed fix addresses it.

5. I'd check how #193 handles the discrepancy between the daemon's window state and the window manager's frame. I'd also check that ordinary minimize and restore operations and legitimate override-redirect windows still work.

6. I would have skimmed these sentences:

   - “I tested on a default Qubes OS 4.3.2 installation with a test client replacing the GUI agent.”
   - “The window is override-redirect inside the frame and covers the title text and three sides of the frame.”
   - “Without it, the minimized case worked 5 of 5 times with xfwm4, on builds of main and, in an [earlier run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt), on the installed 4.3.18-1 and 4.3.20-1.”
   - “The [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-gui-daemon__193-revision/README.md) contains the dom0 screenshots, logs and kit.”
   - “Written with AI assistance: the AI found the bug, ran the tests on a bare-metal Qubes OS system, checked the screenshots and wrote this text.”
   - “No person re-ran the steps by hand.”

7. There is no “Testing and verification” fold in the rendered issue. I'd open the linked proof page before merging to compare the before and after screenshots and check the regression results.
