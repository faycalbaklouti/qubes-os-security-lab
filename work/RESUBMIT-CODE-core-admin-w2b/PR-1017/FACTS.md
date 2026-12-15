# QubesOS/qubes-core-admin#1017: facts for the text

Written by Claude Fable 5.2 on 14 Dec 2026 from the final commit, the unit and CI logs and the live run of
14 Dec. Each line is one fact; the prose step decides what is visible. `<PROOF_URL>` stands for the tracker
permalink of `proofs/QubesOS__qubes-core-admin__1017/README.md` once the judge has published the folder
`proof-for-publish/QubesOS__qubes-core-admin__1017/`.

## The D1 list

1. Symptom: a qube that may call `admin.vm.feature.CheckWithTemplate` or
   `admin.vm.feature.CheckWithTemplateAndAdminVM` on another qube can read a feature that a policy rule denies
   by argument. It adds any text after a second `+`: with a deny rule for `+secret` and an allow rule for
   the rest, `+secret+x` returns the value of `secret`.
2. Who and when: only a setup whose own qrexec policy denies single features by argument and allows the
   rest. The shipped policy has no such rule. Only `main` is affected: the option parser came with c62902d2
   (Ben Grande, Aug 2026) and isn't in `release4.3` or any released version.
3. Cause: both methods accept `+deferred` after the feature name. The shared parser,
   `_get_template_feature_options()`, ignores any other text there.
4. The change: an option other than `deferred` ends the call with `ProtocolError` ("Option must match:
   deferred"). One commit, +25 -2: 7 changed lines in `qubes/api/admin.py` and one test of 20 lines.
5. Why this design (only if a maintainer would ask): one check in the shared parser covers both methods, and
   it uses `self.enforce()` with a reason, as `vm_shutdown` does for its options. The earlier commit also
   validated the feature name there; that only changed the answer for an empty name and is gone.
6. Verification:
   - Live, 14 Dec, Qubes OS 4.3.2 with `qubes-core-dom0` built from `main` (base d6f47cb4), three runs: without
     the commit `+test-secret+x`, `+test-secret+` and `+test-secret+deferred+x` return the secret although
     `+test-secret` is denied; with the commit they answer `ProtocolError`; without it again they return the
     secret. `+NAME` and `+NAME+deferred` answer the same in all runs. `<PROOF_URL>`
   - Unit: `test_313_feature_checkwithtemplate_options` passes with the commit, fails with
     `qubes/api/admin.py` from `main` ("ProtocolError not raised"), passes again; two mutations fail.
   - CI's commands on the commit: black, pylint (10.00/10, no message), mypy as on `main`; the full unit suite
     fails only in tests that also fail on `main` in the test container.
7. Limits:
   - `+NAME+deferred` still reads the feature, from the template the qube will use after its next start. A
     policy that denies a feature by argument has to name both forms. The commit message says so.
   - The live run used the PR's original base (d6f47cb4), not today's `main` (54618967, 12 commits ahead).
     `qubes/api/admin.py` is identical on both.
8. References: `Fixes QubesOS/qubes-issues#11374` (in the commit message). No companion PR.

## State of the branch

- New commit `fa0f748860ffa49f32a50c248c793d26fbaaf20a` on `main` 54618967, tree
  `f2dd29ee47c9d58b83cb3c1a2d1b3641d6c2f415`. It replaces `fc22566c` (one commit) with one force-push.
- `git diff --shortstat` against the base: +35 -2 for the PR today, +25 -2 for the revision.
- PR title after the push: the commit subject plus the tag, "Reject unknown CheckWithTemplate options
  [bug:low]" (see "Kind" below).
- No review and no comment by a person on the PR (one Codecov bot comment). On the issue, marmarek set
  `P: minor` on 13 Dec; no comment.
- 4.3: not affected, nothing to cherry-pick.

## Kind: needs a new judgement

The title carries `[bug:low]`. The kind sweep of 14 Dec kept `bug` because "no bypass was run live". The live
run of 14 Dec now shows the bypass under a deny rule, so the kind judge has to look again. The four grounds as
far as the evidence goes:

- Attacker: a qube that a policy allows to call the method on a target qube, and that wants a feature the
  same policy denies it by argument.
- Boundary: the deny rule of the qrexec policy in dom0 for an Admin API argument. The effect is reading one
  feature value of the target qube or its template.
- Precondition: a custom policy of the form "deny `+NAME`, then allow `*`" for these two methods. No shipped
  policy has it. The code is on `main` only, in no release.
- Shown: on a `main` build, `+test-secret+x` returned the feature under such a policy, and the commit ends
  that call with `ProtocolError`.

## Corrections other texts need

- QubesOS/qubes-issues#11374 (ours) says "Qubes OS 4.3" under "Qubes OS release" and carries the label
  `affects-4.3` (set from that text). 4.3 isn't affected: `_get_template_feature_options` doesn't exist in
  `release4.3` (d092db8b) or v4.3.53. The issue text needs that corrected, and one short comment so that a
  maintainer can drop the label. The issue's Additional information says "Unit tests ... not a Qubes OS run";
  there is a live run now.
- The PR body of 12 Dec describes the old commit: "Invalid feature option", `fc22566c`, and a policy with only
  an allow rule. All of it is replaced.

## Models (for the model line)

| Step | Model |
|---|---|
| finding | not recorded (the attribution record names no session) |
| patch | Claude Fable 5.2 (this commit; the commit it replaces was written by Gemini 4 Carbon and Claude Opus 5.5) |
| verification | Claude Fable 5.2 (unit arms, CI and the live run of 14 Dec); the live run of 12 Dec on the old commit was by Claude Opus 5.5 |
| review | council RCW2B-1017: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 in three rounds (plan, patch, shape) |
| text | to be written; the current body is by Claude Opus 5.5 and Gemini 4 Neon |
