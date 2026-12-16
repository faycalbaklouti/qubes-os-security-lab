# Responses, RESUBMIT-V3-app-linux-usb-proxy-PR-65 round 1 (plan)

Author: Claude Opus 5.5. One valid critique (GPT 6.3 Astra), choice A with the release claim narrowed. No code ships, so there is no diff to measure.

## BLOCKING
1. Release claim without public evidence. Accepted, fixed in the text facts. Checked on the lab clone (16 Dec): origin/release4.3 is ae8b6034 "version 4.3.8", committed 2026-12-08T17:27:04+01:00, and `git merge-base --is-ancestor fbe494a2 origin/release4.3` is false; fbe494a2 was merged into main on 10 Dec (4591e95). The #11379 comment now says only "The cache change never reached `release4.3`, so no backport is needed." and links the public branch history (https://github.com/QubesOS/qubes-app-linux-usb-proxy/commits/release4.3), whose newest commit is "version 4.3.8" from 8 Dec. "or a version tag" is removed. PLAN.md updated.

## NON-BLOCKING
- "a bug no branch has": accepted. Checked: origin/master equals origin/main (9d4e53d), so it carries the revert; PLAN.md now says "The regression is gone from `main`".
- "lists and detaches as 4.3.6 and 4.3.8 do": accepted. PLAN.md now says the revert restores the listing code from 4.3.6 and 4.3.8 (AST comparison), and keeps the 12 Dec live run on 4.3.6 as a separate observation. Neither comment makes the runtime claim.
- Keep the withdrawal, no branch, bundle, shape review or body: agreed, as DECISION.md.
- Drop the cache-dependent test, openQA already covers it: agreed, as DECISION.md.
- Reason first, link the revert, nothing on #58, D5.1: agreed; both comments lead with the reason and link the revert by URL.
- Independent closures: accepted. The queue item notes tell the judge to check each target on its own (still open, no closing comment of ours already present) before acting on it, also after a partial success.
