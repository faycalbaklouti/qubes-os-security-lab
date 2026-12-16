BLOCKING: none

NON-BLOCKING:
- “I added two commits.” (T1, T6) announces the revision without answering [marmarek’s request](https://github.com/QubesOS/qubes-gui-daemon/pull/193#discussion_r4946180773). | Lead with “I split out the unmap handler and added the missing notification.” Keep the two hashes and present-tense descriptions. [PRS.md §5 and §8](https://github.com/QubesOS/qubes-core-qrexec/pull/154) favor answering directly.
- “the synthetic UnmapNotify to the root window that ICCCM 4.1.4 requires” (W9, W11, S6) makes the requirement appear to modify “root window” and crowds the API replacement into the same sentence. | End the preceding sentence after `XWithdrawWindow()`. Then write “It unmaps the window and sends a synthetic `UnmapNotify` to the root window, as ICCCM 4.1.4 requires.” Put `MSG_UNMAP` in backticks too.
- “parent back on the root window, WM_STATE WithdrawnState, gone from the client list and the taskbar” (S6, S7, W9) interrupts the result with several measurements. | Cut the parenthetical. Keep the before/after result, remapping check, regression results, xfwm4 limitation and existing proof link. [gui-daemon#172](https://github.com/QubesOS/qubes-gui-daemon/pull/172) supports concrete test evidence. D2.6 applies to PR bodies, not this reply.
- “marmarek and ben do so routinely” lacks a linked example. | Cite the [approved short-hash reply](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/4) from PRS.md §8 instead. It establishes precedent without claiming either maintainer’s personal preference.
- The planned final cut and style check cover the text, but a cut previously removed necessary context. | Check both hash-to-change mappings after the cut, record every style warning’s disposition under D6, and update the existing queue item. Keep the parenthesized disclosure and reply in the existing thread, consistent with [desktop-linux-manager#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338).

CHOICE: Option 1. The supplied commit order identifies 2931bcdb as the extraction and cd07eadd as the withdrawal fix. Short hashes distinguish both from 6889d7ed without repeating commit subjects. Option 2 depends on retaining its introductory qualifier; option 3 duplicates the commit list.

VERDICT: ready after the non-blocking changes
