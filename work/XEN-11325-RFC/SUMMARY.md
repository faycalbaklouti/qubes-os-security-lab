# XEN-11325-RFC: tell the Xen Security Team that the ioreq P2M bug is public

## Outcome

The bug is already public on xen-devel: our "[RFC PATCH] x86/ioreq: prevent mapping freed page into
guest P2M" went to the list on 11 Dec 2026 (msg00877). So, as brief step 1 says, nothing new goes to
xen-devel. Since Stefano Stabellini's answer of 15 Dec, no patch goes to any Xen Project list either.
What was prepared instead (brief step 4) is a three-sentence reply in our private thread with
security@xenproject.org. It says the bug is public and that no embargo is asked, gives the two public
links and carries no patch. Queue item: JUDGE-QUEUE/items/XEN-11325-RFC.json (kind mail, not_before
15 Dec 13:00 UTC). Nothing was sent, posted or published.

Files in this lane dir: mail.txt (the text judged in council round 3; its Subject is a placeholder the
judge replaces with the 10 Dec mail's subject), mail-body.txt (the body as sent), send-command.txt (the
judge's checks and the hsend.py command), PLAN.md, NOTES.md (the source of every fact), CONTEXT.md,
RESPONSES-round-*.md, council-r*.log, ctx-*.txt (what the critics read as context), make_item.py
(builds the queue item).

## Duplicates found

- xen-devel: msg00877, "[RFC PATCH] x86/ioreq: prevent mapping freed page into guest P2M", sent
  11 Dec 2026 20:45:57 UTC, archived 12 Dec, Message-ID
  <179702194587.2145632.16535361742872397876@proton.me>,
  https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00877.html . Cc eight maintainers,
  not security@xenproject.org. No follow-up up to msg01143 (15 Dec 10:22 UTC). lore.kernel.org
  returned a page without thread content on 14 Dec, so only the lists.xenproject.org archive was
  searched.
- Private reports to security@xenproject.org on 2 Dec 14:08:14 UTC and 10 Dec 03:21:11 UTC
  (F-mail-ledger), no reply recorded. Their sent text is only in the Sent folder. The 9 Dec draft
  behind the second one says "Public status (no embargo requested)", so the note may repeat what the
  10 Dec mail said. send-command.txt step 3 holds the item in that case, which is the expected outcome.
- QubesOS/qubes-issues#11325 (ours, open, no comments), QubesOS/qubes-vmm-xen#227 (closed by marmarek:
  "we will apply the official patch when available") and #228 (accidental duplicate, closed): nothing
  to do there.
- JUDGE-QUEUE items, claimed, done and held, and the tracker's docs/submissions.md: nothing covers this
  note. Related, not duplicates: EXP-U19-ver-01 (another ioreq path, held) and MAIL-STEFANO-XEN (our
  reply to Stefano, held for a rewrite; it says we won't resend the RFC patches already on xen-devel).
- xen.git staging and master are 3ddf525d3708 (15 Dec): not fixed. No commit since 8deb1ca947a0
  touches the ioreq, P2M, memory or dm files.

## What was tested, on which tree

Nothing new was built or booted, and no lab was started. The note claims nothing that needs a run,
and brief step 1 took steps 2 and 3 (patch and RFC mail) off the table. The bug path was checked on
xen.git staging 8deb1ca947a0 by code reading (14 Dec) and on 3ddf525d3708 by commit history (15 Dec).
The live traces come from earlier lanes on Qubes OS 4.3.2 with Xen 4.19.6. Trace 23 is the run before
the fix: sys-usb read and wrote a marker in sys-net's memory through the freed page, and the dom0 step
was lab-assisted. Trace 33 is Xen 4.19.6 with the earlier fix: no stale mapping. The note makes no
claim about staging.

## Security grounds (for the judge)

Attacker: code in a device-model stub domain (sys-net-dm or sys-usb-dm in Qubes OS), that is a guest
that first took over its QEMU. Controls: the DMOP ioreq-server calls for its target HVM and
XENMEM_decrease_reservation on the target's legacy ioreq GFN. Boundary: Xen's page ownership. A host
page Xen has freed stays mapped read/write in the target's P2M and IOMMU tables, so the target reaches
whichever domain gets the frame next. Precondition: an HVM with a stub domain, the Qubes OS default for
sys-net and sys-usb; getting code into the stub domain was not part of the test. Shown: traces 23 and
33 as above. Xen's AGENTS.md (section 5.1 at 8deb1ca947a0) counts a trigger that needs a stub domain's
privileges over its target as an ordinary public bug, while the Qubes OS issue carries [sec:high]. The
note takes no position on that.

## Models per step (from the transcripts, model of each assistant message)

| Step | Model |
|---|---|
| Duplicate search, xen-devel and Sent records, staging code reading (14 Dec) | Claude Fable 5.2 (a few turns on the ai-gateway-anthropic route), then Claude Opus 5.5 after Fable declined a turn |
| First plan, first mail text, first send instructions (14 Dec) | Claude Opus 5.5 |
| Re-checks, rewritten plan, final mail text, send instructions, round-3 answers (15 Dec, until 10:09 UTC) | Claude Fable 5.2 (anthropic and ai-gateway-anthropic routes) |
| Last re-check, council record completion, queue item, this summary (15 Dec from 10:16 UTC) | Claude Opus 5.5 (anthropic, then ai-gateway-anthropic after a provider error); the writer gate had moved the lane off Fable 5.2 |
| Upstream state input XEN-11325-CHECK/ANSWER.md (read; its key points were re-checked here) | Gemini 4 Neon, in that other lane |
| Critique | round 1 (plan): GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2; round 2 (mail): GPT 6.3 Astra and Gemini 4 Neon (Claude Fable 5.2 and Gemini 4 Carbon failed or refused); round 3 (mail): GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 |

The write calls in the transcripts agree: on 14 Dec (attempt-1) every version of PLAN.md, mail.txt and
send-command.txt was written by Claude Opus 5.5. Attempts 2 to 4 hold only Fable 5.2 turns that ended
in provider errors and wrote no file. On 15 Dec (attempt-5) Claude Fable 5.2 wrote the final mail.txt,
mail-body.txt, PLAN.md, send-command.txt and RESPONSES-round-3.md. This session ran only on Opus 5.5 and
left mail.txt unchanged. No Gemini model wrote any text or file in this lane.

The disclosure line in mail.txt matches this record: fact check by Claude Fable 5.2 and Claude Opus
5.5, text by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude
Opus 5.5 (the critics of the last round). For the second-family check: the final text is Fable's, and
GPT 6.3 Astra and Gemini 4 Neon are the two other families. Opus 5.5 is in Fable's family and wrote the
first text.

## Council and style check

The council record is in COUNCIL/XEN-11325-RFC/ on the lab host (also /srv/lanes/council/XEN-11325-RFC
on aws2). Round 1 (plan) was blocking and is answered, and so is round 2 (mail). Round 3 (mail) says
RESULT: clean (3 valid critiques, 0 blocking points); round-3/RESPONSES.md answers it without a change
to mail.txt. round-1-attempt1 and round-3-attempt1 stopped incomplete and are kept with ABORTED.md and
their answers. mail.txt is the round-3 artifact byte for byte (sha256
f11cf9365e7788f23d24dc05d4a0f81424de0f0a6aa5b1c6972930412ced0681). send-command.txt and PLAN.md were
context in every round. After round 3 they changed only to add the holds the critics asked for, so no
fourth round was run.

style-check --kind mail --repo xen-project/xen, 15 Dec 10:25 UTC: mail.txt 0 failures, 0 warnings;
mail-body.txt with --all-linguistics 0 failures, 0 warnings. There is no WARN to answer. The checker
reports 100 visible words with the header block and 85 for the body, as information only.

## not_before

The item sets not_before 2026-12-15T13:00:00Z, not empty as the brief says, because of a real
dependency rather than a fixed wait. XSA-533, XSA-534 and XSA-536 to XSA-541 are embargoed until 12:00
UTC that day and their content is unknown. If one of them covers this bug, the note isn't needed
(send-command.txt step 0).

## Not done, and why

- No patch, build or nested-lab run on staging: the fix is already on xen-devel (brief step 1), and
  since Stefano Stabellini's answer of 15 Dec nothing we send to a Xen Project list carries a patch.
- No patchless bug report on xen-devel: msg00877 already describes the bug there, and the brief says
  not to post it again. Council rounds 1 to 3 weighed that option and rejected it.
- No proof-for-publish folder: the note links two pages that are already public
  (QubesOS/qubes-issues#11325 and msg00877).
- The Message-IDs and exact subjects of the 2 and 10 Dec mails are not on the lab host. The judge
  takes them from the Sent folder (send-command.txt steps 1 and 5).
