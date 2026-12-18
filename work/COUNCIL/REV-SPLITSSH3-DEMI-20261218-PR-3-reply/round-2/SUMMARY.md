# Council REV-SPLITSSH3-DEMI-20261218-PR-3-reply, round 2 (reply, QubesOS/qubes-app-linux-split-ssh), author Claude Fable 5.1 (refusal fallback for Claude Opus 5.5)

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 35 s |
| reader reply.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.md

Cut text: `/srv/lanes/council/REV-SPLITSSH3-DEMI-20261218-PR-3-reply/round-2/cut-reply.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The agent service, `split-ssh add` and `reload` now share one Python program, `load-keys`, installed beside the two helper scripts." WITH "The agent service, `split-ssh add` and `reload` now share `load-keys`, a Python program installed beside the two helpers."
- REPLACE "`split-ssh add` and `reload` stop and exit non-zero." WITH "Both commands stop and exit non-zero."
- REPLACE "The service logs the error and loads the other keys instead of failing and restarting every 5 seconds." WITH "The service logs the error and loads the other keys instead of restarting every 5 seconds."
- REPLACE "On Fedora the loader then reads the option files in the domain that already reads the keys." WITH "On Fedora the same domain now reads both option files and keys."
- REPLACE "After boot there are no AVC denials." WITH "Boot produces no AVC denials."
- REPLACE "The client can't sign with the `-c`, `-h` or linked-option keys but can with the plain and `-t` keys." WITH "The client can sign with plain and `-t` keys but not `-c`, `-h` or linked-option keys."

### Reader

1. Split SSH now uses one Python program to load keys for the agent service and both command-line operations. It handles unreadable option files differently during service startup and interactive use. The Fedora labelling issue remains partly open.

2. A bad option file can leave the vault’s agent service restarting every five seconds. What the commands previously did with unreadable options, and what that meant for users relying on key restrictions, is not stated.

3. `load-keys` reports the offending file and skips its key. `add` and `reload` stop with a non-zero exit status, while the service continues loading other keys. On Fedora, the same SELinux domain now reads the keys and their options.

4. Continuing at startup keeps the other keys available and avoids the restart loop. Why the commands stop instead, and why the start script’s label remains unchanged, is not stated.

5. I’d check whether a failed `add` can leave an unrestricted copy of the affected key in an already populated agent. I’d also ask what remains broken on Fedora despite the clean boot test, and whether the labelling fix can safely land separately.

6. I skimmed:
   - “All 11 repository tests pass on both.”
   - “Written with AI assistance (code, tests and this reply by Claude Fable 5.1, the reply written from a fact sheet; the plan, the code and the final tree reviewed by GPT 6.3 Astra in four council rounds; the reply cut by GPT 6.3 Astra).”

7. There’s no “Testing and verification” section to open. The results are already visible. I’d open one if it showed what happens when `add` fails with keys already loaded.
