# XEN-VTD-REPLY-20261214: reply to Jan Beulich on the VT-d RFC thread

Jan's general point is fair: our Xen RFCs never said what we wanted from the reader. The reply concedes
that, says the RFC tag only reflects that we can't give a Signed-off-by, and asks two specific questions.
It also explains that 2/2 was never sent (our mail provider's sending limit, not list moderation), and
promises to hold our non-security Xen fixes until Xen decides whether and how it can take such
contributions. Nothing was sent; the reply waits in the judge queue.

## What Jan said and what we found

| Jan's point | Verdict |
|---|---|
| Our RFCs ask no specific questions | Correct. 20 of our 36 December RFCs ask nothing, 15 ask only whether someone would take the patch over, and 1 (vhpet) asks a technical question |
| 2/2 isn't in his inbox or the archive; maybe moderation | Missing, yes. Proton refused it at SMTP time on 12 Dec (554 sending limit), and it was never re-sent |
| "We're going to need to figure out whether / how we can take such contributions." | Not a refusal, a pending decision. Xen requires a real-name Signed-off-by from a human who reviewed the AI code (`sending-patches.pandoc:209-219`), and Roger declined to take our patches under his name on 11 Dec |

Jan made no technical comment on either patch. Both were re-checked on staging `8deb1ca947a0`. They still
apply, and the code hasn't changed since our base. Patch 1's arithmetic and `Fixes: 80589800ae62` are right
(Jan wrote that commit). Patch 2's `Fixes: 7d621b2b1205` is defensible; the read-before-check order came
from `f800030ddb` and the index from `7d621b2b1205`. No v2 is warranted. Details with file:line citations
are in `CHECK.md`.

Maintainer signal: the RFCs aren't called unwelcome, but the project hasn't decided whether it can take
them. So the non-security Xen fixes should stay in our tracker until it answers. The reply says so.

## Queue item

`JUDGE-QUEUE/items/XEN-VTD-REPLY-20261214.json`, kind `mail-reply`, target Jan's message
`<c822ed52-ed27-4331-9a6f-3371bd00fd97@suse.com>` in the thread rooted at our 0/2, `not_before`
2026-12-14T14:00Z. It supersedes the held 2/2 plan in `held/XKe2e2-xen-xen-vtd-fault-regs-rmrr.md`.
2/2 itself is prepared in `followup-2of2/` and goes out only if a maintainer asks for it.

Duplicate check: no other queue item, lane file or ACTIONS.md line refers to Jan's message, and the archive
shows no reply from us in the thread. The 2/2 follow-up isn't a duplicate because 2/2 never reached the list.

## Lessons for the other Xen kits

`LESSONS-FOR-XEN-KITS.md` covers the 10 Xen RFC kits waiting for 15 Dec 13:00Z:
- Every kit should open with one or two specific questions; the lessons give each kit's question.
- Every kit should drop the "please take it over under your own name" line, Cc Jan at
  `jan@xenproject.org` instead of the departing suse address, and go out at most one per day.
- Hold the five non-security kits until Xen answers: gnttab-eperm, hvm-mtrr-save, hypfs-path-buffer,
  libxl-qmp-early-reply and vchan-socket-proxy-eagain.
- The five security kits can still go out after the XSA check and after this reply: vpic, vcpu-time, ioreq,
  stime2tsc and libxl-disk-eject. Two need text fixes first: stime2tsc's first paragraph claims more than
  was shown, and libxl-disk-eject has no cover letter.
- Orchestrator decision needed: Xen's new `AGENTS.md:26-29` says possible security issues go to
  security@xenproject.org first and nowhere else. That conflicts with our public route with security@ in
  Cc, which those five kits use.

## Files (lane dir on aws: /srv/qubes-lab/runs/completion-20261212/XEN-VTD-REPLY-20261214/)

- `reply/reply.txt`, `reply/headers.json`, `reply/recipients.txt`, `reply/hsend-command.txt`: the reply kit
- `followup-2of2/`: the unsent 2/2 with its condition, recipients and send command
- `CHECK.md`: each of Jan's points and each statement in the reply, with file:line at `8deb1ca947a0`
- `LESSONS-FOR-XEN-KITS.md`: per-kit changes and send-or-hold decisions
- `evidence/`: the cited staging lines, commit facts, archive excerpts, and freshness of the 11 pending patches
- `verify/`: quote and style check (20 quoted lines, 0 problems), the `hsend.py` dry-run builds of both mails
  (threading right, bodies identical), and the scripts used
- `queue-item-XEN-VTD-REPLY-20261214.json`: a copy of the queue manifest

## Verification and limits

- Verified: quotes are verbatim against the IMAP copy of Jan's mail. Both mails were built with the
  tracker's `hsend.py --dry-run` and parsed back. `git apply --check` of both VT-d patches and all 11 pending
  Xen patches passes on staging `8deb1ca947a0`.
- Not done: nothing was sent, posted or pushed; no Matrix post. No new test run was needed, because the reply
  makes no new test claim. No proof folder needs publishing: the reply contains no links, and the
  evidence files can go into the tracker with the done record if the judge wants them.
