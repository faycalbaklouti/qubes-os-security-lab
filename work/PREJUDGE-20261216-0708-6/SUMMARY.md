# PREJUDGE-20261216-0708-6: pre-judge of six rework items

Judge: Claude Opus 5.5 (anthropic/claude-opus-5-5; every assistant message of this session, no refusal fallback). Checked 2026-12-16T07:30:55Z.
skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-16T07:14Z
Final live read: one anonymous API read per PR (~07:5xZ) plus `git ls-remote refs/pull/N/head` just before writing; every head equals the item's pr_head_seen, and nobody but us has commented on or reviewed any of the six PRs.
Style-check outputs, commit texts and verdict copies: `out/<id>/` in this lane dir.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-mirage-mirage-qubes-PR-84 | post | Shape r3 ship on tree db789b82, final commits each build and pass dune runtest (work/build/percommit2.log), body = clean cut text + 135db2a permalink, no other activity | body 0 FAIL / 1 WARN (S6 disclosure); commit-msg 0 FAIL / 1 WARN x4 (lowercase subject, repo style); shape 0 FAIL / 1 WARN (33 lines, 22 deletions, answered r3) |
| RESUBMIT-V3-notification-proxy-PR-24 | hold | Plan round 3 blocking at the cap with no orchestrator line (the lane asked for one); body rounds 2 and 3 lack RESPONSES.md (r3 reader quoted a sentence, no answer). Fix: orchestrator line in RESUBMIT-V3-notification-proxy/ORCHESTRATOR-DECISIONS.md (or GRANT-ROUND-4) + lane writes RESPONSES.md for body r2/r3 | body 0/0; commit-msg 0/0; shape 0/0 |
| RESUBMIT-V3-openqa-tests-qubesos-PR-70 | hold | body.md rejects cut 4 of prose r2 (sentence split, kept for fold length): not a restored fact. Fix: openqa lane takes the cut, or orchestrator accepts it (same line can settle plan r2, blocking with its one point applied) | body 0/0; commit-msg 0 FAIL / 1 WARN (api: prefix, marmarek's for this file); shape 0 FAIL / 1 WARN (73 lines, reason in DECISION.md) |
| RESUBMIT-V3-reynir-qubes-mirage-ssh-agent-PR-20 | post | Shape r3 ship on 5233894b (rebased on master 2ea4df8), length check dropped as reynir suggested on #19, body/title = clean cut text + permalink, body round settled by the orchestrator line | body 0 FAIL / 2 WARN (lead names `ssh-add`, the command users type; S6 disclosure); commit-msg 0/0; shape 0 FAIL / 1 WARN (same lead) |
| RESUBMIT-V3-robur-coop-qubes-miragevpn-PR-25 | post | Shape r2 ship on 24db84bb (same tree as the tested head), Claude rewrite of the Gemini patch, body/title = r3 cut text + permalink | body 0/0; commit-msg 0 FAIL / 1 WARN (lowercase subject, repo style); shape 0/0 |
| RESUBMIT-V3-rust-vmm-PR-1 | hold | Body changes "code" to "bug" in a sentence no cut touched (the restored "Ordinary mappings behave as before." is allowed). Fix: rust-vmm lane takes the cut wording, or orchestrator accepts the word in RESUBMIT-V3-rust-vmm/ORCHESTRATOR-DECISIONS.md | body: tool crash on --repo QubesOS/rust-vmm (no PR stats); with qubes-gui-rust stand-in 0 FAIL / 3 WARN (lead/T1 name the only affected mapping mode; W11 three public methods whose behaviour changes); commit-msg 0/0 x7; shape 0 FAIL / 6 WARN (size counts the in-file test module; shared helper called from 3 methods; repeated test setup line; lead) |

## WARN answers (one sentence each)
- S6 on the disclosure (mirage-qubes, reynir): the 15 Dec rule requires the disclosure as one sentence.
- Lowercase-subject WARN (mirage-qubes, miragevpn): both repositories' logs use lowercase subjects (`update hashsum`, `fix ...`), as the lanes recorded.
- `api:` prefix (openqa): marmarek uses it for this file.
- Size WARNs (mirage-qubes 33, openqa 73, rust-vmm 223): mirage is mostly deletions, openqa replaces two copies with one helper, and rust-vmm counts its `#[cfg(test)]` module as code (112 non-test lines across six access paths).
- rust-vmm `same-stmt` on `check_permanently_mapped()`: that is the one shared check, called from three methods instead of three copies of the logic.
- rust-vmm `same-stmt` on `MmapRange::initialized(true)`: a one-line test setup repeated in the tests commit; minor, not blocking.
- Lead WARNs (reynir, rust-vmm): `ssh-add` is the command users type, and the MmapXenFlags mode is the only mode with the bug.
- W11 (rust-vmm): the three method names are the public API whose behaviour changes.

## Model record (this lane)
- Judging, all checks, verdicts, this summary: Claude Opus 5.5 (session transcript: 60 of 60 model-tagged assistant entries anthropic/claude-opus-5-5). No council round was re-run; no subagent.
- Authorship checked from transcripts on aws2 (lanes4 was not needed: every lane transcript was on aws2): the six lanes are claude-opus-5-5 only; EXP-U46-FABLE-PR (openqa code) is claude-fable-5-2 + claude-opus-5-5; REYNIR-19-REPLY is claude-opus-5-5. Body writers (WRITER-OUT): opus-5-5 (mirage, openqa, reynir, rust-vmm), fable-5-1 (notification-proxy, miragevpn).

## Follow-ups (not part of the verdicts)
- style_check.py crashes on `--kind pr-body --repo QubesOS/rust-vmm` (`words_info` formats None with %d when a repository has no merged-PR stats).
- No priority verdict (PRIORITY-*) or SEC-KIND-XFAM confirmation covers any of the six; the tags match their linked issues (#83, #11355, #19, #24, rust-vmm#221).
