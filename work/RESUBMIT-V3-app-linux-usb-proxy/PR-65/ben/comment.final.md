I checked your other commits here, and only fbe494a ("Query attachments from cache") has problems, the ones in my reply in the review thread. a9dc337 changes no behaviour, since the Python AST is identical before and after. c607f41 builds the same usb.ids table as before, and I found no problem in a0f4b05. The logs are here: PROOF_URL

The cache is no longer on main. Should #65 bring the cache back with the fixes (I have a branch ready), or would you rather restore it yourself so I can rebase #65 on top? The branch has your fbe494a unchanged, then the fix for the frontend in the Port, then the fix that undoes failed attach and detach in the cache, and the tests in their own commit.

Written with AI assistance (review of the commits and tests by Claude Opus 5.5, reply drafted by Claude Opus 5.5, checked by Gemini 4 Neon).
