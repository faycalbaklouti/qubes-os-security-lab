# Kit 03: gnttab -EPERM (item xen-qemu/11327-09, reduced)

Status: SEND as ordinary public RFC to xen-devel. No security Cc.

Base: xen.git staging fd1959f8f6f5. Branch `h3/gnttab`.
Xen AGENTS.md 5.1 step 1: "A guest-reachable ASSERT() that only fires in a
debug build" is an ordinary bug. Release builds return GNTST_bad_page.
The read-only/ioreq write guard of the old patch is dropped: the effect stays
inside the guest and it is a design question.

Evidence tier: source reading and x86_64 builds (debug, release). Not run.

Files: `0001-*.patch`, `recipients.txt`. Notes: `../../logs/notes-09.md`.
