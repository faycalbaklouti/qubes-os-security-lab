1. This fixes a way for a malicious qube to obscure the trusted markings on its own windows. The daemon currently treats an unmapped window as safe to switch to override-redirect even when the window manager still owns its frame or is about to create one.

2. On the default Qubes OS 4.3.2 desktop, a malicious qube can hide its name and most of its colored border without user interaction. Users lose the visual cues that identify which qube owns the window.

3. qubes-guid rejects override-redirect changes while a window is mapped, framed or awaiting a map notification. It also uses `XWithdrawWindow()` to withdraw windows properly. Unmapping a minimized window now removes its taskbar entry until the next map.

4. Unmapping alone doesn't establish that the window manager has released the window. Proper ICCCM withdrawal addresses that, but withdrawal is asynchronous, so the daemon still needs to reject override-redirect changes until the outstanding window manager state clears.

5. I'd check whether the pending map state can get stuck if the window manager never maps the window, and whether a delayed notification can clear it prematurely. I'd also check that legitimate override-redirect windows still work after withdrawal and that the taskbar change is intentional.

6. “A malicious qube controls every GUI message its agent sends to qubes-guid.”

   “Written with AI assistance: Gemini 4 Carbon found the bug; Claude Opus 5.5 rewrote the first commit and wrote the earlier tests; Claude Fable 5.1 wrote the other two commits and the final tests and ran them; Claude Fable 5.1 drafted this text and Claude Opus 5.5 revised it; GPT 6.3 Astra reviewed the plan, the patches and this text, and Gemini 4 Neon reviewed the final tree; nothing was checked by hand, and the proof page lists the model for each step.”

7. Yes. I'd want to see both failure cases reproduced before the fix and blocked afterward on xfwm4, along with the normal minimize, restore and withdrawal tests. The visible log summaries single out the minimized case, so I'd particularly want to see the evidence for the pending map race.
