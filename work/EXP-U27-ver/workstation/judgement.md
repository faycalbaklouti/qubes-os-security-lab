# Threat-model placement and priority (verifier's judgement, 14 Dec 2026)

One verifier (this lane) wrote this; no second model reviewed it. The orchestrator's usual two-family
adversarial review of kind and priority has not been done for these two items.

## Finding 01: temporary firewall rule enforced after its end when the system was suspended

Verdict: confirmed. Kind and priority: `[sec:low]`.

- Who gets through: whatever runs in a qube that the user restricts with firewall rules and that was given a
  temporary exception: software that phones home, a wrong click, or malicious code. It needs nothing outside that
  qube.
- Configuration: default. "Allow full access for N min" is in Qube Settings (default 5 minutes); suspend
  is the normal lid-close path.
- What is demonstrated: after a resume the firewall qube still accepts everything from that qube for the
  time the rule had left at suspend (at most the time asleep), while `qvm-firewall list` shows the rule as
  gone. Packets the displayed rules forbid reached the qube upstream of the firewall qube (captured).
- Why it counts as security: the Qubes documentation ("Data leaks") says the firewall "can fully protect"
  against unintentional leaks by non-malicious software (its type 3). For that window it does not, and dom0
  shows a state that is not enforced, so the user cannot notice. Same class as QubesOS/qubes-issues#11319 /
  PR #999 (ours, `[sec:mid]`; the maintainer reviewed that PR).
- Why only low: the window is bounded by the rule's remaining time (minutes), it needs a suspend while a
  temporary rule is active, and the qube gets no more awake network time than the user granted; the
  access is only later than the user expects.
- Not demonstrated: anything on real hardware; any impact beyond the window described.
- Not a QSB: the same page says firewalling is not meant as a leak-prevention mechanism and is not guaranteed
  to stop malicious software (its types 1 and 2). This belongs with the other firewall-enforcement
  items, not in the QSB folder.

Where it goes: a pull request against QubesOS/qubes-core-admin `main` with the revised commit
(independent of #999). As a verified security fix it does not wait for the pacing rule.

## Finding 02: forwarding enabled although qubes-firewall failed to start

Verdict: confirmed as a bug, not as a security fix, and not new: it is one case of an open issue.
Kind and priority: `[bug:low]`, the same as EXP-U27 proposed.

- Attacker: none. Nothing a connected qube controls is read before the service reports READY (tables,
  then the scripts in `qubes-firewall.d` and the user script, whose exit status is ignored). The failure
  has to come from the net qube's own software: a missing Python module (QubesOS/qubes-issues#9238), a
  failing `nft`, a broken update.
- Configuration: default net qubes (sys-firewall, sys-net, a VPN qube). Not Whonix-Gateway, which has its
  own network unit and script.
- What is demonstrated: with the service failing at start, forwarding is on, the `qubes-firewall` tables
  do not exist, and everything the client's rules forbid reaches the upstream qube for as long as the
  service keeps failing.
- Why it is not `sec`: no attacker can trigger it. It is a fail-open on a service failure, which the
  maintainers' design statement in QubesOS/qubes-issues#3269 and the open issue #2248 say should fail closed.
- Why low: the service has to be broken first, which is rare on supported templates.

Where it goes: it answers an existing, open, `help wanted` issue (QubesOS/qubes-issues#2248), so a pull
request is in line with the maintainers' request to work on existing issues first. It is not a security
fix, so the pacing rule applies: QubesOS/qubes-core-agent-linux already has seven of our PRs without
maintainer activity (#703, #704, #705, #709, #710, #711, #714).

Calibration against the maintainers' own triage: #2248 carries `security`, `help wanted` and `P: default`. The
`security` label marks the topic; it does not change the kind here, because nothing was demonstrated that an
attacker can cause. `P: default` is the label every issue starts with. The priority judge may still raise the
suffix to `:mid`.

Framing: on #11352 the reporter wrote on 13 Dec that the issue there is the mismatch between documentation and
behaviour, and our account agreed on 14 Dec that the leak framing of the original write-up was wrong. The planned
text for this finding therefore says in its first paragraph that no qube can cause the failure and that it is a
hardening fix.
