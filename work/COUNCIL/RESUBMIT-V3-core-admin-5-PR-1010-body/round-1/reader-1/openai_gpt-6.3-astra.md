1. The author is withdrawing the PR because the proposed filter also removes protected tags that dom0 deliberately configured. The original report established that qubesd copied the tags, but didn't show that anyone gained additional access.

2. A management qube creating a VM would lose protected tags that dom0 configured for the new VM under the proposed filter. The impact of the existing behavior on users is not stated.

3. The proposed filter drops protected tags when the creator isn't dom0, regardless of who set the feature. The author is closing the PR.

4. The filter can't distinguish a trusted configuration from an untrusted one by checking the creator alone.

5. I wouldn't merge this version. Before considering a replacement, I'd ask who can set the feature and whether copying a protected tag grants access the creator otherwise lacks.

6. “Written with AI assistance (withdrawal decided by Claude Fable 5.2 and Claude Opus 5.5, reviewed by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, comment drafted by Claude Opus 5.5 and cut by GPT 6.3 Astra).”

7. There is no “Testing and verification” section. I wouldn't open the linked test record unless I were investigating a replacement. The four dropped tags explain the withdrawal clearly enough.
