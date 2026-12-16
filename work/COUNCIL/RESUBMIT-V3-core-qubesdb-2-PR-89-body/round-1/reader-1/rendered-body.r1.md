When the daemon cannot allocate memory for a new value, it crashes with a segmentation fault instead of printing "malloc(3) failed" and exiting with status 1. This affects any write in either the qube's dom0 daemon or its own daemon.

In qubesdb_write(), 31038b5 added the malloc() check after the copy, too late to prevent the crash. Moving the copy after the check lets the daemon report the failure and exit as intended. For an empty value, memcpy() copies 0 bytes from an array both callers always supply.

I know of no such failure in practice. The daemon still exits, but without crashing. This revision drops the earlier zeroing and init_vchan() changes because they had no effect on main.

[collapsed: Testing and verification]

[collapsed: Before (main ec6e829)]

[collapsed: After (this branch)]

Written with AI assistance: an AI model wrote the patch and this text, built the packages and ran the checks above on a Qubes OS 4.3.2 test machine; the results are copied from the run logs.
