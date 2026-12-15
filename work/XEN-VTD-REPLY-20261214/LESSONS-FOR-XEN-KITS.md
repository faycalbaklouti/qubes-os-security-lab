# Lessons for the pending Xen RFC kits, after Jan Beulich's reply of 14 Dec

For the mail judge who processes the Xen kits waiting in `JUDGE-QUEUE/items/` with
`not_before 2026-12-15T13:00:00Z`. This lane edited none of them. Apply the changes below in each kit
before sending, and send none of them before the reply in queue item `XEN-VTD-REPLY-20261214` has gone out.

## What happened

Jan, on our VT-d series (archive 2026-12/msg00976): "You have sent quite a few patches, all as RFC. Yet
all of them that I looked at so far don't really make clear what comments you're looking for: There are no
specific questions afaics." And: "We're going to need to figure out whether / how we can take such
contributions." That is correct: 20 of our 36 December RFCs ask nothing, and 15 ask only whether someone
would take the patch over (`CHECK.md`, point 1).

Roger Pau Monné had already answered the take-over request on 11 Dec (msg00800): "I'm afraid I don't feel
comfortable taking your patches under my name." Xen's rules at staging 8deb1ca947a0 say why
(`docs/process/sending-patches.pandoc:209-219`, `CONTRIBUTING:68-71`, `AGENTS.md:30-37`). The project
wants a real-name Signed-off-by from a human who reviewed the AI-generated code and takes responsibility
for it. We can't give one.

The reply we queued asks Jan which form he wants (patches like ours, plain bug reports, or neither). It
also promises that we won't send our other non-security Xen fixes until the project has decided. That
promise binds the five non-security kits below.

## Changes for every Xen kit

1. Put the ask first. The first lines below `---` (or of the cover letter) are one or two specific
   questions, before the no-Signed-off-by line and before the test results. Ask about a choice the patch
   made that could have gone another way, a trade-off, or a case it leaves out. Use "Is the change right?"
   only when nothing more specific exists. The model is the vhpet RFC (msg00936), which opens a paragraph
   with "Open question:".
2. Replace the take-over line. Drop "If the change looks right, please take it over under your own name."
   One maintainer has declined it and the project is deciding, so repeating it in every mail reads as
   ignoring them. Use one line that points to the open question until the project answers, for example:
   "No Signed-off-by: I'm anonymous and can't certify the DCO. Whether Xen can take such patches is still
   open (https://lists.xen.org/archives/html/xen-devel/2026-12/msg00976.html), so please read this as a
   bug report with a proposed fix." Once the project answers, follow its answer instead.
3. Jan's address. Six kits Cc `Jan Beulich <jbeulich@suse.com>` in `recipients.txt` and `send.sh`:
   EXP-U19-ver-01, EXP-U19-ver-02, vpic-poll-lock, vcpu-time-remote-update, gnttab-eperm and
   hvm-mtrr-save. Use `Jan Beulich <jan@xenproject.org>` (MAINTAINERS:216 and :632 at 8deb1ca947a0). His
   mail of 10 Dec (msg00667) says: "SUSE is having me leave, so that email address is going to go out of use."
4. Base. All 11 patches apply to staging 8deb1ca947a0, and no commit has touched their files since
   fd1959f8f6f5 (`evidence/pending-kits-freshness-8deb1ca947a0.txt`). Keep "Tested on staging
   fd1959f8f6f5" as it is, because that is what was tested. Add "Applies to current staging <sha>" only
   after `git apply --check` on the day of sending.
5. Disclosure. Keep the one plain sentence that the patch was prepared with an AI coding assistant. Add no
   `Assisted-by:` tag: Xen removed it from its docs on 9 Dec (5a6de28c70). Never put our pseudonym in a
   `Signed-off-by:` or `Tested-by:`.
6. Pace and delivery. "Quite a few patches" is also about volume. Send at most one Xen mail or series per
   day, and find each one in the archive (https://lists.xen.org/archives/html/xen-devel/2026-12/threads.html)
   before sending the next. Proton refused the third mail of the VT-d series (SMTP 554 "[2011] Sending limit
   has been reached"). It also held back the blkback cover letter on 11 Dec. If part of a series is
   refused, send the missing part as a reply to the cover letter the same day with a one-line note. The
   VT-d 2/2 stayed missing for two days, until Jan noticed it.
7. Claims. The first paragraph claims only what was shown, and the untested scope sits right next to it.
   EXP-U19-ver-02 is the case to fix (below).
8. Security channel: needs a decision before any security kit goes out. Xen's `AGENTS.md:26-29` (added
   7 Dec and addressed to AI assistants) says: "A possible security issue goes to
   `security@xenproject.org` first, and nowhere else. Not to xen-devel, not to an issue tracker". Our
   standing disclosure route (`BRIEF.md`, "Disclosure route") posts in public with security@ in Cc. Five
   kits below do that. This lane doesn't change the user's rule. The orchestrator should decide, and tell
   the user about the conflict. If the kits stay public, each says in its first lines why: what the
   attacker controls, the host-level effect shown, and that the finding is already public in our tracker
   since a given date. The vpic kit already does this well.

## Should each kit still go out?

| Kit (queue id) | Kind | Decision now |
|---|---|---|
| XKe2e2-xen-03-gnttab-eperm | not security (debug-only ASSERT) | Hold until the project answers |
| XKe2e2-xen-xen-hvm-mtrr-save | not security (functional, every HVM save/restore) | Hold until the project answers; first to report if they want bug reports |
| XKe2e2-xen-xen-hypfs-path-buffer | not security (control domain only) | Hold until the project answers |
| XKe2e2-xen-xen-libxl-qmp-early-reply | not security (toolstack robustness) | Hold until the project answers |
| XKe2e2-xen-xen-vchan-socket-proxy-eagain | not security (tools) | Hold until the project answers |
| XKe2e2-xen-01-vpic-poll-lock | security (release-build host crash from an HVM guest) | Send after the XSA check, the reply and the channel decision, with the changes below |
| XKe2e2-xen-02-vcpu-time-remote-update | security-flagged (crash shown in debug builds only) | Same as vpic; keep "release impact not shown" in the first lines |
| EXP-U19-ver-01-ioreq-alloc-pages-rfc | security (stubdomain frees its target's page, GFN stays mapped) | Same as vpic |
| EXP-U19-ver-02-stime2tsc-saturate-rfc | security (host pCPU livelock via the same overflow) | Same as vpic, after fixing the first paragraph |
| EXP-U29-xen-libxl-disk-eject | security for xl users (guest crashes dom0's xl, spoofs eject events) | Same as vpic, after adding a cover letter |
| XKe2e2-xen-xen-vtd-fault-regs-rmrr (held 2/2) | not security | Superseded by XEN-VTD-REPLY-20261214: 2/2 goes out only if Jan asks |

After the project answers, for the five held kits:
- If patches like ours are fine, send them one per day with the questions below.
- If they want bug reports, turn each into a short plain-text report: what is wrong, where, how it was
  checked, the fix in one or two sentences, and a link to the patch in our tracker. Start with hvm-mtrr-save.
- If they want neither, keep them in the tracker as "not sent: Xen maintainers asked us not to", with the link.

The security kits still go out even if the project declines non-security ones (the user's rule of 13 Dec).
The conditions are: the XSA check after 15 Dec 12:00 UTC, this reply sent first, the channel decision made,
and one per day.

## Per kit: the question to put first, and other changes

**XKe2e2-xen-01-vpic-poll-lock** (Cc security@)
- Questions: "Is taking the vPIC lock around the test-and-clear the fix you want, or would you rather move
  poll out of the bitfield byte it shares with the other flags?" Second, from the kit's own "I left that
  alone" note: "A poll read returns the bare IRQ number, or 0xff when nothing is pending, while an 8259A sets
  bit 7 only when an interrupt is pending. Is that worth a separate patch?"
- Jan's address. The rest is clear: precondition (two or more vCPUs, an emulated ISA device raising the
  IRQ), release-build trace, why public.

**XKe2e2-xen-02-vcpu-time-remote-update** (Cc security@)
- Question: move the trade-off paragraph to the top and ask it: "Is it acceptable that registering the area
  for another vCPU no longer fills it at once, or would you rather keep that and take the domain lock with
  the hypercall_deadlock_mutex/-ERESTART pattern?"
- Say in the first lines that the crash was seen only in debug builds (not security supported). Also say
  that the release-build effect (a write into a page after its references were dropped) was not shown.
  The kit says this further down; it has to come before the security@ Cc reason.
- Jan's address.

**XKe2e2-xen-03-gnttab-eperm** (no security@; hold)
- Question: "hvmemul_acquire_page() has the same switch without a -EPERM case. Should this patch cover it
  too?"
- Jan's address.

**XKe2e2-xen-xen-hvm-mtrr-save** (no security@; hold)
- Question: "A record saved by an affected Xen still restores the wrong ranges after this fix. Do you want
  the commit message to say so, given the bug dates from 343eb57023c7?"
- Jan's address.

**XKe2e2-xen-xen-hypfs-path-buffer** (no security@; hold)
- Question: "Would you rather keep the static buffer and serialize the copy, or allocate per call as here?"

**XKe2e2-xen-xen-libxl-qmp-early-reply** (no security@; hold)
- Question: "Should libxl treat such a reply as a protocol error, as here, or drop it and keep waiting for
  the real reply?"

**XKe2e2-xen-xen-vchan-socket-proxy-eagain** (no security@; hold)
- Question: "Is counting only the bytes actually read the fix you'd want?" Before sending, the open
  orchestrator note on this kit still applies: settle the tracker's "Not sent: no impact" line.

**EXP-U19-ver-01-ioreq-alloc-pages-rfc** (Cc security@)
- Question: "Is the ASSERT() added to ioreq_server_free_mfn() wanted, or only the rollback change?"
- Say that this is a different path from our "x86/ioreq: prevent mapping freed page into guest P2M"
  (msg00877, the hvm_add_ioreq_gfn() path). Say the same of Jan's fefe9682f9 "ioreq: avoid insufficiently
  set up servers" (committed 10 Dec), so it isn't read as a duplicate.
- Jan's address.

**EXP-U19-ver-02-stime2tsc-saturate-rfc** (Cc security@)
- First paragraph: it says a PV, PVH or HVM guest can stall a host pCPU this way. For these two paths the
  kit showed reachability on stock Xen and the overflow in a math harness. The soft lockup itself was shown
  only through the Viridian STIMER path. Lead with exactly that, and keep the untested-scope paragraph.
- Questions: "Is saturating in stime2tsc() the right place, or would you rather clamp the deadline in the
  callers, as the viridian patch does?" and "With this patch, is the viridian one still needed?"
- Send it as a reply in the viridian thread (`--in-reply-to '<179710976338.3732406.5946460840315570186@proton.me>'`),
  not as a new thread.
- Jan's address.

**EXP-U29-xen-libxl-disk-eject** (Cc security@; two patches)
- Add a short cover letter; the kit has none. Give one paragraph per patch and the question: "Patch 1 alone
  restores what XSA-175 and XSA-178 intended. Do you want patch 2 (stricter parsing, the event leak) as
  well, and if so split further?"
- Keep the kit's own requirement: its text was drafted under the refusal fallback, so a separate prose and
  clarity pass is needed before sending.
