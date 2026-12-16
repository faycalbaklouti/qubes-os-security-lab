# Responses, round 2 (shape), RESUBMIT-V3-desktop-linux-common-PR-83-v4

Author: anthropic/claude-opus-5-5 (lane RESUBMIT-V3-desktop-linux-common). Critic: openai/gpt-6.3-astra, verdict ship.
Reviewed tree: 7a92541d4b316c516328f37c9cf65568dc28d0cd (TREE). No edit after this round.

1. Smallest fix: agreed, nothing to change.
2. State ownership: agreed, nothing to change.
3. Reuse: agreed; TestVM and TestFeatures are kept, no new fixture.
4. Deletions: none asked; nothing removed.
5. Scope: the skipped update also skips directory creation, the menu-items copy from default-menu-items, the desktop
   cache refresh and its warnings. All of these concern a qube that qvm-appmenus gives no menus to; the menu-items copy
   is named in commit 1 and in FACTS.md. No change.
6. Evidence: the live run on this exact tree is running on perf2bm; its results go into FACTS.md and the proof page
   before the item is queued.
