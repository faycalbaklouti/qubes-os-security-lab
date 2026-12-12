# find_wl_compositor injection table and AppArmor check behind Whonix/kloak#59

Injection tests of the real find_wl_compositor script, and an AppArmor enforce-mode check of the shipped kloak profile, on a Linux host; not a Whonix VM.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`kloak-table-prefix.txt`](kloak-table-prefix.txt) | 4003 |
| [`kloak-table-a3patch.txt`](kloak-table-a3patch.txt) | 2133 |
| [`kloak-apparmor-enforce.txt`](kloak-apparmor-enforce.txt) | 857 |
