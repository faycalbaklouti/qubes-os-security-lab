When the receiver refuses a symbolic link during a copy, it returns the target, which the sender reports as the link. In QubesOS/qubes-issues#10936, the error named a regular file that copied successfully:

    Cannot verify that link at "/home/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy

The receiver now reports the link's path, like the other errors in that function. 

[collapsed: Testing and verification]

[collapsed: Before: official qubes-utils-libs 4.3.19 in the receiving qube]

[collapsed: After: 4.3.19 with this commit]

[collapsed: Reverted: 4.3.19]

[collapsed: CI test commands on this commit]

Fixes QubesOS/qubes-issues#10936

Written with AI assistance: a person reported the bug, and an AI agent wrote the patch and this text and ran the tests on bare-metal Qubes OS, with nothing checked by hand.
