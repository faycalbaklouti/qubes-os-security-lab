Form of the text (an edit of our own open issue on QubesOS/qubes-issues, filed with the Minor bug report (Markdown template); kind and priority bug:low):
- Exactly these six headings, in this order, and no others: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information.
- Expected and Actual are one line each (Actual may add the decisive lines in a code block).
- Additional information points (workaround, cause permalink, fix PR, proof link, the one limitation); it doesn't narrate. One <details><summary>...</summary> fold at its end with the decisive observed lines given below, verbatim. Full logs stay on the proof page.
- No model names in the body. No @mentions. No lab or host names.
- This is a bug, not a security claim: write no security-grounds paragraph.
- Our fix PR QubesOS/qubes-core-agent-windows#19 (it needs QubesOS/qubes-windows-utils#11, also open) is open and carries the explanation, so the issue stays short and points to it.
- The last line of the body is exactly: Written with AI assistance: AI models found the bug, ran the test in a Windows 11 qube on Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.
- Title (changed, the old one had the "Qubes Windows Tools:" prefix): A standard user in a Windows qube can make qrexec-client-vm run its local command as SYSTEM [bug:low]
- Wording: "local command" for the program qrexec-agent starts for the Windows side of the call (never "service handler", which reads as the receiving side).
- Release line: R4.3.2, qubes-windows-tools-4.3.0-1, Windows 11 qube.

Facts:
- What the user sees: in a Windows qube with Qubes Windows Tools, a standard (non-admin) Windows user can make qrexec-client-vm.exe run its local command as SYSTEM, or as another local account, for any call that dom0 policy allows from that qube. The request that qrexec-client-vm.exe sends to qrexec-agent names the account that runs the local command, and qrexec-agent uses it as sent; the account name (null) means SYSTEM. Any local user can connect to that pipe.
- One plain sentence, no security-grounds paragraph: This stays inside the Windows qube; Qubes OS doesn't treat its Windows accounts as a security boundary.
- Who hits it and when: Windows qubes with more than one local account, where a standard user can start qrexec-client-vm.exe and some service from that qube is allowed by policy.
- Steps:
  1. In dom0, allow a test service from the Windows qube to another qube, for example in /etc/qubes/policy.d/30-test.policy: test.Echo * win-qube other-qube allow
  2. In other-qube, provide that service: printf '#!/bin/sh\ncat\n' | sudo tee /usr/local/etc/qubes-rpc/test.Echo && sudo chmod +x /usr/local/etc/qubes-rpc/test.Echo
  3. In the Windows qube, in PowerShell as a standard user (my test started it as that user with Start-Process -Credential from the admin's session): Start-Process -FilePath "C:\Program Files\Qubes Tools\bin\qrexec-client-vm.exe" -ArgumentList "other-qube|test.Echo|(null)|C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\who.txt" -Wait
  4. Get-Content C:\Users\Public\who.txt
- Note on steps: the test used its own test service with this policy line; the exact service script isn't on the proof page, so step 2 is a minimal stand-in.
- Expected (observation to expect): the local command runs as the calling standard user, or the request is refused.
- Actual (observed, stock Qubes Windows Tools 4.3.0-1): who.txt says nt authority\system. Asking for the admin's account instead (user in place of (null)) gives host\user.
- Cause permalink (qrexec-agent reads the account name from the pipe client and later passes it to StartChild unchanged): https://github.com/QubesOS/qubes-core-agent-windows/blob/02d51a15f681ffc9207e2c02d823126c672c105d/src/qrexec-agent/qrexec-agent.c#L1241-L1247
- Workaround: none tested.
- Affected releases: R4.3 with qubes-windows-tools-4.3.0-1 (Windows 11 qube).
- Fix: QubesOS/qubes-core-agent-windows#19 (open), which needs QubesOS/qubes-windows-utils#11 (open): only SYSTEM clients may choose the handler account; for other clients the account is taken from their pipe token.
- Proof page (Windows 11 qube on bare-metal Qubes OS 4.3.2, 12 Dec 2026, stock and patched): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/aaf9a9ed5c59e68d9af139408155b97bbd3bdddb/proofs/QubesOS__qubes-core-agent-windows__19/README.md
- Fold summary: Stock Qubes Windows Tools 4.3.0-1, requests by a standard user
- Decisive lines for the fold (verbatim from runs/pr19-before-stock-c.txt lines 13-20; the qube, service, file and account names of the test are shown as other-qube, test.Echo, who- and testuser):
```
-- caller: testuser (standard user, not logged on); requested handler user: '(null)'
   qrexec-client-vm.exe other-qube|test.Echo|(null)|C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\who-_null_.txt
   qrexec-client-vm exit code: 0
   local handler ran as: nt authority\system
-- caller: testuser (standard user, not logged on); requested handler user: 'user'
   qrexec-client-vm.exe other-qube|test.Echo|user|C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\who-user.txt
   qrexec-client-vm exit code: 0
   local handler ran as: host\user
```
