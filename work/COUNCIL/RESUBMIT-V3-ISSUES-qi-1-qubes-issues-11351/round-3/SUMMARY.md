# Council RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11351, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 26 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11351/round-3/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised qube, which controls its own GUI agent, can cover the title bar and coloured frame dom0 draws around its window." WITH "A compromised qube can use its GUI agent to cover the title bar and coloured frame dom0 draws around its window."
- REPLACE "Users rely on those decorations to identify the qube." WITH "Users rely on them to identify the qube."
- REPLACE "I reproduced this on a default Qubes OS 4.3.2 installation, with a test client in place of the GUI agent." WITH "I reproduced this on default Qubes OS 4.3.2 with a test client replacing the GUI agent."
- REPLACE "The window covered the title text and three sides of the frame, and only a thin band in the qube's colour remained visible at the top." WITH "The window covered the title text and three sides of the frame, leaving only a thin band in the qube's colour at the top."
- REPLACE "But a window the qube has unmapped can still sit in the window manager's frame." WITH "An unmapped window can still have a frame."
- REPLACE "So the flag gets set, and qubes-guid then positions the window over its own frame." WITH "qubes-guid then sets the flag and positions the window over its own frame."
- REPLACE "Replace the qube's GUI agent with the test client. Find it and the dom0 scripts in the [proof kit]" WITH "Replace the qube's GUI agent with the test client from the [proof kit]"
- REPLACE "The window is override-redirect inside the frame and covers the title text and three sides of the frame." WITH "The override-redirect window stays framed and covers the title text and three sides of the frame."
- REPLACE "A timing variant without minimizing worked 90 of 105 times, with both xfwm4 and i3." WITH "Without minimizing, the timing variant worked 90 of 105 times on each window manager."
- REPLACE "I did not test KWin or other window managers, a GuiVM other than dom0, or a full attack that paints a fake title bar." WITH "Untested: KWin and other window managers, a GuiVM other than dom0, and a full attack that paints a fake title bar."

### Reader

1. A compromised qube can obscure the trusted window decorations that identify it. The GUI daemon treats an unmapped window as safe to switch to override-redirect even when the window manager still has a frame around it.

2. Users on the default Xfce desktop and on i3 can lose the window title and most of the coloured frame they use to identify a qube. A thin strip of the original colour remains visible. The report does not demonstrate a forged title bar.

3. The linked fix prevents framed windows from switching to override-redirect. They remain managed and retain their title bars.

4. A window can be unmapped but still framed. Checking whether it has a frame addresses the condition that makes the overlap possible.

5. I’d check that legitimate override-redirect windows still work and retain their coloured borders. I’d also want the post-fix results for both window managers, including the number of attempts, and a working proof link. The visible link still points to `PROOF_URL`.

6. I would have skimmed these sentences:

   > The override-redirect window stays framed and covers the title text and three sides of the frame.

   > Without the fix, the minimized case worked 5 of 5 times with xfwm4, on builds of main and, in an [earlier run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt), on the installed 4.3.18-1 and the official 4.3.20-1 binary.

   > Written with AI assistance: the AI found the bug, ran the tests on a bare-metal Qubes OS system, checked the screenshots and wrote this text, and no person re-ran the steps by hand.

7. There is no “Testing and verification” section in the rendered issue. I would open one on the linked PR to check the post-fix results and normal window behaviour.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11351/round-3/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "the title bar and coloured frame of its own window" WITH "its own window's title bar and coloured frame"

### Reader

1. A qube can obscure the title bar and coloured frame of its own window. This could make it harder to tell which qube owns the window.

2. The window loses its visible identity cues for the user. The conditions under which this happens are not stated.

3. Not stated.

4. Not stated.

5. Can a malicious qube hide both cues on a default installation? Does the proposed fix keep them visible without breaking normal window behaviour?

6. None.

7. Yes. I'd want to see before-and-after screenshots demonstrating the problem and the fix. No testing section is visible in the supplied text.
