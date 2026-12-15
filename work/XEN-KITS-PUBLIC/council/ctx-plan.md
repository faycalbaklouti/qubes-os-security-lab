# Context for the plan critique (XEN-KITS-PLAN round 1)

The lane prepares five bug reports to the Xen Project from an anonymous contributor (faycalbaklouti, a Proton
address). It can't sign off under the DCO, so Xen asked for bug reports without patches (Stefano Stabellini,
xen-devel 15 Dec, archive msg01088: Xen can't accept patches without a Signed-off-by from a real person; the
options are bug reports without a patch, ideally with a short description and a reproducer, or patches signed
off by a person).

The owner's rules that bind the plan: all findings are public in our tracker (no embargo); the owner wrote "send to
xen devel or specify in security ml that it's public info"; every claim is limited to what was shown; security
grounds come first; models are disclosed; no fixed waiting periods.

Xen's AGENTS.md (in xen.git since 7 Dec 2026, addressed to AI assistants) lines 26-29: "A possible security issue
goes to security@xenproject.org first, and nowhere else. Not to xen-devel, not to an issue tracker, not into a
commit message, not onto a public branch or CI pipeline." Line 269: "No mail to xen-devel or any other list".
Lines 286-288: "This applies even when you are not sure. The security team would rather see a report that turns
out to be an ordinary bug than read about a vulnerability on a public list."

Earlier lessons for these kits (after Jan Beulich's msg00976) are attached as ctx-lessons.md; they predate
Stefano's answer, so their patch-related points are superseded.

Please judge the route (D1) by what the Xen maintainers documented, and every other decision by the skills.
