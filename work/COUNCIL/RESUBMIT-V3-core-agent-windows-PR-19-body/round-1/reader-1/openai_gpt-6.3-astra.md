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
