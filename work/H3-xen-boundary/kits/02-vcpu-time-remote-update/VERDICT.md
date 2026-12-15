# Kit 02: time update for a remote vCPU (item xen-qemu/11327-02)

Status: SEND as public RFC to xen-devel, security@xenproject.org in Cc.

Base: xen.git staging fd1959f8f6f5. Branch `h3/time`.
Attacker: x86 PV/HVM/PVH guest kernel with >= 2 vCPUs, Xen 4.18 or later.
Effect shown by reading: a 32-byte write through time_guest_area.map after
the area was unmapped and its page references dropped. Debug build: fatal
page fault. Release build: write into a page the guest may have freed.
Corruption of foreign memory was not shown.
Xen AGENTS.md 5.1: step 1 yes, step 2 yes, step 3 not ruled out.

Evidence tier: source reading and x86_64 builds (debug, release). Nothing run.
Trade-off of the fix is stated in the patch note. arm64 not built.

Files: `0001-*.patch`, `recipients.txt`. Notes: `../../logs/notes-02.md`.
