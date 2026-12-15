Rewritten without the duplicated code: one helper arms the expiry timer for loaded, cloned and saved rules, and the timer only calls `save()`, which drops expired rules from `self.rules`. The diff is +111 -14 instead of +589 -26.

Written with AI assistance (patch and reply by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5).
