You are a strict, independent reviewer for QubesOS/qubes-core-admin. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 5. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/revised-pr-1024.patch
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/round-1-RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/round-2-RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/round-3-RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/pr-1024-current.patch
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/TREE.txt
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/unit-arms.txt
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/lab-results.txt
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/sigpipe_probe.out
- context: /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/TRACKER-NOTE.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/qubes-core-admin.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 4 asked this same question on this same tree and ended with no valid critique: every critic session returned an empty answer during a provider outage on 14 Dec (22:00 to 22:20 UTC), so this round is its rerun. This is the final tree of the revision of our open pull request https://github.com/QubesOS/qubes-core-admin/pull/1024: the patch file is exactly what would replace the PR's current head with one force-push (diff and commit messages, two commits). TREE.txt in the context gives the tree hash of the revised branch; review that tree. Checkouts you can read: /srv/lanes/RESUBMIT-CODE-core-admin-w2c/src/wt/base (the PR's base, d6f47cb4), /srv/lanes/RESUBMIT-CODE-core-admin-w2c/src/wt/pr-1024 (the PR's current head), /srv/lanes/RESUBMIT-CODE-core-admin-w2c/src/wt/new-1024 (the revised branch), /srv/lanes/RESUBMIT-CODE-core-admin-w2c/src/wt/main (upstream main today). The context files give the plan, the author's answers to the earlier rounds and the test and lab results. Round 3 (patch) had two blocking points, both from one critic: a check-then-wait gap in the second commit, and a test that passed although the backup hung. round-3-RESPONSES.md has the answers. After round 3 the second commit changed form (the put of the error marker now runs in a task that the function's existing helper _cancel_on_error() cancels when the sender fails) and the test helper run_backup() changed, so this round is the first review of that code: check it for correctness as well as for shape. lab-results.txt has the runs of the packages built from this tree, unit-arms.txt the unit arms, sigpipe_probe.out the probe that the answer to G1 cites, TRACKER-NOTE.md what stays outside the PR. Two critics of round 3 preferred a two-line check (if not send_task.done()) for the second commit; if you still find that the better form after reading the answer to G1 and the L2 result, say so under BLOCKING and name the lines to remove. The code of both commits was written by Claude Fable 5.2 (the commit on the PR was Claude Opus 5.5's), so Anthropic is the family that wrote this code. If you find a round-3 point that is not resolved, list it under BLOCKING.

You may only remove: add no code and propose no new branch. A maintainer's preference counts only with a link to their comment or merged code. Answer in writing:
1. In one sentence, the smallest change that fixes the reported symptom. Does the diff do only that?
2. Which function owns the state? List every place in the diff that computes, filters or schedules the same thing, with file and line.
3. Which existing helper, constant or test fixture in the repository already does part of this? Name what you searched.
4. Which hunks, branches and tests would you delete? Which tests exercise a guard instead of a behaviour?
5. What changes beyond the bug: operators, defaults, public behaviour, existing tests?

Then answer with exactly these sections:
BLOCKING:
- <hunk, branch or test to delete or shrink, with file and line> | <why, with the evidence> | <what remains>
(write "BLOCKING: none" if nothing should go)
NON-BLOCKING:
- <point> | <change>
CHOICE: n/a
VERDICT: <ship | shrink>

Be concrete. Don't praise, don't restate the artifact, and don't rewrite it beyond short replacement lines.
