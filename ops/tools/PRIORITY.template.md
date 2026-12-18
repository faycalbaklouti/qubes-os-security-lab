TASK: Decide the `[kind:priority]` tag that {TARGET} and every issue or PR that shares its tag (the PRs that fix it, or the issue it fixes) should carry, as the skeptical priority judge AGENTS.md rule 7b describes. This is executable work, not a context handoff.

WHY: a pre-judge of our rework of {TARGET} (item {ITEM} in JUDGE-QUEUE on the lab host) raised the tag question for the orchestrator:

> {REASON}

Kind and priority are set by a judge who wrote none of the texts, and an issue and its fix PRs share one tag.

INPUTS (read anonymously; lab host `ssh aws`, R = /srv/qubes-lab/runs/completion-20261212):
- The live issue and PRs: title, body, labels, every comment and review; the proof pages they link.
- The rework drafts: the item's files in R/JUDGE-QUEUE/items/{ITEM}.json and its lane folder.
- AGENTS.md rule 7b (in your context): kind follows demonstrated impact under the project's threat model, by the four grounds (who the attacker is and what they control, which boundary is crossed, the precondition and how common it is, what was shown); support status, rarity and opt-in setups lower the priority, never the kind; never claim critical or blocker; never tag below a maintainer's security label without a stated reason. On QubesOS/qubes-issues the tag decides the template: every `:low` report except `feat` goes in through the Minor bug report template (`P: minor`), so give `:low` whenever the four grounds and how common the precondition is support it (user, 18 Dec, after marmarek moved 20 of our low-tagged reports from `P: default` to `P: minor` by hand).

DELIVERABLE: R/{NAME}/VERDICT.md with the first line exactly `tag: [<kind>:<priority>]`, a second line `covers: <owner/repo#N, ...>` naming every issue and PR that carries the tag, then at most ten plain lines: the four grounds as shown, how common the precondition is, and why this priority and not the next one up or down. Then a one-line STATUS (`done`) written last.
CONSTRAINTS: no GitHub credentials: never post, edit or comment; don't start subagents; never post on Matrix; don't write exploit steps.
STOP WHEN: VERDICT.md and STATUS exist. Print `WORKING: {NAME} - <phase>` before long passes.
