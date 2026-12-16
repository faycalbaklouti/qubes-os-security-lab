# RESUBMIT-V3-ben-grande-qusal: summary

Writer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`; Fable was unavailable at lane start, see family.note). Critic in every council round: GPT 6.3 Astra.
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T04:30Z (no compaction in this lane). Guide: there is no `references/repos/qusal.md`, so the repository's own CI files and CONTRIBUTE.md were read instead (PR-148/DECISION.md).

| PR | keep or rewrite | commits | diff vs `main` before / after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| ben-grande/qusal#148 `[bug:mid]` | rewrite (the original code was Gemini-written, one commit held four changes, and the DNS fix piled up rules in `custom-forward`) | 1 -> 3 (`fix: validate WireGuard Endpoint in qvm-wireguard`, `fix: limit the no-DNS drop to client port 53`, `fix: let audio qubes receive audiovm events`); the `bitcoin-clinet` typo fix is moved to a tracker note | 5 files 41+/12- -> 4 files 30+/11- | CI checks on each commit pass; harness 19/19 on the branch (main 13 failed); end to end on bare-metal Qubes OS 4.3.2 (perf3bm, KSM off): every arm passed, with stock, branch and per-commit revert trees | PR-148/harness/ (e2e.log, harness-output.txt, scripts), not published yet | **none: held.** Shape round 3 said `shrink` (one point: don't echo the rejected Endpoint value from the WireGuard qube on dom0's stderr). The fix is prepared as candidate tree `b7df35c0`, but the three-round limit stops this lane. See PR-148/HOLD.md |

## Records

- Decision: PR-148/DECISION.md. Plan: PR-148/PLAN.md. Facts for the body: PR-148/FACTS.md (complete, with verification). Body not written: it needs the prose round, which would be round 5.
- Council: /srv/lanes/council/RESUBMIT-V3-ben-grande-qusal-PR-148/round-1 (plan, blocking 6, all answered), round-2 (patch, blocking 3, answered), round-3 (shape on tree 830a88df, shrink, answered). RESPONSES.md is in each round, also on the lab host under COUNCIL/.
- Shortstat per round: old head 41+/12-; round 1 27+/11-; round 2 28+/11-; round 3 30+/11-. The growth came from parser fixes for inputs that the round-2 critic reproduced (`51820`, `[::1]:extra:51820`), and the harness covers them.
- Bundles: PR-148/qusal-pr148-830a88df.bundle (shape-reviewed tree), PR-148/qusal-pr148-r4-b7df35c0.bundle (candidate). Both have author and committer faycalbaklouti, are unsigned and carry no trailers.
- Reply: none owed (ben's three threads of 11 Dec were answered on 12 Dec; his DNS thread is his own to-do).
- Tracker note: PR-148/TRACKER-NOTE-bitcoin-client-tag.md (style-check: 0 FAIL, 1 WARN W11, kept because the fix line needs the file path and both tag spellings).
- style-check on the branch (`--kind shape`): 0 FAIL, 1 WARN (33 changed non-test lines, over 30). The reason: there are three separate fixes; qvm-wireguard takes 27 of the lines, for parsing, splitting and validating one endpoint, and no smaller form handled the cases the critic reproduced. Commit messages: 0 FAIL, 0 WARN.
- Lab use: throwaway qubes `e2e-q148-*` on perf3bm, all removed (cleanup line in e2e.log), the policy file removed, /root/e2e/q148 removed, no package swap.

## Models for each step (PR-148/models.json)

| step | model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB) |
| verification | Claude Opus 5.5 (this lane: harness, end-to-end run); earlier Claude Opus 5.5 (I-qusal148, TR2d), Claude Fable 5.2 and Gemini 4 Carbon (advisory 56 review field) |
| code | Claude Opus 5.5 (this lane, all lines written again; the earlier code by Gemini 4 Carbon and Claude Opus 5.5 was not reused) |
| review | GPT 6.3 Astra (council rounds 1-3); earlier Claude Opus 5.5 (CJ-148) |
| text | not written yet (held); commit messages and lane notes by Claude Opus 5.5 |
| kind judgement | Claude Opus 5.5 (`[bug:mid]` kept) |
