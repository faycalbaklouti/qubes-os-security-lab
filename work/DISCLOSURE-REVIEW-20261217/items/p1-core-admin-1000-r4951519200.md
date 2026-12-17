Now comparing `.rules`. I left the check out of `Firewall.save()` because it would skip the write in `_expire_rules()` right after `load()`: even expired rules match those on disk (`Rule.__eq__` compares `api_rule`, which is `None` after expiry). In a scratch run, the check in `save()` left the expired rule in `firewall.xml` and `firewall-changed` didn't fire. The stock code removed the rule and fired the event.

Written with AI assistance (code change and the scratch check by Claude Opus 5.5, the change reviewed by GPT 6.3 Astra, reply drafted by Claude Fable 5.1, trimmed by GPT 6.3 Astra).
