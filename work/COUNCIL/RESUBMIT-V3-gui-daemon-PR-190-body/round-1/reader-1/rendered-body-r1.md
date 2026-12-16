Pasting an image larger than about 10 MB into a qube makes all its windows disappear. Its qubes-guid and GUI agent both exit, so the windows stay gone until the qube restarts. Only `main` is affected; `release4.3` has no image clipboard.

A 2560x1440 screenshot takes about 15 MB as raw RGBA on the clipboard, below the default 32 MiB limit. The daemon queues the whole image at once, but the send buffer refuses more than 10000000 bytes (`BUFFER_SIZE_MAX`). The protocol allows images up to 64 MiB (`MAX_CLIPBOARD_IMAGE_BUFFER_SIZE`).

Adding 64 MiB to the old limit leaves room for the largest image alongside as much other queued data as before. The limit covers all queued data, so qubes-guid now buffers about 77 MB instead of 10 MB before giving up on a qube that doesn't read its vchan.

[collapsed: Testing and verification]

[collapsed: Decisive lines from the run log]

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.
