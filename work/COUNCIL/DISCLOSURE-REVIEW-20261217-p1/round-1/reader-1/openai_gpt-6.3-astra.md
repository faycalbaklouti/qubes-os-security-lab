1. The change compares firewall rules directly. The author explains why checking for unchanged rules in `Firewall.save()` would interfere with rule expiry.

2. The current user-facing problem is not stated. The rejected approach would leave expired rules in `firewall.xml` and suppress the `firewall-changed` event.

3. It compares `.rules` and leaves `Firewall.save()` alone. Where the comparison happens is not stated.

4. After `load()`, expired rules still compare equal to those on disk because `Rule.__eq__` compares `api_rule`, which is `None` after expiry. The scratch run confirmed that checking in `save()` prevents the expected cleanup and notification.

5. I'd check where the comparison happens, whether it skips only redundant writes, and whether a regression test covers both rule expiry and event delivery.

6. “Written with AI assistance (code change and the scratch check by Claude Opus 5.5, the change reviewed by GPT 6.3 Astra, reply drafted by Claude Fable 5.1, trimmed by GPT 6.3 Astra).”

7. There’s no “Testing and verification” section in this reply. If the PR has one, I’d open it to check that the proposed change preserves expiry and event delivery. The scratch run describes the rejected approach and stock code.
