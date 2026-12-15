# Round 3 (patch): responses

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5. Result: clean, no blocking point; all three say "ready after the non-blocking changes".

The tree did not change in this round or after it (`ce404c673990757b8aa7b1de00735face6451a8a`). `git diff --shortstat` against main before and after: `2 files changed, 44 insertions(+), 1 deletion(-)`.

## Non-blocking points

One sentence of the commit message drew the same remark from all three critics: `not the one the user or an "allow target=" redirect chose` ("the one" has no stated referent, W7 and W9; "chose" shifts tense, S4). Fixed in the message with the wording GPT proposed, in the present tense:

    When the user or an "allow target=" redirect chooses a different
    RemoteVM, its relay still gets the name the caller gives.

That sentence also covers Opus's optional point that the caller can name any qube, not only a RemoteVM: it now says "the name the caller gives".

Other points:

| Critic | Point | Outcome |
|---|---|---|
| Opus | The last sentence of paragraph 2 joins two facts with "and"; change it or keep it, "a maintainer would accept either" | Kept as it is |
| Opus | The PR body repeats the old commit text with its delivery claim; replace it when the commit is pushed | Accepted for push.md and FACTS.md; the body is the prose step's work |
| Opus | Requests that give a RemoteVM as `uuid:...` now work; say so in the PR text | Accepted, it is a fact in FACTS.md (changed behaviour, with the live before and after) |
| GPT | Keep the one production change at parser.py:849, both tests with full expected replies, the UUID literal as in `test_087` to `test_089`, one commit, the subject and the `Fixes` line | No change needed |
| GPT | In the PR evidence, keep the main-tree tests apart from the live run of the equivalent change on 4.3.15, and mention the cherry-pick conflict and the 47 container failures that are the same on both trees | Accepted for FACTS.md |
| Gemini | Replace the bare "the one" and keep the tense consistent | Fixed, same sentence as above |

## After this round

The commit message is final (below). The next and last round is the shape round on this tree, with the patch file as it would be pushed.

    policy: pass the resolved target to the RemoteVM transport

    A call to a RemoteVM chosen in the "ask" prompt fails when the caller
    asks for "@default": the relay of that RemoteVM gets "@default". When
    the user or an "allow target=" redirect chooses a different RemoteVM,
    its relay still gets the name the caller gives.

    AllowResolution.execute() puts the requested target into the transport
    service, TRANSPORT_RPC+<target>+<service>. Use the name of the resolved
    target instead. The relay looks RemoteVMs up by name, and a request or
    a policy can give the target as "uuid:...".

    Fixes QubesOS/qubes-issues#10914
