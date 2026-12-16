A malicious program in a jail's focused Xephyr display can read text copied in another jail's display without the user pasting it. The broker's spec says the host-keyboard check "prevents a malicious (but focused) jail from stealing clipboard data without a legitimate, user-initiated paste action" ([spec](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip-spec.md?plain=1#L123)). This requires the optional `xephyr-xclip` broker to be running and at least one Ctrl press since it started. Any Ctrl+C counts. The copy must also be less than [20 seconds](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L169) old, and the request must arrive within [50 ms](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L71) of a plain `v` typed into the focused window. With the real broker, a second Xephyr display read text copied in the first after a Ctrl tap and a plain `v`, and again after Shift then `Insert`.

The broker tracks Ctrl and Shift via raw XI2 key events on the host display. The [release branch](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L769-L773) sets both flags to 1 like the press branch, so they never clear after the first press. The broker then treats Ctrl as held, so a plain `v` counts as Ctrl+V. The same applies to Shift+Insert. Releasing either key now resets its flag to 0.

[collapsed: Testing and verification]

[collapsed: Decisive lines (first of 3 runs in each log)]

Related to #13

Written with AI assistance: AI models found the bug, wrote the patch and this description, and ran the tests in a FreeBSD 14.5 VM, with no manual check recorded.
