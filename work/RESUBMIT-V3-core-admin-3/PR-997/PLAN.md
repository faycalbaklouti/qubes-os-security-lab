# Plan: QubesOS/qubes-core-admin#997 brought to the 15 Dec standards

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3), 16 Dec 2026.

## Problem

Once the UDP forwarding service of QubesOS/qubes-core-agent-linux#703 (ours, open, head 47c7d183) is installed, a wildcard `allow` rule in a policy file numbered above 90 lets one qube reach another qube's UDP ports; the same wildcard doesn't open TCP forwarding, because `90-default.policy` has an explicit deny for `qubes.ConnectTCP` and none for `qubes.ConnectUDP`. The PR (head 6a5c0d0a, one commit, 7 lines in `qubes-rpc-policy/90-default.policy`) adds the deny. Its patch and its first text were written by GPT 6.2 Astra (DEEP-ATTRIB), so under the rule of this rework that code can't stay as it is.

## Code: options

1. Reuse the held rework of lane RESUBMIT-CODE-core-admin-w2a: commit e3e4525e on main a9419362 (tree 0a3e698a), four lines written by Claude Fable 5.2 in the form of the `qubes.ConnectTCP` block above it (a one-line warning in the form marmarek used in 9cc6050e, an example, one `@anyvm @anyvm deny` line). It drops the PR's `@anyvm dom0 deny` line, which the file has for no similar service. Parser run and live run of 14 Dec (bare-metal 4.3.2, three arms) and a clean shape round (COUNCIL/RESUBMIT-w2a-PR997 round 4) are on record; the proof is published at tracker 13df56b3. The policy file has not changed on main since a9419362.
2. Keep 6a5c0d0a. Not allowed here (GPT-written code), and it is larger than the TCP block it copies.
3. Close the PR. Against it: #703 points to this PR for its default deny, and maintainers are reviewing #703.

Choice: 1, with a new shape round on the final tree.

## Commits

One commit, as on the rework. The repository has no unit test for default policy lines, and marmarek's own commits that add policy lines add none; the qrexec parser run and the live run are the evidence. So there is no test commit to split off.

## Text: options

A. What breaks once #703 is installed (a late wildcard allow opens UDP forwarding between qubes, which the same wildcard doesn't do for TCP), the cause in one sentence, the change in one sentence, the behaviour change for administrators in one clause (a rule for the service now goes in a file numbered below 90, as for `qubes.ConnectTCP`). Bold Testing fold (three to five sentences: bare-metal 4.3.2, the dom0 package rebuilt as an RPM with the #703 guest packages, signed package, rebuilt package, signed package again; the example rule and `qvm-connect-tcp` worked in all three; proof link) and one fold with the decisive lines (the late wildcard: answered before, refused after). `Related to QubesOS/qubes-issues#11335`, `For: https://github.com/QubesOS/qubes-core-agent-linux/pull/703`, then the disclosure sentence.
B. One sentence plus the companion link. Against it: the reader then has to open #703 to see why a deny is needed.

Choice: A. The tag stays `[feat:mid]`: nobody is affected before #703 is merged and installed, so there is no security claim.

Title: unchanged, `Deny qubes.ConnectUDP by default like qubes.ConnectTCP [feat:mid]` (the commit subject plus the tag).

Reply: none; nobody but the coverage bot has commented.

## Records

Proof: the published page at tracker 13df56b3 (proofs/QubesOS__qubes-core-admin__997-revision) describes exactly this commit. A short new proof folder adds the CI runs of this commit and its base and links that page. Models: the earlier steps from the w2a lane's records (Fable 5.2) and DEEP-ATTRIB (the replaced head by GPT 6.2 Astra), this lane's steps from its transcript.
