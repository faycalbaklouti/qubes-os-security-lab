# Council REV-SPLITSSH3-DEMI-20261218-PR-3-reply, round 1 (reply, QubesOS/qubes-app-linux-split-ssh), author Claude Fable 5.1 (refusal fallback for Claude Opus 5.5)

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 35 s |
| reader reply.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.md

Cut text: `/srv/lanes/council/REV-SPLITSSH3-DEMI-20261218-PR-3-reply/round-1/cut-reply.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Done. The key loading is now Python, `load-keys`, installed next to the two helper scripts; the agent service and `split-ssh add` and `reload` all call it." WITH "The agent service, `split-ssh add` and `reload` now share one Python program, `load-keys`, installed beside the two helper scripts."
- DELETE "The rest of `split-ssh` stays shell."
- REPLACE "An option file that exists but can't be read (permission denied, a dangling link, a directory, a NUL byte in it) is now an error: `load-keys` prints the file and the reason and does not load that key." WITH "If an existing option file can't be read (permission denied, dangling link, directory or NUL byte), `load-keys` reports the file and the error and skips that key."
- REPLACE "`split-ssh add` and `reload` stop there and exit non-zero; the service logs it, skips that key and loads the others, instead of failing and restarting every 5 seconds as the previous revision did." WITH "`split-ssh add` and `reload` stop and exit non-zero. The service logs the error and loads the other keys instead of failing and restarting every 5 seconds."
- REPLACE "The service runs `load-keys` as the vault user through `runuser`, the way it already ran `ssh-add`, so on Fedora the option files are read in the SELinux domain that already reads the keys." WITH "The service runs `load-keys` through `runuser` as the vault user, as it did for `ssh-add`. On Fedora this puts option files and keys in the same SELinux domain for reading."
- REPLACE "The start script, its path and its label are unchanged." WITH "The start script keeps its path and label."
- REPLACE "I tested on Qubes OS 4.3.2 with a Fedora 44 vault (SELinux enforcing) and a Debian 13 vault, packages built from each commit." WITH "I tested each commit's packages on Qubes OS 4.3.2 with Fedora 44 (SELinux enforcing) and Debian 13 vaults."
- REPLACE "After a vault boot there are 0 AVC denials, the client is refused for the `-c`, `-h` and linked-option keys and signs with the plain and `-t` keys;" WITH "After boot there are no AVC denials. The client can't sign with the `-c`, `-h` or linked-option keys but can with the plain and `-t` keys."
- REPLACE "`split-ssh reload` with a mode-000 option file prints `<file>: Permission denied` and exits 1 with an empty agent, and the service restarted with a dangling option link logs `<file>: No such file or directory`, skips that key and loads the other four." WITH "With a mode-000 option file, `split-ssh reload` prints `<file>: Permission denied` and exits 1 with an empty agent. On restart, the service logs `<file>: No such file or directory` for a dangling option link and loads only the other four keys."
- DELETE "I have no open question."

### Reader

1. Split SSH now uses one program to load keys for both the agent service and the command line. It handles unreadable option files without loading a key without its intended restrictions or repeatedly restarting the service.

2. For users with an unreadable key option file in their vault, the agent service can fail and restart every five seconds. The reply doesn't explicitly say how `add` and `reload` previously handled that error.

3. The shared `load-keys` program reports the file and error. `add` and `reload` stop with a nonzero exit status, while the service skips the affected key and loads the others.

4. Running the loader as the vault user puts option files and keys in the same SELinux domain on Fedora. Handling errors differently lets the service keep working while making failures visible to command-line users.

5. I'd check that a missing optional file still permits an unrestricted key, that an unreadable or malformed file never does, and what happens if `reload` encounters an error after loading some keys. I'd also check that restricted keys can sign when their restrictions are satisfied.

6. “The start script keeps its path and label.”

   “Details are in the PR body.”

   “Written with AI assistance (code, tests and this reply by Claude Fable 5.1, the reply written from a fact sheet; the plan, the code and the final tree reviewed by GPT 6.3 Astra in four council rounds; the reply cut by GPT 6.3 Astra).”

7. Yes, in the PR body. I'd want to see the signing tests, especially how they distinguish an enforced restriction from a key that simply wasn't loaded.
