# Responses to council round 1 (plan), QubesOS/qubes-doc#1787

Author: Claude Fable 5.2, 14 Dec 2026. Result of the round: blocking (5 blocking points from 2 of 3 critics). All three critics chose option B. Every point is answered below; the revised plan is `PR-1787/PLAN.md` in the lane dir, the commit is `48fbd3f5` (tree `a2102025`), +2/-2 against main `43dfee9c`.

`git diff --shortstat` against main: before this revision (PR head `fb42d7b3`) 4 insertions, 2 deletions; after round 1 2 insertions, 2 deletions.

## Gemini 4 Neon

| Point | Outcome |
|---|---|
| B1. The proposed commit body fails D0 (bare "That", two "it" with different antecedents, "the first one", agentless passive, three clauses) | Accepted. The body is written again: the second sentence has the `"*"` argument and the rules as its subject, the port 445 effect is two short sentences, and policy lines are called "rule" throughout. Text: `PR-1787/commit-msg.txt`. |
| B2. No plan for the revision mechanics and the description | Accepted. PLAN.md has a section "Revision mechanics": one unsigned commit on `43dfee9c` replaces `fb42d7b3`; the judge re-reads the PR, signs, compares the tree hash and force-pushes with lease; the PR text is written again from the final diff by the prose step from FACTS.md, with the security grounds, the `r4.3` clause, the verification and the `Models used:` line. `r4.3` checked: same file (blob `7db65f79`), the patch applies. |
| B3. Verification plan: incomplete Sphinx command, shared-host qube names, 8443 per example in all three arms, example 3 in the first and third arm, versions, repository, `boot_id`, cleanup | Accepted and done. The plan gives Read the Docs' two commands in full. The live check ran on Qubes OS 4.3.2 with three lane-unique throwaway qubes and the lane's own policy file; the published log shows the page's names and the proof README records the mapping. In each of the three arms: port 8443 under example 1's rule and under example 2's rule, and which qube answers port 445. The log has `rpm -q` of the dom0 and qube packages at both ends, the enabled dom0 repository (`qubes-dom0-current`), the `boot_id`, and the cleanup result. |
| NB1. Subject is 57 characters | Accepted: "Limit qubes.ConnectTCP examples to one port", 43 characters. |
| NB2. "examples" in sentence 1, "both rules" in sentence 4 | Accepted: "rule" for every policy line; "example N" only says which one. |
| NB3. No sphinx-lint check | Accepted and done: sphinx-lint 1.1.0 on `firewall.rst`, "No problems found" on main and on the commit. |
| NB4. Cite `qrexec.rst` line 195 and unman on #1676; say that A can't be submitted as worded; say that the typos stay out | Accepted, all three are in PLAN.md. |

## Claude Opus 5.5

| Point | Outcome |
|---|---|
| B1. No step for the PR body; the revision would go out without the `Models used:` line | Accepted. The text step is in PLAN.md. This lane doesn't write the body (its brief gives that to the prose step); FACTS.md carries the facts, the placement of each and the model record for the line. |
| B2. Two visible claims of the live body contradict its folds ("examples 2 to 4 work"; "a stock app qube runs none") | Accepted as facts for the new text. FACTS.md says: examples 1 to 4 work with the change; the stock Fedora 44 app qube of the test listened on no 127.0.0.1 port (only systemd-resolved on 127.0.0.53 and 127.0.0.54, which the service doesn't reach). |
| NB. Commit message sentences 2 and 3 | Accepted, see Gemini B1. |
| NB. Four D0 problems in the live body | Passed on: FACTS.md, section "Notes for the text", lists them with the critic's rewrites. |
| NB. The visible body never says that example 3 breaks | Accepted: the fact is marked V in FACTS.md. |
| NB. How the revision is pushed; shape round by GPT or Gemini with the tree hash | Accepted, in PLAN.md and in push.md. |
| NB. Check 2 repeats the published run on the same policy lines; spend the checks on the new tree | Accepted in part. The Sphinx build and the check that `git diff 43dfee9c` changes two lines and restores main's blank lines are recorded. The live run was made again all the same: the brief of this revision asks for it, it takes two minutes, and it now also covers what round 1 asked for (example 2 and example 3 in the reverted arm, example 4 after a real restart). Its results equal the published ones. |
| NB. Weak or misread evidence for B | Accepted: the code PR quote is gone; "says nothing more" became "the warning lives once, in the shipped policy file"; unman on #1676 and the page's own example 3 text (lines 275-283) are cited. |
| NB. Option A isn't submittable as worded | Accepted: option A now reads "the two rules plus an explanation in the author's own words". |
| NB. Owner section misses `gui-domain.rst` line 142 and the fail-closed effect | Accepted, both are in the Owner section. |
| NB. Older slips on the page stay out | Accepted: `TRACKER-NOTES.md` in the lane dir. |

## GPT 6.3 Astra

| Point | Outcome |
|---|---|
| NB. Scope: both replacements in the existing code blocks, selectors and examples 3 and 4 untouched | Accepted; the diff is exactly that (2 lines). |
| NB. "The sentences fix nothing", "the page can't reach people who copied the old line anyway" overstate | Accepted: PLAN.md now states what A and C would give the reader. |
| NB. "`*` opens every port" is imprecise | Accepted: plan and commit say that the rule lets the client connect to every TCP port listening on localhost in the target qube. |
| NB. Complete Sphinx command, lint comparison, diff statistics internal, no link check | Accepted. |
| NB. Record the denial per example, port 445 before, after and on revert, both forms of example 1, example 2 on 10444, the reboot for example 4 | Accepted and done; example 4 now runs as the page says: the three lines go into `/rw/config/rc.local` and the qube is restarted. |
| NB. Subject: "examples to port 444" is too broad, example 3 uses 445 | Accepted with another wording: "Limit qubes.ConnectTCP examples to one port" is true of every example after the change. The proposed "Limit the first two qubes.ConnectTCP rules to port 444" has 54 characters; 90 of 117 qubes-doc subjects have 50 or fewer (DOCS.md section 9). |
| NB. Commit body: the quoted heading delays the point; say where port 445 goes; drop "as the third example does" | Accepted: the body starts with the effect, names the qubes, says that port 445 goes to `mytcp-service` instead of `mytcp-service-bis`, and ends with "Use "+444" in both rules." |
| NB. Update #1787 in place after checking its live head; precondition and result visible, traces folded, no authorship history, disclosure | Accepted: push.md (re-read first, force-push with lease on `fb42d7b3`) and FACTS.md. |

## Choice

B, recorded at the end of PLAN.md.
