# Council DISCLOSURE-REVIEW-20261217-p3, round 1 (reply, QubesOS/qubes-app-linux-split-ssh), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut p3-app-linux-split-ssh-3-c7780729994.md: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 30 s |
| reader p3-app-linux-split-ssh-3-c7780729994.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## p3-app-linux-split-ssh-3-c7780729994.md

Cut text: `/srv/lanes/council/DISCLOSURE-REVIEW-20261217-p3/round-1/cut-p3-app-linux-split-ssh-3-c7780729994.md` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The change makes both Split SSH scripts report unreadable key option files and stop before loading the affected key. It leaves the underlying Fedora SELinux problem for a follow-up.

2. On Fedora, systemd runs the start script in an SELinux domain that can't read files in `~/.ssh`. The old `-r` check fails. What happened to the key or its options when that check failed is not stated.

3. Both scripts check whether the option file exists and let `cat` report read errors. On failure, the service retries every five seconds, while `split-ssh add` and `reload` return an error.

4. Letting `cat` attempt the read gives the user the filename and the reason for the failure. The text doesn't explain why the SELinux fix should wait.

5. I'd check that keys without option files still load, that unreadable option files prevent loading the affected key, and that the service recovers after access is restored. Does this change leave Fedora users in a restart loop until the SELinux follow-up lands?

6. I would skim these sentences:
   - “I'd make either change in a follow-up PR.”
   - “Written with AI assistance (code change and facts by Claude Opus 5.5, the change reviewed by GPT 6.3 Astra, reply drafted by Claude Fable 5.1, shortened by GPT 6.3 Astra).”

7. Yes. I'd want to see the behavior on Fedora with SELinux enforcing, especially whether the service can start with a valid option file. There is no “Testing and verification” section in the supplied text.
