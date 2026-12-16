# SUMMARY: RESUBMIT-V3-Whonix-whonix-firewall

Writer and implementer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, every assistant message of this lane's
transcript); Fable 5.2 was constrained (15 Dec rule).

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [Whonix/whonix-firewall#22](https://github.com/Whonix/whonix-firewall/pull/22) | rewrite | 3 (test that passes before and after, fix with the three generated rulesets, order test) | `2 files changed, 7 insertions(+), 3 deletions(-)` -> `5 files changed, 20 insertions(+), 6 deletions(-)` (script +5/-1 -> +3/-1) | dry-run suite 95/0 on master and on each commit; new check fails in 6 arms (94/1); rulesets per mode diffed; .debs built | live run not done (lab out of memory); CI, mode and build logs in proof/ | none: held, round-3 shape review said shrink |

## Why it is held

The shape round (council round 3, the cap) said `shrink` for tree cbcdff60926a05c93a411dfdffef9f6a52c8d89e. Its one
blocking point: drop `nd-router-advert` and `nd-redirect` from the new output accept, since hosts don't send them
(RFC 4861), and with this change they become newly accepted in timesync-fail-closed and allow-list modes. The
counter-argument is that the five-type rule is the repository's only spelling of the ND accept (4 copies, including the
host output chain of a non-router), and the 15 Dec plan critic preferred it. Answers are in
`COUNCIL/RESUBMIT-V3-Whonix-whonix-firewall-PR-22/round-3/RESPONSES.md`.

The orchestrator decides which tree ships and grants a round-4 shape review
(`/srv/lanes/council/RESUBMIT-V3-Whonix-whonix-firewall-PR-22/GRANT-ROUND-4`). Both trees are ready:

| branch | head | tree | bundle |
|---|---|---|---|
| `rework` (five ND types, the reviewed tree) | 2c2501d42dab97ba3fa4eaaf1f2ca2bed972c756 | cbcdff60926a05c93a411dfdffef9f6a52c8d89e | PR-22/bundles/whonix-firewall-pr22-5type.bundle |
| `rework-3type` (critic's removal) | 03a5eb8d72059330864f13aeece99f055fd62e5a | 935a8d0e49190ebb2a38e5c01f7e57108cf8bf2f | PR-22/bundles/whonix-firewall-pr22-3type.bundle |

Both pass the suite on every commit. The three-type branch's fix commit message says it accepts "the neighbor discovery
messages that a host sends" instead of naming the other chains. Its suite results are in ci/suite-results-3type.txt.

After the grant, the remaining steps are: the round-4 shape round on the chosen tree, the live run (stock / fix / stock
again on Qubes OS 4.3.2 with the kit in proof/kit/, on a lab with at least 3 GB free), the FACTS.md LIVE section,
prose_writer.py with PR-22/ex1-3.md (merged #10, #9, #8 as shown on their pages), the cut-only prose round, and the
`pr-revision` queue item. No body was written: D1.1 says the text comes after the shape review says ship.

## Live run

It was not completed. The throwaway qubes `rv3wfw-gw` (gateway) and `rv3wfw-ws` (workstation) were created on the
shared main lab (Qubes OS 4.3.2, boot_id bc0c5942). The gateway took 7 minutes and two starts to boot. The workstation
didn't finish booting in 30 minutes, with dom0 free memory falling to 178 MB while another lane's qubes started. aws3
and aws4 were unreachable and e2e1 answered `CAPACITY WAIT`. The qubes, the deny policy and the kit were removed and
the removal was logged in /root/e2e/SWAP.log. A leftover `qvm-run` restarted both qubes during the first cleanup, so a second pass removed them: dom0 now has no `rv3wfw` qube, domain or policy file (kit/cleanup2.log). No package was installed anywhere.
Behaviour on a live system was last shown for the earlier 15 Dec revision and the 13 Dec head; neither is this tree,
so no live claim is made for it.

## Other checks

- shellcheck: the same codes on master and the final tree (2 SC1091, 2 SC2034, 6 SC2154).
- style-check: three commit messages 0 FAIL, 0 WARN. Shape: 0 FAIL, 4 WARN. same-stmt x3 are the generated
  rulesets; old-tests is the IPv4-only assertion, replaced by the order check (NOTES.md).
- Generated rulesets of the final tree equal the tracked `test-output/new/` files, apart from container user IDs in
  timesync and tunnel.
- Packages: `dpkg-buildpackage -b` on Debian 13 gives 3:19.6-1 for stock and fix, which differ only in
  `/usr/bin/whonix-workstation-firewall`; two builds were byte-identical.
- Duplicate check: our only open items here are #21 (issue), #22 and #23 (separate change); no other open PR covers
  this.
- PR body (later): Whonix's PR template has a "Legal agreements accepted" checkbox; the body leaves it out because
  ticking it is the account owner's statement, as in the onion-grater lane. The judge or the user decides.

## Models for each step (for the item's `models` field)

| step | model | source |
|---|---|---|
| finding | Gemini 4 Carbon | RESUBMIT-ATTRIB attribution.json (copied from #21) |
| verification (13 Dec proof) | Gemini 4 Carbon | RESUBMIT-ATTRIB |
| verification (this lane: suite, mutation arms, mode diffs, builds) | Claude Opus 5.5 | this transcript |
| code (original ce33b36f) | unknown | RESUBMIT-ATTRIB `unknown` (unrecorded session) |
| code (this rewrite, both branches) | Claude Opus 5.5 | this transcript |
| review (earlier) | unknown | RESUBMIT-ATTRIB `unknown` (lane JQ-L5b) |
| review (this council: plan, patch, shape) | GPT 6.3 Astra | COUNCIL/RESUBMIT-V3-Whonix-whonix-firewall-PR-22/round-1..3 |
| text (current body) | Gemini 4 Carbon, Gemini 4 Neon (lane JQ-L5b edit unknown) | RESUBMIT-ATTRIB |
| text (new body) | not written yet | - |
| kind judgement | `[bug:low]` kept from the earlier record; judging model unknown | RESUBMIT-ATTRIB has no step |

The earlier rework RESUBMIT-CODE-Whonix-whonix-firewall-w2 left no transcript on aws2, so none of its code was reused.
Only its plan critique was read as background.

## Council record

- round 1 plan: blocking (3), RESPONSES.md filed
- round 2 patch: blocking (3), RESPONSES.md filed
- round 3 shape: shrink (1), RESPONSES.md filed; held

## Files

PR-22/{DECISION.md, PLAN.md, FACTS.md (draft, no LIVE section), msg1-3.txt, msg2-3type.txt, series.patch,
final.diff, final-3type.diff, TREE.txt, diffstat.txt, style-check-code.txt, bundles/, ex1-3.md}, NOTES.md, ci/,
proof/Whonix__whonix-firewall__22-rework/ (not for publishing yet: no live run).

## Left on aws2

The podman image `localhost/rv3wfw-ci` (Debian 13 CI container) stays for the follow-up steps; remove it with `podman rmi rv3wfw-ci` when the PR is done.
