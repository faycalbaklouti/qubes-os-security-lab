Top-level comment on QubesOS/qubes-app-linux-usb-proxy#65 (a closed PR of ours), answering ben-grande's review comment: "1. Can you check if other changes I have made in PRs to this repository have caused other issues? Especially the things related to cache. 2. I don't think Marek reverted the commit in order to avoid this PR, but just to get the patch in the repositories as soon as possible. So it is fine to reopen this issue and continue on it."

Facts (all verified):
- His merged PRs here: #56 (a0f4b05 "Cache device information from hwdata", a9dc337 "Blacken qubesusbproxy") and #58 (c607f41 "Avoid use of startwith in a large loop", fbe494a "Query attachments from cache").
- Only fbe494a has problems, the ones in the review thread (frontend in the Port; failed attach and failed detach not undone in the cache).
- a9dc337 changes no behaviour: the Python AST is identical before and after.
- c607f41 builds the same usb.ids table as before (checked on usb.ids 2024.03.18: 3423 vendors, 20464 devices).
- a0f4b05: no problem found.
- Logs for all of this: PROOF_URL
- Point 2: thanks, understood; we will continue on #65.
- Question that decides how #65 continues, since the cache is no longer on main: should #65 bring the cache back with these fixes, or would he rather restore it himself and have #65 rebase on it? A branch is ready for the first option: his fbe494a unchanged, the backend fix, the undo-on-failure fix, and the tests in their own commit.

Short, plain prose for a maintainer: results first, then the question as a real question. No greeting, no recap of the review thread, no bold-label list. Do not add a disclosure line; it is added afterwards.
