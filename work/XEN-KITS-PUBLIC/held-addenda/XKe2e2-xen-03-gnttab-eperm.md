
## Verdict confirmed, stays held (2026-12-15, lane XEN-KITS-PUBLIC, Claude Opus 5.5)

Not a security issue under Xen's policy: the crash needs a debug build (ASSERT_UNREACHABLE() in get_paged_frame()); a release build returns GNTST_bad_page. Xen's AGENTS.md 5.1 step 1: "A guest-reachable ASSERT() that only fires in a debug build falls here" (ordinary bug). It stays held: the owner stopped new non-security submissions on
14 Dec, our reply to Jan Beulich (archive msg01030) promised not to send the other non-security Xen fixes, and
Xen takes no patches without a real person's Signed-off-by (msg01088). If the owner lifts the stop, it would go to
xen-devel as a bug report without a patch, never as this kit. Details: `XEN-KITS-PUBLIC/VERDICTS.md`.
