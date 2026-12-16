# SUMMARY: RESUBMIT-V3-Whonix-whonix-firewall

Writer and implementer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, every assistant message of this lane's
transcripts, `attempt-1/out.jsonl` and `out.jsonl`); Fable 5.2 was constrained (15 Dec rule, family.note).

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [Whonix/whonix-firewall#22](https://github.com/Whonix/whonix-firewall/pull/22) | rewrite (three-type tree 935a8d0e, the orchestrator's pick) | 3: test that passes before and after, fix with the three generated rulesets, order test | `2 files changed, 7 insertions(+), 3 deletions(-)` -> `5 files changed, 20 insertions(+), 6 deletions(-)` (script +5/-1 -> +3/-1) | dry-run suite 95/0 on master and each commit; order check fails in 6 mutation arms; per-mode rulesets; .debs; live run on Qubes OS 4.3.2 stock / fix / stock / fix plus normal use, passed | proof-for-publish/Whonix__whonix-firewall__22-rework/ | JUDGE-QUEUE/items/RESUBMIT-V3-Whonix-whonix-firewall-PR-22.json (`pr-revision`) |

## This session (16 Dec, after GRANT-ROUND-4)

- Tree: branch `rework-3type`, tree `935a8d0e49190ebb2a38e5c01f7e57108cf8bf2f`, head
  `dbf0f906707fe71ace07a7fa6a7cec5f49a81bc7`. The fix commit message was rewrapped so "timesync-fail-closed" is not
  split across lines; the tree is unchanged (checked in ci/r4-verify.sh, which fails on any tree change).
- Round 4 (shape, GPT 6.3 Astra): ship, 0 blocking points; RESPONSES.md and TREE_HASH in the round folder.
- Re-verified on the final tree (ci/suite-results-r4.txt): suite 95/0 on master and on each commit; the order check
  fails (94/1) with the fix reverted, rules swapped, both below the full-mode accept, ND verdict drop,
  nd-neighbor-advert removed, and the five-type list; full, timesync and ip-list rulesets change by the two lines,
  allow-udp and tunnel identical, all `nft --check` ok; stock and fix 3:19.6-1 packages differ only in
  `/usr/bin/whonix-workstation-firewall`.
- Live run: main lab dom0 (Qubes OS 4.3.2 in KVM, boot_id bc0c5942-3438-4f30-a797-90a308f0e0b7), 07:28-07:58 UTC,
  dom0 free memory 2.2 to 5.2 GB. Throwaway gateway and workstation qubes from the Whonix 18 templates. Stock: IPv6 UDP
  (9 marked datagrams) and 4 ICMPv6 echo requests arrived on the gateway's interface; fix: IPv6 UDP sends fail with
  `Operation not permitted`, only ND and TCP arrive (ND accept counter 6); stock again leaks again; fix again blocks
  again; with the fix, `IsTor:true` and torproject.org 200, timesync-fail-closed sdwdate succeeds and full mode loads.
  In the first fix arm the log ends 3 s into the normal-use `curl` with no output; the check was repeated three times
  with output. In ip-list mode nothing leaves on either build and the ND counter stays 0, so no live ND claim is made
  for that mode. Qubes, policy and kit removed (`CLEANUP vms_left=0 policy_left=0 xl=0`, END line in SWAP.log).
- Body: prose_writer.py (claude-opus-5-5) -> template checklists and "Changes" label removed, disclosure sentence
  added -> cut-only prose round 1 of RESUBMIT-V3-Whonix-whonix-firewall-PR-22-body (clean, 10 cuts taken) -> body.md
  and title.txt are the round's cut files byte for byte.
- New title: `workstation firewall: reject IPv6 non-TCP output too [bug:low]` (the fix commit's subject plus the tag).

## style-check answers

- Commit messages: 0 FAIL, 0 WARN on all three (INFO only).
- Shape (`--kind shape`): 0 FAIL, 4 WARN. same-stmt x3 are the generated rulesets in test-output/new/, which hold
  the rule once each by nature; old-tests is the IPv4-only assertion, replaced by the order check that covers it.
- Body (`--kind pr-body`): 0 FAIL, 2 WARN. T1 framing_opener "In its default full mode," stays because the mode is
  part of the symptom (allow-udp mode lets UDP out by design); S6 long_sentence on the disclosure stays because the
  rule asks for one sentence.
- Proof README (`--kind issue`): 0 FAIL, 0 WARN.

## Council record

| item | round | kind | critic | result |
|---|---|---|---|---|
| PR-22 | 1 | plan | GPT 6.3 Astra | blocking (3), answered |
| PR-22 | 2 | patch | GPT 6.3 Astra | blocking (3), answered |
| PR-22 | 3 | shape (five-type tree cbcdff60) | GPT 6.3 Astra | shrink (1), held; orchestrator picked the removal |
| PR-22 | 4 | shape (three-type tree 935a8d0e, GRANT-ROUND-4) | GPT 6.3 Astra | ship |
| PR-22-body | 1 | prose (body and title) | GPT 6.3 Astra | clean |

Every round has RESPONSES.md, on aws2 and in the lab host's COUNCIL copies.

## Models for each step (the item's `models` field)

| step | model | source |
|---|---|---|
| finding | Gemini 4 Carbon | RESUBMIT-ATTRIB (copied from #21) |
| verification (13 Dec proof) | Gemini 4 Carbon | RESUBMIT-ATTRIB (lane L5b) |
| verification (suite, mutation arms, modes, builds, live run 16 Dec) | Claude Opus 5.5 | this lane's transcripts |
| code (original ce33b36f) | unknown, not kept | RESUBMIT-ATTRIB patch: none recorded |
| code (this rewrite) | Claude Opus 5.5 | this lane's transcripts |
| review (earlier) | unknown | RESUBMIT-ATTRIB review: none recorded |
| review (council, 5 rounds) | GPT 6.3 Astra | COUNCIL records |
| text (new body) | Claude Opus 5.5 (prose_writer.py session), cuts by GPT 6.3 Astra | prose-writer.log, COUNCIL body round 1 |
| text (old body, replaced) | Gemini 4 Carbon, Gemini 4 Neon | RESUBMIT-ATTRIB |
| kind judgement | `[bug:low]` kept; earlier judging model not recorded; re-checked by Claude Opus 5.5 | RESUBMIT-ATTRIB, this lane |

No refusal fallback answered in this lane. Earlier rework RESUBMIT-CODE-Whonix-whonix-firewall-w2 has no transcript on
aws2, so none of its code was reused.

## For the judge

- Proof folder to publish: `proof-for-publish/Whonix__whonix-firewall__22-rework/` (README.md by Claude Opus 5.5).
  `PROOF_URL` appears once in body.md.
- The older queue item `L5b-whonix-firewall-22-body` (a Gemini-drafted body edit of the old head) is superseded by
  this one.
- The Whonix PR template's "Legal agreements accepted" box is left out (the account owner's statement; the user
  decides), as in the onion-grater lane.
- Duplicate check: our open items in this repository are issue #21, PR #22 and PR #23 (a separate change); no other
  PR covers this.

## Left on aws2

The podman image `localhost/rv3wfw-ci` stays until the PR is pushed; remove it with `podman rmi rv3wfw-ci` afterwards.
Scratch in /var/tmp/rv3wfw (trees, build output) can be deleted.
