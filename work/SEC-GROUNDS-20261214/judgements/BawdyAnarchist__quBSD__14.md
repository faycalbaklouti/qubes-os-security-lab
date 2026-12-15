# BawdyAnarchist/quBSD#14

xephyr-xclip: clear Ctrl/Shift state on key release [sec:low]

Decision: left as is.

First paragraph says a client in a Xephyr nest gets the clipboard although the user never pasted, after the user pressed Ctrl once (within the 50 ms gate window); FreeBSD 14.5 runs follow.
