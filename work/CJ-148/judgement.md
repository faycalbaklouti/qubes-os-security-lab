# CJ-148 clarity judgement: ben-grande/qusal#148 (head 5d329b7a16)

Maintainer state: ben-grande reviewed on 11 Dec. Three threads (SshAgent upstream, Endpoint severity, pre- events)
were answered on 12 Dec; his "Not sure, will have to check it later" on 50-sys-wireguard-var line 36 has no reply.
He quoted no body text, so the body can be edited; the replies stay untouched. No new comment.

What he needs first: what the PR fixes now (three items, SshAgent dropped), stated without overclaiming, then
proof he can scan in seconds. The live body (1.7 KB) is accurate but only has harness/partial-live claims.
planned-body.md (17 KB) adds the bare-metal table and proof link, which is the right content. Fixes applied to it:

- Endpoint: he was right that a compromised sys-wireguard picks its own single endpoint. Lead the claim with the
  limit ("keeps the accept rule from widening to every host and port"), keep "can't stop ... different single
  endpoint". Mention the lowercase-hostname behaviour change (new refusal, a trade-off he would otherwise find in
  the diff).
- 50-sys-wireguard-var: the table shows main drops all client traffic without DNS= (ping 0/2, TCP/443 0). That is
  the answer to his open "not sure", but the prose didn't say it. Added one sentence pointing at the row.
- Tested line: add the two commits compared (main ec65bd82, head 5d329b7a).
- Not-tested line: keep it and complete it (real tunnel, 55-sys-wireguard-tunnel, running audio qube with
  qvm-start-daemon, sys-usb copy only parser-checked), per the proof README's "Not covered".
- Folds: keep the three e2e traces (qvm-wireguard, audiovm events, DNS/nft), one per check he would open. Drop the
  harness fold: it repeats the table, and its pytest output of the old head ade6879 raises questions about a
  commit no longer on the branch. Replaced with one plain line; full harness output stays behind the proof link.
- In the audiovm trace, removed three unrelated qubesd webcam warnings naming other lab qubes, with a marker
  line saying so; they distract from "nothing logged for filtered events".
- Kept "Related to #147" and "Written with AI assistance." last. Result about 13.9 KB, 3 balanced folds.
