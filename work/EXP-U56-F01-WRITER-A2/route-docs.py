import os
BT = chr(96)
L = "/srv/qubes-lab/runs/completion-20261212/EXP-U56-F01-WRITER-A2"
S = L + "/SUMMARY.md"
s = open(S, encoding="utf-8").read()
reps = [
 ("# EXP-U56-F01-WRITER-A2: patchless xen-devel report for the FRED ERETU event-data leak",
  "# EXP-U56-F01-WRITER-A2: patchless report to the Xen security team for the FRED ERETU event-data leak"),
 ("| Mail, patchless, with the " + BT + "PROOF_URL" + BT + " placeholder | EXP-U56-F01-WRITER-A2/planned/xen-fred-eretu-mail.txt | de38f03e9e148e43890a1dc26ad0363b4b38cdf2dc3a1ab2b9d95857469ddc6d |",
  "| Mail, patchless, to security@xenproject.org, with the proof page permalink | EXP-U56-F01-WRITER-A2/planned/xen-fred-eretu-mail.txt | 61b37e659247a39f482543e5b8cab1fce6080c615f05bc90dd586cc100db5d9e |"),
 ("To " + BT + "xen-devel@lists.xenproject.org" + BT + "; Cc " + BT + "security@xenproject.org" + BT + ", Jan Beulich, Andrew Cooper, Roger Pau Monn\u00e9, Teddy Astie (get_maintainer.pl for xen/arch/x86/traps.c) and Marek Marczykowski-G\u00f3recki.",
  "To " + BT + "security@xenproject.org" + BT + "; no Cc (orchestrator decision of 17 Dec 01:45Z: a Xen security report goes to the security team alone, as rule 1 of Xen's AGENTS.md asks)."),
 ("- Before sending: publish the proof folder, replace the single PROOF_URL line with the permalink of its README.md (the only allowed change to the text), and re-read xen-devel and the XSA list for this bug since 23:02Z.",
  "- Before sending: re-read xen-devel and the XSA list for a report or fix of this bug since the mail judge's check of 17 Dec 01:52-01:54Z. The proof page is published (tracker 30df593) and its permalink is in the mail."),
 ("- qubes-issues: a short Qubes OS R4.4 pointer issue only after the xen-devel archive link exists and the Xen team has answered (plan decision 7a).",
  "- qubes-issues: a short Qubes OS R4.4 pointer issue only after the Xen security team has answered (plan decision 7a; the report goes to security@xenproject.org alone, so there will be no xen-devel archive link)."),
]
for a, b in reps:
    assert s.count(a) == 1, a[:60]
    s = s.replace(a, b)
add = open(L + "/route-docs-summary.md", encoding="utf-8").read()
s = s.rstrip("\n") + "\n\n" + add
open(S + ".tmp", "w", encoding="utf-8").write(s); os.replace(S + ".tmp", S)
open(L + "/PLAN.md", "a", encoding="utf-8").write(open(L + "/route-docs-plan.md", encoding="utf-8").read())
open(L + "/NOTES.md", "a", encoding="utf-8").write(open(L + "/route-docs-notes.md", encoding="utf-8").read())
for p in ("summary", "plan", "notes"): os.remove(L + "/route-docs-" + p + ".md")
print("ok")
