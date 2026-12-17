# Facts for the reply to ben-grande's review comment r4959664519 on QubesOS/qubes-core-admin#1029

Input for prose_writer.py, not a text to post. Written 17 Dec 2026 by Claude Opus 5.5 from qubes-core-admin `main` fb2b66d8 and the branch netvm-detach-on-set (fix 9b88c7d4, tests 8bea6f57, tree ef1bd7e4).

## What we answer

ben-grande, inline review comment (17 Dec 09:03 UTC) in the thread on qubes/app.py line 2052 of #1029, quoting our "Moving `detach_network()` to `property-set:netvm` would keep the earlier qubes attached when a later check refuses. I haven't tried it yet because we're still discussing whether to keep this PR in the other thread. If it closes, the first pass goes with it." Verbatim:

> It is worth it, because in the future, there might be a some rejection/exception raised on `property-pre-set:netvm`, and `pre_event` handlers should really avoid writing things. Even if it is a PR separate from this one.

The reply goes in his thread. Answer first: done, as a separate PR, opened as a draft, with its link. Then what it does in one or two sentences, then the one open question.

## Facts

1. The change is a separate PR, MOVE_PR_URL (the publisher fills the link), opened as a draft.
2. `property-pre-set:netvm` now only checks the new net qube; `property-set:netvm` detaches the old vif right before attaching the new one and records `deferred-netvm-original` for a paused qube.
3. It also fixes a disconnect on `main`: `qubes-prefs default_netvm <its current value>` detaches every running qube that uses the default, because `property-pre-set:netvm` detaches them and `property-reset:netvm` then sees no change and reattaches nothing. [shown on the installed stock package on Qubes OS 4.3.2: the running qube lost its vif and its ping failed; with the change it kept both]
4. Why it's a draft: a libvirt error while detaching now comes after the new value is stored, so the qube keeps its old vif while netvm shows the new one. Retrying a removal, a reset to the default or a default_netvm change doesn't retry the detach for the affected qube (a unit-level experiment with a failing detach; a timeout alone makes libxl force the removal, so this needs a libvirt error).
5. The question, as a direct question: should a failed detach there be a reported error, as a failed attach is today, or should it fail closed?

## Leave out

The template detail, test names and counts, the Windows part (it's in the other thread), the HVM tests, process or lane names, and any model name outside the last line.

## Last line, exactly

Written with AI assistance (change and tests by Claude Opus 5.5, reviewed by GPT 6.3 Astra; reply drafted by WRITER_MODEL and trimmed by GPT 6.3 Astra).
