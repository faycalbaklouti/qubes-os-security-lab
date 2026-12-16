# Council REPLY-11352-RYRONA2-1216, round 2 (reply, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 33 s |
| reader reply.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.md

Cut text: `/srv/lanes/council/REPLY-11352-RYRONA2-1216/round-2/cut-reply.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Yes, the order is set by" WITH "Yes, systemd follows"
- REPLACE "and systemd reverses that order at shutdown." WITH "and reverses the order at shutdown."
- REPLACE "its stop script turns it off again." WITH "its stop script turns it off."
- REPLACE "If `qubes-firewall` fails to start, `qubes-network` still turns forwarding on" WITH "If `qubes-firewall` fails to start, `qubes-network` still enables forwarding"
- REPLACE "`qubes-network` waits for the daemon to report ready, which it does only after it has" WITH "`qubes-network` waits for the daemon's ready signal, sent only after the daemon has"
- REPLACE "which sent only IPv4 traffic" WITH "with IPv4 traffic only"
- REPLACE "a SIGKILL or a crash of the running daemon" WITH "a SIGKILL or crash after startup"
- REPLACE "Blocked packets can get through in one case even when nothing fails. A firewall qube can hold older, less strict rules for a qube's address, and it applies them until it has loaded the current ones" WITH "Even when nothing fails, blocked packets can get through if a firewall qube still applies older, less strict rules for a qube's address until the current ones load"

### Reader

1. The reply explains how Qubes orders firewall and networking services during startup and shutdown. It distinguishes normal startup from a firewall startup failure, a later daemon crash, and the separate problem of stale firewall rules.

2. If the firewall fails to start, networking still enables forwarding. Users relying on a firewall qube can also have blocked traffic pass while older, less restrictive rules remain in effect for a qube's address.

3. Not stated. This is an explanation of existing behavior, not a proposed change.

4. Not stated.

5. There's nothing to merge here. I'd want to see a real shutdown test and IPv6 results before drawing broader conclusions about when blocked traffic can get through.

6. “Written with AI assistance (code reading and reply by Claude Opus 5.5, tests by Claude Opus 5.5 and Gemini 4 Neon, review by GPT 6.3 Astra).”

7. There is no “Testing and verification” section. I'd open the linked test results to see how the author checked for blocked packets during a daemon crash.
