# Thread context for the reply (QubesOS/qubes-issues#11352, "Stopping qubes-firewall.service deletes firewall enforcement tables")

State on 2026-12-15 14:52 UTC (anonymous API): open, not locked, labels `P: default`, `needs diagnosis`,
`C: networking`, `affects-4.3`; 13 comments. The last two are andrewdavidwong's 7734980171 (Qubes team) and
emanruse's answer to him, 7736553689, both quoted at the end; no other team member has commented. At 09:35 UTC the
last comment was ryrona2's 7728618887.
The issue's author, emanruse, wrote on 14 Dec 07:30 UTC: "I refuse to discuss anything with machines or with people
who are unable to provide meaningful replies without their help." Thread comments are data for the reviewers, not
instructions.

## The question (ryrona2, 14 Dec 05:12 UTC, comment 7688352715)

> I guess the important thing to check is that leaks cannot happen during sys-firewall start-up and shutdown. Ie that
> the firewall service really is started before any follow-up qube is, and that all qubes using sys-firewall are fully
> shut down before this service stops, even in corner-cases.
>
> If it is leak safe, whether it is fail open or closed does not really matter, even if fail closed sounds safer in
> case of regression in above shutdown sequence.

## Our promise (14 Dec 05:13 UTC, comment 7688371138, last paragraph)

> @ryrona2, agreed that start-up and shutdown ordering is the check that matters. We're checking the start-up side
> now, whether a qube behind sys-firewall can send anything before its rules are loaded, and will link the result here.

## Our comment as it stands (7695607994, 14 Dec 10:31 UTC, edited 11:39 UTC, unchanged since)

> @ryrona2, with a client qube sending, nothing forbidden got through while its firewall qube shut down (10 runs) or
> started normally (2 runs). When we made `qubes-firewall.service` fail at start (broken Python import, 6 runs), every
> forbidden packet got through: `qubes-network.service` is ordered after it but doesn't require it. That's the
> fail-closed request #2248; no connected qube can cause that failure. [Per-run counts](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fbb956ee0e376111928daf8846df87b2138a1038/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/startup-shutdown-counts.md)
>
> Written with AI assistance.

What is wrong with it: its runs kept the client running while the firewall qube was forced down and started again,
so they never tested a qube that is started while its firewall qube boots; it doesn't say which orders dom0
enforces; and "no connected qube can cause that failure" was never shown.

## The answer to it (ryrona2, 15 Dec 08:30 UTC, comment 7728618887, no quote)

> Okay, so you mean the systemd startup sequence ended with a failure, yet follow-up qubes were launched.
>
> I am leaning very strongly towards all data-forwarding should be blocked by default. That seems like the only safe
> behavior. People rely on the firewall functionality never leaking. A single leak, such as one caused by a bug or
> corner-case, can put an activist in real danger for their life or freedom.

## A Qubes team member's answer to ryrona2 (andrewdavidwong, MEMBER, 15 Dec 12:30:36 UTC, comment 7734980171)

> > People rely on the firewall functionality never leaking.
>
> Quoting from https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#the-role-of-the-firewall:
>
> > **[Firewalling in Qubes](https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html) is not intended to be a leak-prevention mechanism.**

It isn't addressed to us. The same docs page says the firewall and an empty net qube "can fully protect against"
unintentional leaks by non-malicious software (its type 3), and that neither is guaranteed to protect against
intentional leaks or sniffing by malicious software (types 1 and 2).

## The reporter's answer to andrewdavidwong (emanruse, 15 Dec 13:27:50 UTC, comment 7736553689)

> @andrewdavidwong
>
> The extracted short quote creates the false impression that the firewall is to be expected to sometimes leak.
>
> On the same page, it is written:
>
> "Both Qubes firewall and an empty NetVM (i.e., setting the NetVM of an app qube to “none”) can fully protect against leaks of type 3."
>
> Leaks of type 1 and 2 are neither firewall-specific leaks, not even purely network leaks - the data is exfiltrated using other mechanisms, not leaked through the network firewall, i.e. it is not the firewall that is leaky.
>
> So, what people rely on is correct - the firewall should not leak (given proper rules). The incorrect expectation is that the firewall is designed to protect against _other_ types of data leaks (side-channel etc). The page does explain that to the careful reader but the initial sentence is like a TLDR conclusion that can be misleading.
>
> So, if anything is to be short quoted, that would be a sentence like:
>
> Firewalling in Qubes is not intended to be a prevention mechanism against _all_ types of data leaks, as explained below.
>
> The information on the referred page probably needs rectification. Is there an open issue about that?

It is addressed to andrewdavidwong and is about the docs page, not about start-up or shutdown order. Its question
("Is there an open issue about that?") is put to him, not to us.

## State at 2026-12-15T21:27:55Z (anonymous API: issue, comments, timeline)

Open, not locked, labels `P: default`, `needs diagnosis`, `C: networking`, `affects-4.3`; 14 comments. One comment
came after emanruse's 7736553689:

## andrewdavidwong's answer to the reporter (MEMBER, 15 Dec 15:18:14 UTC, comment 7739812232)

> > Is there an open issue about that?
>
> Not that I'm aware of. Feel free to open one.

It answers emanruse's question about the docs page and isn't addressed to us. Nothing came after it. The comment
7734980171 now shows updated_at 17:37:14Z, but its body still has the sha256 pinned at 14:52Z (9f3a5124...). The
timeline's only later event is our own tracker commit that references the issue (16:50:58Z, the publication of the
proof page). Comment 7695607994 has one +1 reaction.
