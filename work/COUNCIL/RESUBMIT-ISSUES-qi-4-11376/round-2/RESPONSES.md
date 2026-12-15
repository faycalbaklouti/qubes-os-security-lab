# Responses to round 2, RESUBMIT-ISSUES-qi-4-11376 (QubesOS/qubes-issues#11376)

Answers and the round-3 text by Claude Opus 5.5 (15 Dec). Valid critiques: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. This is the first full review; round 1 was incomplete.

## Blocking points

GPT 6.3 Astra: "The live test of the fix ... There the open socket kept reaching the old server" read as a failure of the fix. Fixed. The sentence now says that with the released 4.3.48 package, the old server kept getting the queries from an open UDP socket and an open TCP connection (proof table, "Stock 4.3.48" column). The per-phase counts are gone (see Neon's non-blocking point). The proof link stays.

Gemini 4 Neon:
1. W11 in step 2 and a stale style-check record. Fixed: "In the net qube, empty `/etc/resolv.conf`, so that only the DNS server set on `eth0` counts." style-check.txt and PLAN.md are refreshed.
2. Step 4 lists conntrack right after the script, so on a fixed system it may show no entry until the next packet, and Expected promised an entry to the second server. Fixed in Expected, without changing the steps or the run: "Neither step should list a tracked connection to the first server, 192.0.2.53. After step 4, new packets from `client` should go to the second server. After step 5, the net qube should drop them." That holds whatever the timing.
3. The socket was named as the actor. Fixed. The summary says the net qube keeps forwarding the socket's queries to the old server, and that its rules "are set to drop" DNS queries. Additional information says "existing connections keep their previous mapping".
4. The template was only in the fold. Fixed: "The qubes use the default template, `fedora-44-xfce` in my run, which has systemd-resolved and conntrack." The run's check lines show conntrack-tools 1.4.9-2.fc44 in that qube.

Gemini 4 Carbon:
1. The Expected timing problem. Fixed, see Neon point 2.
2. W11 in step 2 and the stale record. Fixed, see Neon point 1.

## Non-blocking points

GPT 6.3 Astra:
- "Qubes OS 4.3" instead of "R4.3". Not changed: templates.md gives `R4.3` with the package as the usual form.
- The socket as the subject. Fixed, see Neon point 3.
- The template. Fixed, see Neon point 4.
- W11 in step 2. Fixed.
- "so no connection is left". Fixed, see Neon point 2.
- "shows where the net qube sends the packets". Fixed: "Its reply direction shows the old destination."
- Keep the links, the fold and the scope. Kept, apart from the IPv6 sentence (see Neon).
- Model line from completed critiques. Done: the three valid critics of this round are added.

Gemini 4 Neon:
- The second-run narration and counts. Fixed: one sentence, no counts, attributed to the released package, and linked.
- The IPv6 remark raised an unrelated question, because the script handles IPv4 DNS only (it keeps IPv4 entries, L75-L77). Fixed: removed.
- Modality and the passive in Expected. Fixed (`should`, the net qube as the actor).

Gemini 4 Carbon:
- Explanations of NAT basics and the second run. Shortened: one clause on the NAT mapping stays, because it says why the old entries matter. The `[UNREPLIED]` note is two short sentences, because a maintainer who runs the steps sees that flag. The second run is one sentence.
- The socket attribution. Fixed.
- The template. Fixed.
- Passive in Expected and IP formatting. The passive is fixed. The server addresses stay unformatted in prose, as in the published proof. Only `10.139.1.1`, which a reader types in step 3, is in code.

## Choice

All three chose B. Kept.

Model line: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon are added to the review list.
