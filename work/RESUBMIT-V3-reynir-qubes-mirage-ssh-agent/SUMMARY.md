# RESUBMIT-V3-reynir-qubes-mirage-ssh-agent: summary (16 Dec 2026)

Writer model for this lane: Claude Opus 5.5 (Fable 5.2 constrained). No duplicate: our only items on this repository
are #19 and #20, and this lane supersedes the held REYNIR-20-rebase item and its TIGHTEN-POSTS r21 body.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#20](https://github.com/reynir/qubes-mirage-ssh-agent/pull/20) | rewrite: rebased on master 2ea4df8, length wrapper dropped (reynir on #19), prefix check accepts only `+` or a space after the name (shape round 2) | 1 (no tests in the repository, nothing to split) | before `af8e68b` vs `d25eb2a`: 1 file, +12/-5; after `66ea7d8` vs `2ea4df8`: 1 file, +3/-3 | container build of master and the branch (same lockfile, no warnings); bare-metal Qubes OS 4.3.2 run of master, the earlier rebase tree and this tree, sections A-H | `proof-for-publish/reynir__qubes-mirage-ssh-agent__20-v3/` (to publish; PROOF_URL in body.md) | queued: `JUDGE-QUEUE/items/RESUBMIT-V3-reynir-qubes-mirage-ssh-agent-PR-20.json` (kind `pr-revision`) |

## Council record

The code item `RESUBMIT-V3-reynir-qubes-mirage-ssh-agent-PR-20` ran plan (round 1), shape (round 2, verdict shrink) and
shape on the changed tree (round 3, verdict ship, tree `5233894b14f67deb97d2e4b0ff5db4b7f1c8f630`). As the
orchestrator decided (16 Dec 05:53Z), the body's prose round ran as round 1 of its own item
`RESUBMIT-V3-reynir-qubes-mirage-ssh-agent-PR-20-body` on 16 Dec 06:23-06:28Z. It came back RESULT: clean. GPT 6.3 Astra
made 8 cuts to body.md and Gemini 4 Neon made none to title.txt. The cut text is the final body.md byte for byte, with
no fact restored (round-1/RESPONSES.md). The title is unchanged.

## What reynir last asked

Nothing from him on #20 itself (snapshot of 16 Dec 06:16Z). On #19 he asked for a documentation reference for the
`+` form (we answered on 14 Dec 10:44Z). He also said the length limit "likely belongs to ocaml-ssh-agent". This
revision drops the length wrapper from #20 and cites QubesOS/qubes-core-qrexec@8462c4cb in the body, which answers
both. He hasn't answered our question on #19 about where the length check should go, so #19 stays open (`Related to #19`).

## Findings during the rework

- The shape review found that the earlier rebase (tree `fb398ded`, any name starting with `qubes.SshAgent`) also
  accepted another service sharing the prefix. The live run confirms it: `qubes.SshAgentOther+` got identities on
  that tree, `Wrong prefix` on master and on the final tree. That was a behaviour change beyond the bug, now gone.
- Follow-up, not prepared (non-security, your call): the message length check in reynir/ocaml-ssh-agent's
  `ssh_agentc_message`. reynir agreed it "makes sense to do"; our #19 comment asking where he wants it is unanswered.

## Models for each step (from this transcript, the council records and RESUBMIT-ATTRIB/attribution.json)

| Step | Model |
|---|---|
| finding | unknown (attribution.json: no record ties the finding to a session) |
| code | Claude Opus 5.5: prefix hunks by lane MV2, rebase by lane REYNIR-19-REPLY (195 of 195 assistant messages claude-opus-5-5), delimiter check by this lane |
| verification | Claude Opus 5.5 (earlier: L6-e2e-mirage, MV2, REYNIR-19-REPLY; this tree: this lane) |
| review | Claude Opus 5.5 (earlier JQ-MV2, MV); GPT 6.3 Astra (this council, rounds 1-3, and body prose round 1); Gemini 4 Neon via ai-gateway (title cut and reader, body prose round 1) |
| text | Claude Opus 5.5 (prose_writer.py; disclosure sentence and lead-sentence reorder by this lane); cuts by GPT 6.3 Astra, taken unchanged |
| kind judgement | unknown (`[bug:mid]` carried from #19; not re-judged here; no security claim) |

No refusal fallback answered in this lane.

## style-check

- Commit message: 0 failures, 0 warnings.
- Branch (`--kind shape`): 0 failures, 0 warnings; tree 5233894b, 6 changed lines.
- body.md after the prose cuts (`--kind pr-body`, final text): 0 failures, 2 warnings. The `lead` WARN is about `ssh-add`, kept because it is the
  command the user types and the symptom is its error. The S6 WARN is on the disclosure line, kept because the rule
  asks for exactly one sentence.
- Proof README (`--kind issue`): 0 failures, 2 warnings (W11 on the build commands and the dom0 package names, kept
  because a reader has to type or match them exactly).

## Edits to the writer's text before the prose round

- Moved "on Qubes 4.1 and later" after the main clause in the first sentence (T1 WARN). No fact changed.
- Appended the disclosure sentence from our records.

## Hosts and cleanup

- perf2bm (KSM off, no dom0 package change, start and end logged in /root/e2e/SWAP.log): the qubes `e2e-v3r20-ssh`
  and `e2e-v3r20-sshcli`, the policy file and kernel dirs were removed, and the leftover check reported 0.
  /root/e2e/V3R20 removed.
- aws2: scratch under /srv/lanes/RESUBMIT-V3-reynir-qubes-mirage-ssh-agent/tmp (clone, build tree, images).
