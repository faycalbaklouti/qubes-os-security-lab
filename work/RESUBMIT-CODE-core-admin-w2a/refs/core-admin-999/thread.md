### [issue_comments] marmarek (MEMBER) at 2026-12-11T18:49:54Z

PipelineRetry

### [review_comments] marmarek (MEMBER) at 2026-12-11T19:11:46Z path=qubes/firewall.py line=533 in_reply_to=None

This now iterates 3 times over the rules, and duplicates some of the code in `self.save()`. And the fragment below duplicates it even more. I think this could be improved by `_expire_rules()` doing just that - removing expired rules from `self.rules` and return some useful information (for example if any rule was expired, or maybe time of the next expiring rule) - to be used by the caller to call save, firing an event or similar when needed.

### [reviews] marmarek (MEMBER) at 2026-12-11T19:15:58Z state=CHANGES_REQUESTED



### [review_comments] faycalbaklouti (CONTRIBUTOR) at 2026-12-11T19:30:48Z path=qubes/firewall.py line=533 in_reply_to=4892618763

Refactored so `_expire_rules()` removes expired rules from `self.rules` in one pass and returns `(expired, nearest_expire)`. Both `save()` and the timer callback `_on_expire_timer()` now call it, removing the duplicated filtering and extra scans, and the branch is rebased onto `main`.

Having `save()` drop expired rules from `self.rules` also exposed a bug in `test_006_auto_expire_rules`. It passed monotonic `loop.time() + 5` as a UNIX timestamp with `offline_mode = True` and aliased `rules`, so the timer never actually ran; I fixed it to use epoch time and run the timer.

Written with AI assistance.

### [reviews] faycalbaklouti (CONTRIBUTOR) at 2026-12-11T19:30:48Z state=COMMENTED



### [review_comments] marmarek (MEMBER) at 2026-12-11T19:37:26Z path=qubes/vm/mix/net.py line=795 in_reply_to=None

This looks like excessive micro-optimization. It's okay to simply always load firewall on domain load

### [reviews] marmarek (MEMBER) at 2026-12-11T19:37:26Z state=COMMENTED



### [review_comments] faycalbaklouti (CONTRIBUTOR) at 2026-12-11T19:43:43Z path=qubes/vm/mix/net.py line=795 in_reply_to=4892909983

Simplified `on_domain_load_firewall()` to always load `self.firewall` on `domain-load`, without pre-scanning `firewall.xml`.

Written with AI assistance.

### [reviews] faycalbaklouti (CONTRIBUTOR) at 2026-12-11T19:43:43Z state=COMMENTED


