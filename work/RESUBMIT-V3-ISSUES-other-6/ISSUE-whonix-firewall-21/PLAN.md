# PLAN: Whonix/whonix-firewall#21 issue body rework

## Problem
`whonix-workstation-firewall` keeps its rules in `table inet filter`, but the rule that should reject everything except TCP on output is `ip protocol != tcp`, which matches IPv4 packets only, so IPv6 UDP and ICMPv6 skip it. In a `whonix-workstation-18` qube `eth0` has a link-local IPv6 address by default, and a live run saw IPv6 UDP and ICMPv6 from the workstation reach the gateway's `vif`; nothing showed them going past the gateway. Our open PR Whonix/whonix-firewall#22 fixes it with `meta l4proto != tcp` and carries the live runs.

The current body names a netns-only test, a stale patch link and "95/95 checks"; the live Qubes run came later.

## Options
A. Pointer only: two sentences (what the firewall lets out, where it was seen), "Fixed by #22", proof link, trailer.
B. Pointer plus steps: symptom in two sentences, three numbered steps (send IPv6 UDP from the workstation as `user`, capture on the gateway's `vif`, compare with IPv4 UDP), actual result, the limit (seen only up to the gateway's `vif`), "Fixed by #22", one fold with decisive lines (base: IPv6 sent, IPv4 rejected, 5 packets captured), proof link, trailer.
C. Full standalone report. Rejected: duplicates the PR.

## Maintainers' preference (evidence)
- whonix-firewall has no other GitHub issues (search returned 0); Whonix/kloak examples #13, #4, #10 are short, concrete reports, one with a "Fixes" line.
- ben (12 Dec): issue short when a PR exists.
- B, kept short: the steps need test scripts from the proof, so they may be compressed to one sentence plus the fold. Council to judge whether steps add value here.

## Kind and title
- `[bug:low]` stays. PR #22 itself says "Nothing here shows it going past the gateway, so this is defense in depth." No security-grounds paragraph; one limit sentence stays (it changes how a maintainer weighs it).
- Title change proposed: from the mechanism ("whonix-workstation-firewall: ip protocol != tcp in table inet matches only IPv4, missing IPv6 non-TCP") to the symptom: "Workstation firewall doesn't reject non-TCP IPv6 output [bug:low]". D3.3: symptom, no component prefix, never the fix.

## What goes where
- Visible: symptom, who (Whonix-Workstation in Qubes, IPv6 link-local on by default), what was seen, the limit, fix pointer.
- Fold: decisive base-run lines quoted in PR #22.
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6c16a5373183411604deab80146a28d18d5725f/proofs/Whonix__whonix-firewall__22/README.md
- Dropped: netns test, 95/95 count, patch link.

## Decision
Option B compressed (round-1 RESPONSES.md): symptom, precondition exactly as tested, counts per protocol, limit to the gateway interface, only commands that ran as written, one plain fold, "proposed fix: #22". Title: "Whonix-Workstation firewall lets outgoing IPv6 UDP and ICMPv6 Echo Requests through [bug:low]". Preference is an editorial choice, not a whonix-firewall convention.
