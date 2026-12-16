# PLAN: reply to ryrona2, QubesOS/qubes-issues#11352 comment 7762330926

Problem: ryrona2 asks whether the start/stop order inside sys-firewall comes from systemd directives, whether a Requires= is missing, and whether, with no start errors and no stop by hand, forwarding can ever be on while the firewall rules are missing. They are a community member who has engaged with our earlier answers; the reply owes them three short, sourced answers.

Options:
A. Answer the three questions in two short paragraphs with main permalinks, link our two earlier comments for what they already said, and name the one known exception (stale rules, QubesOS/qubes-core-admin#1042). Chosen.
B. Answer the first two and point to the test record for the third. Too thin: the third question is the one the thread is about, and leaving out #1042 would let "at no point" read as a yes that our own open PR contradicts.
C. Also say how Requires=/BindsTo= would change the failed-start case. Rejected: the brief forbids design proposals, non-security submissions are paused, and #2248 is the existing place for that decision.

Maintainers' preference: replies maintainers approve are short and answer first (description skill D5.1: median 13 words, one reference, no recap); marmarek's technical answers on qubes-issues state the mechanism in plain sentences (#11391 comment 7657189141, #11365 comment 7621362182).

What goes in: the directive and its line; that the same line sets the stop order (systemd.unit(5)); that forwarding stays off until qubes-network turns it on; no Requires=/BindsTo=, failed start already shown (link); with nothing failing: rules not yet loaded hit the default drop, a crash or kill keeps the tables, reloads let nothing through; the one exception (#1042); the tested scope in a few words. What stays out: dom0 ordering (already said), the reporter's and andrewdavidwong's remarks, any fix proposal, any security framing.

Process: FACTS.md -> prose_writer.py (clean context, Opus 5.5 by the writer gate) -> council round 1 (--kind reply: cut pass and reader test by a non-Claude critic) -> RESPONSES.md -> style-check --kind reply -> queue.

Decision (after round 1): option A. Round 1 was clean, and its cuts were taken. Four changes go beyond restoring a fact, so v2 runs a round 2 (one critic, the last round unless it blocks): "a crash of the running daemon" instead of "after readiness"; the stale-rules case in its own short paragraph, so it is not an exception to "tables missing" and has no 12-word subject; the IPv4 limit moved into the test sentence, so it doesn't read as the scope of QubesOS/qubes-core-admin#1042; a link to `qubes-network.service`. The disclosure also names the tests' models. Details: /srv/lanes/council/REPLY-11352-RYRONA2-1216/round-1/RESPONSES.md.
