TASK: Find the parts of {AREA} in the Qubes OS trusted computing base that no lane of this audit has reviewed line by line, and review them now. The user asked on 17 Dec: "find stuff from qubes os TCB that matters for security that wasnt checked and check it". The coverage map (/srv/qubes-lab/runs/completion-20261212/COVERAGE-GAPS-20261217/PLAN.md on aws) rates whole components, so a handler inside a "covered" component can still be unreviewed. Your job is to find those handlers and review them. Defensive audit only. This is executable work, not a context handoff.

SCOPE: {SCOPE}

WORK
1. Inventory. From the code, list every entry point in this scope that an untrusted qube can reach (also a compromised stub domain, net qube, USB qube or GUI domain where the scope names them): one row per handler, with the caller, the target, the input it takes, and file:line. Use the audited clones in /srv/qubes-lab/repos on aws (refreshed every 6 h) and check both main and release4.3. Read the default policy files and the code, not the documentation.
2. Evidence. For each row, find this audit's own evidence that the handler was reviewed line by line. Look in the lane records under /srv/qubes-lab/runs/completion-20261212/ (SUMMARY.md, findings, notes), the coverage map, and the tracker /srv/qubes-lab/tracker (advisories/, docs/audits/, proofs/). A mention, a list entry or a grep hit is not a review. Count a row as reviewed only where a record shows that the handler's code was read (file:line, a test or a trace), and name the lane and file you rely on.
3. Review every row without such evidence. Read the handler and everything it calls with attacker-controlled input, against the Qubes threat model: who the attacker is, what they control, which boundary they cross, and in which real configuration. For each lead, check the intended design and look for duplicates (qubes-issues open and closed, upstream PRs, the tracker, our earlier lanes). Then reproduce the decisive observation in a throwaway lab: a standing nested lab or your own, after `lab-capacity.sh`, under the hosts' lock rules, or bare metal where KSM or timing matters. State which evidence tier each claim rests on.
4. Rank what is left by the worst plausible severity under the threat model.

DELIVERABLE (your lane dir R/{LANE}/ on aws, R = /srv/qubes-lab/runs/completion-20261212):
- INVENTORY.md: entry point | who can reach it | handler file:line | evidence of an earlier review (lane and file), or none | reviewed now: clean, lead or finding.
- FINDINGS.md: for each finding or lead, the four security grounds, the evidence tier, raw log paths, the duplicate search, and a proposed kind:priority.
- Raw logs and scripts.
- SUMMARY.md: counts (entry points, already reviewed, newly reviewed, leads, findings) and which model did which part, from your own transcript.
- A one-line STATUS, written last.
Queue nothing: a verifier from another model family runs right after you ({LANE}-ver) and decides what is confirmed.

CONSTRAINTS: You have no credentials, so never push, post, comment or mail. Don't start subagents, and never post on Matrix. No weaponized exploit: show the decisive observation and stop there. Remove your lab resources before you stop. Print `WORKING: {LANE} - <phase>` before long passes.

STOP WHEN: INVENTORY.md, FINDINGS.md, SUMMARY.md and STATUS exist, and every inventory row has a review verdict or a stated reason it couldn't be reviewed.
