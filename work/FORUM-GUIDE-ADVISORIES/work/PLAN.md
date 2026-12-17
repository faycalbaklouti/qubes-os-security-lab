# PLAN: courtesy advisories for Qubes Forum VPN guides with a live-confirmed leak

Problem. Four forum guides in our community VPN guide audit have a leak confirmed by a live capture (#35168, #19141, #3354, #13749). The user wants a short courtesy note for each one that is still unfixed and not already reported, posted by the user, saying it is from an AI-run audit with no human review and that the finding is already public in our lab repository.

Options per guide.
1. A note for every live-confirmed guide. Simple, but #19141 already warns about its GUI method in the first post ("This lets pass DNS requests to internal Qubes OS DNS servers and also ICMP"), and replies #28 and #132 reported the DNS and ping leak, so a note there repeats what the thread says.
2. A note only where the thread lacks the confirmed result and the fix (chosen). #35168: #13-#15 suspected a leak and #15 asked for a capture; nobody confirmed it. #3354: #19 asked whether `accept dns` means a DNS leak; unanswered. #13749: the first post's 4.2 breakage is known in the thread, but post #119's nftables version asked for bug reports, and its re-attach leak is new.
3. One combined post in our audit thread (44428) instead of guide threads. Readers of each guide would not see it, which is what the user asked for.

What the reader needs first: the courtesy line (AI-run, no human review, already public, links), then what leaks and when with the observed count, one check, the tested fix. No headings, no bullet lists, inline links (no bare URLs, so the forum shows no large previews), code blocks only for commands. No @-mentions (no pings); the user can post each note as a reply to the post it answers.

Evidence rules: every count comes from the trace as recorded (Trace 05 for #35168, Trace 45 phases A1, B1, B2, C1-C6, D2, D3 for #3354 and #13749); untested triggers (sys-firewall restart, sys-net restart) are marked untested or left out; the stand-in tunnel of the #3354 test is named.

Decision: option 2. Notes for #35168, #3354 and #13749; #19141 explained in NOTES.md. Writer: prose_writer.py (writer card, Claude Opus 5.5 while Fable is unavailable). One cut-only council round per note (`council.py --kind reply`), then style-check `--kind comment`.
