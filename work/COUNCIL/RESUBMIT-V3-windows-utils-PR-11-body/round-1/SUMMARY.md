# Council RESUBMIT-V3-windows-utils-PR-11-body, round 1 (prose, QubesOS/qubes-windows-utils), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-draft.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 52 s |
| reader body-draft.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-draft.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-windows-utils-PR-11-body/round-1/cut-body-draft.md` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The pipe server serves pipes that any local account can connect to, such as qrexec-agent's `qrexec_trigger` pipe." WITH "Any local account can connect to pipes such as qrexec-agent's `qrexec_trigger`."
- REPLACE "The server has no way to find out which account sent the data it reads, so qrexec-agent trusts the user name written in the request." WITH "The server can't identify the sending account, so qrexec-agent trusts the user name in the request."
- REPLACE "As a result, a standard local user can have a qrexec service handler run as SYSTEM or as another local account." WITH "A standard local user can therefore have a qrexec service handler run as SYSTEM or another local account."
- DELETE "This change adds `QpsGetClientToken()`."
- REPLACE "The first time the reader thread reads data from a client, it impersonates that client, keeps the client's token and reverts." WITH "On the first read, the reader thread impersonates the client, keeps its token and reverts."
- REPLACE "If reverting fails, the process exits, because otherwise the thread would keep running as the client." WITH "If reverting fails, the process exits to avoid running the thread as the client."
- REPLACE "`QpsGetClientToken()` returns a duplicate of the token, and the caller closes it. If no token was captured it returns `ERROR_NO_TOKEN`." WITH "`QpsGetClientToken()` returns a duplicate token handle for the caller to close, or `ERROR_NO_TOKEN` if none was captured."
- DELETE "No existing function or caller changes."
- REPLACE "The token is taken in the reader thread because Windows impersonates a pipe client with the context of the last message read." WITH "The reader thread captures the token because Windows uses the last message read to impersonate the pipe client."
- REPLACE "I didn't identify the client by process ID: `qrexec-client-vm.exe` exits right after it writes its request, and a PID can be reused." WITH "A PID can be reused after `qrexec-client-vm.exe` exits immediately after writing its request."
- REPLACE "The caller is QubesOS/qubes-core-agent-windows#19, which needs this PR. On its own, this PR changes no behaviour." WITH "QubesOS/qubes-core-agent-windows#19 needs this PR to call the new function. This PR alone changes no behaviour."
- REPLACE "With the stock qrexec-agent nothing changed: a request from the standard user `e2euser` for user `(null)` still ran as SYSTEM, and the shell, file copy into the qube, `qubes.NotifyTools` and seamless Notepad still worked." WITH "With stock qrexec-agent, standard user `e2euser`'s request for `(null)` still ran as SYSTEM. The shell, file copy into the qube, `qubes.NotifyTools` and seamless Notepad still worked."
- REPLACE "With the qrexec-agent from core-agent-windows#19, the agent got `e2euser`'s token and used that account for requests for both `(null)` and `user`." WITH "The qrexec-agent from core-agent-windows#19 got `e2euser`'s token and used that account for both `(null)` and `user` requests."
- REPLACE "I only tested one client at a time, and I didn't test Windows 10, Windows Server or a full installer built from this branch." WITH "I tested one client at a time. I didn't test Windows 10, Windows Server or a full installer built from this branch."

### Reader

1. This PR lets Windows pipe servers identify the account that sent a request. The companion qrexec-agent change needs that information to stop local users from requesting services under another account.

2. A standard user in a Windows qube can get a qrexec service handler to run as SYSTEM or another local account because qrexec-agent trusts the user name supplied in the request.

3. The reader thread impersonates the client on the first read, saves its token and reverts. The new `QpsGetClientToken()` function gives callers a duplicate token handle. This PR alone doesn't change how qrexec-agent handles requests.

4. Windows impersonates the client associated with the last message read, so the reader thread captures the token while it has that context. Looking up the client by PID would be unreliable because the client can exit immediately after writing.

5. I'd check whether the first token remains valid for every request on the connection, what happens when token capture fails, and whether the companion PR rejects requests when it can't establish the sender's identity. I'd also check whether terminating the whole process on a failed revert is necessary.

6. I skimmed these sentences:
   - “The library closes its own copy along with the client's other resources.”
   - “Written with AI assistance: Claude Opus 5.5 found the problem, wrote the patch (with the token access rights suggested by Gemini 4 Carbon in a review), built it, ran the tests in a Windows 11 qube on Qubes OS 4.3.2 and wrote this text; nothing was checked by hand.”

7. Yes. Since this PR alone changes no behaviour, I'd want to see which tests exercised the library independently and which demonstrated the fix with the companion PR installed.
