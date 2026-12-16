# Council RESUBMIT-V3-core-agent-windows-PR-19-body, round 1 (prose, QubesOS/qubes-core-agent-windows), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-draft.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 39 s |
| reader body-draft.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-draft.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-windows-PR-19-body/round-1/cut-body-draft.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In a Windows qube, any local user can have qrexec-agent start a program as SYSTEM or as another user, as the local end of a qrexec call that dom0 allows." WITH "In a Windows qube, any local user can have qrexec-agent run the local handler of a call that dom0 allows as SYSTEM or another user."
- REPLACE "For example, the default policy allows `qubes.NotifyTools` to dom0 without asking." WITH "The default policy allows `qubes.NotifyTools` to dom0 without asking."
- REPLACE "The `qrexec_trigger` pipe is writable by Everyone, and each request names the account for that program." WITH "Everyone can write to the `qrexec_trigger` pipe. Each request names the handler account."
- REPLACE "qrexec-wrapper starts the program as that account, and the name `(null)` means SYSTEM." WITH "qrexec-wrapper runs the handler as that account, with `(null)` meaning SYSTEM."
- REPLACE "With this change, only SYSTEM clients choose the account." WITH "Only SYSTEM clients can now choose the account."
- REPLACE "For other clients, the agent uses the user name from the token the pipe server captured, which `QpsGetClientToken()` from QubesOS/qubes-windows-utils#11 returns." WITH "For other clients, the agent uses the user name from the pipe server's captured token, returned by `QpsGetClientToken()` from QubesOS/qubes-windows-utils#11."
- REPLACE "It takes that name the same way qrexec-wrapper takes the name of the logged-on user." WITH "It reads the name as qrexec-wrapper reads the logged-on user's name."
- REPLACE "It refuses a client whose user name is `(null)`, because qrexec-wrapper treats that name as SYSTEM." WITH "It refuses clients whose user name is `(null)`."
- REPLACE "Before using the user name and the command line, it checks their size and terminating NUL." WITH "It checks the size and terminating NUL of both fields before use."
- REPLACE "It also releases the pipe client when it refuses a request." WITH "It releases the pipe client even on refusal."
- REPLACE "One behaviour changes for the logged-on user: asking for `(null)` now gets a handler that runs as that user, not as SYSTEM." WITH "When the logged-on user requests `(null)`, the handler now runs as that user, not as SYSTEM."
- DELETE "One limit remains."
- REPLACE "qrexec-wrapper selects the account by name only, so a client that runs as a domain account with the same short name as the logged-on user gets the logged-on user's account." WITH "qrexec-wrapper matches accounts by name alone, so a domain account with the same short name as the logged-on user gets that user's account."
- REPLACE "Proof with all nine cases in the five runs, the scripts, the build logs and the binary hashes: PROOF_URL" WITH "Proof: all nine cases across five runs, scripts, build logs and binary hashes: PROOF_URL"
- REPLACE "The two request lines are cut after the user name. The full lines are on the proof page." WITH "Both request lines are cut after the user name; the proof page has the full lines."

### Reader

1. This fixes a local privilege escalation in Windows qubes. A user can currently choose which account runs their local qrexec handler, including SYSTEM, even though dom0 only authorized the RPC call.

2. Any local user in a Windows qube can run a handler as SYSTEM or another user. The default policy allows `qubes.NotifyTools` without prompting, so the user doesn't need someone to approve the call. The impact stays within the Windows qube.

3. Only SYSTEM clients can choose the handler account. For other clients, the agent derives the account name from the pipe client's token, rejects the reserved name `(null)`, validates both request fields and releases the client even on refusal.

4. The pipe client's token identifies the caller independently of the account name supplied in the request. Using the same name lookup as qrexec-wrapper preserves its existing account matching behavior.

5. Does the short-name collision between domain and local accounts still let one user run a handler as another? Why not match by SID? I'd also check that the Windows utilities dependency is available, SYSTEM callers retain their intended behavior, and rejected requests don't block subsequent calls.

6. I would have skimmed these sentences:
   - “It reads the name as qrexec-wrapper reads the logged-on user's name.”
   - “It checks the size and terminating NUL of both fields before use.”
   - “It releases the pipe client even on refusal.”
   - “When the logged-on user requests `(null)`, the handler now runs as that user, not as SYSTEM.”

7. Yes. I'd want to see the actual handler identity before and after the change, whether the tests covered accounts with matching short names, and whether legitimate SYSTEM callers still work.
