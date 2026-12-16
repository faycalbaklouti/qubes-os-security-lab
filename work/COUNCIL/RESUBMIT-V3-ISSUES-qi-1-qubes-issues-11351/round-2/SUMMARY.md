# Council RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11351, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11351/round-2/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Users rely on those decorations to identify the qube, so it must not be able to cover them." WITH "Users rely on those decorations to identify the qube."
- REPLACE "I tested on a default Qubes OS 4.3.2 installation with a test client replacing the GUI agent." WITH "I reproduced this on a default Qubes OS 4.3.2 installation."
- REPLACE "The window covered the title text and three sides of the frame, leaving only a thin band in the qube's colour on top." WITH "Only a thin band in the qube's colour remained visible at the top."
- REPLACE "Either a managed window with its full frame and title, or an unframed override-redirect window with a border in the qube's colour." WITH "Either a managed window with its full frame and title or an unframed override-redirect window with the qube's coloured border."
- REPLACE "It doesn't let a window become override-redirect while the window manager still holds it in a frame, so the window stays managed and keeps its title bar." WITH "It prevents framed windows from becoming override-redirect, so they stay managed and keep their title bars."

### Reader

1. A compromised qube can cover the trusted window decorations that tell users which qube a window belongs to. The GUI daemon allows this because it treats an unmapped window as safe to switch to override-redirect even when the window manager still has it framed.

2. Users on default Qubes OS 4.3.2 with Xfce, and those using i3, can lose the window title and three sides of the coloured frame. Only a thin strip of the qube's colour remains visible. A working fake title bar was not demonstrated.

3. QubesOS/qubes-gui-daemon#193 prevents framed windows from switching to override-redirect, preserving their title bars and managed state.

4. A window can be unmapped and still framed. Checking whether it is mapped therefore misses the condition that makes the transition unsafe.

5. I would check that legitimate override-redirect windows, such as menus and pop-ups, still work, and that ordinary windows can still be minimized and restored. I would also check whether the fix covers both reported cases under both window managers.

6. I would have skimmed these sentences:
   - “Find it and the dom0 scripts in the [proof kit](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-gui-daemon__193-revision/kit).”
   - “The [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-gui-daemon__193-revision/README.md) contains the dom0 screenshots, logs and kit.”
   - “Written with AI assistance: the AI found the bug, ran the tests on a bare-metal Qubes OS system, checked the screenshots and wrote this text.”

7. There is no “Testing and verification” section in the rendered issue. I would open it on the linked PR to check the normal-use regression tests and the results for each window manager.
