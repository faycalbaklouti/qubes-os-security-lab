I checked your other commits here, and only fbe494a ("Query attachments from cache") has problems. They are the ones in my reply in the review thread. a9dc337 changes no behaviour, since the Python AST is identical before and after. c607f41 builds the same usb.ids table as before, and I found no problem in a0f4b05. The logs are here: PROOF_URL

Thanks for explaining the revert. I'll continue on #65.

The cache is no longer on main, so how would you like #65 to continue? It could bring the cache back with the fixes, or you could restore it yourself and I would rebase #65 on that. I have a branch ready for the first option. It has your fbe494a unchanged, then the fix for the frontend in the Port, then the fix that undoes failed attach and detach in the cache, and the tests in their own commit.

Written with AI assistance (review of the commits and tests by Claude Opus 5.5, reply drafted by Claude Opus 5.5, checked by GPT 6.3 Astra).
