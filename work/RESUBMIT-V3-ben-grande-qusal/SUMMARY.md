# RESUBMIT-V3-ben-grande-qusal: summary

Writer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`; Fable was unavailable at both lane starts, see family.note). Critics: GPT 6.3 Astra (rounds 1-3); Gemini 4 Neon via ai-gateway (round 4, after Astra returned an empty answer).
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T04:30Z; loaded again in the resumed session 2026-12-16T06:22Z (no compaction). Guide: there is no `references/repos/qusal.md`, so the repository's own CI files, `.shellcheckrc` and CONTRIBUTE.md were read instead (PR-148/DECISION.md).

| PR | keep or rewrite | commits | diff vs `main` before / after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| ben-grande/qusal#148 `[bug:mid]` | rewrite (the original code was Gemini-written, one commit held four changes, and the DNS fix piled up rules in `custom-forward`) | 1 -> 3 (`fix: validate WireGuard Endpoint in qvm-wireguard`, `fix: limit the no-DNS drop to client port 53`, `fix: let audio qubes receive audiovm events`); the `bitcoin-clinet` typo fix moved to a tracker note | old head 5 files 41+/12-; round-4 candidate b7df35c0 4 files 30+/11-; new tree effefb88 4 files 30+/13- | CI lints on each commit pass; harness 22/22 on effefb88 under mawk and gawk (main 15 failed, b7df35c0 3 failed: the multi-line cases); end to end on bare-metal Qubes OS 4.3.2 (perf3bm, KSM off) ran on the round-3 tree 830a88df only | PR-148/harness/ (e2e.log for 830a88df, harness-output-r5.txt), not published | **none: held.** Round 4 (shape, b7df35c0) said `shrink`: the `grep -qx` checks let a multi-line reply from the WireGuard qube through (reproduced). Fixed on tree effefb88, which has had no shape round; council.py allows no round 5. See PR-148/HOLD.md |

## Records

- Decision: PR-148/DECISION.md. Plan: PR-148/PLAN.md. Facts: PR-148/FACTS.md (updated for effefb88; the end-to-end lines still refer to 830a88df). Body not written.
- Council: /srv/lanes/council/RESUBMIT-V3-ben-grande-qusal-PR-148/round-1 (plan), round-2 (patch), round-3 (shape on 830a88df, shrink), round-4 (shape on b7df35c0, shrink, GRANT-ROUND-4). Each round has RESPONSES.md, and the lab host has copies under COUNCIL/.
- Round-4 outcomes: BLOCKING `grep -qx` per-line checks: accepted, reproduced under dash and bash --posix, fixed in qvm-wireguard with `case` patterns (the `qvm-port-forward` idiom). NON-BLOCKING whitespace strip: rejected, because wireguard-tools `config_read_line()` strips the same way. NON-BLOCKING trailers: accepted, `For: https://github.com/ben-grande/qusal/issues/147` (ben's form, 25 times in his log).
- Shortstat per round: old head 41+/12-; round 1 27+/11-; round 2 28+/11-; round 3 30+/11-; b7df35c0 30+/11-; effefb88 30+/13-. The 2 extra deletions come from main's `if` line and its message line, which now carry the single error path.
- Bundles: PR-148/qusal-pr148-830a88df.bundle, PR-148/qusal-pr148-r4-b7df35c0.bundle, PR-148/qusal-pr148-r5-effefb88.bundle (new tree; head bbd72b9c91e155eaef686cb5ef965d0f34079efc). All have author and committer faycalbaklouti, are unsigned and carry no tool trailers.
- style-check on effefb88: `--kind shape` 0 FAIL, 1 WARN (35 changed non-test lines, over 30). The reason: there are three separate fixes, and the qvm-wireguard part (29 lines) parses, splits and checks one endpoint in two address forms; each line answers a case the critics reproduced. `--kind commit-msg`: 0 FAIL, 0 WARN on all three commits.
- Reply: none owed (ben's three threads of 11 Dec were answered on 12 Dec).
- Tracker note: PR-148/TRACKER-NOTE-bitcoin-client-tag.md (style-check 0 FAIL, 1 WARN W11, kept because the fix line needs the file path and both tag spellings).
- Lab use: the earlier session's throwaway qubes `e2e-q148-*` on perf3bm were all removed (cleanup line in e2e.log). This session created no qubes and took no lock.

## Models for each step (PR-148/models.json)

| step | model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB) |
| verification | Claude Opus 5.5 (this lane: harness, end-to-end run on 830a88df, round-4 repro and 22-case harness); earlier Claude Opus 5.5 (I-qusal148, TR2d), Claude Fable 5.2 and Gemini 4 Carbon (advisory 56 review field) |
| code | Claude Opus 5.5 (this lane, all lines written again, including the round-4 change; the earlier code by Gemini 4 Carbon and Claude Opus 5.5 was not reused) |
| review | GPT 6.3 Astra (council rounds 1-3); Gemini 4 Neon (round 4); earlier Claude Opus 5.5 (CJ-148) |
| text | not written yet (held); commit messages and lane notes by Claude Opus 5.5 |
| kind judgement | Claude Opus 5.5 (`[bug:mid]` kept) |
