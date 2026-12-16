Pasting an image larger than about 10 MB into a qube makes all its windows disappear. Its qubes-guid and GUI agent both exit, so the windows stay gone until the qube restarts. Only `main` is affected: `release4.3` has no image clipboard.

The daemon queues the whole image at once, but its send buffer holds at most 10000000 bytes (`BUFFER_SIZE_MAX`). Clipboard images are raw RGBA, so a 2560x1440 screenshot already takes about 15 MB. The image limit is 32 MiB by default and 64 MiB at most (`MAX_CLIPBOARD_IMAGE_BUFFER_SIZE`).

Adding 64 MiB to the old limit leaves room for the largest image alongside the previous queue capacity. The limit covers all queued data, so qubes-guid now queues up to about 77 MB instead of 10 MB before it gives up on a qube that doesn't read its vchan.

[collapsed: Testing and verification]

[collapsed: Decisive lines from the run log]

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.
