Pasting an image larger than about 10 MB into a qube makes all its windows disappear. Its qubes-guid and GUI agent both exit, so the windows stay gone until the qube restarts. Only `main` is affected; `release4.3` has no image clipboard.

A 2560x1440 screenshot uses about 15 MB as raw RGBA, below the default 32 MiB limit. The daemon queues the whole image at once, but its send buffer rejects more than 10,000,000 bytes. The protocol allows up to 64 MiB per image.

Adding 64 MiB lets the largest image fit without reducing room for other queued data. The limit covers all queued data, so qubes-guid now buffers about 77 MB instead of 10 MB before giving up on a qube that doesn't read its vchan.

[collapsed: Testing and verification]

[collapsed: Decisive lines from the run log]

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.
