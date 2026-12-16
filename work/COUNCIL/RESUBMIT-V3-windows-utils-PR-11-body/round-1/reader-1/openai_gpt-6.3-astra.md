1. This PR lets Windows pipe servers identify the account that sent a request. The companion qrexec-agent change needs that information to stop local users from requesting services under another account.

2. A standard user in a Windows qube can get a qrexec service handler to run as SYSTEM or another local account because qrexec-agent trusts the user name supplied in the request.

3. The reader thread impersonates the client on the first read, saves its token and reverts. The new `QpsGetClientToken()` function gives callers a duplicate token handle. This PR alone doesn't change how qrexec-agent handles requests.

4. Windows impersonates the client associated with the last message read, so the reader thread captures the token while it has that context. Looking up the client by PID would be unreliable because the client can exit immediately after writing.

5. I'd check whether the first token remains valid for every request on the connection, what happens when token capture fails, and whether the companion PR rejects requests when it can't establish the sender's identity. I'd also check whether terminating the whole process on a failed revert is necessary.

6. I skimmed these sentences:
   - “The library closes its own copy along with the client's other resources.”
   - “Written with AI assistance: Claude Opus 5.5 found the problem, wrote the patch (with the token access rights suggested by Gemini 4 Carbon in a review), built it, ran the tests in a Windows 11 qube on Qubes OS 4.3.2 and wrote this text; nothing was checked by hand.”

7. Yes. Since this PR alone changes no behaviour, I'd want to see which tests exercised the library independently and which demonstrated the fix with the companion PR installed.
