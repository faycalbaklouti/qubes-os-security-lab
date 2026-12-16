# Council RESUBMIT-V3-ISSUES-other-3-qubes-mirage-ssh-agent-19, round 2 (prose, reynir/qubes-mirage-ssh-agent), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 40 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 22 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-qubes-mirage-ssh-agent-19/round-2/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On Qubes OS 4.1 and later," WITH "On Qubes OS 4.1+,"
- DELETE "There are three problems in how the unikernel checks the command and reads messages:"
- REPLACE "Incoming SSH-agent frame lengths are not bounded (allowing up to 2 GiB allocations)." WITH "Unbounded incoming SSH-agent frame lengths allow allocations of up to 2 GiB."
- REPLACE "I ran master `d25eb2a` on bare-metal Qubes OS 4.3.2. There `ssh-add` failed as above, and `user:id` raised `Invalid_argument`." WITH "On bare-metal Qubes OS 4.3.2 with master `d25eb2a`, `ssh-add` failed as above and `user:id` raised `Invalid_argument`."
- REPLACE "A message whose header announced 40 MiB, sent with the old command form and followed by 25 MiB of data, ran the agent out of memory." WITH "With the old command form, a header announcing 40 MiB followed by 25 MiB of data exhausted the agent's memory."

### Reader

1. The SSH agent rejects the service command that Qubes OS 4.1 and later sends from client qubes. The report also covers two input handling problems: oversized messages can exhaust memory, and short commands can raise an exception.

2. Users running `ssh-add` in a client qube cannot add keys. Calls from dom0 using the old command format still work. The report demonstrates memory exhaustion with that format and an exception on a short command, but doesn't say who can trigger either in practice.

3. PR #20 makes adding Ed25519 and RSA keys work, rejects oversized messages before reading their payload, and returns `Wrong prefix` for short commands.

4. The hardcoded prefix no longer matches the command Qubes sends. Checking the message length before reading the payload prevents excessive allocation. The choice of size limit is not stated.

5. I'd check whether both command formats still work, which service arguments are accepted, and whether the size limit accommodates legitimate SSH-agent messages. I'd also check that the agent can serve another client after rejecting malformed input.

6. “The check is at [unikernel.ml#L18-L21](https://github.com/reynir/qubes-mirage-ssh-agent/blob/2ea4df8832ca93370d51ca3850411a7ce1d581e3/unikernel.ml#L18-L21), unchanged on current master.”

   “Written with AI assistance: AI models found the bugs by code reading, built both unikernels, ran the bare-metal test and wrote this text, and nobody re-ran the test by hand.”

7. There is no section titled “Testing and verification.” I'd open “Client and agent console, master and #20” to compare the actual failures and responses, particularly for the memory exhaustion case.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-qubes-mirage-ssh-agent-19/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The SSH agent refuses requests from qubes running on Qubes OS 4.1 or later. The title suggests a compatibility problem but doesn't explain the cause.

2. Users of the Mirage SSH agent on Qubes OS 4.1 or later have their calls refused.

3. Not stated.

4. Not stated.

5. Which calls fail, and why? Does this affect every supported release? I'd want a reproducer and confirmation that the fix still rejects unauthorized requests.

6. None.

7. Yes, if available. I'd want to see a failed request before the fix and a successful one afterward. No testing section is visible.
