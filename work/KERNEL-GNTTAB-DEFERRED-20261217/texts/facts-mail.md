# Fact sheet: bug report to xen-devel (no patch)

## Headers
- From: faycalbaklouti <uugzozefng@proton.me>
- To: xen-devel@lists.xenproject.org
- Cc: Juergen Gross <email>, Stefano Stabellini <email>, Oleksandr Tyshchenko <email>
- Recipients come from the XEN HYPERVISOR INTERFACE entry in MAINTAINERS of Linux 7.3.9 (M: Juergen Gross, M: Stefano Stabellini, R: Oleksandr Tyshchenko, L: xen-devel, F: drivers/xen/).
- Subject suggestion: xen/grant-table: deferred_count can drop to -1 and trigger the WARN_ON in gnttab_handle_deferred()

## Rules for this mail
- A bug report, not a patch: no diff, no [PATCH] or [RFC PATCH], no Signed-off-by. The sender can't give a Signed-off-by from a real person, and Stefano Stabellini asked on xen-devel (15 Dec 2026) for bug reports with a description and a reproducer instead. Say in one sentence that the fix is described in words for that reason, and that anyone may write it up as a patch.
- Plain text, lines wrapped at about 72 characters, the way xen-devel mails look.
- Not a security issue: the effect is a guest crashing itself on a false warning, only when it panics on warnings.

## What breaks, for whom
- Guests that panic on warnings (panic_on_warn, or kernel.warn_limit=1) crash on a false WARN in gnttab_handle_deferred(). security-misc sets kernel.warn_limit=1 in Whonix and Kicksecure, and Whonix guests on Qubes OS crash this way in normal use when qrexec connections close. Seen on 6.18.31, 6.18.40 and 7.3.9; the code is the same in mainline.
- Field trace (Whonix guest, 6.18.40, from the Qubes forum; the 7.3.9 report is identical at the first lines):
  ```
  Kernel panic - not syncing: kernel: system warned too often (kernel.warn_limit is 1)
  CPU: 0 UID: 0 PID: 3598744 Comm: qrexec-client-v Not tainted 6.18.40-1.qubes.fc41.x86_64 #1 PREEMPT(full)
  RIP: 0010:gnttab_handle_deferred+0x2f0/0x320
  RAX: ffffffffffffffff RBX: 0000000000000246 RCX: 0000003704e8c000
   call_timer_fn+0x2a/0x120
   __run_timers+0x1ef/0x280
   sysvec_xen_hvm_callback+0x71/0x90
   </IRQ>
  RIP: 0010:_raw_spin_unlock_irqrestore+0x1d/0x40
   gnttab_add_deferred+0xfc/0x250
   __del_gref+0x9c/0x100 [xen_gntalloc]
   gntalloc_vma_close+0x6b/0xa0 [xen_gntalloc]
   __x64_sys_munmap+0x1b/0x30
  ```
  The Code: bytes at the trap are a load of deferred_count into RAX, `test rax,rax`, `je`, then the ud2, so RAX is the counter value: -1. The interrupted task was in the spin_unlock_irqrestore() of gnttab_add_deferred().

## Where the bug is
- drivers/xen/grant-table.c, gnttab_add_deferred(): list_add_tail(&entry->list, &deferred_list) happens under gnttab_list_lock, but atomic64_inc_return(&deferred_count) comes after spin_unlock_irqrestore().
- gnttab_handle_deferred() can run in between: on another CPU, or on the same CPU when the irqrestore lets a pending timer interrupt in and the timer softirq runs on interrupt exit (as in the trace above). If the other end already unmapped the grant, it frees the entry and decrements deferred_count before the increment. When that empties the list, it finds the counter at -1 and WARN_ON(atomic64_read(&deferred_count)) fires.
- Introduced with the counter in c04e9894846c ("xen: speed up grant-table reclaim").

## What a fix has to do
- Increment deferred_count inside the same gnttab_list_lock critical section that adds the entry (for example right after list_add_tail()), so the handler can never see an entry that isn't counted yet. The pr_debug() that prints the returned count can stay where it is.

## How to reproduce
- Naturally it is rare: 45 minutes of the same kill load on an unmodified 7.3.9 guest (69,114 killed calls, each deferring the 33 pages of its vchan) gave no warning; the Whonix users who report it see it after hours or days.
- With a udelay(20000) added right after the spin_unlock_irqrestore() in gnttab_add_deferred() (test-only), a loop that kills a process while its gntalloc-shared vchan pages are still mapped by the other domain hits the WARN within minutes: two guests, 10 minutes each, gave 21 warnings without the fix and 0 with the increment moved under the lock and the same delay (48,246 deferred grants). With kernel.warn_limit=1, the unfixed guest panicked with the reported message after 19 seconds of load; the fixed one ran its 10 minutes.
- The proof page has the scripts, the full logs and the test kernels' build details: PROOF_URL

## Disclosure (last line of the mail)
Written with AI assistance (Claude Opus 5.5 found the race, ran the tests and wrote this report; GPT 6.3 Astra reviewed the analysis, the fix and the text; nothing was checked by hand).
