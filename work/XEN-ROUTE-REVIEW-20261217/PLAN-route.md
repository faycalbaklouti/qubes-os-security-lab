# Route change of mail-09: plan (lane XEN-ROUTE-REVIEW-20261217, 17 Dec 2026)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5), this lane.

Problem. The queued mail-09 report still goes to xen-devel with security@xenproject.org and five maintainers in Cc. The decision of 17 Dec 01:45 UTC (user, verbatim: "you can send to security but remind that there is no embargo and repo is public") sends each Xen security report to security@xenproject.org alone and asks for a note near the top: no embargo, and the finding, its proof and the tracker are already public, with the proof page link. Only the To/Cc headers and one or two sentences may change after the last prose round (COUNCIL/EXP-U39-XEN-FABLE-mail-09 round 10).

Options for the two sentences:
- A. The sibling wording, right after the proof link: "There is no embargo. My whole tracker repository on GitHub is already public, including this finding and the proof page above." Mail-02 and mail-08 of the same series carry exactly this paragraph at the same place. The link already sits near the top, after the third paragraph. Cost: it overlaps a little with the sentence before the link ("The reproducer and test logs are public in my tracker:").
- B. Fold the note into the sentence before the link ("There is no embargo. The finding, the reproducer and the test logs are already public in my tracker on GitHub:"). No overlap, but it rewrites a sentence that round 10 judged and makes 09 read differently from 02 and 08.
- C. The XEN-KITS form of 16 Dec ("The finding has been public in my GitHub repository since 16 December. I'm not asking for an embargo."). The finding went public with tracker commit 56dd9748f on 16 Dec 13:01 UTC. But "not asking for" isn't the user's "there is no embargo", and the wording would differ from the two sibling reports.

Maintainers' preference: rule 1 of Xen's AGENTS.md settles the route (security@xenproject.org first, nowhere else). No Xen maintainer has said anything about the wording. The three U39 reports go to the same team from the same sender, so the same words in the same place avoid the question of why one differs.

Choice: A. No plan round: the decision fixes what the sentences say and A copies wording that is itself under review in this lane (mail-02 and mail-08 route rounds), so a plan round would decide nothing. The full text gets its own round (council item EXP-U39-XEN-FABLE-mail-09-route).
