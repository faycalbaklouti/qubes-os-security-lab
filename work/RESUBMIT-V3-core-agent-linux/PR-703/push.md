# Push instructions for the judge: QubesOS/qubes-core-agent-linux#703 (RESUBMIT-V3, round 4, 16 Dec 2026)

Kind `feat:mid`: a feature a user asked for (QubesOS/qubes-issues#11335), no security claim. The title stays
`Add qubes.ConnectUDP and qvm-connect-udp [feat:mid]` (the first commit's subject plus the tag).

## What is pushed

| | |
|---|---|
| Bundle | `PR-703/qubes-core-agent-linux-703.bundle`, ref `refs/heads/fix/security-hardening`, prerequisite main `573c5c05`, sha256 `7a5ec70f687b2e936ad8e8a8c179be71cf5a7210497f2126d15a64502fd0f634` |
| Commits (unsigned) | `e1822e24` Add qubes.ConnectUDP and qvm-connect-udp (programs, packaging, man page), `b2c60a4f` Add tests for qubes.ConnectUDP and qvm-connect-udp |
| Tree, as reviewed in the shape round 4 | `87e1e5f6246d5fd434b92aa44591006971e8a1dc` |
| Replaces | the PR's only commit `47c7d183` (17 files, +2924 -6) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> on both; no trailers |
| Body | `PR-703/body.md`, sha256 `268e4177b2ad1905b4589ae314bbe62458e057df5308b6c3f0eab2763c272f92 (before PROOF_URL is replaced)` |

## Steps

1. Re-read the PR. Expected: open, head `47c7d183`, last word by a person valpackett's review of 8 Dec, which our answers of
   9 Dec cover (PR-703/DECISION.md). If a person has written since, stop and return the item to this lane.
2. Publish `proof-for-publish/QubesOS__qubes-core-agent-linux__703/` over the tracker folder
   `proofs/QubesOS__qubes-core-agent-linux__703/`. Its 12 Dec files moved to `logs/2026-12-12/`; the PR's old links are
   commit permalinks (`eceb2105`), so they keep working. Replace `PROOF_URL` in `body.md` with the new README permalink and
   record the body's new sha256.
3. Fetch the bundle, check the tree and the identity of both commits, sign each (`git commit-tree -S` keeps the trees), and
   push with `--force-with-lease=fix/security-hardening:47c7d183c0a7e4a4761a7808791900fd40f06474`.
4. Replace the body with `body.md`. Title unchanged. No comment on the PR: nobody asked anything since our answers of 9 Dec.

## Records

- Decision: `PR-703/DECISION.md`; hold that preceded round 4: `PR-703/HOLD.md`; orchestrator's decisions:
  `ORCHESTRATOR-DECISIONS.md`; facts: `PR-703/FACTS.md`.
- Council `RV3CAL-703`: round 1 shape (shrink, 2 fixed), round 2 patch (blocking, 3: 2 to the tracker, 1 the maintainers'
  design question), round 3 shape (shrink, 3: applied or rewritten in round 4 as the orchestrator decided), round 4 shape on
  tree `87e1e5f6` (clean, ship; one non-blocking doc point to TRACKER-NOTES.md item 6); critic GPT 6.3 Astra; every round
  has RESPONSES.md.
- Tests: `ci/logs/pr703-c1-e1822e24.txt`, `ci/logs/pr703-c2-b2c60a4f.txt`, `ci/logs/scratch-703-no-pace-reset.txt` (in the
  proof folder under `logs/ci/`). Live run of 16 Dec: the proof folder's `logs/2026-12-16/`.
- Prose: `body-draft.md` by prose_writer (Claude Fable 5.1, MODEL.txt), council `RV3CAL-703-PROSE` (cut, GPT 6.3 Astra);
  `body.md` is the last round's cut text.
