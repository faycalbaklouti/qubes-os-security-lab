# EXP-U4-xen-e2e-hpet-isr-race-rfc: SENT (JQ-MAIL-1513)

- Sent 2026-12-13 15:37 UTC: `[RFC PATCH] x86/vhpet: handle concurrent re-arming of level-triggered timers`
- Message-ID: `<179717625169.142450.15517976683774617437@proton.me>` (SMTP `refused={}`; on lore, NNTP STAT 223 at 15:39 UTC)
- Archive: https://lore.kernel.org/xen-devel/179717625169.142450.15517976683774617437@proton.me/
- lists.xenproject.org: https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00936.html (indexed 15:40 UTC)
- From `faycalbaklouti <uugzozefng@proton.me>`; To `xen-devel@lists.xenproject.org`; Cc Jan Beulich `<jbeulich@suse.com>`, Andrew Cooper `<andrew.cooper3@citrix.com>`, Roger Pau Monné `<roger.pau@amd.com>`, Teddy Astie `<teddy.astie@vates.tech>`. This is exactly the `get_maintainer.pl` output for the patch on staging (X86 ARCHITECTURE M:/R:).
- No security@ Cc. The host crash needs CONFIG_DEBUG=y, which SUPPORT.md lists as not security supported. On release builds, the code shows the effect stays on the guest's own HPET interrupt line.
- Sent text: `/srv/qubes-lab/runs/completion-20261212/JQ-MAIL-1513/send-hpet.patch`; rendered message: `sent-hpet/sent-0.eml`. The code diff is byte-identical to the kit patch. No Signed-off-by.

## Gates
1. Duplicates: none found in the lists.xenproject.org xen-devel thread indexes for 2026-09 to 2026-12, in ACTIONS.md or in either sent-ids.txt. The related upstream commit is ad987b59ba7b ("x86/vpt: Validate timer object with generation number", Tu Dinh, reviewed by Jan Beulich, Oct 2026); this patch's vpt.c hunk follows up on it.
2. On staging HEAD fd1959f8f6f5 (unchanged since the lane's test base), `git apply --check` and `git am` succeed, both for the kit file and for the final send file. The hypervisor builds with CONFIG_DEBUG=y and CONFIG_DEBUG=n: rc=0, 0 warnings, `-Werror` on the compile lines of hpet.c and vpt.c (aws2, gcc 13.3.0).
3. Recipients match `get_maintainer.pl` exactly.
4. No security claim beyond the published proof, and no XSA named or hinted at.
5. Clarity: rewritten as listed below.

## What the judge changed (code unchanged)
- Subject prefix `x86/hpet:` became `x86/vhpet:`, the upstream prefix for the emulated HPET (`x86/hpet` is the host driver). Dropped "in hpet_timer_fired()" because vpt.c changes too.
- The message now opens with the plain effect: a guest can crash a CONFIG_DEBUG=y hypervisor, and on release builds gsi_assert_count is left one too high. Both races are explained against the current code.
- Added three Fixes tags, each checked in xen.git history: 0bcbc971feaa (vpt level interrupts), be07023be115 (vhpet level interrupts, added the ASSERT), ad987b59ba7b (generation check; the re-armed case leaks since then).
- Replaced the anonymous note with the standard DCO wording used by earlier mails.
- Added an open question below the `---`. pt_intr_post() looks the timer up again after the pin was asserted, when the vector reached IRR, and seems to have the same skipped-assertion gap. The patch doesn't touch it. The test masks pins 20-22, so only the pt_update_irq() path was exercised.
- Added one line on why security@ isn't copied, and a description of the XTF race test.
- Dropped "3/3 runs": only one stock crash run is published. Stated that the CONFIG_DEBUG=n build was only compile-tested.
