# Council REV-193-MARMAREK-A2-body-r3, round 1 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r5-input.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 41 s |
| reader body-r5-input.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r5-input.md

Cut text: `/srv/lanes/council/REV-193-MARMAREK-A2-body-r3/round-1/cut-body-r5-input.md` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I reproduced this on Qubes OS 4.3.2 with xfwm4: a test program that replaced the GUI agent covered the qube name and most of the frame of its window, with no user action." WITH "On Qubes OS 4.3.2 with xfwm4, a test program replacing the GUI agent covered the qube name and most of its window's frame without user action."
- REPLACE "A thin strip at the top of the frame stayed visible." WITH "A thin strip of the frame stayed visible at the top."
- REPLACE "For example, xfwm4 keeps a minimized window in its frame." WITH "xfwm4 keeps minimized windows in their frames."
- REPLACE "qubes-guid already keeps override-redirect unchanged while a window is mapped. As you suggested, this change does the same while the window is in a frame, or while the window manager may still handle a MapRequest from qubes-guid." WITH "qubes-guid now refuses to change override-redirect not only while a window is mapped, but also while it is framed or the window manager may still handle a MapRequest from qubes-guid."
- REPLACE "qubes-guid then maps the window as a managed window." WITH "It then maps the window as managed."
- REPLACE "After XMapWindow() of a window without override-redirect, the map counts as pending until a MapNotify with the serial of that request or a later one arrives. An older MapNotify may still be queued, so it compares request serials." WITH "A map without override-redirect stays pending until a MapNotify arrives with the same or a later request serial. This excludes older notifications still in the queue."
- REPLACE "Two behaviours change. Sometimes a qube withdraws a window and maps it again with override-redirect right away, while the window manager still holds it in its frame. That window now comes up as a managed window instead of a popup." WITH "If a qube withdraws a window and immediately remaps it with override-redirect while it is still framed, it now opens as a managed window instead of a popup."
- REPLACE "I saw this with a real X client under the qube's own GUI agent, too." WITH "A real X client using the qube's own GUI agent behaved the same way."
- REPLACE "If the remap comes 1 s later, the window is still a popup." WITH "Remapping 1 s later still gives a popup."
- REPLACE "The other case: the qube unmaps a window while it is minimized, the user restores it from the taskbar, and the qube then maps it." WITH "If the qube unmaps a minimized window and the user restores it from the taskbar, the qube may map it again."
- REPLACE "That map has no effect and sends no MapNotify, so the pending flag stays set until the next map, and the next override-redirect remap of that window is managed too." WITH "That map has no effect and sends no MapNotify. The pending flag stays set until the next map, so the next override-redirect remap is managed too."
- REPLACE "I built RPMs of `main` and of this commit from the package spec and installed them in dom0 on Qubes OS 4.3.2 in a KVM virtual machine, with xfwm4 and then with i3." WITH "I built RPMs for `main` and this commit from the package spec and installed them in dom0 on Qubes OS 4.3.2 in KVM, first with xfwm4, then i3."
- REPLACE "I did not run this commit on bare metal, and I did not test KDE, other window managers, or an interface qube other than dom0." WITH "I did not test this commit on bare metal, with KDE or other window managers, or with an interface qube other than dom0."
- REPLACE "Runs 1 and 3 are from earlier runs of the same test: run 1 on bare metal, run 3 in the virtual machine with i3." WITH "Earlier runs of the same test used bare metal (run 1) and the virtual machine with i3 (run 3)."

### Reader

1. A malicious qube can move its window over the frame and title bar that dom0 draws to identify it. The fix prevents the qube from switching the window to override-redirect while the window manager still owns its frame or may be about to create one.

2. On Qubes OS 4.3.2 with xfwm4, a malicious qube can hide its name and most of its window frame without user interaction. Users lose most of the visual cues that identify the qube. Impersonating another qube was not demonstrated.

3. qubes-guid refuses to change override-redirect while the window is mapped, framed or awaiting completion of a managed map request. It uses the request serial to distinguish the corresponding MapNotify from older queued notifications.

4. An unmapped window can still have a frame, and unmapping it doesn't cancel a MapRequest the window manager hasn't handled yet. Checking the mapped state alone misses both cases.

5. I'd check whether the pending flag can remain set indefinitely when no MapNotify arrives, whether request serial comparisons handle wraparound, and whether legitimate applications lose popup behavior during rapid remaps. I'd also want to know how other supported window managers behave.

6. I would have skimmed these sentences:

   > A real X client using the qube's own GUI agent behaved the same way.

   > That map has no effect and sends no MapNotify.

   > The pending flag stays set until the next map, so the next override-redirect remap is managed too.

   > The remap after that is a popup again.

   > Written with AI assistance: AI models found the bug by reading the code, wrote the patch, the test programs and this text, built the packages and ran the tests, with nothing checked by hand.

7. Yes. I'd want to see the before and after screenshots, confirm that both ways of retaining a frame were tested, and check which ordinary applications and popup sequences were exercised.
