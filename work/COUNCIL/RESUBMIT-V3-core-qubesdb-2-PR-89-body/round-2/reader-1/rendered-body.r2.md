When the daemon cannot allocate memory for a new value, it crashes with a segmentation fault instead of printing "malloc(3) failed" and exiting with status 1. This affects any write in the qube's daemon or its counterpart in dom0.

In qubesdb_write(), 31038b5 added the malloc() check after the copy. Copying after the check lets the daemon report the failure and exit as intended. For an empty value, memcpy() copies 0 bytes from an array both callers always supply.

I know of no such failure in practice. Only the failure mode changes.

[collapsed: Testing and verification]

[collapsed: Before (main ec6e829)]

[collapsed: After (this branch)]

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests above on a Qubes OS 4.3.2 test machine.
