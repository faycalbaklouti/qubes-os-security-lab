Tested on Qubes OS 4.3.2 (nested in KVM) with packages built from main, this branch, and this branch reverted:

| libvchan | VM kernel, privcmd | Result |
|---|---|---|
| main, or this branch reverted | with ioctl, restricted | doesn't boot |
| this branch | with ioctl, restricted | boots, no privcmd descriptor in the agents, a call into a killed peer ends after 10-11 s |
| this branch | stock, unrestricted (default) | as on main: the call ends after 10-11 s |

In dom0 all three builds behaved the same: qrexec-daemon, qubesdb-daemon and qubes-guid stayed idle when another qube stopped or theirs was paused, and exited within 2 s when their qube was killed with qrexec-daemon blocked on a full vchan. Stubdomains were not run. [Commands and logs](<PROOF_URL>).
