Clone, pull and push through sys-git can hang or fail on Fedora and other client qubes where `/bin/sh` is bash. Clients on Debian templates, where `/bin/sh` is dash, work.

`git-qrexec` logs the request line in the background, then forwards git's input to `qrexec-client-vm`. The logging pipeline runs `exec cat`. Under dash, `cat` read `/dev/null`. Under bash, it competes for the same input and diverts some data meant for sys-git to `~/log2`.

Remove `cat` so the pipeline logs only the request line, as it already does under dash on Debian. `~/log` still gets one line per call.

[collapsed: Testing and verification]

[collapsed: Commands (each under timeout 60, 5 times each)]

[collapsed: Before (main), Fedora 44 client]

[collapsed: After (this PR), Fedora 44 client]

[collapsed: This PR reverted, Fedora 44 client]

[collapsed: Debian 13 client (dash), all three versions]

Written with AI assistance: AI models found the bug, wrote the patch and this description, and ran the tests on Qubes OS 4.3.2, and no step was checked by hand.
