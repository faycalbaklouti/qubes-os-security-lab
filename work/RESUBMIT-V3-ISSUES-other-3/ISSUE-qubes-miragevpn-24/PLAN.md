# PLAN: robur-coop/qubes-miragevpn#24 (issue-edit, [bug:mid])

## Problem
UDP replies that come back through the VPN tunnel as IPv4 fragments never reach the client qube: `ingest_public` reassembles them with `Fragments.process` but drops the result (`_packet`) and hands the raw fragment to `Nat.of_ipv4`. On the bare-metal run, 0 of 6 fragmented replies (2,500 and 3,500 bytes) reached the client on `main`, 6 of 6 with our PR #25.

## Thread state
No comments, no maintainer word, nothing quoted. Our PR #25 ("Fixes #24") is open and carries the explanation and the test table.

## What is wrong in the current body
A strikethrough with an editing note ("removed 12 Dec ..."), a title made of function names, an obsolete shim-harness line and a short-sha diff link that #25 supersedes.

## Options
A. Cut only the strikethrough and the obsolete harness line, keep the title. Smallest change, but the title still names code, not what the user sees.
B. Short pointer (maintainers' steer, 12 Dec: when our PR carries the fix, the issue stays short): symptom first, cause in one sentence with one permalink (`unikernel.ml` L230-231 at `1028780`), "#25 fixes it", the decisive result lines in one fold, proof link. New title stating the symptom.
C. Add copy-paste reproduction steps. The run used a custom UDP payload server in an OpenVPN server qube; there is no one-line command a maintainer can paste without that setup, and inventing one (for example a large `ping`) would be untested. The proof page describes the topology. No.

## Maintainers' preference (evidence)
Issues robur answered here are plain prose with log excerpts (#19 by palainp: three short paragraphs, then the log; #16: prose and one log line; #13: prose). No headings, no tables. So B, prose plus one small result block.

## Decision (to confirm after round 1)
B. New title: "Fragmented UDP replies through the tunnel never reach the client qube [bug:mid]" (tag kept). Proof: tracker `proofs/robur-coop__qubes-miragevpn__25/README.md`.

## Decision after round 1
B, revised as in round-1/RESPONSES.md (/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-qubes-miragevpn-24/round-1/RESPONSES.md).
Precedent, not a maintainer request: https://github.com/robur-coop/qubes-miragevpn/issues/19, https://github.com/robur-coop/qubes-miragevpn/issues/16, https://github.com/robur-coop/qubes-miragevpn/issues/13 (prose with log excerpts).
