Top-level comment on QubesOS/qubes-app-linux-usb-proxy#65 (our PR, reopened), answering ben-grande's review of 16 Dec 17:20 UTC: "1. Can you check if other changes I have made in PRs to this repository have caused other issues? Especially the things related to cache. 2. I don't think Marek reverted the commit in order to avoid this PR, but just to get the patch in the repositories as soon as possible. So it is fine to reopen this issue and continue on it."

It is posted after the PR branch was force-pushed with the new commits, and after our reply in his inline thread (which covers the cache events and the three problems of fbe494a).

Facts (all verified):
- His merged PRs here: #56 (a0f4b05 "Cache device information from hwdata", a9dc337 "Blacken qubesusbproxy") and #58 (c607f41 "Avoid use of startwith in a large loop", fbe494a "Query attachments from cache").
- Only fbe494a has problems, the ones in the reply in the review thread.
- a9dc337 changes no behaviour: the Python AST is identical before and after.
- c607f41 builds the same usb.ids table as before (checked on usb.ids 2024.03.18: 3423 vendors, 20464 devices).
- a0f4b05: no problem found.
- Logs for all of this: PROOF_URL
- Point 2: as he said it's fine to continue here, #65 now brings the cache back: his fbe494a unchanged, then the fix for the backend in the listed Port, then the fix that undoes the cache update when attach or detach fails, and the tests in their own commit. Two or three sentences for this part.

Short, plain prose for a maintainer: results first, then what #65 now carries. No question, no greeting, no recap of the review thread, no bold-label list, no thanks. Do not add a disclosure line; it is added afterwards.
