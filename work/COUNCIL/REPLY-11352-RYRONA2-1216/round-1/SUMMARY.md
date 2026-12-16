# Council REPLY-11352-RYRONA2-1216, round 1 (reply, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 30 s |
| reader reply.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.md

Cut text: `/srv/lanes/council/REPLY-11352-RYRONA2-1216/round-1/cut-reply.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Yes, the order is set on purpose by" WITH "Yes, the order is set by"
- REPLACE "So if `qubes-firewall` fails to start" WITH "If `qubes-firewall` fails to start"
- REPLACE "as shown in [my earlier comment]" WITH "as [shown earlier]"
- REPLACE "`qubes-network` waits until the daemon reports ready, and the daemon only does that after it has" WITH "`qubes-network` waits for the daemon to report ready, which it does only after it has"
- REPLACE "A qube whose own rules haven't loaded yet falls through to the default drop." WITH "Until a qube's rules load, its packets hit the default drop."
- REPLACE "a SIGKILL or crash after that point" WITH "a SIGKILL or crash after readiness"
- REPLACE "The one exception I know of is a firewall qube that still holds older, less strict rules for the qube's address. It applies those until it has loaded the current ones, which is QubesOS/qubes-core-admin#1042." WITH "I know of one exception: a firewall qube still holding older, less strict rules for the qube's address applies them until the current rules load (QubesOS/qubes-core-admin#1042)."
- REPLACE "All of this is from IPv4 tests only, and I didn't test a real system shutdown." WITH "I tested only IPv4 and didn't test a real system shutdown."

### Reader

1. The reply explains how Qubes orders firewall and network startup and shutdown. It distinguishes a firewall startup failure from a crash after the firewall is ready, and identifies a separate case where older rules still apply.

2. If the firewall fails to start, forwarding still comes on. A qube relying on that firewall can lose its intended restrictions. A qube can also temporarily inherit less restrictive rules left over for its address.

3. Not stated. The reply describes existing behavior and test results.

4. Not stated. No fix is proposed.

5. I'd ask whether IPv6 behaves the same way and whether a real shutdown confirms that forwarding stops before the firewall tables disappear.

6. “Written with AI assistance (code reading and reply by Claude Opus 5.5, review by GPT 6.3 Astra).”

7. There is no “Testing and verification” section. I'd open the linked tests to see how the author checked for blocked packets getting through after a crash.
