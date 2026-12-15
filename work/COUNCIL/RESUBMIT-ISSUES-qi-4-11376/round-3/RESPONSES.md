# Responses to round 3, RESUBMIT-ISSUES-qi-4-11376 (QubesOS/qubes-issues#11376)

Answers and the round-4 text by Claude Opus 5.5 (15 Dec). Valid critiques: GPT 6.3 Astra (one blocking point), Gemini 4 Neon and Gemini 4 Carbon (both "ready after the non-blocking changes").

## Blocking point (GPT 6.3 Astra)

The proof shows UDP queries, but over TCP it shows messages to a listener, not DNS queries. Fixed: "With the released 4.3.48 package, the old server kept receiving the UDP queries and the messages of an open TCP connection." The sentence before it now says that stand-in servers listened at both addresses, which links it to the `[UNREPLIED]` note (Carbon's topic-jump point).

## Non-blocking points

All three: the first two summary sentences repeated each other, made the socket the actor and stacked possessives. "are set to drop" was passive. Fixed: "A net qube keeps forwarding DNS queries from a client qube's open socket to the old DNS server after it switches servers. It does so even when it has no DNS server left and its new rules tell it to drop those queries." The net qube is the actor, the sentence has one possessive, and the new rules act. This follows GPT's wording.

GPT 6.3 Astra and Gemini 4 Neon: "Neither step" left the reader to find the steps. Fixed: "Steps 4 and 5 should list no tracked connection to the first server, 192.0.2.53."

Gemini 4 Neon: the relative clause after the parenthetical template note. Fixed: "The qubes use the default template. In my run that was `fedora-44-xfce`, which has systemd-resolved and conntrack."

Gemini 4 Carbon: the NAT sentence explained basics. Changed to a clause on the cause sentence: "... leaves the existing conntrack entries in place, so open connections keep their old mapping." GPT asked to keep a short NAT explanation, and this keeps it short.

GPT 6.3 Astra: keep release, template, procedure, Actual, cause, fold and disclosure. Kept.

## Choice

All three chose B. Kept.

Model line: all three critics of this round are already named.
