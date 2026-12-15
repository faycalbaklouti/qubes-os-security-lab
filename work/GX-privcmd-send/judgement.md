# GX-privcmd-send: judgement (12 Dec 2026)

## Freshness
- torvalds/linux master = c7e6e95444f8 (2026-12-11, unchanged base). xen/tip for-linus-7.5 = 292ac9b693fa,
  xen/tip linux-next = 1c440400250c, linux-next next-20261211 = b9e6e52465c9 (adds 6d6b33cf5f4c
  "xen/privcmd: convert mmap hook to mmap_prepare").
- `git apply --check`: both patches apply cleanly on all four refs. No commit on any of them touches the
  mremap or mmap_resource paths; neither bug is fixed upstream. (lore search is behind a bot wall; not checked
  for parallel postings.)
- Fixes tags verified: 3ad0876554ca ("xen/privcmd: add IOCTL_PRIVCMD_MMAP_RESOURCE"), d71f513985c2
  ("xen: privcmd: support autotranslated physmap guests."), 24daca4fc07f ("xen/privcmd: fix double free via
  VMA splitting"; its message says "This is XSA-487 / CVE-2026-31787").

## XSA-487 / security@ decision: Cc security@xenproject.org (overrides the lane's "no security@")
- XSA-487 (advisory text, xenbits): "The Linux kernel's privcmd driver can be abused to circumvent kernel
  lockdown (secure boot) by causing a double free of kernel memory. Note that this operation can be performed
  by root only, so any further impact ... (like denial of service) is not security relevant." Vulnerable: Linux
  PVH/HVM domains; PV not vulnerable. XSA-482 is the same lockdown class for privcmd generally.
- Its scope is root + lockdown, not "deprivileged DM with a restricted fd" as the lane brief guessed. The
  restricted-fd non-root case is plausible by code reading but was not tested and is not claimed.
- The lane's reason for omitting security@ ("effect stays inside the calling guest") is not the test Xen
  applies: XSA-487 is also guest-local. s3/0003 is the same double free/UAF on the same pages[] array that
  XSA-487 fixed, reached through whole-VMA mremap() and so bypassing 24daca4fc07f. Under lockdown privcmd
  stays usable (privcmd.c:1728-1730 ignores "unrestricted"; domU fds start at DOMID_IDLE), which is the fd
  state the reproducer used (it restricts to DOMID_IDLE; note the test kernel was booted with
  xen_privcmd.unrestricted, now stated in the mail). So Xen would class it like XSA-487, and under the
  standing rule (BRIEF "Disclosure route") it goes public with security@ in Cc.
- Mail states plainly: not tested with lockdown on, no exploitation beyond the crash, PV (incl. Qubes dom0
  and stubdomains) unaffected.
- 11331e (mmap_resource OOB walk of pages[]) is the same class (kernel memory corruption by root in a
  PVH/HVM guest) and would also carry Cc security@, but it is HELD, see below.

## 11331e (mmap_resource): HELD, rework needed before sending
Maintainer-view problem in the rollback hunk: on XENMEM_acquire_resource failure it calls
xen_free_unpopulated_pages() + kvfree() without first removing the gfns from the p2m. For a translated
caller Xen can fail after mapping part of the range (xen/common/memory.c acquire_resource: chunks of 32,
set_foreign_p2m_entry() loop, "-EIO for any iteration other than the first", or a later chunk's
_acquire_resource() error / continuation). Stock code keeps the array attached and privcmd_close() later
does xen_unmap_domain_gfn_range() before freeing, so the patch would regress that partial-failure case
(pages with live foreign p2m entries returned to the unpopulated pool, foreign page refs leaked) for the
legitimate PVH tools-domain/device-model user. The unprivileged test (ESRCH on the first frame) cannot see it.
Suggested rework (smaller): drop the rollback hunk. The new `vma->vm_private_data` check in the first hunk
already turns the second-call BUG_ON into -EINVAL, and privcmd_close() releases the array correctly at
munmap since the VMA/num geometry now matches. (Alternative: unmap before free, mirroring privcmd_close().)
Expected re-test result for case 2: call1 ESRCH, call2 EINVAL, munmap 0, clean dmesg. Needs a new PVH
before/after run (module rebuild is enough) and an updated proof before mailing, with Cc security@.
Also fix the wording "even with default unrestricted=0": the run used xen_privcmd.unrestricted + a fd
restricted to DOMID_IDLE.

## s3/0003 (mremap): SENT, adjustments
- Code unchanged (the tested diff). Code re-read: copy_vma() calls ->open before vma_link() (mm/vma.c), so
  the .open comment is accurate; move_vma() calls ->mremap and rolls back on error; check_prep_vma() early
  return for new_len == old_len confirmed.
- Commit message: one added sentence tying it to XSA-487.
- Below ---: replaced the "confined to the calling guest / no overlap with XSA-544/546" paragraph with the
  XSA-487/lockdown reason for Cc security@ and the untested scope; corrected "default unrestricted=0" to what
  was run; said "as root"; shortened the regression line (no internal window IDs); added apply-check result;
  wrapped prose at 72 cols (verbatim oops lines and URL whole). No Signed-off-by anywhere; RFC note + AI
  disclosure kept.
- Recipients (get_maintainer.pl on c7e6e95444f8): To Juergen Gross, Stefano Stabellini; Cc Oleksandr
  Tyshchenko, Jan Beulich, security@xenproject.org, xen-devel, LKML. Dropped konrad.wilk@oracle.com (550
  bounce on 11 Dec), ian.campbell@citrix.com, mukesh.rathor@oracle.com (stale blame-only addresses).
  For 11331e later: drop paul.durrant@citrix.com and boris.ostrovsky@oracle.com (blame-only, not in
  MAINTAINERS any more).

## Send attempt (16:41 UTC): NOT SENT
- Mail lock taken, hydroxide serve swapped in, hsend.py run: Proton answered SMTP 554 "[2011] Sending limit
  has been reached! ... Please try again in a few hours". No message left the account (Message-ID
  <179709370171.3630991.8976043919016028161@proton.me> was only generated; Proton may hold a draft copy).
  Watcher hydroxide restored (SMTP 1025 closed). Nothing logged in ACTIONS.md / sent-ids.txt since nothing
  is public.
- To retry unchanged after the limit resets: `bash /tmp/opencode/completion-20261212/GX-privcmd-send/send.sh`
  (takes the mail lock, swaps hydroxide, always restores it); then check `nntp-stat.py <id>` on lore and
  log the new Message-ID with log_action.sh + sent-ids.txt. Space it away from other lanes' sends (Proton
  counts every To/Cc address: this mail is 7 recipients).
