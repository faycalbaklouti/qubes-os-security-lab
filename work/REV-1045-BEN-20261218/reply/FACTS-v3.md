# Facts for the reply to ben-grande on QubesOS/qubes-core-admin#1045 (version 3: only what decides the choice)

Readers: ben-grande (author of the startup cancellation in #867 and of #751) and marmarek (merges release4.3). A
top-level comment under the PR answering ben's comment below. Quote his one sentence about the wait at the top.

ben's comment (the part this answers):
> Hm... that was one of the alternatives considered, but the downside is that it has to wait for the full startup. The set of patches to make all of the cleanup, kill, start, work well, are several commits. I'd prefer them to be backported then use another solution. Marek may prefer to wait for the full startup though, it seems like an easy fix for R4.3 without him having to review even more changes.

Say, in about 150 words, in this order:
1. Yes: with this PR, cleanup() waits for the whole start. Measured: 5.5 to 9 s when the preload was starting, 14 to
   18 s when it first started its net qube. With the set from #867 the same drops took under a second. Link the two
   published logs below for the PR's numbers; the rest is on PROOF_URL.
2. I backported the set to release4.3 offline (ben's four commits from #867 plus his "Clean return logic on transport
   success or failure" from #751, which they need there). One case hangs: if a disposable's domain is destroyed from
   outside while it starts, qvm-run --dispvm gets no answer and the disposable stays until qubesd restarts. 4.3.55 fails
   at once and removes it.
3. Cause: the domain-stopped handler waits for the cancelled start while it holds its lock, and the start's cleanup
   needs that lock. A test build without that handler's cancel_start() behaves like 4.3.55 here. The release4.3-only wait
   from #1005 isn't the cause (a build without it hangs too, through code main has), so I think main hangs as well; I
   haven't run main.
4. Ask: would you and Marek rather have the set for R4.3 once this is fixed, or this PR for now? Say we'll prepare
   either, and close this PR if it's the set.

Published logs for point 1:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/477f53b4de0652acbab053a6eb91755f1cf4cdff/proofs/QubesOS__qubes-core-admin__release4.3-dispvm-cleanup-lock/live/arm-C.log
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/477f53b4de0652acbab053a6eb91755f1cf4cdff/proofs/QubesOS__qubes-core-admin__release4.3-dispvm-cleanup-lock/live/arm-Cz.log

Leave out: how it was measured, machine details, the signed 4.3.55 regression itself (ben knows it), lab names,
internal labels, any argument for either option, apologies or thanks formulas, "let me know".

Last line, exactly:
Written with AI assistance (backport, tests and reply by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
