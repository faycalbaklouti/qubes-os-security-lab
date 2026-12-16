# Responses to round 3 (prose), RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11376 (claude-opus-5-5, 16 Dec 2026)

Result: clean (GPT 6.3 Astra cut and reader, 0 open points). body.md is the cut text with one change.

- Cuts: 6 of 7 taken as given. "The fix PR confirms delivery using stand-in DNS servers ..." is replaced by "The test record of the fix PR used stand-in DNS servers at both addresses on bare-metal Qubes OS 4.3.2 with the released 4.3.48 package." "Confirms delivery" doesn't say to which server, and the PR itself confirms nothing; its test record (linked at the end of the next sentence) counted the queries at each server. Same length, same facts.
- Reader answer 6: the same sentences as in round 2, kept for the same reasons (round-2/RESPONSES.md): the affected-releases fact, the step 2 reason, the reason an [UNREPLIED] entry shows the destination, the proof link, and the disclosure.
- Reader answer 5 (UDP and TCP, NetworkManager, established TCP): questions for QubesOS/qubes-core-agent-linux#711, whose test record covers UDP and TCP; the body says NetworkManager and IPv6 were not tested.
- Title: title.txt as given in context (round-2 cut).
- Claim check after the cut: "Queries on new sockets follow the new rule." is not shown by any linked run (the step run used one socket). Marked as an inference with its reason (W4): "Queries on new sockets should follow the new rule, because each one starts a new conntrack entry."
