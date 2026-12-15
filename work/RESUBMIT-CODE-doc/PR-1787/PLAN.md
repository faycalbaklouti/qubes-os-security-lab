# Plan: revision of QubesOS/qubes-doc#1787 (firewall page, qubes.ConnectTCP examples)

Plan and patch author: Claude Fable 5.2. Base: qubes-doc main `43dfee9c`. PR head: `fb42d7b3` (+4/-2), open since 14 Dec 12:12 UTC, no review or comment by anyone. Facts and links: `context/EVIDENCE.md`. Revised after council round 1 (the round's input is kept in `council/RESUBMIT-doc-1787/round-1/inputs/`); the choice is at the end.

## Problem

In "Opening a single TCP port to other network-isolated qube", the policy rules of examples 1 and 2 use `*` as the service argument. Such a rule lets the client qube connect to every TCP port that listens on localhost in the target qube, not only to port 444.

The PR head fixes both rules and adds two sentences after example 1. The reviewer model (Gemini 4 Neon) worded the second sentence and a judge session committed it; the rules of 14 Dec bar both.

## Owner

The two policy rules: example 1 (firewall.rst line 217) and example 2 (line 251). Example 3 (line 271, `+445`) and example 4 (line 311, `qubes.ConnectTCP+444`) already name a port. No other page has a ConnectTCP rule; `user/advanced-topics/gui-domain.rst` line 142 sends `sys-gui-vnc` users to this section for port 5900. With `+444`, a reader who changes the port and forgets the argument gets "Request refused" instead of an open qube.

## Options

A. The two rules plus an explanation in the author's own words (about +4/-2). The head's wording can't be submitted as it is.
   - For: readers who adapt the example learn what `*` would allow.
   - Against: the explanation exists already (below); a third of the diff would be text the problem doesn't need.

B. Only the two rules (+2/-2): `*` becomes `+444`.
   - For: every hunk is the bug; all four examples then name a port, as the section title says.
   - Against: the page itself no longer mentions `*`.

C. B plus a `.. warning::` about `*` (about +4/-2).
   - For: readers who return to the page see the hazard.
   - Against: more text than A, and an alert for a line the page no longer shows.

## What the maintainers would prefer

- The explanation is already in the documentation: "If the policy uses “*” as an argument, then it will match any argument ... any lines with a specific argument below the line with the wildcard argument will be ignored" (`developer/services/qrexec.rst` line 195), and unman on qubes-doc#1676: "Generally we prefer not to duplicate material available elsewhere."
- The warning about this service lives once, in the shipped policy file, next to a rule that names its port: `qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server` (qubes-core-admin `54618967`, `90-default.policy` lines 17-22).
- The page's own example 3 uses `+445` and says what it does (lines 275-283: "will restrict the binding to only the corresponding TCP port").
- parulin on qubes-doc#1676: "Same here, only the first sentence is relevant." maiska's "A little explanation can go a long way." (qubes-doc#1714) was about a style rule that gave no reason; here the title, line 207 and example 3 give it.
- Style guide, "Admonitions": "Alerts should generally be used somewhat sparingly" (against C).

## Checks

1. Read the Docs' build on main and on the commit: `python -m pip install --exists-action=w --no-cache-dir -r requirements.txt`, then `python -m sphinx -T -W --keep-going -b html -d _build/doctrees -D language=en . _build/html` (Python 3.13); `sphinx-lint` on the page, main against the commit; the rendered policy lines read back from the HTML.
2. On Qubes OS 4.3.2, three throwaway qubes and one policy file (on a shared test host under lane-unique names, mapped to the page's names in the published log): page as written, with the change, with the change reverted. In each arm port 8443 under example 1's rule and under example 2's rule, and which qube answers port 445 with example 3's rule below example 1's. With the change also both forms of example 1, example 2 on local port 10444, and example 4 as the page says (three lines in `rc.local`, then a restart of the qube). Package versions, repository, `boot_id` and cleanup are in the log.
3. `git diff 43dfee9c` shows two changed lines and nothing else; shortstat before +4/-2, after +2/-2. Both branches of the documentation: `r4.3` has the same file (blob `7db65f79`), and the patch applies there.

## Revision mechanics

One unsigned commit on main `43dfee9c` (author and committer faycalbaklouti noreply) replaces `fb42d7b3`: the judge re-reads the PR, signs, checks the tree hash and force-pushes with lease. No second commit: the PR has one commit and no review. Last review before that: `council.py --kind shape` on the exact tree, by other model families than the author's. The PR text is written again from the final diff by the prose step, from `FACTS.md` (security grounds, the example 3 effect, verification, the `r4.3` clause, the `Models used:` line); nothing about the removed sentences goes into it. Wording nits seen on the page (`10044`, "unstrusted", the prompt) stay out: `TRACKER-NOTES.md`.

## Choice (after round 1)

B. All three critics chose it (GPT 6.3 Astra, Gemini 4 Neon, Opus 5.5). Commit subject: "Limit qubes.ConnectTCP examples to one port" (43 characters; two critics found the old subject too long or too broad). Answers to every point: `council/RESUBMIT-doc-1787/round-1/RESPONSES.md`.
