# Responses to council RESUBMIT-V3-desktop-linux-common-PR-83, round 2 (shape)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra, VERDICT ship, 0 blocking points.
Shape-reviewed tree: cb8f6bb3a72852aee5e192f30ff43453622a47f1 (`git rev-parse HEAD^{tree}`). Unchanged after this round.
`git diff --shortstat origin/main HEAD`: 2 files changed, 21 insertions(+), before and after.

1. Keep the guard in update_appmenus(): kept.
2. No shared helper in qubesd; removal path kept: agreed.
3. Test checks the outgoing service request for both disposable kinds: kept.
4. "which nothing reads for an auto-cleanup disposable" is wrong (`qvm-appmenus --get-whitelist` reads menu-items):
   accepted, fixed in the commit message only. Commit 1 body now: "This also stops qvm-appmenus from setting its
   menu-items from the template's default-menu-items." FACTS.md corrected the same way. Commit message change only:
   commit 1 41cf98f6 keeps tree 3718339e, head 1eccab29 keeps tree cb8f6bb3, so no code or tree changed and the shape
   verdict stands for this tree.
