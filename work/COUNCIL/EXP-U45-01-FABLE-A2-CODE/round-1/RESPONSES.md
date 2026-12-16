# Responses, council EXP-U45-01-FABLE-A2-CODE round 1 (shape; RESULT: clean, verdict ship)

Critic: openai/gpt-6.3-astra (actual model gpt-6.3-astra). Author of the code: anthropic/claude-opus-5-5, written in lane EXP-U45-01-FABLE-A2 on 16 Dec. Tree reviewed and shipped: 556e3130667b8ff311649dbd40667568057969b7 (head 23a74686d868ee798ea05da471509b21f1bfec8e; fix 825bc805d06da54ffa74294df3fd4ab9f47e8a29, tree 4fe7da5121f8ce3450f8dd6caf28028b57516619).

BLOCKING: none.

NON-BLOCKING:
- Smallest fix, ownership, helpers, deletions: agreed, no change (the critic found no duplicated production logic and no hunk to remove).
- Scope, "cleanup now removes the archive and directory before the policies, and remaining callbacks run even if an earlier cleanup fails": accepted as stated, no change. Order on main was policies, temp dir, tar, kill; now tar, temp dir, policies, kill. Policy removal still comes before kill, which the helper needs for management-qube callers (check_tag() reads the disposable's tags). Running every later callback after an earlier one fails is ExitStack behaviour and keeps one cleanup failure from leaving the disposable running. Exact-name policies no longer matching is stated in the commit message and the PR text.
- Evidence, "18 passing proxy tests reported, not rerun": correct. The live suite ran on 15 Dec on builds of these same trees (logs/tests.log in the proof folder); on 16 Dec black and the in-process test ran per commit (logs/per-commit.log).

Correction to my SHAPE-CONTEXT.md: it said the cleanup was "not shown live". The proof folder has a live case: in the management-qube runs whose policy setup failed, main left its disposable running and the branch removed its own (logs/mgmt-main.policy-setup-failed.log, logs/mgmt-fix.policy-setup-failed.log). The corrected context is in code-rewrite/SHAPE-CONTEXT.md; the correction only adds evidence, so the verdict stands.
