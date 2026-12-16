I'm closing this. The filter checks the creator, not who set the feature. When the creator isn't dom0, the filter also drops protected tags dom0 set in the creator's `tag-created-vm-with`. In the 12 Dec test, dom0 set four protected tags in a management qube's feature, and the filter dropped all four ([test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d07a6fff5845e1643a8eeefe3cc0a09d43544d24/proofs/QubesOS__qubes-core-admin__1010/README.md)).

For the original report, I confirmed that qubesd copied the protected tags. I didn't demonstrate any additional access.

Written with AI assistance (withdrawal decided by Claude Fable 5.2 and Claude Opus 5.5, reviewed by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, comment drafted by Claude Opus 5.5 and cut by GPT 6.3 Astra).
