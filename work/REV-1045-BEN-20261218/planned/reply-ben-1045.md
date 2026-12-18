> Hm... that was one of the alternatives considered, but the downside is that it has to wait for the full startup.

Yes, with this PR `cleanup()` waits for the disposable to finish starting before removing it. In my 4.3.2 tests the wait was 5.5 to 7 s, or about 14 s when the preload first had to start its net qube ([log 1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/477f53b4de0652acbab053a6eb91755f1cf4cdff/proofs/QubesOS__qubes-core-admin__release4.3-dispvm-cleanup-lock/live/arm-C.log), [log 2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/477f53b4de0652acbab053a6eb91755f1cf4cdff/proofs/QubesOS__qubes-core-admin__release4.3-dispvm-cleanup-lock/live/arm-Cz.log)). Would you and Marek rather revert the #1005 backport and backport the full start/kill/cleanup set from #867? If so, I'll prepare that backport for release4.3 and close this PR.

Written with AI assistance (test timings and reply by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
