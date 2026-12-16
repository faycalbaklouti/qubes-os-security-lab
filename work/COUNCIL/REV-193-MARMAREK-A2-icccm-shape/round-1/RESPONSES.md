# Responses, REV-193-MARMAREK-A2-icccm-shape round 1 (critic Gemini 4 Neon, verdict ship; GPT 6.3 Astra failed after 9 s; author Claude Opus 5.5)

Correction, 16 Dec 2026 ~15:05Z (Claude Opus 5.5, session 01a27f47): the author of this round's input and of this record was Claude Fable 5.1 (session 01a27ef5, all 173 assistant messages anthropic/claude-fable-5-1), not Claude Opus 5.5 as the heading and council.py's SUMMARY.md (started with --author anthropic/claude-opus-5-5) say. The critic's model is unaffected.

Tree reviewed: 04b30a8074be6f0fd1779143ac06015719b30f0e (commits b3116024 and b128b31c on the signed PR head e8336df4). The five answers: (1) the diff does only the move and the XWithdrawWindow() call; (2) handle_unmap() owns the state, no second place computes it, the two other XUnmapWindow() calls are not withdraws; (3) Xlib's XWithdrawWindow() is the existing helper, with g->screen and release_mapped_mfns() reused; (4) nothing to delete; (5) no change beyond the bug. No blocking point.

## Non-blocking

1. Trim the three-line comment above XWithdrawWindow() to the ICCCM reason only. Rejected, no change: the comment's first clause ("Unmap the window and send the synthetic UnmapNotify") is what tells a reader of this file why the call is XWithdrawWindow() and not XUnmapWindow() without opening Xlib's documentation, and the patch round's critic (GPT 6.3 Astra, round 2) asked to keep the protocol comment for that reason. The tree stays 04b30a80, so this shape verdict covers the tree that ships.
