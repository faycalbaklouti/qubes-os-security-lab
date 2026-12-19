Piece 1
Each read returns the mode dom0's kernel reports in `/sys/hypervisor/guest_type` ("pv" or "pvh"); the first successful read is kept, like `start_time`, so the file is read once per qubesd process. If the read fails, the value is an empty string and the next read tries again.

Piece 2
An audit watch on `/sys/hypervisor/guest_type` counted qubesd opening the file 7 times over seven reads of `virt_mode` with the previous head, and once with this branch.
