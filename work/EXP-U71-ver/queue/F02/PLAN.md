# PLAN, revision 2: Xen security report "x86/fred: spec-ctrl=ibpb-entry leaves PV guests without any IBPB"

Author: Claude Opus 5.5 (writer lane EXP-U71-F02-MAIL-REV; the writer gate chose it, Fable 5.2 and 5.1 unavailable).
Revises EXP-U71-ver/queue/F02/PLAN.md after plan round 1 (GPT 6.3 Astra: 3 blocking points) and mail round 1
(cut-only, clean, 11 cuts). Evidence for every answer: EVIDENCE-code.md (code at staging 5ff7769) and EVIDENCE-route.md.

## Problem
With FRED, Xen runs none of the speculation actions it configures for entries from and exits to PV guests. With the
documented spec-ctrl=ibpb-entry, Xen also turns IBPB on context switch off, so PV guests get no IBPB at all. This was
measured on an emulated Intel CPU; for AMD, where FRED is on by default and security supported, it is read from code.

## Answers to the three blocking points of round 1
(a) The AMD consequence read as demonstrated. Accepted. The mail says the runs used an emulated Intel CPU, gives the
AMD case as an inference with its reason, and says AMD wasn't tested. The reason is checkable: the FRED entry and exit
code is the same for every vendor, the plain option sets IBPB-on-entry for PV, HVM and dom0 (spec_ctrl.c:247), and
lines 1138-1139 then turn IBPB on context switch off on any CPU that has IBPB. Same form as the ERETU report sent to
security@ on 17 Dec: "From reading the code, I expect the same path on AMD, but I haven't tested AMD."
(b) "AMD defaults lose nothing" beyond the evidence. Accepted; the code shows the old sentence was too broad. Without
BTC_NO, ibpb_calculations() selects IBPB-on-entry for PV and HVM guests by default (spec_ctrl.c:1079-1080), which also
turns IBPB on context switch off; Xen fills BTC_NO in itself only on family 19h (amd.c:1126-1134). The mail states the
default case as depending on CPUID bits not checked on real Zen 6 parts, both ways, as Xen's AGENTS.md 5.3 asks.
(c) Public proof and no embargo against private-first reporting. Partly accepted: the mail says exactly what is public
and since when (this proof page, since 17 Dec 03:40 UTC; the only other public mention is its line in the tracker's
proof index). The no-embargo sentence stays. The owner decided the route on 17 Dec ("you can send to security but
remind that there is no embargo and repo is public"), the page can't be made private again, and Xen's security policy
covers this case ("If the vulnerability is not already public, security@xenproject will negotiate with discoverer
regarding embargo date"). Telling the team the exact public state is what that process needs.

## Options for the text
Round 1 kept option B of the first plan (consequence first, then cause, defaults, versions, workaround, counts, fix
in words); the critic chose "B, revised". A (narrow AMD case only) and C (tracker note, no report) stay rejected.
B, revised. Keep B's structure, fix (a)-(c) in place, take the round-1 cuts that drop no required fact, put Xen
   versions before the Qubes OS scope, state each workaround with its evidence and limit, name the reviewer.
B2. Rewrite around "Xen reports PV protections that FRED doesn't run" (the critic's lead) and move the counts to the
   proof page. Shorter, but the first lines would no longer carry the security grounds (attacker, boundary,
   precondition, what was shown) that Xen's AGENTS.md 5.4 and our rules put first.
B3. B, revised, without the public-status paragraph. Rejected under (c).

## Maintainers' preference (evidence)
- Xen AGENTS.md 5.4 (staging 5ff7769): a one-line summary of defect and effect, who can trigger it, the code with file,
  function and line, impact and limits, versions and the introducing commit, and "what remains an assumption". So B,
  revised.
- Xen AGENTS.md 5.3: assumed hardware behaviour is stated as assumed (b).
- Xen security policy, already-public case (c); quoted in EVIDENCE-route.md.
- Stefano Stabellini, xen-devel 15 Dec (msg01088): reports without a patch. It says nothing about disclosure, so the
  public status rests on the owner's decision, not on that reply.
- Route (decision of 17 Dec 01:45Z, item EXP-U56-F01-WRITER-A2): To security@xenproject.org alone, no Cc.

## What goes where
Visible, in order: defect, attacker and what was shown (first paragraph); no-embargo paragraph with the exact public
state and the link; cause; why it is a security issue on AMD, and the AMD inference; the default case; Intel; affected
Xen versions and the introducing commits; Qubes OS scope in two sentences; workarounds with their limits; method and the
count table, IBPB rows first; boot log; untested scope; fix in words; one sentence that this is a different bug from
the ERETU report of 17 Dec; disclosure naming GPT 6.3 Astra as reviewer. Proof page only: scripts, test source, logs,
disassembly, per-step models. Left out as before: discovery story, the finder's refuted claims, the HVM NMI note.

## Decision
B, revised. Text: EXP-U71-ver/queue/F02/planned/xen-fred-ibpb-entry-mail.txt (the earlier bytes, sha256 8f39dc6d, are
kept as queue/F02/xen-fred-ibpb-entry-mail.v1-8f39dc6d.txt). Then a mail round on the result.
Round 2 (4 blocking points, all answered in round-2/RESPONSES.md): the default case names the build condition; the
proof README gets a corrected revision, and the mail links it through PROOF_URL; the public status gives the date only;
the boot-log sentence names the two matching lines; the subject stays untagged (the tag rule covers issues and PRs).
Round 3, the last of this item, is the result round, --kind mail, on the exact bytes. The README has its own round.
Result: round 3 clean (7 cuts applied and accepted, 7 unmatched cuts answered), and the planned mail is its cut text
byte for byte. README round 1 (item EXP-U71-ver-fred-pv-ibpb-entry-proof) clean, and the page is its cut text.
