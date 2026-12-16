# PR #20 decision: rewrite by reuse (prefix fix only, rebased on master 2ea4df8)

## State read (2026-12-16T05:25Z)

- PR head af8e68b on d25eb2a, one commit: prefix fix + 4-line length wrapper (unikernel.ml +12/-5). Open, no reviews.
- Master is now 2ea4df8 (palainp's #18 "update to newer mirage", merged 2026-12-14). #20 conflicts with it
  (neighbouring Flow.write line).
- reynir on #19 (2026-12-14T08:20Z) asked for a reference for the `qubes.SshAgent+` format; our reply
  (issuecomment-7695928876) gives it. reynir on #19 (08:33Z) on the length bound: "This makes sense to do ... As you
  mention in the PR that likely belongs to ocaml-ssh-agent." No later word from him (snapshot 05:11Z today).

## Decision

Rewrite, starting from the rebase that lane REYNIR-19-REPLY prepared on 14 Dec: commit 0e084a3 on 2ea4df8, tree
fb398deda93b213804c1836f8f7da4e79dec1400, unikernel.ml +2/-3, the prefix fix only (changed after the shape round,
see below).

- Why drop the length wrapper: the maintainer said the check likely belongs in ocaml-ssh-agent's parser, where the
  length is read; our own comment on #20 offered that. C6.3 (maintainer's design) and C1.6 (one problem per PR, the
  old body needed "The same commit also bounds...").
- Why this code: it is what I would write. Owner of the state is `handler` in unikernel.ml, the only qrexec entry
  point, where the command is matched. `String.starts_with` (Stdlib, OCaml >= 4.13; the build uses 5.5.2) replaces
  `String.sub` + `<>`, so the short-command `Invalid_argument` disappears with no code of its own.
- Owner note (C1.2): (1) Owner: `handler` (unikernel.ml). (2) Reuse: Stdlib `String.starts_with`, the existing
  `prefix` constant. (3) Siblings: none, one handler. (4) Places this patch changes: unikernel.ml line 6 (constant)
  and lines 18-19 (the check).
- Duplication (C3.7): prefix comparison: 1 place on base, 1 on head.
- Size: `git diff --shortstat` before (af8e68b vs d25eb2a): 1 file, 12 insertions, 5 deletions. After (0e084a3 vs
  2ea4df8): 1 file, 2 insertions, 3 deletions. Shrinks.
- Code provenance: written by lane REYNIR-19-REPLY on aws2, transcript /srv/lanes/REYNIR-19-REPLY/out.jsonl, all 195
  assistant messages claude-opus-5-5. Its hunks are the prefix hunks of af8e68b (lane MV2, Claude Opus 5.5 per
  RESUBMIT-ATTRIB/attribution.json). No Gemini or GPT code, so nothing is rewritten.
- Tests: the repository has no tests and no CI, so the "tests in their own commit" rule has nothing to split. One commit.
- Proof: REYNIR-19-REPLY's bare-metal end-to-end run (14 Dec) built and ran exactly 2ea4df8 and 0e084a3; master is
  still 2ea4df8, the tree is unchanged, so the proof still holds and is not redone. It was never published (its
  item REYNIR-20-rebase is held), so this lane re-queues it as proof-for-publish/reynir__qubes-mirage-ssh-agent__20-rebase/.
- Title: `Accept Qubes 4.1+ service format [bug:mid]` (the length limit is gone from the PR).
- Issue line: commit says `Refs #19`, body ends `Related to #19`: point 2 of #19 (the length bound) stays open, so
  the PR must not close it.

## Change after the shape round (round 2, 2026-12-16)

The shape critic found that dropping the separator also accepts other service names sharing the prefix
(`qubes.SshAgentOther`), which master refuses: a behaviour change beyond the bug (C3.3). So the check now accepts the
service name followed by `+` or by a space:
`String.starts_with ~prefix:(prefix ^ "+") command || String.starts_with ~prefix:(prefix ^ " ") command`.

- Code: written in this lane by Claude Opus 5.5 (amended 0e084a3 in the checkout with the edit tool). New commit
  66ea7d8c6ddd30fec37e544b422e78d556a312cf, tree 5233894b14f67deb97d2e4b0ff5db4b7f1c8f630, parent 2ea4df8.
- Size: `git diff --shortstat origin/master`: 1 file changed, 3 insertions(+), 3 deletions(-) (was +2/-3; against
  the PR head before this lane +12/-5).
- Proof: the old run no longer covers the tree, so it was rebuilt (same container recipe and identical lockfile,
  sha256 79db869e33a54a56ce5da85c8a6880ba05b808a149fff81b6dd8786700acaad7) and re-run on the same bare-metal Qubes OS
  4.3.2 host with master, the previous tree and this tree, plus section H for `qubes.SshAgentOther+`.
- Rounds: plan (1), shape (2) and shape on the new tree (3) use the council's three rounds, so the prose round on
  the body needs the orchestrator's GRANT-ROUND-4.

## Superseded records

JUDGE-QUEUE/items/REYNIR-20-rebase.json (held) and TIGHTEN-POSTS-20261214-r21-reynir-qubes-mirage-ssh-agent-20-rebase-body
(body for that push) are replaced by this item.

## Follow-up, not in this PR

The length check in reynir/ocaml-ssh-agent `ssh_agentc_message` (src/parse.ml at 170545b, v0.5.0): reject a length
outside 1..262144 before `take`. A maintainer agreed it "makes sense to do"; it is non-security (denial of service of
the agent by a qube that the policy already lets use it), so under the 14 Dec stop it is the orchestrator's call.
Our #19 comment asks reynir which place he prefers and is unanswered.
