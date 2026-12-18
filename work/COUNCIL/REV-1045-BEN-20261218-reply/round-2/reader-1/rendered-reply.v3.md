> Hm... that was one of the alternatives considered, but the downside is that it has to wait for the full startup.

Yes, with this PR `cleanup()` waits for startup to finish: 5.5 to 9 s while the preload was starting, and 14 to 18 s when it first started its net qube ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/477f53b4de0652acbab053a6eb91755f1cf4cdff/proofs/QubesOS__qubes-core-admin__release4.3-dispvm-cleanup-lock/live/arm-C.log), [log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/477f53b4de0652acbab053a6eb91755f1cf4cdff/proofs/QubesOS__qubes-core-admin__release4.3-dispvm-cleanup-lock/live/arm-Cz.log)). With #867, the same drops took under a second.

I backported your four commits from #867 to release4.3 offline, plus "Clean return logic on transport success or failure" from #751, which they need there. The backport hangs if a disposable's domain is destroyed from outside during startup: `qvm-run --dispvm` gets no answer, and the disposable stays until qubesd restarts. 4.3.55 fails at once and removes it.

The domain-stopped handler waits for the cancelled start while holding the lock the start's cleanup needs. A test build without that handler's `cancel_start()` behaves like 4.3.55 here. The release4.3-only wait from #1005 isn't the cause: a build without it still hangs in code shared with main. I suspect main hangs too, but I haven't run it. The rest is on PROOF_URL.

Would you and Marek rather have the set for R4.3 once this is fixed, or this PR for now? I'll prepare either and close this PR if you pick the set.

Written with AI assistance (backport, tests and reply by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
