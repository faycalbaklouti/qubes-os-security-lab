1. This advisory describes eight memory-corruption bugs in Linux Xen drivers. They require access to Xen devices inside the affected domain, and the investigation found no way for one qube to compromise another qube or dom0.

2. A local process with access to `/dev/xen/*` can corrupt kernel memory, crash its own domain or, in one case, read kernel heap data. This matters most on hardened systems where members of `qubes` don't already have passwordless root. Seven bugs affect the examined Qubes kernel; the eighth requires a disabled build option.

3. The advisory identifies four standalone Linux patches that replace a withdrawn combined patch. It also corrects the claim that a Qubes `qrexec-daemon` PR fixed these kernel bugs. How each patch fixes its respective bugs is not stated in the visible text.

4. The low severity reflects the existing privileges of local users with device access and the absence of a demonstrated cross-domain attack. Why the four patches replace the combined patch is not stated.

5. I'd check three points before merging:
   - Why does the upstream status page say “Qubes OS not affected” for both privcmd reports when bug 7 describes an affected Qubes kernel?
   - Does “confirmed live with `objdump`” mean the vulnerable instructions were present, or were the failures reproduced on the running kernel? Only the `gntdev` relocation fix is explicitly described as tested live.
   - Does the upstream summary distinguish the portions of the evtchn and privcmd patches actually submitted from the remaining fixes? The corrections section implies all the kernel fixes went upstream, but the table says two patches were never sent.

6. I would have skimmed or skipped these sentences:

   > So this is dom0, or root in a qube, attacking itself.

   > No privilege escalation on a default installation is claimed, because `%qubes` already has `NOPASSWD: ALL`.

   > The tested package was `kernel-6.18.64-1.qubes.fc41.x86_64`, with `CONFIG_XEN_PV_DOM0=y`, `CONFIG_FIND_NORMAL_PAGE=y`, `CONFIG_XEN_GNTDEV_DMABUF=y`, `CONFIG_PANIC_ON_OOPS=y` and `CONFIG_DEBUG_LIST=y`, together with the Linux `6.18.63` source.

   > See also Advisory 39 (`S3b-03`–`S3b-06`) and Advisory 48, whose `P2-06` fixes a `gntdev` `copy_to_user` deadlock and is rebased on `11331c`.

   > A maintainer asked for separate issues, so on 3 December 2026 it was narrowed to a `qrexec-daemon` bug, and on 12 December its policy-handler part moved to #11399.

   > The `/dev/xen/*` device nodes are reachable only by local `root` or `qubes` processes in the same domain.

   > On 12 December 2026 the file was renamed from `28-HIGH-LOCAL` to `28-LOW-LOCAL` to match the evidence.

   > On 12 December 2026 the upstream note was corrected: `#11331` was split as a maintainer asked, and its policy-handler part became `#11399`.

7. Yes, but there's no collapsed “Testing and verification” section here. I'd follow the links in “Fix and how it was tested” to distinguish the sanitizer results from the live kernel checks and confirm which fixes each test covered.
