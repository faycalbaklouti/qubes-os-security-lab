In a Windows qube, any local user can have qrexec-agent run the local handler of a call that dom0 allows as SYSTEM or another user. The default policy allows `qubes.NotifyTools` to dom0 without asking. This stays inside the Windows qube, so it isn't a Qubes security issue.

Everyone can write to the `qrexec_trigger` pipe. Each request names the handler account. qrexec-wrapper runs the handler as that account, with `(null)` meaning SYSTEM. qrexec-agent passes the name on without checking who sent the request.

Only SYSTEM clients can now choose the account. For other clients, the agent uses the user name from the pipe server's captured token, returned by `QpsGetClientToken()` from QubesOS/qubes-windows-utils#11. It reads the name as qrexec-wrapper reads the logged-on user's name. It refuses clients whose user name is `(null)`. It checks the size and terminating NUL of both fields before use. It releases the pipe client even on refusal.

When the logged-on user requests `(null)`, the handler now runs as that user, not as SYSTEM.

 qrexec-wrapper matches accounts by name alone, so a domain account with the same short name as the logged-on user gets that user's account.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Requires: https://github.com/QubesOS/qubes-windows-utils/pull/11
Fixes QubesOS/qubes-issues#11362

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the build and the tests in a Windows 11 qube on Qubes OS 4.3.2 without any manual check.
