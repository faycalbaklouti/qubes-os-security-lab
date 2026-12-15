# PLAN: BawdyAnarchist/quBSD#14, keep or rewrite the code

Claude Opus 5.5, lane RESUBMIT-CODE-BawdyAnarchist-quBSD, 15 Dec 2026. The decision was first written in DECISION.md at 11:50Z. The shape round (council round 1, 12:56Z) read DECISION.md as an input. This file restates that plan in the council's form at 14:15Z, after the round. The code doesn't change, so no separate plan round was run; the shape round on the shipping tree is the code's last round.

## Problem

In quBSD's Xephyr clipboard broker (`c_code/xephyr-xclip.c`), the key-release branch of `process_x_events()` sets `ctrl_dn` and `shift_dn` to 1 instead of 0. After one Ctrl (or Shift) press, a plain `v` (or `Insert`) in the focused nest opens the 50 ms paste gate, so a program in that nest can read data copied in another jail's nest without the user pasting. The broker's spec says the gate exists to stop exactly that.

## Options

- A. Keep commit `286891d` as it is: the two release assignments set 0. One file, 2 insertions and 2 deletions, in the function that owns the flags. Tree `30ed3291` stays on the PR; nothing is pushed.
- B. The same tree with a new commit message without the `xephyr-xclip:` prefix, since the repository's log has no component prefixes. Needs a new commit, re-signing and a force-push of a PR nobody has reviewed.
- C. Another design: ask the X server for the modifier state when `v` or `Insert` arrives, or track the left and right keys separately.

## Trade-offs

- A against B: B follows the log's subject style a little more closely, and C5.1 favours it on paper (a prefix only where the log uses one). A avoids a force-push of a signed commit whose tree wouldn't change, and no user would see a difference. `style-check --kind commit-msg` passes A with 0 failures and 0 warnings.
- A against C: C would also cover one edge case. Both Ctrl keys share one flag, so releasing one while the other is held clears it and the next `v` is denied. That fails closed, was the same in the broker's first version, and no user reported it. C needs more code and a design change the bug doesn't need.

## What the maintainer would prefer, with evidence

- The maintainer's first version of the broker set both flags to 0 on release (`605900a`, 28 Jul 2025, then `c_code/xephyr_xclip.c`). The rewrite `7f33a8b` (1 Aug 2025) wrote 1, and its comment still says "Reset after release". A puts back their own code.
- Their instructions for LLM help, kept in the spec, ask for small changes in their style: "You will NEVER spit out dozens or hundreds of lines of code on your own" and "Maintain my comments, stylism, spacing" (https://github.com/BawdyAnarchist/quBSD/blob/54b18b3e43da411257cf0e02630ec0b2e6949cee/c_code/xephyr-xclip-spec.md?plain=1#L125-L127).
- The one outside PR they merged went in with a merge commit, so its commits landed as written (https://github.com/BawdyAnarchist/quBSD/pull/11, "Merge pull request #11 from sausagenoods/main").
- They fixed the other items of #13 in their own commits on 12 Dec (`ac75170` to `ff1a077`) without a comment. The broker wasn't changed, so these two lines are what is still open.
- No maintainer has commented on #13 or #14 (GitHub snapshot of 15 Dec 13:08Z).

## Choice

A, as recorded in DECISION.md. B is rejected: the gain is only stylistic, and all three shape critics said to keep the subject on this signed commit. If a maintainer later asks for a change that needs a new commit, the subject can drop the prefix then (push.md says so). C is rejected as beyond the bug. Shape round 1 on tree `30ed3291` was clean (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon: ship, 0 blocking points), and every point is answered in `round-1/RESPONSES.md`.
