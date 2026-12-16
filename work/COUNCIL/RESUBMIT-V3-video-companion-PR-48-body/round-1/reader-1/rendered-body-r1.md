The sender streams the default camera even after it reports an unsupported webcam port. For example, `qvc.Webcam+dev-video1` streams `dev-video0`. The sender now exits with status 1 after the message, like the function's other invalid-argument checks. Commit 4dcf565 says to reject ports other than `dev-video0`. The normal share uses the default port.

[collapsed: Testing and verification]

[collapsed: Stock sender (release4.3)]

[collapsed: With this change]

[collapsed: Normal share with this change]

Fixes QubesOS/qubes-issues#11380

Written with AI assistance: AI models found the bug, wrote the fix and this text, and ran the tests on bare-metal Qubes OS 4.3.2, with nothing checked by hand.
