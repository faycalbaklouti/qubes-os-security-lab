# QubesOS/qubes-issues#11365: held after round 3 (not queued)

Round 3 (prose, body only; critic Gemini 4 Neon, because GPT 6.3 Astra failed) ended blocking. Its reader could not say what the fix does ("not stated", answer 3). The reason is that the cut pass deleted the one sentence describing QubesOS/qubes-core-admin#1011 ("Halted qubes may still share an address, but a qube won't start or connect while another running qube uses the same address on that net qube."). The cut pass also deleted the observed 3-ping result and left stray spaces before punctuation. The council limits a text to three rounds, so this lane stops here.

Open points for the orchestrator:
- Answer 3 of the round-3 reader: the body must say in one clause what the fix PR does. The round-2 body (body.md in this folder) has that clause.
- Round-3 answer 5 asks why the steps use sys-firewall while the fold says test-firewall. The steps are written for a default system; the run used its own firewall qube. One fold line saying so would answer it.
- Title: the change to "A qube started with the IP of a running qube replaces its firewall rules [bug:low]" was dropped in round 2, because a title reader can't find a fix in an issue title (round-2/RESPONSES.md). The live title stays.

Best text so far: body.md (round-2 cut text, with one skimmed sentence removed). It hasn't passed a clean round, so don't post it as it is.
Quoted text: no sentence of the live body is quoted in the comments. unman's 12:56 UTC comment quotes our 12:46 reply, and marmarek quotes unman. The new body quotes marmarek's 12:50 UTC sentence "as long as they are not running at the same time" word for word.
