# Council RESUBMIT-V3-core-admin-5-PR-1010-body, round 1 (reply, QubesOS/qubes-core-admin), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut comment-r1.md: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 28 s |
| reader comment-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## comment-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-5-PR-1010-body/round-1/cut-comment-r1.md` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The filter checks which qube creates the new qube, not who set the feature." WITH "The filter checks the creator, not who set the feature."
- REPLACE "So when the creator isn't dom0, it also drops protected tags that dom0 itself put in that creator's `tag-created-vm-with`." WITH "When the creator isn't dom0, the filter also drops protected tags dom0 set in the creator's `tag-created-vm-with`."
- REPLACE "The test on 12 Dec showed this: dom0 set four protected tags in a management qube's feature, and the filter dropped all four" WITH "In the 12 Dec test, dom0 set four protected tags in a management qube's feature, and the filter dropped all four"

### Reader

1. The author is withdrawing the PR because the proposed filter also removes protected tags that dom0 deliberately configured. The original report established that qubesd copied the tags, but didn't show that anyone gained additional access.

2. A management qube creating a VM would lose protected tags that dom0 configured for the new VM under the proposed filter. The impact of the existing behavior on users is not stated.

3. The proposed filter drops protected tags when the creator isn't dom0, regardless of who set the feature. The author is closing the PR.

4. The filter can't distinguish a trusted configuration from an untrusted one by checking the creator alone.

5. I wouldn't merge this version. Before considering a replacement, I'd ask who can set the feature and whether copying a protected tag grants access the creator otherwise lacks.

6. “Written with AI assistance (withdrawal decided by Claude Fable 5.2 and Claude Opus 5.5, reviewed by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, comment drafted by Claude Opus 5.5 and cut by GPT 6.3 Astra).”

7. There is no “Testing and verification” section. I wouldn't open the linked test record unless I were investigating a replacement. The four dropped tags explain the withdrawal clearly enough.
