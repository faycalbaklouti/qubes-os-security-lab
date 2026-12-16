# Plan round 2 responses (body round after the pre-judge hold), author Claude Opus 5.5

BLOCKING
1. Lead opens with a setting and joins two effects. Accepted. The lead is now two sentences, the actor first and the setting inside the main clause: "The unprivileged user on Whonix-Workstation can make root rewrite IP addresses in a root-owned file at boot, when that file contains one of the addresses being replaced. A FIFO in place of the same config files makes the boot service hang, and boot doesn't finish." The "when that file contains" clause keeps the effect within what was shown (T7). "doesn't finish" matches the observed `wait rc=124` of `is-system-running --wait` after 240 s, which the master fold shows. FACTS.md updated.
2. One combined trace fold. Accepted: this was the round-1 plan decision and the round-1 body dropped it. The body now has the bold Testing and verification fold, then one plain fold per run (master, this branch, revert, normal use, container edge cases), each with its command and only the decisive output lines from the logs; full logs stay on the proof page (user, 15 Dec: "Decisive lines only"). FACTS.md carries the exact lines; the commands are shortened forms of the logged ones, said so in FACTS.md, with the output lines verbatim.
3. The Whonix preference lacks evidence. Accepted, and the claim was also wrong: the repository has exactly three merged PRs (GitHub search `is:pr is:merged`, read 16 Dec 09:1xZ): #1 (marmarek, merged Jun 2023), #2 (DanWin, Sep 2025) and #5 (Nurmagoz, Jan 2026), all by contributors, merged by the Whonix maintainer. The examples text/ex1-3.md are their bodies: one empty, one with a one-line description, one with three short sentences plus links. So the evidence is "PRs this maintainer merges have short bodies", not "maintainers write short bodies". The API was rate-limited, so the mapping of each example file to a PR number wasn't re-checked; PLAN.md says that. It supports one decision only: keep the visible part to a few short paragraphs. The design choice B is my inference from the file's style (typed `open()` calls), not a maintainer request; PLAN.md already says no maintainer has commented.

NON-BLOCKING
- "AppVM" -> "app qube": accepted in FACTS.md.
- user-sysmaint-split sentence: accepted, now "With user-sysmaint-split, the `user` account has no administrative privileges", which is the definition of that mode, no prevalence estimate.
- Cause sentence with both paths, script named next: accepted in FACTS.md.
- Duplicate symlink sentence: accepted; FACTS.md marks the behaviour change "say once" with the critic's parent-directory wording.
- "with no step checked by hand" -> "without manual verification": accepted.
- Code B, one commit, title, [bug:low], Fixes #10, tests: agreed, no change (tree 6efcc31f stays).
- Regenerate from facts, diff and examples, check D6 with the unchanged title before the cut round: agreed; that is the next step.

Choice: revised lead 1, text 2, code B. PLAN.md updated.
