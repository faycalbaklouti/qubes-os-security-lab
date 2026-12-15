# Facts for QubesOS/qubes-issues#11395 (placement: V visible, F fold, P proof only, X drop)

Title kept: `Qube Settings: OK after Apply starts a new "Allow full access for N min" period [bug:low]` (no kind change; `Qube Settings:` names the window, as the team's `Global Config:` titles do).
Labels: C: Qubes GUI tools, P: minor, needs diagnosis, affects-4.3. No comments. No PR (none planned: non-security submissions are stopped).

1. V Symptom: after "Allow full access for N min" and Apply, the next Apply or OK in the same window saves the firewall again and starts a new N-minute period from that click, also after the first period has ended; the qube stays unrestricted longer than the user set.
2. V Not a security claim: it takes the user's own second click; nothing in a qube can trigger it.
3. V Steps 1-4 as in the current body (run as written on bare-metal Qubes OS 4.3.2 with real pointer clicks, proof fd09597, run 2).
4. V Expected: no new rule after OK, because nothing changed since Apply.
5. V Actual: a new `accept` row with `+53s` in EXPIRE (`--raw`: `expire=1797073802`); the net qube's chain gets a plain `accept` again; reopened Qube Settings shows the box ticked with "0 min".
6. V The two `qvm-firewall work-test list` tables (window open after expiry; after OK), verbatim from run 2.
7. V The video (WebM, uploaded as a GitHub attachment, e475a0ac...): whole screen, Apply, the 75 s wait shown 10x faster, OK; pointer, clicks and keys drawn from the run's own log; the other window belongs to another test on the same machine.
8. P The screenshot of the reopened window (screen/s5-reopened.png in the proof): the "0 min" claim is visible there.
9. V Cause, one sentence: after a successful save the firewall model keeps its "changed" flag and Apply doesn't reload the tab, so the next save writes all rules again with `expire` counted from that click.
10. V main (55a87fe) has the same code, checked there only with a unit test.
11. V Related but different: #11319 (rules with `expire=` that stay active in the net qube after a qubesd restart).
12. V Where it ran: dom0 on bare metal, shipped qubes-manager 4.3.25-1, a throwaway qube and net qube; links to the proof README (fd09597) and the full run log (f118f900).
13. F The per-step run log (qvm-firewall and the net qube's nft table at each step), verbatim, as now.
14. X The sentence about the full run log location duplicated in two places; "verbatim; only lab host names removed" boilerplate.

Model line: attribution.json says finding unknown, verification unknown, review unknown, text Claude Opus 5.5 (original by the K3 session). New body: Claude Opus 5.5.
