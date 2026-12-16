I checked the other commits from #56 and #58. a9dc337 (blacken) changes no behaviour: the Python AST is identical before and after. c607f41 builds the same usb.ids table as before (3423 vendors, 20464 devices on usb.ids 2024.03.18). I found nothing wrong with a0f4b05. Only fbe494a has problems, the ones in the thread above. Logs for all of this: PROOF_URL

Since it's fine to continue here, #65 now brings the cache back. It has your fbe494a unchanged, then the fix for the backend in the listed Port, then the fix that undoes the cache update when attach or detach fails. The tests are in their own commit.

Written with AI assistance (review of the commits and tests by Claude Opus 5.5, text by Claude Fable 5.1, checked by GPT 6.3 Astra).
