# CJ-DH13: palainp/qubes-mirage-dnshole#13 review reply
- CI on 7781c7e8: both "Main workflow" runs `action_required` (fork PR workflows awaiting maintainer approval); no failure.
- Body: checked against branch diff (TODO restored, ICMP-only NAT, UDP decoded, TCP dropped, sha256 16df72c6, ocamlformat). Already current; not edited.
- Replies (in review threads): TODO https://github.com/palainp/qubes-mirage-dnshole/pull/13#discussion_r4898691100 ; port/NAT https://github.com/palainp/qubes-mirage-dnshole/pull/13#discussion_r4898691161
- Approval thread (anti-spoofing, line 489) left without reply: nothing to answer.
- Reply 2 flags plainly that TCP to resolver IPs is now dropped rather than decoded, and offers to restore the main decode path.
