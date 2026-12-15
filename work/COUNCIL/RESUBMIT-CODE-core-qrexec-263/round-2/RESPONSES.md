# Round 2 (patch): responses

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra (blocks, 1 point), ai-gateway/gemini/gemini-4-neon and anthropic/claude-opus-5-5 (ready after the non-blocking changes). Result: blocking, 1 point.

All three keep the code line and the two tests. Every point that asks for a change is about the commit message. The revision changes only the message; the tree is the same as in this round (`ce404c673990757b8aa7b1de00735face6451a8a`).

`git diff --shortstat` against main, before this round and after it: `2 files changed, 44 insertions(+), 1 deletion(-)` both times (posted head: 79 insertions, 1 deletion).

## Correction to the round 1 record

Round 1's RESPONSES.md described the second test as a redirect to "another [RemoteVM] behind the same relay". That is wrong for the fixture: `test2-remotevm2` is behind `test2-relayvm2` and `test-remotevm1` behind `test-relayvm1` (`qrexec/tests/policy/parser.py:137-172`). The test shows which name the transport service carries. Two RemoteVMs behind one relay exist only in the live run. A note with this correction is appended to round 1's RESPONSES.md.

## Blocking point

| Critic | Point | Outcome |
|---|---|---|
| GPT | The message claims delivery to the wrong qube ("the call is sent to that qube"), while the unit test shows only the wrong transport argument, and the fixture's RemoteVMs are behind different relays | Fixed in the commit message, no code change. The sentence now says what the relay gets: `When the caller names another RemoteVM, the relay gets that name, not the one the user or an "allow target=" redirect chose.` No "same relay" and no delivery claim in the commit. Where the call ends up is stated only with the live evidence (FACTS.md, for the PR text) |

## Non-blocking points

GPT:

- Keep the one-line change in `AllowResolution.execute()`: no change needed.
- Keep both tests, no third test, no helper, no comments: no change needed.
- The UUID policy literal is 89 columns; optionally split it: rejected. The three nearest tests write the same kind of literal the same way (`test_087`, `test_088`: 87 columns, `test_089`: 103), pylint does not check tests (`.pylintrc:12`, `ignore-paths=qrexec/tests`), and black leaves the line as it is. A split would make this test differ from its neighbours.
- Paragraph 2 combines the instruction with two reasons (S6, T6): fixed. `Use the name of the resolved target instead. The relay looks RemoteVMs up by name, and a request or a policy can give the target as "uuid:...".`
- Keep the subject and the issue reference; call the 4.3 change a backport: accepted, FACTS.md says "the equivalent change on v4.3.15" and that the commit does not cherry-pick cleanly.

Opus:

- "the call is sent to that qube" (S3, W7): fixed, same sentence as the blocking point; the relay is the subject.
- Paragraph 2 (S6), and the claim is too narrow because a caller can also ask for `uuid:...` (T7): fixed, "a request or a policy can give the target".
- `test_136` does not test "behind the same relay"; keep the test and show the same-relay case only in the live proof: accepted. The message no longer says "behind the same relay", so the test backs the sentence as written. FACTS.md says the unit tests cover the transport argument and the live run covers where the call lands.
- The patch changes what the relay gets when the caller asks for `uuid:<RemoteVM>`: accepted. The message names it now (previous point), and the live run lists it as a changed behaviour: refused before, runs in the right qube after.
- 4.3 is affected and the cherry-pick conflicts; offer the 4.3 patch only if a maintainer asks: accepted for FACTS.md and push.md.
- Do not push before the three-arm live run is recorded: accepted. It is recorded now (bare-metal Qubes OS 4.3.2: official FAIL, patched PASS, official again FAIL).

Gemini:

- Tense shift between "asked" and "names" (S4): fixed, present simple in both sentences.
- "the same relay" before any relay is introduced (W7, T2), agentless passive (S3), term drift between RemoteVM, qube and "the one" (W9): fixed. The first sentence introduces "the relay of that RemoteVM", the relay is the subject of both sentences, and the paragraph says RemoteVM throughout.
- Paragraph 2 packs three clauses and repeats "the resolved target" (S6, T6), and narrows `uuid:` to policies (T7): fixed, as under GPT and Opus.

## Commit message after this round

    policy: pass the resolved target to the RemoteVM transport

    A call to a RemoteVM chosen in the "ask" prompt fails when the caller
    asks for "@default": the relay of that RemoteVM gets "@default". When
    the caller names another RemoteVM, the relay gets that name, not the
    one the user or an "allow target=" redirect chose.

    AllowResolution.execute() puts the requested target into the transport
    service, TRANSPORT_RPC+<target>+<service>. Use the name of the resolved
    target instead. The relay looks RemoteVMs up by name, and a request or
    a policy can give the target as "uuid:...".

    Fixes QubesOS/qubes-issues#10914
