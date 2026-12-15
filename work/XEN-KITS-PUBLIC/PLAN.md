# PLAN: five patchless Xen bug reports (item XEN-KITS-PLAN)

Author: Claude Opus 5.5, 2026-12-15. Inputs: VERDICTS.md (same folder), Xen `AGENTS.md` and `SUPPORT.md` at
staging `3ddf525d3708`, the Xen security policy page, Stefano Stabellini's answer on xen-devel (msg01088).

## Problem

Five held kits are security issues, or possible ones, under Xen's own triage rules (VERDICTS.md): vPIC poll race
(host crash), stime2tsc wrap (host CPU livelock), ioreq page freed while mapped (compromised stub domain),
remote time-area write after unmap (debug-build crash), libxl eject path (regression of the XSA-175 fix). Xen
can't take patches without a real person's Signed-off-by (msg01088), so each becomes a bug report without a patch.

## D1. Route (the decision that needs the council)

- A (brief): To xen-devel, Cc security@xenproject.org and the `get_maintainer.pl` recipients. For: public at once,
  maintainers see it, matches our 12 Dec practice (Viridian RFC, msg00923). Against: Xen's `AGENTS.md`, written
  for AI assistants on 7 Dec, says "A possible security issue goes to `security@xenproject.org` first, and nowhere
  else. Not to xen-devel" (lines 26-29) and "No mail to xen-devel or any other list" (line 269); Jan Beulich
  already raised our volume ("You have sent quite a few patches", msg00976).
- B: To security@xenproject.org alone. The first lines say the finding and its proof are public in our tracker
  since a given date, so there is nothing to embargo, and that the team may post or forward it as it likes. For:
  Xen's documented process (`AGENTS.md` section 5; policy page: report "by email to security (at) xenproject (dot)
  org"; embargo only "If the vulnerability is not already public"), the user's own second option ("specify in
  security ml that it's public info"), no extra xen-devel volume. Against: no public thread until the team acts;
  the stime2tsc report can't sit in the public Viridian thread and links it instead.
- C: B for the three possible-security reports, A for the two shown host-level ones. Mixed rules for one sender.
- Maintainers' preference: B, by `AGENTS.md` lines 26-29 and 257-288 and the policy page. Plan: B. The body is
  the same under A; only the header block and the sentence about where it goes change, so the judge or the
  owner can switch with one council round.

## D2. Form

- One plain-text mail per bug, no patch, no diff, no quoted code; identifiers only where the reader must find them.
- Order of content, from `AGENTS.md` 5.4 and our rules: security grounds first (attacker and control, boundary,
  precondition, what was shown and on which tree), then where (file, function, introducing commit, releases),
  then the reproducer (the XTF test and its decisive output), then what a fix has to do in words, then one
  sentence on what was not shown, then the proof link and the public/no-embargo sentence.
- Subject: `[BUG] <component>: <effect>` as xen-devel bug reports do ("[BUG] x86/mce: host panic ...", Dec index).
- No Signed-off-by question at all (no patch). Where a prototype was tested, the fix paragraph gives its result
  in one sentence ("with the bit cleared under the lock, the same test ran 1,000,000 iterations"); the change is
  neither offered nor linked.
- Disclosure: one `Models used:` line (from the lane records) and `Written with AI assistance.` last.
- Alternatives considered: one mail for all five (rejected: separate triage per bug, `AGENTS.md` 5.4 is per
  defect); a cover letter (rejected: the bugs are independent).

## D3. Claims

- Each report claims only what was shown, with the tree and the build type. A worse outcome that wasn't shown is
  "can't be ruled out" (the XSA wording), never "can". vcpu-time and libxl-eject say in their first lines that the
  shown effect is limited (debug build; the guest's own `xl` monitor).
- Every run was nested under KVM; the reports say so once.

## D4. Proof

- New proof folder `proof-for-publish/xenproject__xen__kits-2026-12-15/` (README, wave logs, test sources) for the
  runs on `e1b61f9f54f7`. The mails link it at `blob/main/...` because its commit hash is known only after
  publication. It holds logs and test sources, no diff. Earlier tracker proofs are linked at their log files by
  existing permalinks, not at READMEs that list patch files, so that no mail points a reader to a patch.

## D5. Order and pacing

vpic, stime2tsc, ioreq, vcpu-time, libxl-eject; one at a time, the next after the previous left the outbox. No
fixed delay (user, 14 Dec: "no need for arbitrary delays like 24h for anything").

## D6. What stays out

The five non-security kits (VERDICTS.md) stay held. No Matrix post, no tracker edits by this lane.

## Decision after council round 1 (2026-12-15)

All three valid critics (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon) chose B; answers in
`COUNCIL/XEN-KITS-PLAN/round-1/RESPONSES.md`. Changes against the plan above: the public notice is the paragraph
right after the effect, with each report's own publication date and commit; the new folder is linked through the
judge queue's `TRACKER_SHA` token (replaced with the publishing commit before sending), never `blob/main`; each
mail carries a file:line path block at `3ddf525d3708`, the architecture and what was run versus read; subjects
drop `[BUG]`; the fix paragraph states the invariant first; the queue notes carry the send gates (XSA list on the
day, `refused={}` and the Sent folder before the next mail, Proton 554 handling).
