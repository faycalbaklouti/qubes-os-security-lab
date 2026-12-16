# Council RESUBMIT-V3-Whonix-onion-grater-PR-16-title, round 2 (prose, Whonix/onion-grater), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut pr-title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 30 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## pr-title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-Whonix-onion-grater-PR-16-title/round-2/cut-pr-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Restrict" WITH "Limit"

### Reader

1. This is about which Tor hidden service descriptor events onion-grater forwards to each client. It restricts those events to the client's own onion services and descriptor lookups.

2. The title implies clients can receive events concerning other clients' onion services or lookups. The affected configurations and what information is exposed are not stated.

3. It limits `HS_DESC` events to the client's own onion services and lookups.

4. Not stated.

5. I'd check how onion-grater associates events with clients, whether concurrent lookups work, and whether legitimate notifications still reach the right clients.

6. None.

7. Yes. I'd want to see two clients receiving their own events without learning about each other's activity. The supplied title doesn't include a testing section.
