# Push instructions for the judge: QubesOS/qubes-core-agent-linux#704 (RESUBMIT-V3, 16 Dec 2026)

Security grounds, in the body's first lines: a compromised qube controls its own traffic and keeps connections it opened
before the user tightened its firewall rules; its net qube enforces the rules and should cut a connection a new rule blocks.
Precondition: the rules of a running qube are tightened while it has a connection to a port in a blocked range, or one
without a port (ICMP, GRE, ESP). Shown on bare-metal Qubes OS 4.3.2 with qubes-core-agent 4.3.48 (Fedora 44 and Debian 13
firewall qubes): the old connection to port 18080 and a running ping kept going; with this series both stopped. The tag
stays `[sec:mid]`.

## What is pushed

| | |
|---|---|
| Bundle | `PR-704/qubes-core-agent-linux-704.bundle`, ref `refs/heads/fix/firewall-conntrack-tightening`, prerequisite main `573c5c05`, sha256 `94792c3515996b5b80777989a273ab60cb2bd057f507f21049b6071d240f35bb` |
| Commits (unsigned) | `6c057e91` track the ICMP type (no behaviour change), `c4df40b5` the fix, `107e4926` the tests |
| Tree, as reviewed in the shape round | `d043d638f57ea4a906011df39d0ece921630d469` |
| Replaces | the PR's only commit `4278ce10` (2 files, +309 -62, by Gemini 4 Carbon) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> on all three |
| Body | `PR-704/body.md`, sha256 `23496d2d85f86e2f61148d832ed63a7bf4a0be0e43479341e8c28e8f9f4602f3`; title unchanged: `firewall: fix port-range check and portless conntrack drop [sec:mid]` |

## Steps

1. Re-read the PR. Expected: open, head `4278ce10`, no review or comment by a person (snapshot of 23:51 UTC, 15 Dec: only
   Codecov). If a person has written since, stop and return the item to this lane.
2. Publish `proof-for-publish/QubesOS__qubes-core-agent-linux__704-conntrack/` as a new tracker folder
   `proofs/QubesOS__qubes-core-agent-linux__704-conntrack/` (the old folder `..._704/` stays for the old head's links) and
   replace `PROOF_URL` in `body.md` with its README permalink; record the body's new sha256.
3. Fetch the bundle, check the final tree and the identity of all three commits, sign each (the rebuild with
   `git commit-tree -S` keeps the trees), and push with
   `--force-with-lease=fix/firewall-conntrack-tightening:4278ce10f8385b15ed429fef86cfb6e65000a47e`.
4. Replace the body with `body.md`. No comment on the PR: nobody asked anything.

## Records

- Decision and plan: `PR-704/DECISION.md`, `PR-704/PLAN.md`; facts: `PR-704/FACTS.md`.
- Council `RV3CAL-704`: round 1 plan (blocking, 2 points, fixed), round 2 patch (blocking, 2 points, fixed), round 3 shape on
  tree `d043d638` (clean, ship); critic GPT 6.3 Astra; every round has RESPONSES.md. Earlier plan rounds: `RCAL-704`.
- Tests: `ci/logs/` (main, each commit, main plus only the tests, the fix reverted); live: the proof folder's `logs/live/`.
- Prose: `body-draft.md` by prose_writer (Claude Opus 5.5), council `RV3CAL-704-PROSE` rounds 1-2 (cut and reader by GPT 6.3 Astra, both clean); `body.md` is the round-2 cut text as it came back. Round 1 got the draft with the disclosure, the grounds clause and a fold condensed to five sentences; the answers are in each round's RESPONSES.md.
