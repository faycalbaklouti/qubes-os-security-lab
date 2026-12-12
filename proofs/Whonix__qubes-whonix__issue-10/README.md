# replace-ips edge cases behind Whonix/qubes-whonix#10

Edge-case tests running the real replace-ips script as root in a container; not a Whonix VM.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`qubes-whonix-edges-prefix.txt`](qubes-whonix-edges-prefix.txt) | 911 |
| [`qubes-whonix-edges-a3patch.txt`](qubes-whonix-edges-a3patch.txt) | 1034 |
