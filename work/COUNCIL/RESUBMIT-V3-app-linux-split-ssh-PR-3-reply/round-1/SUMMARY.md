# Council RESUBMIT-V3-app-linux-split-ssh-PR-3-reply, round 1 (reply, QubesOS/qubes-app-linux-split-ssh), author Claude Fable 5.1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.txt: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 30 s |
| reader reply.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 45 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-split-ssh-PR-3-reply/round-1/cut-reply.txt` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Yes, done. Both scripts now only check that the option file exists and let `cat` read it." WITH "Yes. Both shell scripts now check only that the option file exists and let `cat` read it."
- REPLACE "If the file exists but can't be read, `cat` prints the file name and the reason, and the script stops before loading that key." WITH "If `cat` can't read an existing file, it prints the file name and reason. The script stops before loading that key."
- REPLACE "For the service that means the unit fails and restarts every 5 seconds until the file is fixed;" WITH "The service fails and restarts every 5 seconds until the file is fixed;"
- DELETE "Both scripts are shell, so the check stays in shell."
- REPLACE "One thing I left alone: the SELinux labelling." WITH "I left SELinux labelling unchanged."
- REPLACE "The start script is installed in `/usr/lib/split-ssh/`, gets `lib_t`, and systemd runs it as `init_t`, which can't read files in `~/.ssh`." WITH "The start script in `/usr/lib/split-ssh/` gets `lib_t`. Systemd runs it as `init_t`, which can't read files in `~/.ssh`."
- REPLACE "Either is a separate change, so I'd do it in a follow-up PR." WITH "I'd make either change in a follow-up PR."

### Reader

1. The reply explains how Split SSH now handles an unreadable key option file. It also asks whether to address the underlying Fedora SELinux problem in a separate PR by moving the start script or changing its file context.

2. On Fedora, SELinux prevents the service from reading files in `~/.ssh`, so the old `-r` check fails. The reply doesn't say what happened to the key or its restrictions when that check failed.

3. Both scripts check whether the option file exists and let `cat` report read errors. An unreadable file stops the key from loading. The service retries every 5 seconds, and `add` and `reload` return an error. A separate commit adds integration tests.

4. Letting `cat` attempt the read gives the user the filename and the reason for failure. The SELinux change is deferred pending a maintainer decision.

5. I'd check that a missing option file still works, that an unreadable one never results in an unrestricted key, and what happens to an already loaded key on a failed reload. Is the restart loop acceptable until the SELinux fix lands?

6. “Yes.”  
   “A separate commit adds integration tests for it.”

7. There's no “Testing and verification” section in this reply. I'd open it in the PR to see the Fedora results and whether the tests cover failed reloads.
