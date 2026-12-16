# RESUBMIT-V3-app-linux-split-gpg2 lane notes

WORKING: RESUBMIT-V3-app-linux-split-gpg2 - reading

model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5, provider anthropic); the writer gate chose it while Fable 5.2 access is constrained (family.note: "writer model anthropic/claude-fable-5-2 -> anthropic/claude-opus-5-5 (writer gate)").
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T00:49:07Z
guide read: qubes-app-linux-split-gpg2 (qubes-code-quality/references/repos/qubes-app-linux-split-gpg2.md, families/apps.md) 2026-12-16T00:49:07Z
rules read: DUP-999-ROOTCAUSE/INSTRUCTIONS.md, council.py, prose_writer.py 2026-12-16T00:49:07Z

## Inputs
- PR: https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43, head e1983c03b8c3d1dfc2d233dc1d00a394dade4d02, base main c72f19ce425e16f5120322422c52ad1568ffcbb2 (git ls-remote 2026-12-16T00:49:07Z: both unchanged).
- Snapshot taken_at 2026-12-15T23:51:22Z: PR and QubesOS/qubes-issues#11366 last updated 2026-12-12T13:56Z; no review, one codecov bot comment, no comment by a person on either.
- Our records: tracker docs/submissions.md lines 218-219 (issue and PR, sec:mid); proof folder proofs/QubesOS__qubes-app-linux-split-gpg2__43/ (bare metal 4.3.2, 12 Dec, tests head e1983c03); no JUDGE-QUEUE item, claim, done, held or verdict record mentions split-gpg2.
- Earlier rework, lane RESUBMIT-CODE-app-linux-split-gpg2 (15 Dec, Opus 5.5): unqueued revision 13b6c3352b7ae74c2b174ea3395a046af9664c44 (tree cebb9a7ef9a86da0a785fa02c7d4e98b763c670d, one commit with fix and tests, 93+/1-), e2e arms on perf3bm, proof-for-publish/QubesOS__qubes-app-linux-split-gpg2__43-revision. Its council record on the lab host holds only round 2 (both critics blocking); rounds 1 and 3 are missing, and push.md still has placeholders. No STATUS or SUMMARY.

WORKING: RESUBMIT-V3-app-linux-split-gpg2 - decision, branch, councils, text, queue

## Work record (all steps by Claude Opus 5.5; this lane's transcript has no other model)
- Decision: rewrite against the PR head, by reusing the unqueued revision 13b6c335 of 15 Dec byte for byte and splitting it into three commits (PR-43/DECISION.md). Owner note, duplication counts and size are in DECISION.md.
- Plan: PR-43/PLAN.md; council round 1 (plan) GPT 6.3 Astra, blocking (4) -> answered in round-1/RESPONSES.md; decision recorded at the end of PLAN.md (tests kept word for word so the final tree is the tested tree).
- Branch (fix/enforce-openpgp-key-usage on main c72f19ce): 8228f59a (tree 3e6bc24d) tests, cbb091f6 (tree 349e0464) fix, d7b8296d (tree cebb9a7e) tests. Built with git commit-tree from the tested files; final tree = tree of 13b6c335. Author and committer faycalbaklouti noreply, unsigned, no trailers.
- shortstat main...: PR head 2 files changed, 403 insertions(+), 14 deletions(-); branch 3 files changed, 93 insertions(+), 1 deletion(-). No council round grew the diff (round 1, 2, 3 RESPONSES.md record it).
- Review triage (C3.8): round 1 points 1 and 2 (partly) rejected with evidence, 3 and 4 accepted in text and verification; round 2 non-blocking 1 and 7 accepted in commit messages (no file change), 2 and 3 rejected to keep the tested tree; round 3 none. No new branch in the code.
- Verification (PR-43/VERIFICATION.md, logs in logs/ and in the proof folder): CI commands on main and each commit with GnuPG 2.4.4 (setup.py build with the system Python; the first build attempt in a venv without setuptools failed on every tree including main, a lane setup error); suite on each commit in Debian 12 (GnuPG 2.2.40) and Debian 13 (GnuPG 2.4.7) containers (podman --rm, removed); three arms of test_015; mutation arms (no "r", no RESET line); scratch checks (hidden recipient on main, fix, Filtered variant; ed25519 signing subkey).
- End-to-end proof reused from 15 Dec (bare-metal Qubes OS 4.3.2, RPM built from 13b6c335 whose tree is this branch's final tree; installed module prefix f7dd5dc5846d28a8 = sha256 of this branch's splitgpg2/__init__.py). No new lab run: the tree is unchanged (brief: "A commit split alone needs no new end-to-end run").
- Council round 2 (patch): clean. Round 3 (shape, tree cebb9a7e in TREE.txt): ship.
- Body: prose_writer.py (model record claude-opus-5-5) from FACTS.md, the final series and maintainer bodies #24, #25 (HW42) and #26 (marmarek); disclosure sentence added by this lane; prose round 1 (cut-only + reader, GPT 6.3 Astra) clean; two security-grounds facts restored, two skimmed sentences deleted (body round-1/RESPONSES.md).
- Checker: body 0 failures, 2 warnings; commit messages 0/0 each; shape 0/0; proof README 0 failures, 3 warnings (PR-43/style-check.txt, PR-43/style-check-proof-readme.txt).
- Lab use: none. No VM or qube was created; perf3bm was only read (scripts copied from /root/e2e/sg2test/); its LOCK was not touched.

## Session of 16 Dec 02:33 UTC: code written again

WORKING: RESUBMIT-V3-app-linux-split-gpg2 - rewrite of PR #43's code (resume note: earlier author transcript unrecoverable)
model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5, provider anthropic); no fallback turn in this session.
skills loaded: qubes-code-quality, qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-16T02:35:00Z
guide read: qubes-app-linux-split-gpg2 2026-12-16T02:35:00Z
- Fresh clone of main c72f19ce in work/rewrite; every changed line typed with the edit tool in this session; commits af0e9d26 (tree 3e6bc24d), 2c78db34 (tree 349e0464), 506a97aa (tree cebb9a7e); messages from PR-43/commit-N.txt (this lane, 01:19 UTC).
- shortstat c72f19ce..HEAD: 3 files changed, 93 insertions(+), 1 deletion(-) (unchanged).
- Duplication (C3.7): keygrip lookup with refresh 1 on base, 1 on head; open-connection error reply 1 on base, 2 on head (one helper, two callers); keygrip listing in tests 0 on base, 2 on head (one per test commit).
- CI commands on main and each commit: logs/verify-rewrite (tests OK, pylint 10.00, mypy clean; setup.py build 0 with system Python, venv lacks setuptools on every tree). Three arms and two mutation arms as expected.
- Shape: COUNCIL/RESUBMIT-V3-app-linux-split-gpg2-PR-43-rewrite/round-1, Gemini 4 Neon ship, GPT 6.3 Astra failed (not done). style-check --kind shape 0/0; commit-msg 0/0 on all three.
- No e2e rerun: same tree as the 15 Dec RPM build. No prose round: no body fact changed; body.md keeps PROOF_URL for the republished proof.
- Proof folder: patches/ replaced with the new commits; README model line updated (style-check --kind issue: 0 failures, the 3 known warnings).
