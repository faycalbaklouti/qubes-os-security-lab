# XEN-11325-RFC lane notes

skills loaded: qubes-description-quality, qubes-submission-council, clear-human-communication, qubes-code-quality 2026-12-14T19:44Z (reloaded after the refusal fallback moved this turn to anthropic/claude-opus-5-5)

skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication, qubes-code-quality 2026-12-15T09:47Z (lane resumed on anthropic/claude-fable-5-2)
guide read: xen 2026-12-15T09:47Z (references/repos/xen.md; no code is written in this lane)

## Duplicate check (brief step 1), 14 Dec

- xen-devel: our "[RFC PATCH] x86/ioreq: prevent mapping freed page into guest P2M" is archived as
  https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00877.html (Message-ID
  <179702194587.2145632.16535361742872397876@proton.me>, sent 11 Dec 20:45:57 UTC). To xen-devel,
  Cc Jan Beulich, Andrew Cooper, Roger Pau Monne, Teddy Astie, Anthony PERARD, Michal Orzel, Julien
  Grall, Stefano Stabellini; no security@xenproject.org (archive page and
  master-completion-20261211/submitted-rfc-mails.json). The December thread index fetched 14 Dec
  ~19:35 UTC shows no reply. lore.kernel.org answered HTTP 200 with a 7 KB page and no thread
  content, so lore was not usable for the reply check.
- Sent records: F-mail-ledger (12 Dec 07:00 UTC) lists the RFC and the private reports of 2 Dec
  14:08:14 UTC and 10 Dec 03:21:11 UTC to security@xenproject.org, no reply. No later note about
  the public status: nothing in JUDGE-QUEUE items/claimed/done/held (only EXP-U19-ver-01, a
  different ioreq path), nothing in the tracker's ACTIONS.md.
- xen.git staging 8deb1ca947a0 (fetched 14 Dec ~19:35 UTC, no newer commit): not fixed. Read
  myself: ioreq_server_get_info() calls arch_ioreq_server_map_pages() without checking s->enabled;
  hvm_remove_ioreq_gfn() returns early for INVALID_GFN and removes without checking what the GFN
  maps; hvm_add_ioreq_gfn() re-adds page_to_mfn(iorp->page) unconditionally. No commit after
  8deb1ca947a0 touches ioreq.c, ioreq.h, p2m.c or memory.c. Evidence tier: code reading only.
- Result: already public on xen-devel, so per brief step 1 no new patch or RFC; brief step 4 applies.

## Thread IDs for the reply

The Message-IDs and full subjects of the 2 and 10 Dec mails are not on the lab host (searched the
tracker, F-mail-ledger, master-completion-20261211, perf2-mail-20261211, expansion-20261209,
full-tcb-proof-20261210, M-mail-forges for the subject and for Proton IDs of those minutes). The
judge takes them from the Sent folder on the workstation.

## Re-check on resume, 15 Dec (boot_id of this host e8ad5338-df7d-4ce8-b79d-67546ebeb636)

- Nothing was left running by the four earlier runs: no VM, lab dir or process for this lane on aws3
  or aws4, no council process on this host. Runs 2 to 4 produced no assistant turn (provider errors).
- xen-devel, 15 Dec 09:41 UTC: the December index holds 1141 messages, the last msg01140. msg00877
  has no follow-up (its archive page is unchanged at 14554 bytes and lists none; the index has no
  "Re:" for it). The only other subject with "ioreq" this month is Jan Beulich's "[PATCH] ioreq:
  avoid insufficiently set up servers" (msg00620, commit fefe9682f9), which is another bug.
- xen.git staging, 15 Dec 09:41 UTC: 3ddf525d3708 ("x86emul: VPACK{S,U}SDW permit broadcast",
  15 Dec 09:06 +0100). Seven commits after 8deb1ca947a0; none touches xen/common/ioreq.c,
  xen/arch/x86/hvm/ioreq.c, xen/include/xen/ioreq.h, xen/arch/x86/mm/p2m.c, xen/common/memory.c or
  xen/arch/x86/hvm/dm.c (git log with those paths prints nothing). Evidence tier: commit history
  on top of the 14 Dec code reading; nothing was built or booted.
- QubesOS/qubes-issues#11325 (snapshot of 15 Dec 07:54 UTC): open, no comment, created
  2026-12-02T13:53:37Z, title ends [sec:high].
- Queue and tracker: no item for #11325 or this bug in JUDGE-QUEUE items, claimed, done or held
  besides EXP-U19-ver-01 (another ioreq path, held as not security under Xen's policy);
  docs/submissions.md lists #11325 and the closed qubes-vmm-xen#227 and #228 only.
- What the security list was told: the mail ledger gives the subjects (2 Dec "Xen 4.19.6 / staging
  Ring -1 & Toolstack Vulnerabilities: ioreq P2M Host-Page UAF ...", 10 Dec "Re: Xen 4.19.6 /
  staging ... (ioreq)") and "no reply" for both. The tracker advisory says the 10 Dec mail went out
  "with no embargo requested", and the 9 Dec draft behind it has a paragraph "Public status (no
  embargo requested)" with the tracker and #11325 links. The four other reports sent to
  security@xenproject.org on 10 Dec carry "[PUBLIC]" in their subjects. The sent text itself is
  still only in the Sent folder, so the judge's mailbox check decides.
- New since 14 Dec: Stefano Stabellini answered on xen-devel (msg01088, 15 Dec 00:30 UTC) that Xen
  can't take patches without a person's Signed-off-by and welcomes "Bug reports without a patch,
  ideally with a short description and a reproducer". Our reply to him is its own queue item
  (MAIL-STEFANO-XEN, held for a rewrite); it says we won't resend the RFC patches already on
  xen-devel.
- Eight advisories (XSA-533, 534, 536 to 541) are embargoed until 15 Dec 12:00 UTC
  (XEN-11325-CHECK/ANSWER.md); whether one covers this bug can't be known before then.
- Threading: hydroxide's IMAP view shows a message's Message-ID but neither In-Reply-To nor
  References (JUDGE-QUEUE/done/XEN-VTD-REPLY-20261214.md), so send-command.txt step 5 no longer
  depends on reading the References of the 10 Dec mail.

## Last re-check, 15 Dec 10:22 UTC (same host, same boot_id)

skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-15T10:27Z (lane resumed at 10:16 UTC on anthropic/claude-opus-5-5 after the writer gate moved it off Fable 5.2, then on ai-gateway-anthropic/claude-opus-5-5 after a provider error; qubes-code-quality not reloaded because no code is written here)

- Nothing was left running: no VM, lab dir or process with this lane's name on aws3 or aws4, and on
  this host only the runner of this session.
- xen-devel: the December index holds 1144 messages, the last msg01143. The three new ones (msg01141
  Jan Beulich on x86emul PREFETCH, msg01142 Teddy Astie on the xcr0 reset value, msg01143 Andrew
  Cooper on the Linux runstate area) are about other code. The msg00877 page is byte for byte the
  one fetched at 09:41 UTC and lists no follow-up.
- xen.git: staging and master are both still 3ddf525d3708 (git ls-remote).
- QubesOS/qubes-issues#11325 (snapshot of 09:56 UTC): open, no comments, last update 14 Dec 04:37 UTC.
- mail.txt is the round-3 artifact byte for byte (sha256 f11cf936...). style-check --kind mail on
  mail.txt and on mail-body.txt (also with --all-linguistics): 0 failures, 0 warnings.
- Council record: round-3/RESPONSES.md was missing from the round folder and was copied from
  RESPONSES-round-3.md; the lab host copy of the record lacked every RESPONSES.md and both stopped
  attempts, so the whole record was synced there.
- The lab host lane dir held PLAN.md and send-command.txt as they were before the round-3 answers;
  it was synced to the current files before the queue item was built.
